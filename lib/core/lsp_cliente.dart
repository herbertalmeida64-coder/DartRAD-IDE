// O CLIENTE do servidor de linguagem do Dart (`dart language-server`, por LSP), sobre o
// transporte comum (jsonrpc_transporte.dart). Dart puro, sem Flutter: o IDE liga-o ao editor.
// Fatia 1 (m5-ide-1-2-2): arrancar e parar com o projeto, os diagnósticos e mudar o nome de um
// ficheiro com os import corrigidos (workspace/willRenameFiles).
// Regras do Líder: um só servidor de cada vez; se cair, um só rearranque e, à segunda queda,
// fica desligado; as edições do servidor só se aplicam dentro da pasta do projeto.
import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'jsonrpc_transporte.dart';
import 'windows_tools.dart';

/// Como se lança o processo (os testes passam um processo falso).
typedef ProcessStarter = Future<Process> Function(
  String executable,
  List<String> arguments, {
  String? workingDirectory,
});

Future<Process> _startProcess(String executable, List<String> arguments, {String? workingDirectory}) =>
    startProcess(executable, arguments, workingDirectory: workingDirectory);

/// Em que estado está o servidor.
enum LspState {
  /// Sem servidor (desligado, ou sem projeto).
  off,

  /// A arrancar (antes da resposta ao `initialize`).
  starting,

  /// Pronto.
  ready,

  /// Caiu duas vezes: fica desligado até o utilizador o religar.
  crashed,
}

/// Os avisos do cliente ao IDE (que os põe em palavras, na língua do IDE).
enum LspWarning {
  /// O processo não arrancou (detalhe: a mensagem do sistema).
  notStarted,

  /// Caiu a primeira vez e está a arrancar outra vez (detalhe: o código de saída).
  restarting,

  /// Caiu a segunda vez e fica desligado (detalhe: o código de saída).
  disabled,
}

/// Um diagnóstico de um ficheiro (linhas e colunas a contar de 0, em unidades UTF-16).
class LspDiagnostic {
  const LspDiagnostic(this.line, this.column, this.endLine, this.endColumn, this.message, this.severity, this.code);
  final int line, column, endLine, endColumn;
  final String message;

  /// 1 erro, 2 aviso, 3 informação, 4 sugestão (como no LSP).
  final int severity;
  final String? code;

  bool get isError => severity == 1;

  /// O diagnóstico como o servidor o mandou (para o contexto do codeAction).
  Map<String, Object?> toJson() => {
    'range': {
      'start': {'line': line, 'character': column},
      'end': {'line': endLine, 'character': endColumn},
    },
    'message': message,
    'severity': severity,
    'code': ?code,
  };

  static LspDiagnostic? fromJson(Object? j) {
    if (j is! Map) return null;
    final r = j['range'];
    if (r is! Map) return null;
    int n(Object? pos, String k) => ((pos as Map?)?[k] as num?)?.toInt() ?? 0;
    final code = j['code'];
    return LspDiagnostic(
      n(r['start'], 'line'),
      n(r['start'], 'character'),
      n(r['end'], 'line'),
      n(r['end'], 'character'),
      '${j['message'] ?? ''}',
      (j['severity'] as num?)?.toInt() ?? 1,
      code == null ? null : '$code',
    );
  }
}

/// Uma edição de texto (o `TextEdit` do LSP).
class LspTextEdit {
  const LspTextEdit(this.line, this.column, this.endLine, this.endColumn, this.newText);
  final int line, column, endLine, endColumn;
  final String newText;

  static LspTextEdit? fromJson(Object? j) {
    if (j is! Map) return null;
    final r = j['range'];
    if (r is! Map) return null;
    int n(Object? pos, String k) => ((pos as Map?)?[k] as num?)?.toInt() ?? 0;
    return LspTextEdit(
      n(r['start'], 'line'),
      n(r['start'], 'character'),
      n(r['end'], 'line'),
      n(r['end'], 'character'),
      '${j['newText'] ?? ''}',
    );
  }
}

/// Um sítio num ficheiro (o `Location` do LSP; linhas e colunas a contar de 0).
class LspLocation {
  const LspLocation(this.path, this.line, this.column);
  final String path;
  final int line, column;

