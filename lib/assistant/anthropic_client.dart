// Cliente da API do Claude (Messages API) com streaming SSE.
// O Dart não tem SDK oficial da Anthropic, por isso são pedidos HTTP diretos.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../l10n/ide_l10n.dart';

const anthropicVersion = '2026-10-21';
const fallbackBeta = 'server-side-fallback-2026-07-01';

class ClaudeModel {
  const ClaudeModel(this.id, this.label, this.inPrice, this.outPrice, this.cacheReadPrice,
      {this.serverFallback = true});
  final String id;
  final String label;

  /// Preços em dólares por milhão de tokens (tabela de 03/11/2026).
  final double inPrice, outPrice, cacheReadPrice;

  /// Aceita `fallbacks: "default"` (recurso automático se o modelo recusar).
  final bool serverFallback;
}

const claudeModels = [
  ClaudeModel('claude-opus-5-5', 'Claude Opus 5.5 (recomendado)', 4, 20, 0.20),
  ClaudeModel('claude-sonnet-5-5', 'Claude Sonnet 5.5 (mais rápido e barato)', 2, 10, 0.10),
  ClaudeModel('claude-haiku-5-5', 'Claude Haiku 5.5 (o mais barato)', 0.10, 0.50, 0.01,
      serverFallback: false),
  ClaudeModel('claude-fable-5-2', 'Claude Fable 5.2 (o mais capaz, mais caro)', 8, 40, 0.20),
];

ClaudeModel modelById(String id) =>
    claudeModels.firstWhere((m) => m.id == id, orElse: () => claudeModels.first);

class ClaudeUsage {
  int input = 0, output = 0, cacheRead = 0, cacheWrite = 0;

  void add(ClaudeUsage o) {
    input += o.input;
    output += o.output;
    cacheRead += o.cacheRead;
    cacheWrite += o.cacheWrite;
  }

  /// Custo estimado em dólares (escrita em cache a 1,25× o preço de entrada).
  double cost(ClaudeModel m) =>
      (input * m.inPrice +
          cacheWrite * m.inPrice * 1.25 +
          cacheRead * m.cacheReadPrice +
          output * m.outPrice) /
      1e6;

  void _read(Map<String, Object?>? u) {
    if (u == null) return;
    int n(String k) => (u[k] as num?)?.toInt() ?? 0;
    if (u.containsKey('input_tokens')) input = n('input_tokens');
    if (u.containsKey('cache_read_input_tokens')) cacheRead = n('cache_read_input_tokens');
    if (u.containsKey('cache_creation_input_tokens')) cacheWrite = n('cache_creation_input_tokens');
    if (u.containsKey('output_tokens')) output = n('output_tokens');
  }
}

class ClaudeApiError implements Exception {
  ClaudeApiError(this.status, this.type, this.message);
  final int status;
  final String type;
  final String message;

  bool get retryable => status == 429 || status >= 500 || status == 0;

  String get friendly => switch (status) {
        401 => tr('Chave de API inválida ou revogada (401).'),
        403 => tr('A chave não tem permissão para este modelo ou funcionalidade (403).'),
        404 => trf('Modelo ou endereço não encontrado (404): {0}', [message]),
        413 => tr('Pedido demasiado grande (413).'),
        429 => tr('Limite de pedidos atingido (429). Espera um pouco e tenta de novo.'),
        529 => tr('A API está sobrecarregada (529). Tenta daqui a pouco.'),
        0 => trf('Sem ligação à API: {0}', [message]),
        _ => trf('Erro da API ({0}, {1}): {2}', [status, type, message]),
      };

  @override
  String toString() => friendly;
}

class ClaudeCancelled implements Exception {}

/// Uma resposta completa do modelo.
class ClaudeTurn {
  final List<Map<String, Object?>> content = [];
  String? stopReason;
  Map<String, Object?>? stopDetails;
  String model = '';
  final ClaudeUsage usage = ClaudeUsage();
}

/// O que vai chegando pelo stream (para mostrar na interface).
abstract class ClaudeListener {
  void onText(String delta) {}
  void onThinking(String delta) {}
  void onToolStart(String name) {}
  void onFallback(String from, String to) {}
}

class CancelToken {
  bool _cancelled = false;
  final _callbacks = <void Function()>[];
  bool get cancelled => _cancelled;
  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final c in _callbacks) {
      c();
    }
  }

  void _onCancel(void Function() f) => _callbacks.add(f);

  /// Chama [f] ao cancelar (já cancelado: logo). Para os outros clientes (o compatível com a OpenAI).
  void onCancel(void Function() f) {
    if (_cancelled) {
      f();
      return;
    }
    _callbacks.add(f);
  }
}

