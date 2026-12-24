// O CODE INSIGHT do IDE (m5-ide-1-2-2, fatia 1): o servidor de linguagem do Dart a correr com o
// projeto aberto, os diagnósticos no editor e no painel Problemas, e os import corrigidos ao
// mudar o nome de um ficheiro. O protocolo está em lib/core/lsp_cliente.dart; aqui só a ligação
// ao IDE: a opção (ligada por omissão, desligada com menos de 8 GB de RAM), os separadores que se
// sincronizam e a memória do servidor.
import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;

import '../core/lsp_cliente.dart';
import '../core/windows_tools.dart';
import '../l10n/ide_l10n.dart';

/// Abaixo disto (em bytes), o Code Insight arranca desligado (com aviso): o servidor ocupa cerca
/// de 1 GB por projeto (medido a 08/12 em material_3_demo e padroes).
const codeInsightMinRam = 8 * 1024 * 1024 * 1024;

/// Quanto se espera depois da última tecla antes de mandar o texto ao servidor.
const codeInsightTypingDelay = Duration(milliseconds: 300);

/// O teto do pedido das sugestões do servidor. A escrita nunca fica à espera (regra do Líder): o editor
/// mostra já as do DartRAD e junta as do servidor quando chegarem, se o texto não mudou entretanto
/// (condição do Coordenador de 08/12: uma resposta que chega depois dos 300 ms não se perde). Passado este
/// teto, o pedido desiste (um servidor que não responde não fica com pedidos pendurados).
const codeInsightCompletionLimit = Duration(seconds: 5);

/// De quanto em quanto tempo se lê a memória do servidor (para o painel Problemas).
const codeInsightMemoryEvery = Duration(seconds: 15);

/// O `dart` do SDK que vem com o Flutter de [flutterCmd] (…\bin\flutter.bat), ou null.
String? dartOfFlutter(String flutterCmd) {
  final bin = p.dirname(flutterCmd);
  final exe = p.join(bin, 'cache', 'dart-sdk', 'bin', Platform.isWindows ? 'dart.exe' : 'dart');
  return File(exe).existsSync() ? exe : null;
}

/// A RAM do computador em bytes (null se não se souber).
Future<int?> totalRamBytes() async {
  if (!Platform.isWindows) return null;
  try {
    final r = await runProcess(systemTool('powershell'), [
      '-NoProfile',
      '-Command',
      '(Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory',
    ]).timeout(const Duration(seconds: 10));
    return int.tryParse('${r.stdout}'.trim());
  } on Object {
    return null;
  }
}

/// A memória de trabalho do processo [pid] e dos filhos, em bytes (null se não se souber).
Future<int?> processTreeMemory(int pid) async {
  if (!Platform.isWindows) return null;
  try {
    final r = await runProcess(systemTool('powershell'), [
      '-NoProfile',
      '-Command',
      '\$ids=@($pid)+@(Get-CimInstance Win32_Process -Filter "ParentProcessId=$pid" | % ProcessId);'
          '(Get-Process -Id \$ids -ErrorAction SilentlyContinue | Measure-Object WorkingSet64 -Sum).Sum',
    ]).timeout(const Duration(seconds: 10));
    return int.tryParse('${r.stdout}'.trim());
  } on Object {
    return null;
  }
}

/// Se o Code Insight começa ligado: a escolha do utilizador, se a houver; senão, ligado com
/// [ram] de 8 GB ou mais (ou desconhecida).
bool codeInsightDefault(bool? chosen, int? ram) => chosen ?? (ram == null || ram >= codeInsightMinRam);

/// O aviso do cliente em palavras, na língua do IDE.
String warningText(LspWarning w, String detail) => switch (w) {
  LspWarning.notStarted => trf('O servidor de linguagem do Dart não arrancou: {0}', [detail]),
  LspWarning.restarting => trf('O servidor de linguagem do Dart caiu (código {0}): a arrancar outra vez.', [detail]),
  LspWarning.disabled => trf(
    'O servidor de linguagem do Dart caiu outra vez (código {0}): o Code Insight fica desligado até o voltares '
    'a ligar em Ferramentas ▸ Opções.',
    [detail],
  ),
};

/// Um problema do painel: o ficheiro e o diagnóstico.
typedef CodeProblem = ({String path, LspDiagnostic diagnostic});