  @override
  String toString() => '$path:${line + 1}:${column + 1}';
}

/// Os sítios de uma resposta a `textDocument/definition`: `Location`, `Location[]` ou
/// `LocationLink[]` (deste, o `targetSelectionRange`, que é o nome e não o corpo todo).
List<LspLocation> parseLocations(Object? result) {
  final items = result is List ? result : [result];
  final out = <LspLocation>[];
  for (final it in items) {
    if (it is! Map) continue;
    final link = it['targetUri'] != null;
    final path = pathOfUri(link ? it['targetUri'] : it['uri']);
    final range = link ? (it['targetSelectionRange'] ?? it['targetRange']) : it['range'];
    final start = range is Map ? range['start'] : null;
    if (path == null || start is! Map) continue;
    out.add(LspLocation(path, (start['line'] as num?)?.toInt() ?? 0, (start['character'] as num?)?.toInt() ?? 0));
  }
  return out;
}

/// O texto de uma resposta a `textDocument/hover`, sem Markdown (blocos de código sem as cercas,
/// sem ênfases), cortado a [maxLines] linhas. Null se não houver nada.
String? hoverText(Object? result, {int maxLines = 12}) {
  if (result is! Map) return null;
  String part(Object? c) => switch (c) {
    final String s => s,
    {'value': final Object? v} => '${v ?? ''}', // MarkupContent ou MarkedString {language, value}
    final List l => l.map(part).where((s) => s.trim().isNotEmpty).join('\n\n'),
    _ => '',
  };
  final lines = part(result['contents'])
      .split('\n')
      .where((l) => !l.trimLeft().startsWith('```'))
      .map((l) => l.replaceAll(RegExp(r'\*\*|__|`'), '').trimRight())
      .toList();
  while (lines.isNotEmpty && lines.first.trim().isEmpty) {
    lines.removeAt(0);
  }
  while (lines.isNotEmpty && lines.last.trim().isEmpty) {
    lines.removeLast();
  }
  if (lines.isEmpty) return null;
  final cut = lines.length > maxLines;
  return [...lines.take(maxLines), if (cut) '…'].join('\n');
}

/// Uma sugestão do servidor (o `CompletionItem` do LSP, só o que o IDE usa).
class LspCompletion {
  const LspCompletion(this.label, this.insertText, this.kind, this.detail, this.imports, this.raw);
  final String label;

  /// O texto a pôr no lugar do que já se escreveu (sem os `${1:x}` dos snippets).
  final String insertText;

  /// O `CompletionItemKind` do LSP (2 método, 3 função, 5 campo, 6 variável, 7 classe…).
  final int kind;
  final String detail;

  /// As edições extra (os `import` a acrescentar), se já vieram; senão, pedem-se no `resolve`.
  final List<LspTextEdit> imports;

  /// O item como veio (para o `completionItem/resolve`).
  final Map<String, Object?> raw;
}

/// Tira de um snippet do LSP as marcas `${1:nome}`, `$1` e `$0` (fica o texto por defeito).
String plainSnippet(String s) =>
    s.replaceAllMapped(RegExp(r'\$\{\d+:([^}]*)\}'), (m) => m[1]!).replaceAll(RegExp(r'\$\{\d+\}|\$\d+'), '');

/// As sugestões de uma resposta a `textDocument/completion` (`CompletionItem[]` ou `CompletionList`).
List<LspCompletion> parseCompletions(Object? result) {
  final items = result is Map ? result['items'] : result;
  if (items is! List) return const [];
  final out = <LspCompletion>[];
  for (final it in items) {
    if (it is! Map<String, Object?>) continue;
    final label = '${it['label'] ?? ''}';
    if (label.isEmpty) continue;
    final edit = it['textEdit'];
    final text = edit is Map && edit['newText'] is String ? edit['newText'] as String : it['insertText'] as String?;
    final snippet = it['insertTextFormat'] == 2;
    final insert = text == null ? label : (snippet ? plainSnippet(text) : text);
    out.add(
      LspCompletion(label, insert, (it['kind'] as num?)?.toInt() ?? 0, '${it['detail'] ?? ''}', [
        for (final e in (it['additionalTextEdits'] as List? ?? const [])) ?LspTextEdit.fromJson(e),
      ], it),
    );
  }
  return out;
}

