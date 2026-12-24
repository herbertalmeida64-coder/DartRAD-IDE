// O DEPURADOR no IDE (m5-ide-1-2-1, fatia 1): os pontos de paragem por projeto (num ficheiro
// próprio, fora do .rform), a recusa nas zonas geradas, os avisos de memória ao arrancar e o estado
// da sessão para o editor e o painel Depuração. O protocolo está em lib/core/dap_cliente.dart.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../core/dap_cliente.dart';
import '../core/windows_tools.dart';
import '../l10n/ide_l10n.dart';
import 'project_files.dart';

/// O ficheiro dos pontos de paragem de um projeto (relativo à pasta do projeto).
const breakpointsFile = '.dartrad/pontos.json';

/// Abaixo disto (bytes livres), aviso ao arrancar a depurar (deixa continuar).
const debugMinFreeRam = 3 * 1024 * 1024 * 1024;

/// Com esta RAM ou menos (bytes), sugere-se desligar o Code Insight durante a sessão.
const debugSuggestInsightOffRam = 8 * 1024 * 1024 * 1024;

/// O motivo por que [rel] (caminho relativo à pasta do projeto, com /) não aceita pontos de
/// paragem, ou null se aceita: só as unidades do utilizador (Dart em lib/, fora do que se gera).
String? breakpointRefusal(String rel) {
  final r = rel.replaceAll(r'\', '/');
  if (!r.endsWith('.dart')) return tr('Só se põem pontos de paragem em ficheiros Dart.');
  final n = p.posix.normalize(r);
  if (!n.startsWith('lib/') || p.posix.isAbsolute(n)) return tr('Só se põem pontos de paragem no código da app (lib/).');
  if (r.endsWith('.g.dart') || generatedReason(r) != null) {
    return tr('Este código é gerado e refeito ao gravar: põe o ponto de paragem na unidade do formulário.');
  }
  return null;
}

/// Os avisos de memória ao arrancar a depurar ([free] e [total] em bytes; null = não se sabe).
List<String> debugMemoryWarnings(int? free, int? total, {required bool insightOn}) => [
  if (free != null && free < debugMinFreeRam)
    tr('Pouca memória livre: a depuração pode ficar lenta. Fecha outras aplicações se puderes.'),
  if (insightOn && total != null && total <= debugSuggestInsightOffRam)
    tr('Com esta memória, desligar o Code Insight durante a depuração deixa-a mais leve (Ferramentas ▸ Opções).'),
];

/// A memória livre do computador em bytes (null se não se souber).
Future<int?> freeRamBytes() async {
  if (!Platform.isWindows) return null;
  try {
    final r = await runProcess(systemTool('powershell'), [
      '-NoProfile',
      '-Command',
      '(Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory',
    ]).timeout(const Duration(seconds: 10));
    final kb = int.tryParse('${r.stdout}'.trim());
    return kb == null ? null : kb * 1024;
  } on Object {
    return null;
  }
}

/// A ligação do depurador ao IDE.
class Debugger extends ChangeNotifier {
  Debugger({required this.client}) {
    _sub = client.changes.listen((_) => unawaited(_refresh()));
  }

  final DebugClient client;
  late final StreamSubscription<void> _sub;

  String? _root;

  /// Os pontos de paragem por ficheiro (caminho absoluto normalizado → linhas a contar de 1).
  final Map<String, Set<int>> _points = {};

  /// Onde está parada (ficheiro e linha a contar de 1) e o que se mostra no painel.
  String? stoppedPath;
  int? stoppedLine;
  List<DebugFrame> frames = const [];
  List<DebugVariable> locals = const [];

  DebugState get state => client.state;
  bool get active => client.state != DebugState.off;

  /// O projeto abriu: lê os pontos de paragem dele.
  void projectOpened(String root) {
    _root = root;
    _points.clear();
    try {
      final f = File(p.join(root, breakpointsFile));
      if (f.existsSync()) {
        final j = jsonDecode(f.readAsStringSync());
        if (j is Map) {
          j.forEach((rel, lines) {
            if (rel is String && lines is List && breakpointRefusal(rel) == null) {
              _points[p.normalize(p.join(root, rel))] = {
                for (final l in lines)
                  if (l is int && l > 0) l,
              };
            }
          });
        }
      }
    } on Object {
      // um ficheiro estragado não impede de abrir o projeto: fica sem pontos
    }
    notifyListeners();
  }

  /// O projeto fechou: para a sessão (sem órfãos) e esquece os pontos.
  Future<void> projectClosed() async {
    await client.stop();
    _root = null;
    _points.clear();
    _clearStop();
    notifyListeners();
  }

  /// As linhas com ponto de paragem em [path].
  Set<int> pointsOf(String path) => _points[p.normalize(path)] ?? const {};

  /// Marca ou desmarca o ponto de paragem na linha [line] (a contar de 1) de [path]. Devolve o
  /// motivo da recusa (zona gerada, fora de lib/…) ou null se mudou.
  String? toggle(String path, int line) {
    final root = _root;
    if (root == null) return tr('Sem projeto aberto.');
    final why = breakpointRefusal(p.relative(path, from: root));
    if (why != null) return why;
    final key = p.normalize(path);
    final set = _points.putIfAbsent(key, () => <int>{});
    if (!set.remove(line)) set.add(line);
    final lines = set.toList()..sort();
    if (set.isEmpty) _points.remove(key);
    _save();
    if (active) unawaited(client.setBreakpoints(key, lines));
    notifyListeners();
    return null;
  }

  void _save() {
    final root = _root;
    if (root == null) return;
    try {
      final f = File(p.join(root, breakpointsFile));
      if (_points.isEmpty) {
        if (f.existsSync()) f.deleteSync();
        return;
      }
      f.parent.createSync(recursive: true);
      f.writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert({
          for (final e in _points.entries)
            p.relative(e.key, from: root).replaceAll(r'\', '/'): (e.value.toList()..sort()),
        }),
      );
    } on FileSystemException {
      // os pontos ficam na memória do IDE nesta sessão
    }
  }

  /// Arranca a depurar no dispositivo [device] com os pontos de paragem do projeto.
  Future<void> start(String device) async {
    final root = _root;
    if (root == null) return;
    await client.start(root, device, {for (final e in _points.entries) e.key: (e.value.toList()..sort())});
  }

  /// Muda a cada pedido de atualização: uma resposta que chegue depois de outra mudança (um passo,
  /// o Parar) já não escreve uma paragem velha.
  var _refreshGeneration = 0;

  Future<void> _refresh() async {
    final gen = ++_refreshGeneration;
    bool stale() => gen != _refreshGeneration || client.state != DebugState.paused;
    if (client.state != DebugState.paused) {
      _clearStop();
      notifyListeners();
      return;
    }
    final stack = await client.stack();
    if (stale()) return;
    frames = stack;
    final top = frames.firstOrNull;
    final path = top?.path;
    stoppedPath = path == null ? null : p.normalize(path);
    stoppedLine = top?.line;
    locals = const [];
    if (top != null) {
      final scopes = await client.scopes(top.id);
      if (stale()) return;
      final first = scopes.firstOrNull;
      if (first != null) {
        final vars = await client.variables(first.reference);
        if (stale()) return;
        locals = vars;
      }
    }
    notifyListeners();
  }

  void _clearStop() {
    stoppedPath = null;
    stoppedLine = null;
    frames = const [];
    locals = const [];
  }

  /// Os filhos de uma variável (um nível de cada vez), para o painel.
  Future<List<DebugVariable>> childrenOf(DebugVariable v) => client.variables(v.reference);

  var _closed = false;

  /// Depois do shutdown ou do dispose, ninguém mais é avisado (uma resposta que chegue tarde, ou uma
  /// ação do editor, não rebenta com um "usado depois do dispose").
  @override
  void notifyListeners() {
    if (!_closed) super.notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }

  /// Para de vez (ao sair do IDE).
  Future<void> shutdown() async {
    _closed = true;
    _refreshGeneration++;
    await _sub.cancel();
    await client.dispose();
  }
}
