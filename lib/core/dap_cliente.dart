// O CLIENTE do depurador (m5-ide-1-2-1, fatia 1): fala com o `flutter debug_adapter` pelo DAP
// (dap_transporte.dart). Dart puro, sem Flutter: o IDE liga-o ao editor e ao painel Depuração.
// Regras do Líder:
//  - parar mata a árvore toda (o adaptador, o flutter_tools e a app): o adaptador entra logo num
//    job da sessão (job_kill.dart do Produto), que o Parar mata a pedido e que também morre se o
//    IDE fechar ou cair; sem job (fora do Windows), mata-se a árvore pelo pid;
//  - as variáveis são dados: texto, com limite de tamanho; nunca se avaliam nem vão para registos;
//  - um só depurador de cada vez.
import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../l10n/marcas.dart';
import 'dap_transporte.dart';
import 'lsp_cliente.dart' show ProcessStarter;
import 'windows_tools.dart';

/// Até quantos caracteres se mostra o valor de uma variável (o resto corta-se, com "…").
const maxVariableText = 1000;

/// O valor de uma variável como texto, cortado a [maxVariableText] e sem caracteres de controlo
/// (fora a mudança de linha e a tabulação).
String variableText(Object? value) {
  final s = '${value ?? ''}'.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), '');
  return s.length <= maxVariableText ? s : '${s.substring(0, maxVariableText)}…';
}

/// Em que estado está a sessão de depuração.
enum DebugState {
  /// Sem sessão.
  off,

  /// A arrancar (a compilar e a abrir a app).
  starting,

  /// A app corre.
  running,

  /// A app está parada (ponto de paragem, passo, pausa).
  paused,
}

/// Uma linha da pilha de chamadas.
class DebugFrame {
  const DebugFrame(this.id, this.name, this.path, this.line);
  final int id;
  final String name;
  final String? path;

  /// A linha (a contar de 1, como o DAP com `linesStartAt1`).
  final int line;
}

/// Uma variável (ou um âmbito, como "Locals"). [reference] > 0: tem filhos que se pedem com
/// [DebugClient.variables].
class DebugVariable {
  const DebugVariable(this.name, this.value, this.type, this.reference);
  final String name;

  /// Sempre texto e já cortado (ver [variableText]).
  final String value;
  final String type;
  final int reference;
}

/// O cliente: uma sessão de depuração de cada vez.
class DebugClient {
  DebugClient({
    required this.flutterExecutable,
    ProcessStarter? starter,
    required this.killTree,
    this.startJob,
    this.killJob,
    this.stopGrace = const Duration(seconds: 3),
  }) : _starter = starter ?? _startProcess;

  /// O `flutter` do SDK (o `flutter.bat` no Windows).
  final String flutterExecutable;
  final ProcessStarter _starter;

  /// Mata o processo e todos os descendentes (a app incluída): o recurso quando não há job.
  final Future<void> Function(int pid) killTree;

  /// Mete o processo num job próprio da sessão (job_kill.dart do Produto: `startJobSession`), que
  /// também morre se o IDE fechar ou cair. Devolve a sessão, ou null (fora do Windows, ou recusado).
  final Object? Function(int pid)? startJob;

  /// Mata a árvore toda do job a pedido e fecha-o (`killJobTree`). Devolve se conseguiu.
  final bool Function(Object session)? killJob;

  /// O job da sessão em curso (null sem job: cai-se no [killTree]).
  Object? _job;

  /// Quanto se espera pelo fim da sessão depois do `disconnect` antes de matar a árvore.
  final Duration stopGrace;

  /// A saída da app e do flutter (para as Mensagens) e os avisos.
  void Function(String text)? onOutput;

  /// Os avisos do próprio cliente: o texto em português com marcas {0}… e os valores, para o ecrã
  /// os traduzir (trf). Sem ele, vão já preenchidos para o [onOutput].
  void Function(String text, List<Object?> args)? onNotice;