/// A assinatura ativa de uma resposta a `textDocument/signatureHelp` (`foo(int a, String b)`), ou null.
String? signatureText(Object? result) {
  if (result is! Map) return null;
  final sigs = result['signatures'];
  if (sigs is! List || sigs.isEmpty) return null;
  final i = ((result['activeSignature'] as num?)?.toInt() ?? 0).clamp(0, sigs.length - 1);
  final s = sigs[i];
  final label = s is Map ? '${s['label'] ?? ''}' : '';
  return label.isEmpty ? null : label;
}

/// A linha e a coluna (a contar de 0, em UTF-16) de [offset] em [text].
({int line, int column}) positionOf(String text, int offset) {
  final o = offset.clamp(0, text.length);
  var line = 0, start = 0;
  for (var i = 0; i < o; i++) {
    if (text.codeUnitAt(i) == 10) {
      line++;
      start = i + 1;
    }
  }
  return (line: line, column: o - start);
}

/// Se um `WorkspaceEdit` traz operações de ficheiro (criar, mudar o nome, apagar): a m5-ide-1-2-5
/// recusa-o inteiro (o F2 de uma classe não muda o nome do ficheiro; decisão do Coordenador, 08/12).
bool workspaceEditHasFileOps(Object? edit) {
  if (edit is! Map) return false;
  final docs = edit['documentChanges'];
  return docs is List && docs.any((d) => d is Map && d['kind'] is String);
}

/// As edições de um `WorkspaceEdit`, por ficheiro (caminho absoluto). Aceita `changes` e
/// `documentChanges` (só os `TextDocumentEdit`; criar, mudar o nome e apagar ficheiros ignora-se).
Map<String, List<LspTextEdit>> workspaceEditFiles(Object? edit) {
  final out = <String, List<LspTextEdit>>{};
  if (edit is! Map) return out;
  void add(Object? uri, Object? edits) {
    final path = pathOfUri(uri);
    if (path == null || edits is! List) return;
    out.putIfAbsent(path, () => []).addAll(edits.map(LspTextEdit.fromJson).whereType<LspTextEdit>());
  }

  final changes = edit['changes'];
  if (changes is Map) changes.forEach(add);
  final docs = edit['documentChanges'];
  if (docs is List) {
    for (final d in docs) {
      if (d is Map && d['textDocument'] is Map) add((d['textDocument'] as Map)['uri'], d['edits']);
    }
  }
  return out;
}

/// O caminho de um `file:` URI (null para outros esquemas ou URIs que não são caminhos).
String? pathOfUri(Object? uri) {
  final u = Uri.tryParse('${uri ?? ''}');
  if (u == null || u.scheme != 'file') return null;
  try {
    return p.normalize(u.toFilePath(windows: Platform.isWindows));
  } on UnsupportedError {
    return null;
  }
}

/// A chave de um caminho para comparar (no Windows, sem distinguir maiúsculas: o servidor pode
/// devolver `c:` onde o editor tem `C:`).
String pathKey(String path) => p.canonicalize(path);

/// O caminho real de [path]: as ligações simbólicas e junções da parte que existe resolvidas
/// (o resto, que ainda não existe, fica como está).
String realPath(String path) {
  var head = p.normalize(p.absolute(path));
  final rest = <String>[];
  while (FileSystemEntity.typeSync(head, followLinks: false) == FileSystemEntityType.notFound) {
    final up = p.dirname(head);
    if (up == head) return p.canonicalize(path);
    rest.insert(0, p.basename(head));
    head = up;
  }
  try {
    head = FileSystemEntity.isDirectorySync(head)
        ? Directory(head).resolveSymbolicLinksSync()
        : File(head).resolveSymbolicLinksSync();
  } on FileSystemException {
    // fica o caminho como está
  }
  return p.canonicalize(p.joinAll([head, ...rest]));
}

