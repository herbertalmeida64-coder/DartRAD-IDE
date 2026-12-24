// Ligação a outros agentes, nos dois sentidos:
//  - para fora: o assistente pergunta a agentes externos (consultar_agente);
//  - para dentro: API local (só 127.0.0.1, com token) para outros agentes
//    usarem o DartRAD: MCP (Streamable HTTP, respostas JSON) e REST simples.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../ide/controller.dart';
import 'anthropic_client.dart';
import 'assistant.dart';
import 'assistant_settings.dart';
import 'secret_store.dart';

// -----------------------------------------------------------------------------
// Para fora
// -----------------------------------------------------------------------------

Future<String> consultExternalAgent(ExternalAgent a, String question) async {
  final key = await SecretStore.unprotect(a.keyEnc);
  if (a.kind == 'anthropic') {
    if (key == null) return 'O agente ${a.name} não tem chave de API configurada.';
    final client = ClaudeClient(apiKey: key, baseUrl: a.url.isEmpty ? 'https://api.anthropic.com' : a.url);
    final r = await client.create({
      'model': a.model,
      'max_tokens': 16000,
      if (a.description.isNotEmpty) 'system': a.description,
      'messages': [
        {'role': 'user', 'content': question},
      ],
    });
    if (r['stop_reason'] == 'refusal') return 'O agente ${a.name} recusou a pergunta.';
    return [
      for (final b in (r['content'] as List? ?? const []))
        if (b is Map && b['type'] == 'text') b['text'],
    ].join('\n').trim();
  }
  // Webhook genérico: POST {"pergunta", "origem"} → {"resposta"} (ou texto simples).
  final http = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final req = await http.postUrl(Uri.parse(a.url));
    req.headers.set('content-type', 'application/json');
    if (key != null && key.isNotEmpty) req.headers.set('authorization', 'Bearer $key');
    req.add(utf8.encode(jsonEncode({'pergunta': question, 'origem': 'DartRAD Studio'})));
    final res = await req.close().timeout(const Duration(minutes: 5));
    final text = await res.transform(utf8.decoder).join();
    if (res.statusCode >= 300) return 'O agente ${a.name} respondeu com erro ${res.statusCode}: $text';
    try {
      final j = jsonDecode(text);
      if (j is Map && j['resposta'] != null) return '${j['resposta']}';
      if (j is Map && j['answer'] != null) return '${j['answer']}';
    } catch (_) {}
    return text;
  } finally {
    http.close(force: true);
  }
}

void connectOutbound(Assistant assistant) {
  assistant.consultAgent = (name, question) async {
    final a = assistant.settings.agents.where((x) => x.name == name).firstOrNull;
    if (a == null) return 'Não há nenhum agente chamado "$name".';
    assistant.ctl.log('Assistente → agente $name', MsgKind.cmd);
    try {
      return await consultExternalAgent(a, question);
    } catch (e) {
      return 'Falhou a ligação ao agente $name: $e';
    }
  };
}

/// O assistente e a API local, criados uma vez no arranque.
class AssistantServices {
  AssistantServices(this.assistant) : server = LocalAgentServer(assistant) {
    connectOutbound(assistant);
  }

  final Assistant assistant;
  final LocalAgentServer server;

  AssistantSettings get settings => assistant.settings;

  /// Liga ou desliga a API local conforme as definições.
  Future<String?> applyServer() async {
    try {
      if (settings.serverEnabled) {
        await server.start(settings.serverPort, await settings.serverToken());
      } else {
        await server.stop();
      }
      return null;
    } catch (e) {
      settings.serverEnabled = false;
      settings.save();
      final msg = 'Não foi possível ligar a API local na porta ${settings.serverPort}: $e';
      assistant.ctl.log(msg, MsgKind.error);
      return msg;
    }
  }
}

// -----------------------------------------------------------------------------
// Para dentro: API local
// -----------------------------------------------------------------------------

class LocalAgentServer {
  LocalAgentServer(this.assistant);

  final Assistant assistant;
  HttpServer? _server;
  String _token = '';

  bool get running => _server != null;
  int? get port => _server?.port;
  StudioController get ctl => assistant.ctl;

