// Cliente dos fornecedores compatíveis com a API de chat da OpenAI (m5-ide-1-2-8): ChatGPT, DeepSeek,
// Gemini, Mistral, Groq, OpenRouter, e o Ollama e o LM Studio locais. POST {baseUrl}/chat/completions,
// com o Authorization: Bearer, as tools no formato da OpenAI e o streaming SSE (`data: {…}`, até ao
// `data: [DONE]`; as linhas `: …` são comentários e ignoram-se).
//
// Segurança: o URL base só pode ser https, ou http no próprio PC (ver baseUrlProblem); não se seguem
// redirecionamentos; há limites de tempo (ligar, inatividade e total) e de tamanho (a resposta e os
// argumentos de cada ferramenta); a chave nunca aparece num erro (tira-se do texto que o servidor
// devolver).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../l10n/ide_l10n.dart';
import 'anthropic_client.dart' show CancelToken;
import 'providers.dart';
import 'secret_store.dart';

/// Uma chamada de ferramenta pedida pelo modelo. [arguments] é o texto JSON tal como veio.
class CompatToolCall {
  CompatToolCall(this.id, this.name, this.arguments);
  String id;
  String name;
  String arguments;
}

/// Uma resposta completa do modelo.
class CompatTurn {
  String text = '';
  final List<CompatToolCall> toolCalls = [];
  String? finishReason;

  /// O raciocínio que alguns devolvem (o DeepSeek pede-o de volta nos pedidos seguintes, com tools).
  String? reasoning;

  /// Para juntar os pedaços das tool_calls em streaming: a chamada mais recente de cada index.
  final Map<int, CompatToolCall> _byIndex = {};

  /// A mensagem do assistente como volta no histórico (o texto vazio vai como '', não null: muitos
  /// fornecedores recusam um content null sem tool_calls).
  Map<String, Object?> assistantMessage() => {
        'role': 'assistant',
        'content': text,
        if (toolCalls.isNotEmpty)
          'tool_calls': [
            for (final c in toolCalls)
              {
                'id': c.id,
                'type': 'function',
                'function': {'name': c.name, 'arguments': c.arguments},
              },
          ],
        if (reasoning != null) 'reasoning_content': reasoning,
      };
}

class CompatApiError implements Exception {
  CompatApiError(this.status, this.message);
  final int status;

  /// Já sem a chave e cortado.
  final String message;

  bool get retryable => status == 429 || status >= 500 || status == 0;

  /// O servidor recusou o `response_format` (esquema ou json): um 400/422 que o nomeia. É o que deixa
  /// o formulário a partir de descrição recuar de esquema para json e para texto; qualquer outro erro
  /// segue como está.
  bool get rejectsFormat =>
      (status == 400 || status == 422) &&
      RegExp(r'response_format|json[ _-]?schema|json[ _-]?object|structured output', caseSensitive: false).hasMatch(message);

  /// O servidor recusou o `reasoning_effort` (m5-ide-1-3-68): um 400/422 que o nomeia. O pedido repete-se sem ele.
  bool get rejectsReasoning =>
      (status == 400 || status == 422) && RegExp(r'reasoning[ _-]?effort', caseSensitive: false).hasMatch(message);

  String get friendly => switch (status) {
        400 => trf('O fornecedor recusou o pedido (400): {0}', [message]),
        401 => tr('Chave de API inválida ou revogada (401).'),
        403 => tr('A chave não tem permissão para este modelo (403).'),
        404 => trf('Modelo ou endereço não encontrado (404): {0}', [message]),
        429 => tr('Limite de pedidos atingido (429). Espera um pouco e tenta de novo.'),
        0 => trf('Sem ligação ao fornecedor: {0}', [tr(message)]),
        _ => trf('Erro do fornecedor ({0}): {1}', [status, message]),
      };

  @override
  String toString() => friendly;
}

class CompatCancelled implements Exception {}

/// O pedido passou do tempo total (abortado por dentro; vira um [CompatApiError]).
class _Expired implements Exception {}

/// O maior index de tool_call que se aceita (um servidor hostil não faz alocar sem fim).
const maxToolCalls = 128;

