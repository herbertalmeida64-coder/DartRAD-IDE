// O TRANSPORTE dos protocolos de ferramentas do SDK (o servidor de linguagem, por LSP, e mais
// tarde o adaptador de depuração, por DAP): mensagens JSON enquadradas por `Content-Length`
// sobre a entrada e a saída padrão de um processo, com pedidos e respostas do JSON-RPC 2.0.
// Dart puro, sem Flutter: testa-se com um servidor falso em memória.
import 'dart:async';
import 'dart:convert';
import 'dart:io' show IOException;

/// Um erro devolvido pelo outro lado (o `error` de uma resposta do JSON-RPC).
class JsonRpcError implements Exception {
  JsonRpcError(this.code, this.message, [this.data]);
  final int code;
  final String message;
  final Object? data;

  @override
  String toString() => 'JsonRpcError($code): $message';
}

/// O transporte fechou (o processo saiu ou [JsonRpcTransport.close]) com o pedido por responder.
class JsonRpcClosed implements Exception {
  const JsonRpcClosed();

  @override
  String toString() => 'JsonRpcClosed';
}

/// Uma notificação (ou um pedido do outro lado, com [id]).
class JsonRpcMessage {
  const JsonRpcMessage(this.method, this.params, [this.id]);
  final String method;
  final Object? params;
  final Object? id;
}

/// Desfaz o enquadramento `Content-Length: n\r\n\r\n<n bytes de JSON em UTF-8>`. Aceita os bytes
/// partidos em qualquer ponto (cabeçalhos e corpos a meio).
class FrameDecoder {
  final _buf = <int>[];

  /// Junta [bytes] e devolve as mensagens completas que já houver.
  List<Map<String, Object?>> add(List<int> bytes) {
    _buf.addAll(bytes);
    final out = <Map<String, Object?>>[];
    while (true) {
      final end = _headerEnd();
      if (end < 0) break;
      final header = ascii.decode(_buf.sublist(0, end), allowInvalid: true);
      final m = RegExp(r'Content-Length:\s*(\d+)', caseSensitive: false).firstMatch(header);
      if (m == null) {
        // Cabeçalho sem tamanho: deita-se fora até ao fim dele, para não encravar.
        _buf.removeRange(0, end + 4);
        continue;
      }
      final len = int.parse(m[1]!);
      if (_buf.length < end + 4 + len) break;
      final body = utf8.decode(_buf.sublist(end + 4, end + 4 + len), allowMalformed: true);
      _buf.removeRange(0, end + 4 + len);
      final json = _tryJson(body);
      if (json != null) out.add(json);
    }
    return out;
  }

  int _headerEnd() {
    for (var i = 0; i + 3 < _buf.length; i++) {
      if (_buf[i] == 13 && _buf[i + 1] == 10 && _buf[i + 2] == 13 && _buf[i + 3] == 10) return i;
    }
    return -1;
  }

  static Map<String, Object?>? _tryJson(String body) {
    try {
      final v = jsonDecode(body);
      return v is Map<String, Object?> ? v : null;
    } on FormatException {
      return null;
    }
  }
}

/// Enquadra uma mensagem para enviar.
List<int> encodeFrame(Map<String, Object?> message) {
  final body = utf8.encode(jsonEncode(message));
  return [...ascii.encode('Content-Length: ${body.length}\r\n\r\n'), ...body];
}

/// Pedidos, respostas e notificações sobre um par de canais de bytes.
class JsonRpcTransport {
  JsonRpcTransport(Stream<List<int>> input, this._output, {this.timeout = const Duration(seconds: 30)}) {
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

  /// Responde aos pedidos do outro lado (o valor é o `result`); sem ele, responde `null`.
  FutureOr<Object?> Function(JsonRpcMessage request)? onRequest;

  final _decoder = FrameDecoder();
  final _pending = <int, Completer<Object?>>{};
  final _notifications = StreamController<JsonRpcMessage>.broadcast();
  final _closed = Completer<void>();
  late final StreamSubscription<List<int>> _sub;
  var _nextId = 1;

  /// As notificações do outro lado.
  Stream<JsonRpcMessage> get notifications => _notifications.stream;

  /// Completa quando o transporte fecha.
  Future<void> get done => _closed.future;

  bool get isClosed => _closed.isCompleted;

  /// Envia um pedido e espera pela resposta ([JsonRpcError], [TimeoutException] ou [JsonRpcClosed]).
  Future<Object?> request(String method, [Object? params, Duration? within]) {
    if (isClosed) return Future.error(const JsonRpcClosed());
    final id = _nextId++;
    final c = Completer<Object?>();
    _pending[id] = c;
    _send({'id': id, 'method': method, 'params': ?params});
    final limit = within ?? timeout;
    return c.future.timeout(
      limit,
      onTimeout: () {
        _pending.remove(id);
        throw TimeoutException('$method sem resposta', limit);
      },
    );
  }

  /// Envia uma notificação (sem resposta).
  void notify(String method, [Object? params]) {
    if (isClosed) return;
    _send({'method': method, 'params': ?params});
  }

  /// Fecha: os pedidos por responder falham com [JsonRpcClosed].
  Future<void> close() async {
    await _sub.cancel();
    _shut();
  }

  void _send(Map<String, Object?> m) {
    try {
      _output.add(encodeFrame({'jsonrpc': '2.0', ...m}));
    } on StateError {
      _shut(); // o canal já fechou
    } on IOException {
      _shut(); // o processo do outro lado já saiu
    }
  }

  void _dispatch(Map<String, Object?> m) {
    final method = m['method'];
    final id = m['id'];
    if (method is String) {
      final msg = JsonRpcMessage(method, m['params'], id);
      if (id == null) {
        if (!_notifications.isClosed) _notifications.add(msg);
      } else {
        unawaited(_answer(msg));
      }
      return;
    }
    final c = id is int ? _pending.remove(id) : null;
    if (c == null) return;
    final err = m['error'];
    if (err is Map) {
      c.completeError(JsonRpcError((err['code'] as num?)?.toInt() ?? 0, '${err['message']}', err['data']));
    } else {
      c.complete(m['result']);
    }
  }

  Future<void> _answer(JsonRpcMessage req) async {
    try {
      final result = await (onRequest?.call(req));
      _send({'id': req.id, 'result': result});
    } on JsonRpcError catch (e) {
      _send({
        'id': req.id,
        'error': {'code': e.code, 'message': e.message},
      });
    }
  }

  void _shut() {
    if (_closed.isCompleted) return;
    for (final c in _pending.values) {
      c.completeError(const JsonRpcClosed());
    }
    _pending.clear();
    _closed.complete();
    unawaited(_notifications.close());
  }
}