class ClaudeClient {
  ClaudeClient({required this.apiKey, this.baseUrl = 'https://api.anthropic.com'});

  final String apiKey;
  final String baseUrl;

  Uri get _messagesUri => Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}/v1/messages');

  HttpClient _newClient() => HttpClient()
    ..connectionTimeout = const Duration(seconds: 20)
    ..idleTimeout = const Duration(seconds: 30);

  Future<HttpClientResponse> _post(HttpClient http, Map<String, Object?> body,
      List<String> betas, CancelToken? cancel) async {
    final req = await http.postUrl(_messagesUri);
    req.headers
      ..set('content-type', 'application/json')
      ..set('x-api-key', apiKey)
      ..set('anthropic-version', anthropicVersion);
    if (betas.isNotEmpty) req.headers.set('anthropic-beta', betas.join(','));
    cancel?._onCancel(() => req.abort(ClaudeCancelled()));
    req.add(utf8.encode(jsonEncode(body)));
    return req.close();
  }

  static Future<ClaudeApiError> _error(HttpClientResponse res) async {
    final text = await res.transform(utf8.decoder).join();
    try {
      final j = jsonDecode(text) as Map<String, Object?>;
      final e = j['error'] as Map<String, Object?>?;
      return ClaudeApiError(res.statusCode, e?['type'] as String? ?? 'erro',
          e?['message'] as String? ?? text);
    } catch (_) {
      return ClaudeApiError(res.statusCode, 'erro', text.length > 300 ? text.substring(0, 300) : text);
    }
  }

  /// Pedido simples (sem streaming): usado para agentes externos e testes.
  Future<Map<String, Object?>> create(Map<String, Object?> body, {List<String> betas = const []}) async {
    final http = _newClient();
    try {
      final res = await _post(http, body, betas, null);
      if (res.statusCode != 200) throw await _error(res);
      return jsonDecode(await res.transform(utf8.decoder).join()) as Map<String, Object?>;
    } on SocketException catch (e) {
      throw ClaudeApiError(0, 'rede', e.message);
    } finally {
      http.close(force: true);
    }
  }

  /// Pedido com streaming. Volta a tentar (até 2 vezes) em erros temporários
  /// antes de começar a receber a resposta.
  Future<ClaudeTurn> stream(
    Map<String, Object?> body, {
    List<String> betas = const [],
    ClaudeListener? listener,
    CancelToken? cancel,
  }) async {
    final payload = {...body, 'stream': true};
    for (var attempt = 0;; attempt++) {
      final http = _newClient();
      try {
        final res = await _post(http, payload, betas, cancel);
        if (res.statusCode != 200) {
          final err = await _error(res);
          if (err.retryable && attempt < 2 && !(cancel?.cancelled ?? false)) {
            final wait = int.tryParse(res.headers.value('retry-after') ?? '') ?? (2 << attempt);
            await Future<void>.delayed(Duration(seconds: wait.clamp(1, 30)));
            continue;
          }
          throw err;
        }
        return await _readSse(res, listener, cancel);
      } on ClaudeCancelled {
        rethrow;
      } on SocketException catch (e) {
        if (cancel?.cancelled ?? false) throw ClaudeCancelled();
        if (attempt < 2) {
          await Future<void>.delayed(Duration(seconds: 2 << attempt));
          continue;
        }
        throw ClaudeApiError(0, 'rede', e.message);
      } on HttpException catch (e) {
        if (cancel?.cancelled ?? false) throw ClaudeCancelled();
        throw ClaudeApiError(0, 'rede', e.message);
      } finally {
        http.close(force: true);
      }
    }
  }

  Future<ClaudeTurn> _readSse(HttpClientResponse res, ClaudeListener? l, CancelToken? cancel) async {
    final turn = ClaudeTurn();
    final partial = <int, StringBuffer>{};
    String? event;
    final data = StringBuffer();

    void dispatch() {
      if (data.isEmpty) return;
      final j = jsonDecode(data.toString()) as Map<String, Object?>;
      data.clear();
      final type = j['type'] as String? ?? event;
      switch (type) {
        case 'message_start':
          final m = j['message'] as Map<String, Object?>;
          turn.model = m['model'] as String? ?? '';
          turn.usage._read(m['usage'] as Map<String, Object?>?);
        case 'content_block_start':
          final i = (j['index'] as num).toInt();
          final b = Map<String, Object?>.from(j['content_block'] as Map);
          while (turn.content.length <= i) {
            turn.content.add(<String, Object?>{});
          }
          turn.content[i] = b;
          if (b['type'] == 'tool_use') {
            partial[i] = StringBuffer();
            l?.onToolStart(b['name'] as String? ?? '');
          } else if (b['type'] == 'fallback') {
            final from = (b['from'] as Map?)?['model'] ?? '?';
            final to = (b['to'] as Map?)?['model'] ?? '?';
            l?.onFallback('$from', '$to');
          }
        case 'content_block_delta':
          final i = (j['index'] as num).toInt();
          final b = turn.content[i];
          final d = j['delta'] as Map<String, Object?>;
          switch (d['type']) {
            case 'text_delta':
              final t = d['text'] as String? ?? '';
              b['text'] = '${b['text'] ?? ''}$t';
              l?.onText(t);
            case 'thinking_delta':
              final t = d['thinking'] as String? ?? '';
              b['thinking'] = '${b['thinking'] ?? ''}$t';
              l?.onThinking(t);
            case 'signature_delta':
              b['signature'] = d['signature'];
            case 'input_json_delta':
              partial[i]?.write(d['partial_json'] as String? ?? '');
          }
        case 'content_block_stop':
          final i = (j['index'] as num).toInt();
          final buf = partial.remove(i);
          if (buf != null) {
            final s = buf.toString();
            try {
              final v = s.trim().isEmpty ? <String, Object?>{} : jsonDecode(s);
              if (v is Map) {
                turn.content[i]['input'] = Map<String, Object?>.from(v);
              } else {
                turn.content[i]['input'] = <String, Object?>{};
                turn.content[i]['_invalid_json'] = s;
              }
            } catch (_) {
              turn.content[i]['input'] = <String, Object?>{};
              turn.content[i]['_invalid_json'] = s;
            }
          }
        case 'message_delta':
          final d = j['delta'] as Map<String, Object?>?;
          if (d?['stop_reason'] != null) turn.stopReason = d!['stop_reason'] as String;
          if (d?['stop_details'] is Map) {
            turn.stopDetails = Map<String, Object?>.from(d!['stop_details'] as Map);
          }
          turn.usage._read(j['usage'] as Map<String, Object?>?);
        case 'error':
          final e = j['error'] as Map<String, Object?>?;
          final t = e?['type'] as String? ?? 'erro';
          throw ClaudeApiError(t == 'overloaded_error' ? 529 : 500, t, e?['message'] as String? ?? '');
      }
    }

    await for (final line in res.transform(const Utf8Decoder(allowMalformed: true)).transform(const LineSplitter())) {
      if (cancel?.cancelled ?? false) throw ClaudeCancelled();
      if (line.isEmpty) {
        dispatch();
        event = null;
      } else if (line.startsWith('event:')) {
        event = line.substring(6).trim();
      } else if (line.startsWith('data:')) {
        if (data.isNotEmpty) data.write('\n');
        data.write(line.substring(5).trimLeft());
      }
    }
    dispatch();
    if (cancel?.cancelled ?? false) throw ClaudeCancelled();
    return turn;
  }
}