/// As definições das ferramentas do assistente (o formato da Anthropic: name, description e
/// input_schema) no formato da OpenAI (type function, com o mesmo JSON Schema em parameters).
List<Map<String, Object?>> toOpenAiTools(List<Map<String, Object?>> defs) => [
      for (final d in defs)
        {
          'type': 'function',
          'function': {
            'name': d['name'],
            'description': d['description'] ?? '',
            'parameters': d['input_schema'] ?? const {'type': 'object'},
          },
        },
    ];

/// «Testar a ligação» de um fornecedor compatível: se liga, se as ferramentas funcionam e os
/// modelos que ele tem (GET /models). A chave é a do [CompatProvider.keyEnc] do próprio [p] (um
/// rascunho do editor pode trazê-la cifrada sem estar gravada). Antes de mandar seja o que for:
/// o URL base tem de servir e, fora do PC, a confirmação do 1.º uso tem de estar dada para este URL
/// (a chave não vai para um host novo sem aviso). Só manda um «OK» e uma ferramenta de teste: nada
/// do projeto.
Future<({bool ok, bool toolsOk, List<String> models, String? error})> testCompatProvider(CompatProvider p) async {
  ({bool ok, bool toolsOk, List<String> models, String? error}) fail(String? why, [List<String> models = const []]) =>
      (ok: false, toolsOk: false, models: models, error: why);
  final problem = p.problem;
  if (problem != null) return fail(tr(problem));
  if (p.needsConfirmation) {
    return fail(trf('Confirma primeiro que o código e as descrições podem sair deste PC para {0}.', [hostOf(p.baseUrl)]));
  }
  final key = await SecretStore.unprotect(p.keyEnc);
  if (p.presetInfo.keyRequired && (key == null || key.isEmpty)) return fail(tr('Falta a chave.'));
  final OpenAiCompatClient client;
  try {
    client = OpenAiCompatClient(baseUrl: p.baseUrl, apiKey: key, model: p.model, preset: p.presetInfo);
  } on ArgumentError catch (e) {
    return fail('${e.message}');
  }
  var models = const <String>[];
  try {
    models = await client.models();
  } on CompatApiError catch (e) {
    if (e.status == 401 || e.status == 403 || e.status == 0) return fail(e.friendly);
    // Sem a lista de modelos (alguns não a têm): o pedido de teste diz o resto.
  }
  const ping = [
    {'role': 'user', 'content': 'Responde só: OK'},
  ];
  final tool = toOpenAiTools([
    {
      'name': 'teste',
      'description': 'Não a chames: só serve para ver se as ferramentas são aceites.',
      'input_schema': {'type': 'object', 'properties': <String, Object?>{}},
    },
  ]);
  try {
    await client.complete(messages: ping, tools: tool, maxTokens: 16);
    return (ok: true, toolsOk: true, models: models, error: null);
  } on CompatApiError catch (e) {
    if (e.status != 400) return fail(e.friendly, models);
  }
  try {
    await client.complete(messages: ping, maxTokens: 16);
    return (ok: true, toolsOk: false, models: models, error: null);
  } on CompatApiError catch (e) {
    return fail(e.friendly, models);
  }
}

// Os formatos comuns de um segredo num texto de erro (todos com repetições limitadas: sem ReDoS):
// «Bearer …»/«Basic …», cabeçalhos e campos de chave («x-api-key: …», «api_key=…»), e as chaves dos
// fornecedores (sk-…, gsk_…, xai-…, AIza…, ghp_…), inteiras ou já truncadas pelo servidor («sk-…abcd»).
final _tokenPatterns = <(RegExp, String Function(Match))>[
  (
    RegExp(r'''(x-api-key|api[-_ ]?key|authorization|token|secret)["']?\s{0,3}[:=]\s{0,3}["']?(?:(?:Bearer|Basic)\s+)?[^\s"',;]{4,512}''',
        caseSensitive: false),
    (m) => '${m[1]}: ***',
  ),
  (
    RegExp(r'\b(sk|pk|rk|gsk|xai|ghp|gho|ghs|github_pat|glpat|pplx|r8)[-_][A-Za-z0-9_-]{0,200}(\.{2,}|…|\*{2,})?[A-Za-z0-9_-]{2,200}'),
    (_) => '***',
  ),
  (RegExp(r'\b(Bearer|Basic)\s+[A-Za-z0-9._~+/=-]{6,512}', caseSensitive: false), (m) => '${m[1]} ***'),
  (RegExp(r'\bAIza[0-9A-Za-z_-]{8,100}'), (_) => '***'),
];