  void _notice(String text, List<Object?> args) {
    final n = onNotice;
    if (n != null) {
      n(text, args);
    } else {
      onOutput?.call(preencheMarcas(text, args));
    }
  }

  Process? _process;
  DapTransport? _dap;
  var _state = DebugState.off;
  int? _thread;
  String? _stopReason;
  final _changes = StreamController<void>.broadcast();
  Future<void> _queue = Future.value();
  var _generation = 0; // muda a cada Parar: um arranque em curso vê que foi cancelado

  DebugState get state => _state;
  int? get pid => _process?.pid;

  /// Porque parou (`breakpoint`, `step`, `pause`, `entry`, `exception`…), enquanto está parada.
  String? get stopReason => _state == DebugState.paused ? _stopReason : null;

  /// Muda quando o estado muda.
  Stream<void> get changes => _changes.stream;

  Future<void> _serial(Future<void> Function() op) {
    final next = _queue.then((_) => op());
    _queue = next.catchError((Object _) {});
    return next;
  }

  void _set(DebugState s) {
    _state = s;
    if (!_changes.isClosed) _changes.add(null);
  }

  /// Arranca a depurar a app em [cwd] no dispositivo [deviceId], com os pontos de paragem
  /// [breakpoints] (caminho → linhas a contar de 1). Se já houver uma sessão, para-a primeiro.
  Future<void> start(String cwd, String deviceId, Map<String, List<int>> breakpoints) => _serial(() async {
    await _stopNow();
    // O dispositivo vai ao flutter depois de -d: um nome começado por "-" viraria uma opção.
    if (deviceId.isEmpty || deviceId.startsWith('-')) {
      _notice('A depuração não arrancou: dispositivo inválido ("{0}").', [deviceId]);
      return;
    }
    final generation = _generation;
    _set(DebugState.starting);
    final Process proc;
    try {
      proc = await _starter(flutterExecutable, const ['debug_adapter'], workingDirectory: cwd);
    } on Object catch (e) {
      _notice('O depurador não arrancou: {0}', [e]);
      _set(DebugState.off);
      return;
    }
    if (generation != _generation) {
      // Parou-se enquanto o processo arrancava: não fica nada vivo.
      _job = startJob?.call(proc.pid);
      await _killAll(proc.pid);
      proc.kill(ProcessSignal.sigkill);
      return;
    }
    _process = proc;
    _job = startJob?.call(proc.pid);
    unawaited(proc.stdin.done.then((_) {}, onError: (Object _) {}));
    unawaited(proc.stderr.drain<void>().catchError((Object _) {}));
    final dap = DapTransport(proc.stdout, proc.stdin);
    _dap = dap;
    dap.events.listen(_event);
    unawaited(proc.exitCode.then((_) => _exited(proc)));
    try {
      await dap.request('initialize', {
        'clientID': 'dartrad',
        'clientName': 'DartRAD IDE',
        'adapterID': 'dart',
        'linesStartAt1': true,
        'columnsStartAt1': true,
        'pathFormat': 'path',
        'supportsVariableType': true,
      });
      final launched = dap.request('launch', {
        'cwd': cwd,
        'program': p.join(cwd, 'lib', 'main.dart'),
        'toolArgs': ['-d', deviceId],
      }, const Duration(minutes: 10));
      launched.ignore(); // se falhar antes do await (o Parar fecha o transporte), não fica um erro solto
      for (final e in breakpoints.entries) {
        await setBreakpoints(e.key, e.value);
      }
      await dap.request('configurationDone');
      await launched;
      if (identical(_process, proc) && _state == DebugState.starting) _set(DebugState.running);
    } on Object catch (e) {
      if (generation != _generation) return; // parou-se durante o arranque: não é uma falha
      _notice('A depuração não arrancou: {0}', [e]);
      if (identical(_process, proc)) await _stopNow();
    }
  });