/// Separa as edições de [files] em aceites (dentro de [root]) e recusadas (fora dela). Regra do
/// Líder: o servidor nunca escreve fora da pasta do projeto.
({Map<String, List<LspTextEdit>> inside, List<String> refused}) editsInsideProject(
  String root,
  Map<String, List<LspTextEdit>> files,
) {
  final inside = <String, List<LspTextEdit>>{};
  final refused = <String>[];
  // Pelos caminhos reais: uma junção dentro do projeto que aponte para fora não conta como dentro.
  final r = realPath(root);
  files.forEach((path, edits) {
    final c = realPath(path);
    if (p.isWithin(r, c)) {
      inside[path] = edits;
    } else {
      refused.add(path);
    }
  });
  return (inside: inside, refused: refused);
}

/// Aplica [edits] a [text] (posições do texto original; aplicam-se do fim para o princípio).
String applyTextEdits(String text, List<LspTextEdit> edits) {
  final starts = <int>[0];
  for (var i = 0; i < text.length; i++) {
    if (text.codeUnitAt(i) == 10) starts.add(i + 1);
  }
  int offset(int line, int col) {
    if (line >= starts.length) return text.length;
    var lineEnd = line + 1 < starts.length ? starts[line + 1] - 1 : text.length;
    if (lineEnd > starts[line] && text.codeUnitAt(lineEnd - 1) == 13) lineEnd--; // \r\n
    return (starts[line] + col).clamp(starts[line], lineEnd);
  }

  // Do fim para o princípio; com a mesma posição, a ordem da lista mantém-se (ordenação estável).
  final indexed = [for (var i = 0; i < edits.length; i++) (i, edits[i])];
  indexed.sort((x, y) {
    final (ia, a) = x;
    final (ib, b) = y;
    if (a.line != b.line) return b.line.compareTo(a.line);
    if (a.column != b.column) return b.column.compareTo(a.column);
    return ib.compareTo(ia);
  });
  final sorted = [for (final (_, e) in indexed) e];
  var out = text;
  for (final e in sorted) {
    out = out.replaceRange(offset(e.line, e.column), offset(e.endLine, e.endColumn), e.newText);
  }
  return out;
}

/// Mata [pid] e os processos filhos (Windows: `taskkill /T /F`; noutros, nada além do kill).
Future<void> killProcessTree(int pid) async {
  if (!Platform.isWindows) return;
  try {
    await runProcess(systemTool('taskkill'), ['/PID', '$pid', '/T', '/F']).timeout(const Duration(seconds: 5));
  } on Object {
    // o kill do processo, a seguir, fica como último recurso
  }
}

/// O cliente: um só servidor de cada vez.
class DartLanguageClient {
  DartLanguageClient({
    required this.dartExecutable,
    ProcessStarter? starter,
    Future<void> Function(int pid)? killTree,
    this.stopGrace = const Duration(seconds: 3),
    this.requestTimeout = const Duration(seconds: 30),
  }) : _starter = starter ?? _startProcess,
       _killTree = killTree ?? killProcessTree;

  /// O `dart` do SDK.
  final String dartExecutable;
  final ProcessStarter _starter;

  /// Mata o processo e os filhos (no Windows, `taskkill /T /F`); os testes passam um falso.
  final Future<void> Function(int pid) _killTree;

  /// Quanto se espera pelo fim do processo depois do `exit` antes de o matar.
  final Duration stopGrace;
  final Duration requestTimeout;

  /// Avisos para o IDE (não arrancou, rearranque, desligado), com um pormenor.
  void Function(LspWarning warning, String detail)? onWarning;

  Process? _process;
  JsonRpcTransport? _rpc;
  String? _root;
  var _state = LspState.off;
  var _crashes = 0;
  var _stopping = false;
  final _versions = <String, int>{};
  // Os diagnósticos pela chave do caminho ([pathKey]), com o caminho como o servidor o deu.
  final _diagnostics = <String, ({String path, List<LspDiagnostic> list})>{};
  final _changes = StreamController<void>.broadcast();