/// Blocos da resposta para voltar a enviar no histórico (sem alterar nada):
/// depois de um recurso a outro modelo a meio da resposta, os blocos que não
/// são texto antes do último bloco `fallback` ficam de fora; o bloco
/// `fallback` fica no seu lugar.
List<Map<String, Object?>> echoBlocks(List<Map<String, Object?>> content) {
  var lastFallback = -1;
  for (var i = 0; i < content.length; i++) {
    if (content[i]['type'] == 'fallback') lastFallback = i;
  }
  final out = <Map<String, Object?>>[];
  for (var i = 0; i < content.length; i++) {
    final b = content[i];
    if (b.isEmpty) continue;
    if (i < lastFallback && b['type'] != 'text' && b['type'] != 'fallback') continue;
    out.add({
      for (final e in b.entries)
        if (!e.key.startsWith('_')) e.key: e.value,
    });
  }
  return out;
}

/// Os pedidos de ferramenta a executar (só os que vêm depois do último `fallback`).
List<Map<String, Object?>> toolUses(List<Map<String, Object?>> content) {
  var lastFallback = -1;
  for (var i = 0; i < content.length; i++) {
    if (content[i]['type'] == 'fallback') lastFallback = i;
  }
  return [
    for (var i = lastFallback + 1; i < content.length; i++)
      if (content[i]['type'] == 'tool_use') content[i],
  ];
}