  static const _protocols = ['2025-06-18', '2025-03-26', '2024-11-05'];

  Future<void> start(int port, String token) async {
    await stop();
    _token = token;
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    _server!.listen(_handle, onError: (_) {});
    ctl.log('API local do DartRAD ligada em http://127.0.0.1:${_server!.port} (MCP em /mcp).', MsgKind.success);
  }

  Future<void> stop() async {
    final s = _server;
    _server = null;
    if (s != null) {
      await s.close(force: true);
      ctl.log('API local do DartRAD desligada.');
    }
  }

  static bool _sameToken(String a, String b) {
    if (a.length != b.length) return false;
    var r = 0;
    for (var i = 0; i < a.length; i++) {
      r |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return r == 0;
  }

  Future<void> _json(HttpRequest req, int status, Object? body) async {
    req.response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..add(utf8.encode(jsonEncode(body)));
    await req.response.close();
  }

  Future<void> _handle(HttpRequest req) async {
    try {
      // Só páginas locais (proteção contra DNS rebinding) e só com o token.
      final origin = req.headers.value('origin');
      if (origin != null &&
          !RegExp(r'^https?://(127\.0\.0\.1|localhost)(:\d+)?$').hasMatch(origin)) {
        return await _json(req, 403, {'erro': 'origem não permitida'});
      }
      final auth = req.headers.value('authorization') ?? '';
      if (!auth.startsWith('Bearer ') || !_sameToken(auth.substring(7).trim(), _token)) {
        return await _json(req, 401, {'erro': 'token em falta ou errado (Authorization: Bearer <token>)'});
      }
      final path = req.uri.path;
      if (path == '/mcp') return await _mcp(req);
      if (path == '/api' && req.method == 'GET') {
        return await _json(req, 200, {
          'nome': 'DartRAD Studio',
          'mcp': '/mcp',
          'endpoints': {
            'GET /api/estado': 'resumo do projeto aberto (texto)',
            'POST /api/assistente': '{"mensagem": "..."} → {"resposta": "..."}',
            'POST /api/ferramentas/<nome>': 'corre uma ferramenta do assistente com o JSON do corpo',
          },
          'ferramentas': [for (final t in _toolDefs()) t['name']],
        });
      }
      if (path == '/api/estado' && req.method == 'GET') {
        req.response
          ..headers.contentType = ContentType.text
          ..write(assistant.tools.overviewText(null, true)); // só no PC: o caminho verdadeiro
        return await req.response.close();
      }
      if (path == '/api/assistente' && req.method == 'POST') {
        final body = await _readJson(req);
        final msg = body is Map ? body['mensagem'] as String? : null;
        if (msg == null || msg.trim().isEmpty) return await _json(req, 400, {'erro': 'falta "mensagem"'});
        if (assistant.busy) return await _json(req, 409, {'erro': 'o assistente está ocupado'});
        ctl.log('API local: mensagem para o assistente', MsgKind.cmd);
        final r = await assistant.send(msg, origin: 'agente externo');
        return await _json(req, 200, {'resposta': r ?? '', 'erro': r == null ? 'não correu (falta a chave?)' : null});
      }
      if (path.startsWith('/api/ferramentas/') && req.method == 'POST') {
        final name = path.substring('/api/ferramentas/'.length);
        final body = await _readJson(req);
        ctl.log('API local: ferramenta $name', MsgKind.cmd);
        final r = await assistant.tools
            .run(name, body is Map ? Map<String, Object?>.from(body) : {}, origin: 'agente externo');
        return await _json(req, 200, {'resultado': r.text, 'erro': r.error});
      }
      return await _json(req, 404, {'erro': 'não existe: ${req.method} $path (ver GET /api)'});
    } catch (e) {
      try {
        await _json(req, 500, {'erro': '$e'});
      } catch (_) {}
    }
  }

  static Future<Object?> _readJson(HttpRequest req) async {
    final text = await utf8.decoder.bind(req).join();
    if (text.trim().isEmpty) return <String, Object?>{};
    return jsonDecode(text);
  }

  List<Map<String, Object?>> _toolDefs() => [
        ...assistant.tools
            .definitions(edits: assistant.settings.allowEdits, eager: false)
            .where((t) => t['name'] != 'consultar_agente'),
        {
          'name': 'perguntar_assistente',
          'description': 'Envia uma mensagem ao assistente Claude do DartRAD (que vê e altera o projeto '
              'aberto) e devolve a resposta dele.',
          'input_schema': {
            'type': 'object',
            'properties': {
              'mensagem': {'type': 'string', 'description': 'O pedido ou a pergunta.'},
            },
            'required': ['mensagem'],
          },
        },
      ];

  // ---- MCP (Streamable HTTP, só respostas JSON) -------------------------------

  Future<void> _mcp(HttpRequest req) async {
    if (req.method != 'POST') {
      req.response
        ..statusCode = HttpStatus.methodNotAllowed
        ..headers.set('allow', 'POST');
      return await req.response.close();
    }
    final body = await _readJson(req);
    final batch = body is List;
    final msgs = batch ? body : [body];
    final out = <Map<String, Object?>>[];
    for (final m in msgs) {
      if (m is! Map) continue;
      final r = await _rpc(Map<String, Object?>.from(m));
      if (r != null) out.add(r);
    }
    if (out.isEmpty) {
      req.response.statusCode = HttpStatus.accepted;
      return await req.response.close();
    }
    return await _json(req, 200, batch ? out : out.first);
  }

  Future<Map<String, Object?>?> _rpc(Map<String, Object?> m) async {
    final id = m['id'];
    final method = m['method'] as String? ?? '';
    final params = m['params'] is Map ? Map<String, Object?>.from(m['params'] as Map) : <String, Object?>{};
    if (id == null) return null; // notificação (ex.: notifications/initialized)
    Map<String, Object?> ok(Object? result) => {'jsonrpc': '2.0', 'id': id, 'result': result};
    Map<String, Object?> err(int code, String msg) =>
        {'jsonrpc': '2.0', 'id': id, 'error': {'code': code, 'message': msg}};
    switch (method) {
      case 'initialize':
        final asked = params['protocolVersion'] as String?;
        return ok({
          'protocolVersion': _protocols.contains(asked) ? asked : _protocols.first,
          'capabilities': {
            'tools': {'listChanged': false},
          },
          'serverInfo': {'name': 'dartrad-studio', 'version': '0.4.0'},
          'instructions': 'Ferramentas para ler e alterar o projeto aberto no DartRAD IDE '
              '(IDE ao estilo Delphi para Flutter). Começa por ver_projeto. '
              'perguntar_assistente passa o pedido ao assistente Claude integrado.',
        });
      case 'ping':
        return ok({});
      case 'tools/list':
        return ok({
          'tools': [
            for (final t in _toolDefs())
              {'name': t['name'], 'description': t['description'], 'inputSchema': t['input_schema']},
          ],
        });
      case 'tools/call':
        final name = params['name'] as String? ?? '';
        final args = params['arguments'] is Map
            ? Map<String, Object?>.from(params['arguments'] as Map)
            : <String, Object?>{};
        ctl.log('MCP: $name', MsgKind.cmd);
        if (name == 'perguntar_assistente') {
          if (assistant.busy) {
            return ok({
              'content': [
                {'type': 'text', 'text': 'O assistente está ocupado; tenta daqui a pouco.'},
              ],
              'isError': true,
            });
          }
          final r = await assistant.send(args['mensagem'] as String? ?? '', origin: 'agente externo (MCP)');
          return ok({
            'content': [
              {'type': 'text', 'text': r ?? 'O assistente não correu (falta a chave da API?).'},
            ],
            'isError': r == null,
          });
        }
        if (!_toolDefs().any((t) => t['name'] == name)) return err(-32602, 'Ferramenta desconhecida: $name');
        final r = await assistant.tools.run(name, args, origin: 'agente externo (MCP)');
        return ok({
          'content': [
            {'type': 'text', 'text': r.text},
          ],
          'isError': r.error,
        });
      default:
        return err(-32601, 'Método não suportado: $method');
    }
  }
}