/// Um controlador de texto que mostra os diagnósticos (o do realce do Dart).
abstract interface class DiagnosticsHolder {
  set diagnostics(List<LspDiagnostic> value);
}

/// A ligação do servidor de linguagem ao IDE.
class CodeInsight extends ChangeNotifier {
  CodeInsight({required this.log, this.clientFactory, this.memoryReader = processTreeMemory});

  /// Para as mensagens do IDE (aviso de queda, de RAM…).
  final void Function(String text, {bool warning}) log;

  /// Cria o cliente (os testes passam um com um servidor falso).
  final DartLanguageClient Function(String dart)? clientFactory;
  final Future<int?> Function(int pid) memoryReader;

  DartLanguageClient? _client;
  bool _enabled = true;
  String? _root;
  String? _dart;
  int? memoryBytes;
  Timer? _memoryTimer;
  StreamSubscription<void>? _sub;
  final _tracked = <String, _Tracked>{};

  /// Sobe a cada paragem: o que um arranque faz depois do `await` só vale se nada o parou entretanto.
  var _epoch = 0;
  var _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  bool get enabled => _enabled;
  LspState get state => _client?.state ?? LspState.off;
  DartLanguageClient? get client => _client;

  /// Todos os problemas, os erros primeiro.
  List<CodeProblem> get problems {
    final out = <CodeProblem>[
      for (final e in (_client?.diagnostics ?? const <String, List<LspDiagnostic>>{}).entries)
        for (final d in e.value) (path: e.key, diagnostic: d),
    ];
    out.sort((a, b) {
      final s = a.diagnostic.severity.compareTo(b.diagnostic.severity);
      if (s != 0) return s;
      final f = a.path.compareTo(b.path);
      return f != 0 ? f : a.diagnostic.line.compareTo(b.diagnostic.line);
    });
    return out;
  }

  /// Liga ou desliga (desligado, o IDE fica como sem Code Insight: sem processo nem marcas).
  Future<void> setEnabled(bool on) async {
    _enabled = on;
    if (!on) {
      await _stopClient();
    } else if (_root != null && _dart != null) {
      await _startClient();
    }
    notifyListeners();
  }

  /// O projeto em [root] abriu ([dart]: o executável do SDK, ou null se não houver).
  Future<void> projectOpened(String root, String? dart) async {
    _root = root;
    _dart = dart;
    if (!_enabled) return;
    if (dart == null) {
      log(tr('Code Insight: não se encontrou o Dart do SDK; fica desligado neste projeto.'), warning: true);
      return;
    }
    await _startClient();
  }

  /// O projeto fechou: o servidor para (sem processo órfão).
  Future<void> projectClosed() async {
    _root = null;
    await _stopClient();
    notifyListeners();
  }

  Future<void> _startClient() async {
    final root = _root, dart = _dart;
    if (root == null || dart == null) return;
    // Um só servidor de cada vez: o cliente para o anterior antes de arrancar o novo.
    final c = _client ??= (clientFactory ?? (d) => DartLanguageClient(dartExecutable: d))(dart);
    c.onWarning = (w, detail) => log(warningText(w, detail), warning: true);
    await _sub?.cancel();
    _sub = c.changes.listen((_) => _refresh());
    final epoch = _epoch;
    await c.start(root);
    // Fechou-se o projeto, desligou-se ou saiu-se do IDE durante o arranque: o stop já está na fila
    // do cliente (e para este servidor); aqui não se faz mais nada.
    if (epoch != _epoch || _disposed) return;
    for (final t in _tracked.values) {
      c.openDocument(t.path, t.code.text);
      t.sent = t.code.text;
    }
    _memoryTimer?.cancel();
    _memoryTimer = Timer.periodic(codeInsightMemoryEvery, (_) => unawaited(_readMemory()));
    unawaited(_readMemory());
    notifyListeners();
  }

  Future<void> _stopClient() async {
    _epoch++;
    _memoryTimer?.cancel();
    _memoryTimer = null;
    memoryBytes = null;
    await _client?.stop();
    for (final t in _tracked.values) {
      final code = t.code;
      if (code is DiagnosticsHolder) (code as DiagnosticsHolder).diagnostics = const [];
    }
  }

  Future<void> _readMemory() async {
    final pid = _client?.pid;
    memoryBytes = pid == null ? null : await memoryReader(pid);
    notifyListeners();
  }