/// As formas em que [key] pode aparecer num texto: ela própria, escapada em JSON, em URL, e (se for longa)
/// o início e o fim, que os servidores mostram quando a recusam («sk-proj-…abcd»).
Iterable<String> _keyForms(String key) sync* {
  yield key;
  final json = jsonEncode(key);
  yield json.substring(1, json.length - 1);
  yield Uri.encodeComponent(key);
  yield Uri.encodeQueryComponent(key);
  if (key.length >= 16) {
    yield key.substring(0, 10);
    yield key.substring(key.length - 6);
  }
}

/// [s] sem a [key] (nem as suas formas escapadas ou truncadas) nem os formatos comuns de token, e cortado a
/// 300 caracteres (o que pode ir para um erro ou um registo).
String redactKey(String s, String? key) {
  var t = s.length > 4000 ? s.substring(0, 4000) : s; // o que se trabalha é limitado antes de tudo
  if (key != null && key.length >= 4) {
    for (final f in _keyForms(key).toSet().toList()..sort((a, b) => b.length.compareTo(a.length))) {
      if (f.length >= 4) t = t.replaceAll(f, '***');
    }
  }
  for (final (re, mask) in _tokenPatterns) {
    t = t.replaceAllMapped(re, mask);
  }
  return t.length > 300 ? '${t.substring(0, 300)}…' : t;
}

/// O corpo JSON de um pedido de chat à API compatível com a OpenAI, com as chaves por esta ordem (os testes comparam
/// byte a byte): model, messages, o parâmetro do limite de tokens do preset, stream, e só quando se pedem tools,
/// tool_choice e response_format. Não manda temperatura, pensamento nem num_ctx.
Map<String, Object?> compatChatBody({
  required String model,
  required ProviderPreset preset,
  required List<Map<String, Object?>> messages,
  required int maxTokens,
  required bool stream,
  List<Map<String, Object?>>? tools,
  Map<String, Object?>? responseFormat,
  Map<String, Object?>? extraBody,
}) {
  final withTools = tools != null && tools.isNotEmpty;
  return <String, Object?>{
    'model': model,
    'messages': messages,
    preset.tokenParam: maxTokens,
    'stream': stream,
    if (withTools) 'tools': tools,
    if (withTools && preset.sendsToolChoice) 'tool_choice': 'auto',
    'response_format': ?responseFormat,
    ...?extraBody,
  };
}

class OpenAiCompatClient {
  OpenAiCompatClient({
    required this.baseUrl,
    required this.apiKey,
    required this.model,
    required this.preset,
    this.connect = const Duration(seconds: 20),
    this.idle = const Duration(seconds: 60),
    this.total = const Duration(minutes: 10),
    this.maxBytes = 8 << 20,
    this.maxArgBytes = 1 << 20,
    this.maxErrorBytes = maxErrorBytesDefault,
  }) {
    final problem = baseUrlProblem(baseUrl);
    if (problem != null) throw ArgumentError.value(baseUrl, 'baseUrl', problem);
  }

  final String baseUrl;

  /// null ou vazia: sem o cabeçalho Authorization (o Ollama e o LM Studio locais).
  final String? apiKey;
  final String model;
  final ProviderPreset preset;
  final Duration connect, idle, total;

  /// O tamanho máximo da resposta e dos argumentos de cada ferramenta, em bytes.
  final int maxBytes, maxArgBytes;

  /// Quanto se lê do corpo de uma resposta de erro, em bytes.
  final int maxErrorBytes;
  static const maxErrorBytesDefault = 64 * 1024;

  /// O proxy para [baseUrl]: no próprio PC, 'DIRECT' (o HttpClient leria o HTTP_PROXY do ambiente e
  /// mandaria o pedido em claro, com a chave, a esse proxy); fora, null (o do sistema; o https
  /// protege a chave).
  static String? proxyFor(String baseUrl) => isLocalUrl(baseUrl) ? 'DIRECT' : null;