  /// As operações de arrancar e parar correm uma de cada vez, pela ordem em que se pedem: uma
  /// paragem pedida durante um arranque espera por ele e para o que ele arrancou (sem órfãos).
  Future<void> _queue = Future.value();

  Future<void> _serial(Future<void> Function() op) {
    final next = _queue.then((_) => op());
    _queue = next.catchError((Object _) {});
    return next;
  }

  LspState get state => _state;
  String? get root => _root;

  /// O pid do processo do servidor (para a memória), ou null.
  int? get pid => _process?.pid;

  /// Muda quando os diagnósticos ou o estado mudam.
  Stream<void> get changes => _changes.stream;

  /// Os diagnósticos por ficheiro (o caminho como o servidor o deu).
  Map<String, List<LspDiagnostic>> get diagnostics =>
      Map.unmodifiable({for (final e in _diagnostics.values) e.path: e.list});

  List<LspDiagnostic> diagnosticsOf(String path) => _diagnostics[pathKey(path)]?.list ?? const [];

  /// Arranca o servidor para [root]. Se já houver um, para-o primeiro (um só de cada vez).
  Future<void> start(String root) => _serial(() async {
    await _stopNow();
    _crashes = 0;
    await _launch(root);
  });

  Future<void> _launch(String root) async {
    _root = root;
    _setState(LspState.starting);
    final Process proc;
    try {
      proc = await _starter(dartExecutable, const [
        'language-server',
        '--client-id=dartrad',
        '--client-version=1.1',
      ], workingDirectory: root);
    } on Object catch (e) {
      onWarning?.call(LspWarning.notStarted, e is ProcessException ? e.message : '$e');
      _setState(LspState.off);
      return;
    }
    _process = proc;
    // Escrever num processo que já saiu falha mais tarde, no `done` do stdin: apanha-se aqui, para
    // uma queda do servidor nunca deitar abaixo o IDE.
    unawaited(proc.stdin.done.then((_) {}, onError: (Object _) {}));
    final rpc = JsonRpcTransport(proc.stdout, proc.stdin, timeout: requestTimeout)..onRequest = _serverRequest;
    _rpc = rpc;
    unawaited(proc.stderr.drain<void>().catchError((Object _) {}));
    rpc.notifications.listen(_notification);
    unawaited(proc.exitCode.then((code) => _exited(proc, code)));
    try {
      await rpc.request('initialize', {
        'processId': pid,
        'rootUri': Uri.directory(root).toString(),
        'capabilities': {
          'workspace': {
            'fileOperations': {'willRename': true},
            'workspaceEdit': {'documentChanges': true},
          },
          'textDocument': {
            // Ctrl+. (m5-ide-1-2-5): só correções e organizar os import (os refactor ficam fora).
            'codeAction': {
              'codeActionLiteralSupport': {
                'codeActionKind': {
                  'valueSet': ['quickfix', 'source.organizeImports'],
                },
              },
            },
            'publishDiagnostics': {'relatedInformation': false},
            'synchronization': {'didSave': false},
          },
        },
        'initializationOptions': {'onlyAnalyzeProjectsWithOpenFiles': false},
      });
      rpc.notify('initialized', <String, Object?>{});
      if (identical(_process, proc)) _setState(LspState.ready);
    } on Object {
      // Se o processo caiu a meio do initialize, o _exited já tratou; senão, desiste.
      if (identical(_process, proc) && _state == LspState.starting) await _stopNow();
    }
  }

  /// Para o servidor: `shutdown`, `exit` e, se não sair em [stopGrace], mata-o com os filhos.
  /// Espera por um arranque que esteja a meio, e para o que ele arrancou.
  Future<void> stop() => _serial(_stopNow);

