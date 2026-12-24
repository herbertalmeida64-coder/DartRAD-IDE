// O contexto do servidor local e o aviso de que o pedido não cabe (m5-ide-1-3-69). O Ollama, com o contexto a 4096,
// descartava o pedido de sistema em silêncio («context shift») quando o pedido do formulário mais o max_tokens o
// passava, e a resposta saía sem o catálogo. Aqui lê-se o contexto do /api/ps (o modelo carregado) ou do /api/show
// (o num_ctx configurado) e avisa-se, em português e em inglês; o aviso não impede de gerar.
//
// Só se fala com o próprio PC (loopback), sem redirecionamentos, com tempos curtos e um teto no tamanho da resposta;
// qualquer falha dá null (sem aviso): é uma ajuda, nunca um obstáculo.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../l10n/ide_l10n.dart';
import 'providers.dart';

const _connectTimeout = Duration(milliseconds: 1500);
const _requestTimeout = Duration(seconds: 2);
const _maxResponseBytes = 1 << 20;

/// Os tokens que [chars] caracteres dão, por baixo: 1 por cada 3 (português e JSON dão menos caracteres por token
/// do que o inglês), arredondado para cima.
int estimateTokens(int chars) => (chars + 2) ~/ 3;

/// O contexto do modelo [model] carregado, do corpo do /api/ps (`models[].context_length`), ou null.
int? ollamaLoadedContext(String body, String model) {
  final Object? j;
  try {
    j = jsonDecode(body);
  } on FormatException {
    return null;
  }
  final models = j is Map ? j['models'] : null;
  if (models is! List) return null;
  final wanted = {model, if (!model.contains(':')) '$model:latest'};
  for (final m in models) {
    if (m is! Map) continue;
    if (!wanted.contains(m['name']) && !wanted.contains(m['model'])) continue;
    final c = m['context_length'];
    if (c is int && c > 0) return c;
  }
  return null;
}

/// O `num_ctx` configurado, do corpo do /api/show (`parameters`, texto com uma linha por parâmetro), ou null. O
/// contexto MÁXIMO do modelo (`model_info`) não serve: não é o que o servidor usa.
int? ollamaConfiguredContext(String body) {
  final Object? j;
  try {
    j = jsonDecode(body);
  } on FormatException {
    return null;
  }
  final params = j is Map ? j['parameters'] : null;
  if (params is! String) return null;
  final m = RegExp(r'^\s*num_ctx\s+(\d+)\s*$', multiLine: true).firstMatch(params);
  final n = m == null ? null : int.tryParse(m.group(1)!);
  return n != null && n > 0 ? n : null;
}

/// O aviso, ou null se o pedido ([requestChars] caracteres) mais a resposta ([maxTokens]) cabe em [contextTokens]
/// (ou se o contexto não se sabe).
String? serverContextWarning({required int? contextTokens, required int requestChars, required int maxTokens}) {
  if (contextTokens == null || contextTokens <= 0) return null;
  final request = estimateTokens(requestChars);
  if (request + maxTokens <= contextTokens) return null;
  return trf(
    'O contexto do servidor ({0} tokens) é menor do que o pedido (cerca de {1} tokens) mais a resposta (até {2}): '
    'o servidor pode descartar o início do pedido e a resposta sai sem o catálogo. Aumente o num_ctx no Ollama '
    '(por exemplo, 32768) ou use um modelo com mais contexto.',
    [contextTokens, request, maxTokens],
  );
}

/// O contexto que o servidor Ollama em [baseUrl] usa para [model]: o /api/ps e, se o modelo ainda não está carregado,
/// o /api/show. null se o endereço não é o próprio PC, se o servidor não responde ou não é um Ollama.
Future<int?> readOllamaContext(String baseUrl, String model) async {
  if (!isLocalUrl(baseUrl)) return null;
  final u = Uri.tryParse(baseUrl.trim());
  if (u == null) return null;
  final origin = Uri(scheme: u.scheme, host: u.host, port: u.hasPort ? u.port : null);
  final ps = await _fetch(origin.resolve('/api/ps'), null);
  final loaded = ps == null ? null : ollamaLoadedContext(ps, model);
  if (loaded != null) return loaded;
  final show = await _fetch(origin.resolve('/api/show'), jsonEncode({'model': model}));
  return show == null ? null : ollamaConfiguredContext(show);
}

/// Os nomes dos modelos instalados no Ollama em [baseUrl] (/api/tags), ou null se o endereço não é o próprio PC, se
/// o servidor não responde ou não é um Ollama (lala-ide-1-4-5: o estado do painel do LaLa). No máximo 200 nomes, cada
/// um limitado a 100 caracteres.
Future<List<String>?> readOllamaModels(String baseUrl) async {
  if (!isLocalUrl(baseUrl)) return null;
  final u = Uri.tryParse(baseUrl.trim());
  if (u == null) return null;
  final origin = Uri(scheme: u.scheme, host: u.host, port: u.hasPort ? u.port : null);
  final body = await _fetch(origin.resolve('/api/tags'), null);
  if (body == null) return null;
  final Object? j;
  try {
    j = jsonDecode(body);
  } on FormatException {
    return null;
  }
  final models = j is Map ? j['models'] : null;
  if (models is! List) return null;
  return [
    for (final m in models.take(200))
      if (m is Map && m['name'] is String && (m['name'] as String).isNotEmpty)
        (m['name'] as String).length > 100 ? (m['name'] as String).substring(0, 100) : m['name'] as String,
  ];
}

/// O cliente HTTP da consulta: sempre direto, sem proxy (o servidor está no próprio PC; um HTTP_PROXY do ambiente
/// que não excluísse o loopback levava o pedido ao proxy). É o mesmo que o cliente do chat faz para o PC.
HttpClient contextProbeClient() => HttpClient()
  ..connectionTimeout = _connectTimeout
  ..findProxy = (_) => 'DIRECT';

/// GET (ou POST, com [postBody]) e o corpo em texto, ou null em qualquer falha.
Future<String?> _fetch(Uri url, String? postBody) async {
  final http = contextProbeClient();
  try {
    return await (() async {
      final req = await (postBody == null ? http.getUrl(url) : http.postUrl(url));
      req.followRedirects = false;
      if (postBody != null) {
        req.headers.contentType = ContentType.json;
        req.write(postBody);
      }
      final res = await req.close();
      if (res.statusCode != 200) {
        await res.drain<void>();
        return null;
      }
      final bytes = <int>[];
      await for (final chunk in res) {
        bytes.addAll(chunk);
        if (bytes.length > _maxResponseBytes) return null;
      }
      return utf8.decode(bytes, allowMalformed: true);
    })().timeout(_requestTimeout);
  } on Object {
    return null;
  } finally {
    http.close(force: true);
  }
}