  void _event(DapEvent e) {
    switch (e.event) {
      case 'stopped':
        _thread = (e.body['threadId'] as num?)?.toInt() ?? _thread;
        _stopReason = '${e.body['reason'] ?? ''}';
        _set(DebugState.paused);
      case 'continued':
        _set(DebugState.running);
      case 'output':
        final text = '${e.body['output'] ?? ''}'.trimRight();
        if (text.isNotEmpty) onOutput?.call(text);
      case 'terminated' || 'exited':
        // A app acabou (fechou-se a janela dela, ou parou): fecha-se a sessão, sem órfãos.
        unawaited(stop().catchError((Object e) => _notice('Não foi possível parar: {0}', [e])));
    }
  }

  /// O adaptador saiu sem lho pedirmos: mata o que tenha ficado (a app) e fecha a sessão.
  void _exited(Process proc) {
    if (!identical(_process, proc)) return;
    _process = null;
    unawaited(_dap?.close());
    _dap = null;
    // O processo já saiu: o PID pode ser de outro processo, por isso só o job (se houver) mata o que ficou.
    final job = _job, kill = killJob;
    _job = null;
    if (job != null && kill != null) kill(job);
    _set(DebugState.off);
  }

  /// Mata a árvore da sessão: pelo job, se houver; senão (ou se o job falhar), pelo [killTree].
  Future<void> _killAll(int pid) async {
    final job = _job, kill = killJob;
    _job = null;
    if (job != null && kill != null && kill(job)) return;
    await killTree(pid);
  }

  /// Define os pontos de paragem de [path] (linhas a contar de 1). Devolve as linhas que o
  /// adaptador aceitou (verificadas); sem sessão, devolve [lines] (ficam para o arranque).
  Future<List<int>> setBreakpoints(String path, List<int> lines) async {
    final dap = _dap;
    if (dap == null) return lines;
    try {
      final r = await dap.request('setBreakpoints', {
        'source': {'path': p.normalize(path)},
        'breakpoints': [
          for (final l in lines) {'line': l},
        ],
      });
      return [
        for (final b in (r['breakpoints'] as List? ?? const []).cast<Map>())
          if (b['verified'] != false) (b['line'] as num?)?.toInt() ?? 0,
      ].where((l) => l > 0).toList();
    } on Object {
      return const [];
    }
  }

  Future<void> _step(String command) async {
    final dap = _dap, thread = _thread;
    if (dap == null || thread == null || _state != DebugState.paused) return;
    // Passa a correr já: um segundo pedido igual (dois cliques, dois avisos de mudança) não sai,
    // e uma paragem que chegue antes da resposta não é apagada por ela.
    _set(DebugState.running);
    try {
      await dap.request(command, {'threadId': thread});
    } on Object {
      // a sessão pode ter acabado entretanto; se o pedido falhou com ela viva, continua parada
      if (_dap == dap && _state == DebugState.running) _set(DebugState.paused);
    }
  }

  /// Continuar (F5), passo por cima (F10), entrar (F11) e sair (Shift+F11).
  Future<void> resume() => _step('continue');
  Future<void> stepOver() => _step('next');
  Future<void> stepIn() => _step('stepIn');
  Future<void> stepOut() => _step('stepOut');

  /// Pausa a app que corre.
  Future<void> pause() async {
    final dap = _dap, thread = _thread;
    if (dap == null || _state != DebugState.running) return;
    try {
      await dap.request('pause', {'threadId': thread ?? 1});
    } on Object {
      // idem
    }
  }

