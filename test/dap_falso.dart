// Um ADAPTADOR DE DEPURAÇÃO FALSO, em memória, para os testes do DapTransport e do DebugClient:
// imita um `Process` e responde como o `flutter debug_adapter` (DAP).
import 'dart:async';
import 'dart:io';

import 'package:dartrad_studio/core/jsonrpc_transporte.dart';

class FakeDapProcess implements Process {
  FakeDapProcess({this.ignoreDisconnect = false, this.variables, this.stopOnEntry = true, this.stoppedThreadId = 1, this.realThreadId = 1, this.holdLaunch = false, this.stackDelay = Duration.zero}) {
    _toAdapter.stream.listen((bytes) {
      for (final m in _decoder.add(bytes)) {
        received.add(m);
        _handle(m);
      }
    });
  }

  /// Não sai com o `disconnect` (como a app que a medida de 08/12 viu ficar viva).
  final bool ignoreDisconnect;

  /// As variáveis que devolve (senão, duas simples).
  final List<Map<String, Object?>>? variables;

  /// Para no arranque (evento `stopped` com `reason: entry`) depois do `configurationDone`.
  final bool stopOnEntry;

  /// O `threadId` que vai nos eventos `stopped` (null: sem ele, como o adaptador real pode mandar).
  final int? stoppedThreadId;

  /// O único fio com pilha: um `stackTrace` de outro fio devolve-a vazia; `threads` lista-o.
  final int realThreadId;

  /// O launch nunca responde (o build do flutter que demora).
  final bool holdLaunch;

  /// Quanto demora a resposta ao stackTrace (para ver respostas que chegam tarde).
  final Duration stackDelay;

  Map<String, Object?> _stopped(String reason) => {'reason': reason, 'threadId': ?stoppedThreadId};

  final received = <Map<String, Object?>>[];
  final _toAdapter = StreamController<List<int>>();
  final _toClient = StreamController<List<int>>();
  final _decoder = FrameDecoder();
  final _exit = Completer<int>();
  var _seq = 1000;
  static var _nextPid = 7000;
  final _pid = _nextPid++;

  bool get exited => _exit.isCompleted;

  List<String> get commands => [
    for (final m in received)
      if (m['type'] == 'request') '${m['command']}',
  ];

  void _respond(Map<String, Object?> req, [Map<String, Object?>? body]) {
    if (_toClient.isClosed) return;
    _toClient.add(
      encodeFrame({
        'seq': _seq++,
        'type': 'response',
        'request_seq': req['seq'],
        'command': req['command'],
        'success': true,
        'body': ?body,
      }),
    );
  }

  /// Envia um evento ao cliente.
  void event(String name, [Map<String, Object?>? body]) {
    if (_toClient.isClosed) return;
    _toClient.add(encodeFrame({'seq': _seq++, 'type': 'event', 'event': name, 'body': ?body}));
  }

  void _handle(Map<String, Object?> m) {
    final args = (m['arguments'] as Map?) ?? const {};
    switch (m['command']) {
      case 'initialize':
        _respond(m, {'supportsConfigurationDoneRequest': true});
        event('initialized');
      case 'launch':
        if (!holdLaunch) _respond(m);
      case 'setBreakpoints':
        _respond(m, {
          'breakpoints': [
            for (final b in (args['breakpoints'] as List? ?? const []).cast<Map>())
              {'verified': true, 'line': b['line']},
          ],
        });
      case 'configurationDone':
        _respond(m);
        if (stopOnEntry) event('stopped', _stopped('entry'));
      case 'continue' || 'next' || 'stepIn' || 'stepOut':
        _respond(m);
        event('continued', {'threadId': 1});
        if (m['command'] != 'continue') event('stopped', _stopped('step'));
      case 'pause':
        _respond(m);
        event('stopped', _stopped('pause'));
      case 'threads':
        _respond(m, {
          'threads': [
            {'id': realThreadId, 'name': 'main'},
          ],
        });
      case 'stackTrace' when (args['threadId'] as num?)?.toInt() != realThreadId:
        _respond(m, {'stackFrames': const <Object?>[]});
      case 'stackTrace' when stackDelay > Duration.zero:
        Future<void>.delayed(stackDelay, () => _respond(m, {
          'stackFrames': [
            {'id': 11, 'name': 'TForm1.button1Click', 'line': 12, 'source': {'path': '/proj/lib/forms/form1.dart'}},
          ],
        }));
      case 'stackTrace':
        _respond(m, {
          'stackFrames': [
            {
              'id': 11,
              'name': 'TForm1.button1Click',
              'line': 12,
              'source': {'path': '/proj/lib/forms/form1.dart'},
            },
            {'id': 12, 'name': 'main', 'line': 16},
          ],
        });
      case 'scopes':
        _respond(m, {
          'scopes': [
            {'name': 'Locals', 'variablesReference': 100},
          ],
        });
      case 'variables':
        _respond(m, {
          'variables':
              variables ??
              [
                {'name': 'n', 'value': '3', 'type': 'int', 'variablesReference': 0},
                {'name': 'cliente', 'value': 'Cliente', 'type': 'Cliente', 'variablesReference': 101},
              ],
        });
      case 'disconnect':
        _respond(m);
        if (!ignoreDisconnect) {
          event('terminated');
          crash(0);
        }
    }
  }

  /// O processo sai (uma queda, se o cliente não pediu).
  void crash([int code = 255]) {
    if (_exit.isCompleted) return;
    _exit.complete(code);
    unawaited(_toClient.close());
  }

  @override
  late final IOSink stdin = IOSink(_toAdapter);

  @override
  Stream<List<int>> get stdout => _toClient.stream;

  @override
  Stream<List<int>> get stderr => const Stream.empty();

  @override
  Future<int> get exitCode => _exit.future;

  @override
  int get pid => _pid;

  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    crash(-9);
    return true;
  }
}