  Future<void> _stopNow() async {
    final proc = _process, rpc = _rpc;
    _process = null;
    _rpc = null;
    _versions.clear();
    _diagnostics.clear();
    if (proc == null) {
      if (_state != LspState.crashed) _setState(LspState.off);
      return;
    }
    _stopping = true;
    try {
      if (rpc != null && !rpc.isClosed) {
        try {
          await rpc.request('shutdown', null, stopGrace);
        } on Object {
          // sem resposta: segue para o exit e, se for preciso, para o kill
        }
        rpc.notify('exit');
      }
      final exited = await proc.exitCode.then((_) => true).timeout(stopGrace, onTimeout: () => false);
      if (!exited) {
        await _killTree(proc.pid);
        proc.kill(ProcessSignal.sigkill);
        await proc.exitCode.timeout(stopGrace, onTimeout: () => -1);
      }
      await rpc?.close();
    } finally {
      _stopping = false;
      _setState(LspState.off);
    }
  }

  /// O processo saiu: se não fomos nós a pará-lo, é uma queda.
  void _exited(Process proc, int code) {
    if (_stopping || !identical(_process, proc)) return;
    _process = null;
    unawaited(_rpc?.close());
    _rpc = null;
    _diagnostics.clear();
    _versions.clear();
    _crashes++;
    if (_crashes >= 2) {
      onWarning?.call(LspWarning.disabled, '$code');
      _setState(LspState.crashed);
      return;
    }
    onWarning?.call(LspWarning.restarting, '$code');
    final r = _root;
    // O rearranque também vai na fila (não se cruza com um stop pedido entretanto).
    if (r != null) unawaited(_serial(() => _process == null ? _launch(r) : Future.value()));
  }

  void _setState(LspState s) {
    _state = s;
    if (!_changes.isClosed) _changes.add(null);
  }

  // ------------------------------------------------------------------ documentos

  /// Abre [path] com [text] no servidor.
  void openDocument(String path, String text) {
    final rpc = _readyRpc;
    if (rpc == null) return;
    final key = p.normalize(path);
    _versions[pathKey(key)] = 1;
    rpc.notify('textDocument/didOpen', {
      'textDocument': {'uri': Uri.file(key).toString(), 'languageId': 'dart', 'version': 1, 'text': text},
    });
  }

  /// O texto de [path] mudou (envia o texto inteiro).
  void changeDocument(String path, String text) {
    final rpc = _readyRpc;
    final key = p.normalize(path);
    final v = _versions[pathKey(key)];
    if (rpc == null || v == null) return;
    _versions[pathKey(key)] = v + 1;
    rpc.notify('textDocument/didChange', {
      'textDocument': {'uri': Uri.file(key).toString(), 'version': v + 1},
      'contentChanges': [
        {'text': text},
      ],
    });
  }

  void closeDocument(String path) {
    final key = p.normalize(path);
    if (_versions.remove(pathKey(key)) == null) return;
    _readyRpc?.notify('textDocument/didClose', {
      'textDocument': {'uri': Uri.file(key).toString()},
    });
  }

  bool isOpen(String path) => _versions.containsKey(pathKey(path));

  JsonRpcTransport? get _readyRpc => _state == LspState.ready ? _rpc : null;

  // ------------------------------------------------------------------ mudar o nome

  /// Pergunta ao servidor que edições fazer antes de [oldPath] passar a [newPath] (ficheiro ou
  /// pasta). Devolve as edições por ficheiro, ou null se não houver servidor ou não responder em
  /// [within].
  /// Se o nome em [line]:[column] de [path] se pode mudar (F2): o intervalo e o nome atual, ou null
  /// se o servidor recusar (ou não responder em [within]).
  Future<({int line, int column, int endLine, int endColumn, String text})?> prepareRename(
    String path,
    int line,
    int column, {
    Duration within = const Duration(seconds: 5),
  }) async {
    final rpc = _readyRpc;
    if (rpc == null) return null;
    try {
      final r = await rpc.request('textDocument/prepareRename', _position(path, line, column), within);
      final range = r is Map && r['range'] is Map ? r['range'] : r;
      final e = range is Map ? LspTextEdit.fromJson({'range': range, 'newText': ''}) : null;
      if (e == null) return null;
      final text = r is Map && r['placeholder'] is String ? r['placeholder'] as String : '';
      return (line: e.line, column: e.column, endLine: e.endLine, endColumn: e.endColumn, text: text);
    } on Object {
      return null;
    }
  }

