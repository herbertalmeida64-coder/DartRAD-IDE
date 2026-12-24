// O TRANSPORTE do Debug Adapter Protocol (o do `flutter debug_adapter`): o mesmo enquadramento do
// servidor de linguagem (`Content-Length` e JSON, de jsonrpc_transporte.dart), mas outro envelope:
// `seq`, `type` (request, response, event), `command`, `arguments`, `request_seq`, `success`,
// `body`, `event`. Dart puro, sem Flutter: testa-se com um adaptador falso em memória.
import 'dart:async';
import 'dart:io' show IOException;

import 'jsonrpc_transporte.dart' show FrameDecoder, encodeFrame;

/// Um pedido que o adaptador recusou (`success: false`).
class DapError implements Exception {
  DapError(this.command, this.message);
  final String command;
  final String message;

  @override
  String toString() => 'DapError($command): $message';
}

/// O transporte fechou (o adaptador saiu) com o pedido por responder.
class DapClosed implements Exception {
  const DapClosed();

  @override
  String toString() => 'DapClosed';
}

/// Um evento do adaptador (`stopped`, `output`, `terminated`…).
class DapEvent {
  const DapEvent(this.event, this.body);
  final String event;
  final Map<String, Object?> body;
}

/// Pedidos, respostas e eventos do DAP sobre um par de canais de bytes.
class DapTransport {
  DapTransport(Stream<List<int>> input, this._output, {this.timeout = const Duration(seconds: 30)}) {
    _sub = input.listen(
      (bytes) {
        for (final m in _decoder.add(bytes)) {
          _dispatch(m);
        }
      },
      onDone: _shut,
      onError: (Object _) => _shut(),
    );
  }

  final Sink<List<int>> _output;

  /// O prazo por omissão de cada pedido.
  final Duration timeout;

  /// Responde aos pedidos do adaptador (`runInTerminal`, …); sem ele, recusa-os.
  FutureOr<Map<String, Object?>?> Function(String command, Map<String, Object?> arguments)? onRequest;

  final _decoder = FrameDecoder();
  final _pending = <int, (String, Completer<Map<String, Object?>>)>{};
  final _events = StreamController<DapEvent>.broadcast();
  final _closed = Completer<void>();
  late final StreamSubscription<List<int>> _sub;
  var _seq = 1;

  /// Os eventos do adaptador.
  Stream<DapEvent> get events => _events.stream;

  /// Completa quando o transporte fecha.
  Future<void> get done => _closed.future;

  bool get isClosed => _closed.isCompleted;

  /// Envia [command] e espera pelo `body` da resposta ([DapError], [TimeoutException] ou [DapClosed]).
  Future<Map<String, Object?>> request(String command, [Map<String, Object?>? arguments, Duration? within]) {
    if (isClosed) return Future.error(const DapClosed());
    final seq = _seq++;
    final c = Completer<Map<String, Object?>>();
    _pending[seq] = (command, c);
    _send({'seq': seq, 'type': 'request', 'command': command, 'arguments': ?arguments});
    final limit = within ?? timeout;
    return c.future.timeout(
      limit,
      onTimeout: () {
        _pending.remove(seq);
        throw TimeoutException('$command sem resposta', limit);
      },
    );
  }

  /// Fecha: os pedidos por responder falham com [DapClosed].
  Future<void> close() async {
    await _sub.cancel();
    _shut();
  }

  void _send(Map<String, Object?> m) {
    try {
      _output.add(encodeFrame(m));
    } on StateError {
      _shut();
    } on IOException {
      _shut();
    }
  }

  void _dispatch(Map<String, Object?> m) {
    switch (m['type']) {
      case 'response':
        final p = _pending.remove(m['request_seq']);
        if (p == null) return;
        final (command, c) = p;
        if (m['success'] == true) {
          c.complete((m['body'] as Map?)?.cast<String, Object?>() ?? const {});
        } else {
          c.completeError(DapError(command, '${m['message'] ?? 'falhou'}'));
        }
      case 'event':
        final name = m['event'];
        if (name is String && !_events.isClosed) {
          _events.add(DapEvent(name, (m['body'] as Map?)?.cast<String, Object?>() ?? const {}));
        }
      case 'request':
        unawaited(_answer(m));
    }
  }

  Future<void> _answer(Map<String, Object?> m) async {
    final command = '${m['command']}';
    final args = (m['arguments'] as Map?)?.cast<String, Object?>() ?? const <String, Object?>{};
    final fn = onRequest;
    Map<String, Object?>? body;
    var ok = fn != null;
    try {
      body = fn == null ? null : await fn(command, args);
    } on Object {
      ok = false; // quem responde falhou: o adaptador recebe uma recusa, não fica um erro solto
    }
    _send({
      'seq': _seq++,
      'type': 'response',
      'request_seq': m['seq'],
      'command': command,
      'success': ok,
      if (!ok) 'message': 'não suportado',
      'body': ?body,
    });
  }

  void _shut() {
    if (_closed.isCompleted) return;
    for (final (_, c) in _pending.values) {
      c.completeError(const DapClosed());
    }
    _pending.clear();
    _closed.complete();
    unawaited(_events.close());
  }
}