  /// A pilha de chamadas do fio parado (vazia se não estiver parada).
  Future<List<DebugFrame>> stack({int levels = 40}) async {
    final dap = _dap;
    if (dap == null || _state != DebugState.paused) return const [];
    // O fio do `stopped`; se não veio ou não tem pilha, os fios que o adaptador lista.
    final tried = <int>{};
    Future<List<DebugFrame>> framesOf(int thread) async {
      if (!tried.add(thread)) return const [];
      final r = await dap.request('stackTrace', {'threadId': thread, 'startFrame': 0, 'levels': levels});
      return [
        for (final f in (r['stackFrames'] as List? ?? const []).cast<Map>())
          DebugFrame(
            (f['id'] as num?)?.toInt() ?? 0,
            '${f['name'] ?? ''}',
            ((f['source'] as Map?)?['path']) as String?,
            (f['line'] as num?)?.toInt() ?? 0,
          ),
      ];
    }

    try {
      final first = _thread;
      if (first != null) {
        final frames = await framesOf(first);
        if (frames.isNotEmpty) return frames;
      }
      final r = await dap.request('threads');
      for (final t in (r['threads'] as List? ?? const []).cast<Map>()) {
        final id = (t['id'] as num?)?.toInt();
        if (id == null) continue;
        final frames = await framesOf(id);
        if (frames.isNotEmpty) {
          _thread = id; // os passos seguintes vão para o fio que está mesmo parado
          return frames;
        }
      }
      return const [];
    } on Object {
      return const [];
    }
  }

  /// Os âmbitos de [frameId] (as variáveis locais, …), cada um com a sua referência.
  Future<List<DebugVariable>> scopes(int frameId) async {
    final dap = _dap;
    if (dap == null || _state != DebugState.paused) return const [];
    try {
      final r = await dap.request('scopes', {'frameId': frameId});
      return [
        for (final s in (r['scopes'] as List? ?? const []).cast<Map>())
          DebugVariable('${s['name'] ?? ''}', '', '', (s['variablesReference'] as num?)?.toInt() ?? 0),
      ];
    } on Object {
      return const [];
    }
  }

  /// As variáveis de [reference] (um nível de cada vez). O valor vem sempre como texto, cortado.
  Future<List<DebugVariable>> variables(int reference) async {
    final dap = _dap;
    if (dap == null || reference <= 0 || _state != DebugState.paused) return const [];
    try {
      final r = await dap.request('variables', {'variablesReference': reference});
      return [
        for (final v in (r['variables'] as List? ?? const []).cast<Map>())
          DebugVariable(
            '${v['name'] ?? ''}',
            variableText(v['value']),
            variableText(v['type']),
            (v['variablesReference'] as num?)?.toInt() ?? 0,
          ),
      ];
    } on Object {
      return const [];
    }
  }

  /// Para a sessão: `disconnect` com o fim da app e, logo a seguir, mata a árvore toda (a medida de
  /// 08/12 viu a app ficar viva depois do disconnect).
  /// Não espera pelo arranque: mata já (o Parar durante o build) e só depois se junta à fila.
  Future<void> stop() {
    _generation++;
    final now = _stopNow();
    return _serial(() => now);
  }

  Future<void> _stopNow() async {
    final proc = _process, dap = _dap;
    _process = null;
    _dap = null;
    _thread = null;
    if (proc == null) {
      if (_state != DebugState.off) _set(DebugState.off);
      return;
    }
    try {
      if (dap != null && !dap.isClosed) {
        try {
          await dap.request('disconnect', {'terminateDebuggee': true}, stopGrace);
        } on Object {
          // sem resposta: mata-se na mesma
        }
      }
      await _killAll(proc.pid);
      proc.kill(ProcessSignal.sigkill);
      await proc.exitCode.timeout(stopGrace, onTimeout: () => -1);
      await dap?.close();
    } finally {
      _set(DebugState.off);
    }
  }

  /// Para e fecha de vez (ao fechar o IDE).
  Future<void> dispose() async {
    await stop();
    await _changes.close();
  }
}

Future<Process> _startProcess(String executable, List<String> arguments, {String? workingDirectory}) =>
    startProcess(executable, arguments, workingDirectory: workingDirectory);