  Uri _uri(String path) => Uri.parse('${baseUrl.trim().replaceAll(RegExp(r'/+$'), '')}/$path');

  /// Os modelos do fornecedor (GET /models), por ordem alfabética. Uma resposta que não é JSON dá a
  /// lista vazia (alguns não a têm).
  Future<List<String>> models({CancelToken? cancel}) async {
    final body = await _request('GET', 'models', null, cancel);
    final Object? j;
    try {
      j = jsonDecode(body);
    } on FormatException {
      return const [];
    }
    final data = j is Map ? j['data'] : null;
    return [
      if (data is List)
        for (final m in data)
          if (m is Map && m['id'] is String) m['id'] as String,
    ]..sort();
  }

  /// Um pedido de chat. Com [tools] (já no formato da OpenAI), o streaming segue o
  /// [ProviderPreset.streamWithTools]; sem elas, é sempre em streaming. [stream] força um dos dois.
  /// [onText] recebe cada pedaço de texto. [responseFormat] é o `response_format` do pedido
  /// (`json_schema` ou `json_object`), só para quem o pede (o formulário a partir de descrição). [extraBody] são
  /// campos a mais no fim do corpo (o `reasoning_effort` do formulário num modelo local).
  Future<CompatTurn> complete({
    required List<Map<String, Object?>> messages,
    List<Map<String, Object?>>? tools,
    required int maxTokens,
    bool? stream,
    Map<String, Object?>? responseFormat,
    Map<String, Object?>? extraBody,
    void Function(String delta)? onText,
    CancelToken? cancel,
  }) {
    final withTools = tools != null && tools.isNotEmpty;
    final sse = stream ?? (!withTools || preset.streamWithTools);
    final body = compatChatBody(
      model: model,
      preset: preset,
      messages: messages,
      maxTokens: maxTokens,
      stream: sse,
      tools: withTools ? tools : null,
      responseFormat: responseFormat,
      extraBody: extraBody,
    );
    return _complete(body, sse, onText, cancel);
  }

  /// Um pedido com o corpo já montado (por [compatChatBody] ou pelo envelope do formulário), com o mesmo
  /// streaming, tempos e erros de [complete]. O streaming é o que o próprio corpo diz.
  Future<CompatTurn> completeBody(Map<String, Object?> body, {void Function(String delta)? onText, CancelToken? cancel}) =>
      _complete(body, body['stream'] == true, onText, cancel);

  Future<CompatTurn> _complete(
      Map<String, Object?> body, bool sse, void Function(String)? onText, CancelToken? cancel) async {
    if (!sse) return _parseFull(await _request('POST', 'chat/completions', body, cancel));
    final turn = CompatTurn();
    await _request('POST', 'chat/completions', body, cancel, onLine: (l) => _sseLine(l, turn, onText));
    _checkArgs(turn);
    return turn;
  }