  /// O `WorkspaceEdit` do F2 (mudar o nome do símbolo em [line]:[column] de [path] para [newName]),
  /// tal como o servidor o dá (quem chama valida: operações de ficheiro, zonas geradas, versões).
  Future<Object?> rename(
    String path,
    int line,
    int column,
    String newName, {
    Duration within = const Duration(seconds: 10),
  }) async {
    final rpc = _readyRpc;
    if (rpc == null) return null;
    try {
      return await rpc.request('textDocument/rename', {..._position(path, line, column), 'newName': newName}, within);
    } on Object {
      return null;
    }
  }

  Future<Map<String, List<LspTextEdit>>?> willRename(
    String oldPath,
    String newPath, {
    Duration within = const Duration(seconds: 5),
  }) async {
    final rpc = _readyRpc;
    if (rpc == null) return null;
    try {
      final r = await rpc.request('workspace/willRenameFiles', {
        'files': [
          {'oldUri': Uri.file(oldPath).toString(), 'newUri': Uri.file(newPath).toString()},
        ],
      }, within);
      return workspaceEditFiles(r);
    } on Object {
      return null;
    }
  }

  // ------------------------------------------------------------------ definição e hover

  Map<String, Object?> _position(String path, int line, int column) => {
    'textDocument': {'uri': Uri.file(p.normalize(path)).toString()},
    'position': {'line': line, 'character': column},
  };

  /// Onde está definido o que está em [line]:[column] de [path] (vazio sem servidor ou sem resposta
  /// em [within]).
  Future<List<LspLocation>> definition(
    String path,
    int line,
    int column, {
    Duration within = const Duration(seconds: 5),
  }) async {
    final rpc = _readyRpc;
    if (rpc == null) return const [];
    try {
      return parseLocations(await rpc.request('textDocument/definition', _position(path, line, column), within));
    } on Object {
      return const [];
    }
  }

  /// O que o servidor diz do que está em [line]:[column] de [path] (null sem servidor, sem
  /// resposta em [within] ou sem nada a dizer).
  Future<String?> hover(String path, int line, int column, {Duration within = const Duration(seconds: 5)}) async {
    final rpc = _readyRpc;
    if (rpc == null) return null;
    try {
      return hoverText(await rpc.request('textDocument/hover', _position(path, line, column), within));
    } on Object {
      return null;
    }
  }

  /// As sugestões do servidor em [line]:[column] de [path]. Vazio sem servidor ou sem resposta em
  /// [within]: quem chama mostra só as do DartRAD (nunca espera mais do que isto).
  Future<List<LspCompletion>> completion(String path, int line, int column, {required Duration within}) async {
    final rpc = _readyRpc;
    if (rpc == null) return const [];
    try {
      return parseCompletions(await rpc.request('textDocument/completion', _position(path, line, column), within));
    } on Object {
      return const [];
    }
  }

  /// Os `import` que uma sugestão precisa (`completionItem/resolve`), se não vieram com ela.
  Future<List<LspTextEdit>> resolveImports(LspCompletion item, {Duration within = const Duration(seconds: 3)}) async {
    if (item.imports.isNotEmpty) return item.imports;
    final rpc = _readyRpc;
    if (rpc == null) return const [];
    try {
      final r = await rpc.request('completionItem/resolve', item.raw, within);
      return parseCompletions([r]).firstOrNull?.imports ?? const [];
    } on Object {
      return const [];
    }
  }

  /// A assinatura da chamada em [line]:[column] de [path] (null sem servidor ou sem nada).
  Future<String?> signatureHelp(
    String path,
    int line,
    int column, {
    Duration within = const Duration(seconds: 2),
  }) async {
    final rpc = _readyRpc;
    if (rpc == null) return null;
    try {
      return signatureText(await rpc.request('textDocument/signatureHelp', _position(path, line, column), within));
    } on Object {
      return null;
    }
  }

  /// Onde se usa o que está em [line]:[column] de [path] (com a declaração).
  Future<List<LspLocation>> references(
    String path,
    int line,
    int column, {
    Duration within = const Duration(seconds: 10),
  }) async {
    final rpc = _readyRpc;
    if (rpc == null) return const [];
    try {
      return parseLocations(
        await rpc.request('textDocument/references', {
          ..._position(path, line, column),
          'context': {'includeDeclaration': true},
        }, within),
      );
    } on Object {
      return const [];
    }
  }