  void _refresh() {
    final c = _client;
    // À segunda queda o cliente fica desligado: a opção também, até o utilizador a religar.
    if (c != null && c.state == LspState.crashed && _enabled) {
      _enabled = false;
      _memoryTimer?.cancel();
      memoryBytes = null;
    }
    // Depois de um rearranque (uma queda), os separadores voltam a abrir-se no servidor novo.
    if (c != null && c.state == LspState.ready) {
      for (final t in _tracked.values) {
        if (!c.isOpen(t.path)) {
          c.openDocument(t.path, t.code.text);
          t.sent = t.code.text;
        }
      }
    }
    for (final t in _tracked.values) {
      final code = t.code;
      if (code is DiagnosticsHolder) {
        (code as DiagnosticsHolder).diagnostics = _client?.diagnosticsOf(t.path) ?? const [];
      }
    }
    notifyListeners();
  }

  // ------------------------------------------------------------------ separadores

  /// Um separador de [path] abriu, com o texto em [code].
  void track(String path, TextEditingController code) {
    final key = p.normalize(path);
    if (_tracked.containsKey(key) || !key.toLowerCase().endsWith('.dart')) return;
    final t = _Tracked(key, code);
    t.listener = () {
      if (code.text == t.sent) return; // só o texto conta (redesenhar as marcas não reenvia)
      t.timer?.cancel();
      t.timer = Timer(codeInsightTypingDelay, () {
        t.sent = code.text;
        _client?.changeDocument(key, code.text);
      });
    };
    code.addListener(t.listener!);
    _tracked[key] = t;
    t.sent = code.text;
    _client?.openDocument(key, code.text);
    if (code is DiagnosticsHolder) {
      (code as DiagnosticsHolder).diagnostics = _client?.diagnosticsOf(key) ?? const [];
    }
  }

  /// O separador de [path] fechou.
  void untrack(String path) {
    final key = p.normalize(path);
    final t = _tracked.remove(key);
    if (t == null) return;
    t.timer?.cancel();
    t.code.removeListener(t.listener!);
    _client?.closeDocument(key);
  }

  // ------------------------------------------------------------------ mudar o nome

  /// As edições a fazer antes de [oldPath] passar a [newPath], só as de dentro do projeto (as de
  /// fora ficam em `refused`). Null: sem servidor ou sem resposta (muda-se o nome como antes).
  Future<({Map<String, List<LspTextEdit>> inside, List<String> refused})?> renameEdits(
    String oldPath,
    String newPath,
  ) async {
    final c = _client, root = _root;
    if (!_enabled || c == null || root == null || c.state != LspState.ready) return null;
    _flush(); // o servidor calcula as edições sobre o texto que o editor tem agora
    final edits = await c.willRename(oldPath, newPath);
    if (edits == null) return null;
    return editsInsideProject(root, edits);
  }

  /// Manda já o texto dos separadores que ainda esperam pela pausa.
  void _flush() {
    for (final t in _tracked.values) {
      if (t.timer?.isActive ?? false) {
        t.timer!.cancel();
        t.sent = t.code.text;
        _client?.changeDocument(t.path, t.code.text);
      }
    }
  }

  // ------------------------------------------------------------------ definição e hover

  /// O caminho do separador que usa [code], ou null se não estiver acompanhado.
  String? pathOf(TextEditingController code) {
    for (final t in _tracked.values) {
      if (identical(t.code, code)) return t.path;
    }
    return null;
  }

  /// F2: se o nome em [offset] de [code] se pode mudar (o nome atual), ou null se o servidor recusar
  /// ou não houver servidor.
  Future<String?> prepareRenameAt(TextEditingController code, int offset) async {
    final c = _client, path = pathOf(code);
    if (!_enabled || c == null || path == null) return null;
    _flush();
    final pos = positionOf(code.text, offset);
    final r = await c.prepareRename(path, pos.line, pos.column);
    if (r == null) return null;
    if (r.text.isNotEmpty) return r.text;
    // Sem placeholder: o nome é o texto do intervalo.
    final lines = code.text.split('\n');
    if (r.line != r.endLine || r.line >= lines.length) return null;
    final l = lines[r.line];
    return r.endColumn <= l.length ? l.substring(r.column, r.endColumn) : null;
  }