  /// Faz o pedido, com até 2 novas tentativas em erros temporários só ANTES de a resposta começar
  /// (depois, uma falha é um erro: repetir duplicaria o texto e os argumentos já recebidos). Passado o
  /// [total], o pedido é abortado (não fica a correr por trás). Sem [onLine], devolve o corpo
  /// inteiro; com ele, passa-lhe cada linha e devolve ''.
  Future<String> _request(String method, String path, Map<String, Object?>? body, CancelToken? cancel,
      {void Function(String line)? onLine}) async {
    final expired = _Expired();
    HttpClientRequest? current;
    var timedOut = false;
    final http = HttpClient()..connectionTimeout = connect;
    final proxy = proxyFor(baseUrl);
    if (proxy != null) http.findProxy = (_) => proxy;
    final deadline = Timer(total, () {
      timedOut = true;
      current?.abort(expired);
      // Com a resposta já a chegar, o abort não chega: fecha-se a ligação.
      http.close(force: true);
    });
    try {
      for (var attempt = 0;; attempt++) {
        if (cancel?.cancelled ?? false) throw CompatCancelled();
        if (timedOut) throw expired;
        final HttpClientResponse res;
        try {
          final req = await http.openUrl(method, _uri(path));
          current = req;
          req.followRedirects = false;
          req.headers.set('accept', onLine == null ? 'application/json' : 'text/event-stream');
          final key = apiKey;
          if (key != null && key.isNotEmpty) req.headers.set('authorization', 'Bearer $key');
          cancel?.onCancel(() => req.abort(CompatCancelled()));
          if (timedOut) req.abort(expired);
          if (body != null) {
            req.headers.contentType = ContentType.json;
            req.add(utf8.encode(jsonEncode(body)));
          }
          res = await req.close();
        } on SocketException {
          if (cancel?.cancelled ?? false) throw CompatCancelled();
          if (attempt < 2 && !timedOut) {
            await Future<void>.delayed(Duration(seconds: 2 << attempt));
            continue;
          }
          rethrow;
        }
        if (res.statusCode != 200) {
          final err = await _error(res);
          if (err.retryable && attempt < 2 && !(cancel?.cancelled ?? false) && !timedOut) {
            final wait = int.tryParse(res.headers.value('retry-after') ?? '') ?? (2 << attempt);
            await Future<void>.delayed(Duration(seconds: wait.clamp(1, 30)));
            continue;
          }
          throw err;
        }
        return await _read(res, onLine, cancel, () => timedOut);
      }
    } on CompatCancelled {
      rethrow;
    } on CompatApiError {
      rethrow;
    } on _Expired {
      throw CompatApiError(0, 'o pedido passou de ${total.inSeconds} s e foi parado');
    } on TimeoutException {
      throw CompatApiError(0, 'sem dados há ${idle.inSeconds} s');
    } on IOException catch (e) {
      if (cancel?.cancelled ?? false) throw CompatCancelled();
      if (timedOut) throw CompatApiError(0, 'o pedido passou de ${total.inSeconds} s e foi parado');
      throw CompatApiError(0, redactKey('$e', apiKey));
    } finally {
      deadline.cancel();
      http.close(force: true);
    }
  }

  Future<String> _read(
      HttpClientResponse res, void Function(String)? onLine, CancelToken? cancel, bool Function() expired) async {
    var bytes = 0;
    final all = StringBuffer();
    final counted = res.timeout(idle).map((chunk) {
      if (expired()) throw _Expired();
      if (cancel?.cancelled ?? false) throw CompatCancelled();
      bytes += chunk.length;
      if (bytes > maxBytes) throw CompatApiError(0, 'a resposta passou de ${maxBytes ~/ 1024} KB e foi parada');
      return chunk;
    });
    final text = const Utf8Decoder(allowMalformed: true).bind(counted);
    try {
      if (onLine == null) {
        await for (final s in text) {
          all.write(s);
        }
        return all.toString();
      }
      await for (final l in const LineSplitter().bind(text)) {
        onLine(l);
      }
      return '';
    } on HttpException {
      if (cancel?.cancelled ?? false) throw CompatCancelled();
      rethrow;
    }
  }

  Future<CompatApiError> _error(HttpClientResponse res) async {
    if (res.statusCode >= 300 && res.statusCode < 400) {
      // Não se lê o corpo (a ligação fecha-se no fim do pedido).
      return CompatApiError(res.statusCode, 'o fornecedor pediu um redirecionamento, que não se segue');
    }
    // Só os primeiros [maxErrorBytes] bytes: um servidor hostil não manda MB para o jsonDecode.
    final bytes = <int>[];
    try {
      await for (final chunk in res.timeout(idle)) {
        bytes.addAll(chunk.length > maxErrorBytes - bytes.length ? chunk.sublist(0, maxErrorBytes - bytes.length) : chunk);
        if (bytes.length >= maxErrorBytes) break;
      }
    } on Object {
      // fica o que chegou
    }
    final text = const Utf8Decoder(allowMalformed: true).convert(bytes);
    var msg = text;
    try {
      final j = jsonDecode(text);
      final e = j is Map ? j['error'] : null;
      if (e is Map && e['message'] is String) msg = e['message'] as String;
      if (e is String) msg = e;
    } on FormatException {
      // fica o texto
    }
    return CompatApiError(res.statusCode, redactKey(msg, apiKey));
  }