  // ------------------------------------------------------------------ do servidor

  void _notification(JsonRpcMessage m) {
    if (m.method != 'textDocument/publishDiagnostics') return;
    final params = m.params;
    if (params is! Map) return;
    final path = pathOfUri(params['uri']);
    if (path == null) return;
    final list = (params['diagnostics'] as List? ?? const []).map(LspDiagnostic.fromJson).whereType<LspDiagnostic>();
    if (list.isEmpty) {
      _diagnostics.remove(pathKey(path));
    } else {
      _diagnostics[pathKey(path)] = (path: path, list: List.unmodifiable(list));
    }
    if (!_changes.isClosed) _changes.add(null);
  }

  /// Os pedidos do servidor: a configuração (sem valores próprios), o registo de capacidades e as
  /// edições que ele quer aplicar (nesta fatia não se aplicam: só as do willRenameFiles, pelo IDE).
  Object? _serverRequest(JsonRpcMessage req) => switch (req.method) {
    'workspace/configuration' => [for (final _ in ((req.params as Map?)?['items'] as List? ?? const [])) null],
    'workspace/applyEdit' => _applyEdit((req.params as Map?)?['edit']),
    _ => null,
  };

  /// Quem aplica as edições do servidor: só existe DURANTE um [executeCommand] (Ctrl+.). Fora dele,
  /// o servidor não muda nada sozinho.
  bool Function(Object? edit)? _applyEditHandler;

  Map<String, Object?> _applyEdit(Object? edit) {
    final h = _applyEditHandler;
    if (h == null) return {'applied': false, 'failureReason': 'só durante um comando pedido pelo utilizador'};
    final ok = h(edit);
    return {'applied': ok, if (!ok) 'failureReason': 'recusado pelas regras do IDE'};
  }

  /// As ações (Ctrl+.) para o intervalo de [path], com os [diagnostics] dele (a lista crua do
  /// servidor; quem chama filtra os tipos). Vazia sem servidor ou sem resposta.
  Future<List<Map<String, Object?>>> codeActions(
    String path,
    int line,
    int column,
    int endLine,
    int endColumn,
    List<LspDiagnostic> diagnostics, {
    Duration within = const Duration(seconds: 5),
  }) async {
    final rpc = _readyRpc;
    if (rpc == null) return const [];
    try {
      final r = await rpc.request('textDocument/codeAction', {
        'textDocument': {'uri': Uri.file(p.normalize(path)).toString()},
        'range': {
          'start': {'line': line, 'character': column},
          'end': {'line': endLine, 'character': endColumn},
        },
        'context': {
          'diagnostics': [for (final d in diagnostics) d.toJson()],
          'only': ['quickfix', 'source.organizeImports'],
        },
      }, within);
      return [
        if (r is List)
          for (final a in r)
            if (a is Map) a.cast<String, Object?>(),
      ];
    } on Object {
      return const [];
    }
  }

  /// Corre o comando [command] de uma ação (Ctrl+.). Só enquanto ele corre o servidor pode pedir
  /// `workspace/applyEdit`, e cada pedido passa por [onApplyEdit] (as regras do IDE). Devolve se correu.
  Future<bool> executeCommand(
    String command,
    List<Object?> arguments,
    bool Function(Object? edit) onApplyEdit, {
    Duration within = const Duration(seconds: 10),
  }) async {
    final rpc = _readyRpc;
    // Um comando de cada vez: o segundo não troca o handler do primeiro (nem o apaga ao acabar).
    if (rpc == null || _applyEditHandler != null) return false;
    _applyEditHandler = onApplyEdit;
    try {
      await rpc.request('workspace/executeCommand', {'command': command, 'arguments': arguments}, within);
      return true;
    } on Object {
      return false;
    } finally {
      _applyEditHandler = null;
    }
  }

  /// Para e fecha de vez (ao fechar o IDE).
  Future<void> dispose() async {
    await stop();
    await _changes.close();
  }
}