  /// F2: o `WorkspaceEdit` do servidor para mudar o nome em [offset] de [code] para [newName] (null
  /// sem servidor ou sem resposta). Quem chama valida-o (planRename).
  Future<Object?> renameAt(TextEditingController code, int offset, String newName) async {
    final c = _client, path = pathOf(code);
    if (!_enabled || c == null || path == null) return null;
    _flush();
    final pos = positionOf(code.text, offset);
    return c.rename(path, pos.line, pos.column, newName);
  }

  /// Ctrl+.: as ações do servidor para a linha de [offset] em [code], com os diagnósticos dela.
  Future<List<Map<String, Object?>>> codeActionsAt(TextEditingController code, int offset) async {
    final c = _client, path = pathOf(code);
    if (!_enabled || c == null || path == null) return const [];
    _flush();
    final pos = positionOf(code.text, offset);
    final diags = [
      for (final d in c.diagnosticsOf(path))
        if (d.line <= pos.line && pos.line <= d.endLine) d,
    ];
    return c.codeActions(path, pos.line, pos.column, pos.line, pos.column, diags);
  }

  /// Ctrl+.: corre o comando de uma ação; [onApplyEdit] decide cada edição que o servidor mandar.
  Future<bool> executeCommand(String command, List<Object?> args, bool Function(Object? edit) onApplyEdit) async {
    final c = _client;
    if (!_enabled || c == null) return false;
    return c.executeCommand(command, args, onApplyEdit);
  }

  /// Onde está definido o que está em [offset] de [code] (vazio sem servidor).
  Future<List<LspLocation>> definitionAt(TextEditingController code, int offset) async {
    final c = _client, path = pathOf(code);
    if (!_enabled || c == null || path == null) return const [];
    _flush();
    final pos = positionOf(code.text, offset);
    return c.definition(path, pos.line, pos.column);
  }

  /// O que o servidor diz do que está em [offset] de [code] (null sem servidor ou sem nada).
  Future<String?> hoverAt(TextEditingController code, int offset) async {
    final c = _client, path = pathOf(code);
    if (!_enabled || c == null || path == null) return null;
    _flush();
    final pos = positionOf(code.text, offset);
    return c.hover(path, pos.line, pos.column);
  }

  // ------------------------------------------------------------------ completar, assinatura, referências

  /// As sugestões do servidor em [offset] de [code], no máximo em [codeInsightCompletionLimit]: passado o
  /// teto, vazio. O editor não espera por elas: mostra as do DartRAD e junta estas quando chegarem.
  Future<List<LspCompletion>> completeAt(TextEditingController code, int offset) async {
    final c = _client, path = pathOf(code);
    if (!_enabled || c == null || path == null) return const [];
    _flush();
    final pos = positionOf(code.text, offset);
    return c.completion(path, pos.line, pos.column, within: codeInsightCompletionLimit);
  }

  /// Os `import` de que [item] precisa.
  Future<List<LspTextEdit>> importsOf(LspCompletion item) async =>
      _enabled ? await (_client?.resolveImports(item) ?? Future.value(const <LspTextEdit>[])) : const [];

  /// A assinatura da chamada em [offset] de [code].
  Future<String?> signatureAt(TextEditingController code, int offset) async {
    final c = _client, path = pathOf(code);
    if (!_enabled || c == null || path == null) return null;
    _flush();
    final pos = positionOf(code.text, offset);
    return c.signatureHelp(path, pos.line, pos.column);
  }

  /// Onde se usa o que está em [offset] de [code].
  Future<List<LspLocation>> referencesAt(TextEditingController code, int offset) async {
    final c = _client, path = pathOf(code);
    if (!_enabled || c == null || path == null) return const [];
    _flush();
    final pos = positionOf(code.text, offset);
    return c.references(path, pos.line, pos.column);
  }

  /// Para o servidor de vez (ao sair do IDE).
  Future<void> shutdown() async {
    _epoch++;
    _memoryTimer?.cancel();
    await _sub?.cancel();
    for (final t in _tracked.values) {
      t.timer?.cancel();
      t.code.removeListener(t.listener!);
    }
    _tracked.clear();
    await _client?.dispose();
    _client = null;
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(shutdown());
    super.dispose();
  }
}

class _Tracked {
  _Tracked(this.path, this.code);
  final String path;
  final TextEditingController code;
  String sent = '';
  Timer? timer;
  VoidCallback? listener;
}