  void _sseLine(String line, CompatTurn turn, void Function(String)? onText) {
    if (!line.startsWith('data:')) return; // vazias, `: comentário`, `event:`
    final data = line.substring(5).trim();
    if (data.isEmpty || data == '[DONE]') return;
    final Object? j;
    try {
      j = jsonDecode(data);
    } on FormatException {
      return;
    }
    if (j is! Map) return;
    final err = j['error'];
    if (err is Map) throw CompatApiError(0, redactKey('${err['message'] ?? err}', apiKey));
    final choices = j['choices'];
    if (choices is! List || choices.isEmpty || choices.first is! Map) return;
    final c = choices.first as Map;
    final delta = c['delta'];
    if (delta is Map) {
      final t = delta['content'];
      if (t is String && t.isNotEmpty) {
        turn.text += t;
        onText?.call(t);
      }
      final r = delta['reasoning_content'];
      if (r is String && r.isNotEmpty) turn.reasoning = (turn.reasoning ?? '') + r;
      final calls = delta['tool_calls'];
      if (calls is List) {
        for (final call in calls) {
          if (call is Map) _mergeCall(turn, call);
        }
      }
    }
    final f = c['finish_reason'];
    if (f is String) turn.finishReason = f;
  }

  /// Junta um pedaço de tool_call à chamada a que pertence. O 1.º pedaço de cada chamada traz o id
  /// e o nome; os seguintes, só o index e os argumentos aos bocados.
  ///
  /// Um id novo abre sempre outra chamada, e passa a ser a chamada desse index; um pedaço sem id vai
  /// para a chamada mais recente com o mesmo index. Assim servem os dois casos: o da OpenAI (um index
  /// por chamada) e o do Gemini, que manda o index 0 em todas as chamadas paralelas.
  void _mergeCall(CompatTurn turn, Map call) {
    final index = (call['index'] as num?)?.toInt() ?? 0;
    if (index < 0 || index >= maxToolCalls) {
      throw CompatApiError(0, 'o fornecedor mandou uma chamada de ferramenta inválida (índice $index)');
    }
    final id = call['id'];
    final newId = id is String && id.isNotEmpty ? id : null;
    var t = newId == null ? turn._byIndex[index] : null;
    if (newId != null) {
      for (final c in turn.toolCalls) {
        if (c.id == newId) t = c;
      }
    }
    if (t == null) {
      if (turn.toolCalls.length >= maxToolCalls) {
        throw CompatApiError(0, 'o fornecedor mandou mais de $maxToolCalls chamadas de ferramentas');
      }
      t = CompatToolCall(newId ?? '', '', '');
      turn.toolCalls.add(t);
    }
    turn._byIndex[index] = t;
    final fn = call['function'];
    if (fn is Map) {
      final name = fn['name'];
      if (name is String && name.isNotEmpty) t.name = name;
      final args = fn['arguments'];
      if (args is String) t.arguments += args;
    }
  }

  CompatTurn _parseFull(String body) {
    final turn = CompatTurn();
    final Object? j;
    try {
      j = jsonDecode(body);
    } on FormatException {
      throw CompatApiError(0, 'resposta que não é JSON');
    }
    final choices = j is Map ? j['choices'] : null;
    if (choices is! List || choices.isEmpty || choices.first is! Map) {
      throw CompatApiError(0, 'resposta sem choices');
    }
    final c = choices.first as Map;
    final m = c['message'];
    if (m is Map) {
      final t = m['content'];
      if (t is String) turn.text = t;
      final r = m['reasoning_content'];
      if (r is String) turn.reasoning = r;
      final calls = m['tool_calls'];
      if (calls is List) {
        for (final call in calls) {
          if (call is! Map) continue;
          final fn = call['function'];
          turn.toolCalls.add(CompatToolCall('${call['id'] ?? ''}', fn is Map ? '${fn['name'] ?? ''}' : '',
              fn is Map ? '${fn['arguments'] ?? ''}' : ''));
        }
      }
    }
    final f = c['finish_reason'];
    if (f is String) turn.finishReason = f;
    _checkArgs(turn);
    return turn;
  }

  void _checkArgs(CompatTurn turn) {
    for (final c in turn.toolCalls) {
      if (utf8.encode(c.arguments).length > maxArgBytes) {
        throw CompatApiError(0, 'os argumentos da ferramenta ${c.name} passaram de ${maxArgBytes ~/ 1024} KB');
      }
    }
  }
}
