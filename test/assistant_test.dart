// Testes do assistente contra uma API falsa (sem gastar créditos).
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/agent_bridge.dart';
import 'package:dartrad_studio/assistant/anthropic_client.dart';
import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uma resposta da API falsa: blocos e motivo de paragem, ou um erro HTTP.
class Script {
  Script(this.blocks, this.stop, {this.status = 200, this.stopDetails});
  Script.error(this.status) : blocks = const [], stop = '', stopDetails = null;
  final List<Map<String, Object?>> blocks;
  final String stop;
  final int status;
  final Map<String, Object?>? stopDetails;
}

class FakeClaude {
  late HttpServer server;
  final List<Script> scripts = [];
  final List<Map<String, Object?>> bodies = [];
  final List<HttpHeaders> headers = [];

  String get url => 'http://127.0.0.1:${server.port}';

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(_handle);
  }

  Future<void> _handle(HttpRequest req) async {
    final body = jsonDecode(await utf8.decoder.bind(req).join()) as Map<String, Object?>;
    bodies.add(body);
    headers.add(req.headers);
    final s = scripts.removeAt(0);
    if (s.status != 200) {
      req.response
        ..statusCode = s.status
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({
          'type': 'error',
          'error': {'type': 'authentication_error', 'message': 'invalid x-api-key'},
        }));
      return req.response.close();
    }
    req.response.headers.contentType = ContentType('text', 'event-stream', charset: 'utf-8');
    void ev(Map<String, Object?> e) => req.response.write('event: ${e['type']}\ndata: ${jsonEncode(e)}\n\n');
    ev({
      'type': 'message_start',
      'message': {
        'id': 'msg_1',
        'model': body['model'],
        'usage': {'input_tokens': 1000, 'cache_read_input_tokens': 2000, 'cache_creation_input_tokens': 0, 'output_tokens': 1},
      },
    });
    for (var i = 0; i < s.blocks.length; i++) {
      final b = s.blocks[i];
      switch (b['type']) {
        case 'text':
          ev({'type': 'content_block_start', 'index': i, 'content_block': {'type': 'text', 'text': ''}});
          final t = b['text'] as String;
          final h = t.length ~/ 2;
          ev({'type': 'content_block_delta', 'index': i, 'delta': {'type': 'text_delta', 'text': t.substring(0, h)}});
          ev({'type': 'content_block_delta', 'index': i, 'delta': {'type': 'text_delta', 'text': t.substring(h)}});
        case 'thinking':
          ev({'type': 'content_block_start', 'index': i, 'content_block': {'type': 'thinking', 'thinking': ''}});
          ev({'type': 'content_block_delta', 'index': i, 'delta': {'type': 'thinking_delta', 'thinking': b['thinking']}});
          ev({'type': 'content_block_delta', 'index': i, 'delta': {'type': 'signature_delta', 'signature': 'sig-$i'}});
        case 'tool_use':
          ev({
            'type': 'content_block_start',
            'index': i,
            'content_block': {'type': 'tool_use', 'id': b['id'], 'name': b['name'], 'input': {}},
          });
          final j = b['raw'] as String? ?? jsonEncode(b['input']);
          for (var k = 0; k < j.length; k += 7) {
            ev({
              'type': 'content_block_delta',
              'index': i,
              'delta': {'type': 'input_json_delta', 'partial_json': j.substring(k, k + 7 > j.length ? j.length : k + 7)},
            });
          }
        default:
          ev({'type': 'content_block_start', 'index': i, 'content_block': b});
      }
      ev({'type': 'content_block_stop', 'index': i});
    }
    ev({
      'type': 'message_delta',
      'delta': {'stop_reason': s.stop, 'stop_details': s.stopDetails},
      'usage': {'output_tokens': 500},
    });
    ev({'type': 'message_stop'});
    await req.response.close();
  }
}

Map<String, Object?> tool(String id, String name, Map<String, Object?> input) =>
    {'type': 'tool_use', 'id': id, 'name': name, 'input': input};
Map<String, Object?> text(String t) => {'type': 'text', 'text': t};

late Directory tmp;

Future<(StudioController, Assistant)> setup(FakeClaude api) async {
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  final proj = RadProject(dir: tmp.path, name: 'Teste', forms: ['Form1'], mainForm: 'Form1');
  ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
  final s = AssistantSettings()
    ..provider = 'claude' // estes testes são do motor Claude (o padrão é o Jarvis)
    ..storageFile = File('${tmp.path}${Platform.pathSeparator}assistente.json')
    ..baseUrl = api.url
    ..apiKeyEnc = 'b64:${base64Encode(utf8.encode('chave-teste'))}';
  final a = Assistant(ctl, s);
  return (ctl, a);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Os testes do Flutter trocam o HttpClient por um falso (400); aqui é preciso o real.
  HttpOverrides.global = null;
  late FakeClaude api;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('dartrad_assist');
    api = FakeClaude();
    await api.start();
  });
  tearDown(() async {
    await api.server.close(force: true);
    await tmp.delete(recursive: true);
  });

  test('adicionar_componente conserva a altura do TEdit fora da paleta', () async {
    final (ctl, a) = await setup(api);
    ctl.setProjectM3Metrics(true);
    api.scripts.addAll([
      Script([tool('t1', 'adicionar_componente', {'tipo': 'TEdit', 'nome': 'Campo'})], 'tool_use'),
      Script([text('Feito.')], 'end_turn'),
    ]);
    await a.send('Cria o campo Campo');
    final c = ctl.active!.root.find('Campo')!;
    expect(c.props['Height'], 32);
    expect(c.props['FlutterMetrics'], isNull);
  });

  test('ciclo completo: cria um botão, escreve o OnClick, termina; reverter desfaz', () async {
    final (ctl, a) = await setup(api);
    a.tools.confirmEdit = (a, b) async => true; // escrever código pede sempre o "sim" (m5-ide-1-3-85)
    api.scripts.addAll([
      Script([
        {'type': 'thinking', 'thinking': 'Preciso de um botão.'},
        text('Vou pôr o botão.'),
        tool('t1', 'adicionar_componente', {
          'tipo': 'TButton',
          'nome': 'BtnOk',
          'propriedades': {'Left': 20, 'Top': 24, 'Caption': 'OK', 'Anchors': ['akTop', 'akRight']},
        }),
      ], 'tool_use'),
      Script([
        tool('t2', 'ligar_evento', {
          'componente': 'BtnOk',
          'evento': 'OnClick',
          'corpo': "showMessage('Olá!');\nlabelX.caption = 'ok';",
        }),
      ], 'tool_use'),
      Script([text('Feito: botão **OK** com OnClick.')], 'end_turn'),
    ]);
    final r = await a.send('Põe um botão OK que diga olá');
    expect(r, 'Feito: botão **OK** com OnClick.');

    final d = ctl.active!;
    final b = d.root.find('BtnOk')!;
    expect(b.props['Left'], 20);
    expect(b.props['Caption'], 'OK');
    expect(b.props['Anchors'], ['akTop', 'akRight']);
    expect(d.code.text, contains("  void btnOkClick(TComponent sender) {\n    showMessage('Olá!');\n    labelX.caption = 'ok';\n  }"));
    expect(generateFormBase(d.root), contains('btnOk.onClick = btnOkClick;'));

    // O pedido segue as regras da API
    final h = api.headers.first;
    expect(h.value('x-api-key'), 'chave-teste');
    expect(h.value('anthropic-version'), '2026-10-21');
    expect(h.value('anthropic-beta'), contains('server-side-fallback-2026-07-01'));
    final b1 = api.bodies.first;
    expect(b1['model'], 'claude-opus-5-5');
    expect(b1['stream'], true);
    expect(b1['fallbacks'], 'default');
    expect(b1['cache_control'], {'type': 'ephemeral'});
    expect(b1['thinking'], {'type': 'adaptive', 'display': 'summarized'});
    expect(b1['output_config'], {'effort': 'high'});
    expect((b1['tools'] as List).every((t) => (t as Map)['eager_input_streaming'] == true), isTrue);
    expect(b1.containsKey('temperature'), isFalse);

    // 2.º pedido: o histórico tem a resposta completa (com o raciocínio
    // assinado) e o resultado da ferramenta com o id certo.
    final msgs2 = (api.bodies[1]['messages'] as List).cast<Map>();
    expect(msgs2.length, 3);
    final asst = (msgs2[1]['content'] as List).cast<Map>();
    expect(asst.first['type'], 'thinking');
    expect(asst.first['signature'], 'sig-0');
    expect(asst.last['input'], isA<Map>());
    final res = (msgs2[2]['content'] as List).cast<Map>().single;
    expect(res['tool_use_id'], 't1');
    expect(res.containsKey('is_error'), isFalse);
    // O 3.º pedido começa com os mesmos 3 primeiros (histórico só cresce).
    final msgs3 = (api.bodies[2]['messages'] as List);
    expect(jsonEncode(msgs3.take(3).toList()), jsonEncode(msgs2));

    expect(a.items.where((i) => i.kind == ChatKind.tool).map((i) => i.ok), [true, true]);
    expect(a.items.any((i) => i.kind == ChatKind.thinking && i.text.contains('botão')), isTrue);
    expect(a.sessionCost, greaterThan(0));
    expect(a.canRevert, isTrue);

    a.revertLastTurn();
    expect(d.root.find('BtnOk'), isNull);
    expect(d.code.text, initialUserUnit('Form1'));

    // A nota de reversão vai na próxima mensagem
    api.scripts.add(Script([text('Entendido.')], 'end_turn'));
    await a.send('ok');
    final last = (api.bodies.last['messages'] as List).last as Map;
    expect(jsonEncode(last), contains('reverteu'));
  });

  test('erros: chave inválida, propriedade errada, JSON inválido, recusa', () async {
    final (ctl, a) = await setup(api);
    api.scripts.add(Script.error(401));
    await a.send('olá');
    expect(a.items.last.kind, ChatKind.error);
    expect(a.items.last.text, contains('Chave de API inválida'));
    expect(a.busy, isFalse);

    api.scripts.addAll([
      Script([
        tool('t1', 'adicionar_componente', {
          'tipo': 'TButton',
          'propriedades': {'Corr': 'clRed'},
        }),
        {'type': 'tool_use', 'id': 't2', 'name': 'ver_projeto', 'raw': '{"formulario": "Fo'},
      ], 'tool_use'),
      Script([text('Desculpa.')], 'end_turn'),
    ]);
    await a.send('põe um botão vermelho');
    final results = ((api.bodies.last['messages'] as List).last as Map)['content'] as List;
    expect((results[0] as Map)['is_error'], true);
    expect((results[0] as Map)['content'], contains('não tem a propriedade "Corr"'));
    expect((results[1] as Map)['is_error'], true);
    expect((results[1] as Map)['content'], contains('INVALID_JSON'));
    expect(ctl.active!.root.children, isEmpty, reason: 'nada criado com propriedades inválidas');

    api.scripts.add(Script([text('')], 'refusal', stopDetails: {'type': 'refusal', 'category': 'cyber'}));
    await a.send('outra coisa');
    expect(a.items.last.text, contains('recusou'));
  });

  test('sem chave: não chama a API e explica onde a pôr', () async {
    final (_, a) = await setup(api);
    a.settings.apiKeyEnc = null;
    if ((Platform.environment['ANTHROPIC_API_KEY'] ?? '').isNotEmpty) return;
    await a.send('olá');
    expect(api.bodies, isEmpty);
    expect(a.items.single.text, contains('Falta a chave'));
  });

  test('recurso a outro modelo: blocos antes do fallback não voltam, só o texto', () {
    final content = <Map<String, Object?>>[
      {'type': 'thinking', 'thinking': 'a', 'signature': 's'},
      text('parcial'),
      tool('x', 'ver_projeto', {}),
      {'type': 'fallback', 'from': {'model': 'claude-opus-5-5'}, 'to': {'model': 'claude-opus-4-8'}},
      {'type': 'thinking', 'thinking': 'b', 'signature': 's2'},
      tool('y', 'ler_codigo', {}),
    ];
    expect(echoBlocks(content).map((b) => b['type']), ['text', 'fallback', 'thinking', 'tool_use']);
    expect(toolUses(content).map((b) => b['id']), ['y']);
  });

  test('API local: token, origem, MCP e REST', () async {
    final (ctl, a) = await setup(api);
    final services = AssistantServices(a);
    await services.server.start(0, 'tok123');
    final port = services.server.port!;
    final http = HttpClient();
    Future<(int, String)> call(String method, String path, {Object? body, String? token = 'tok123', String? origin}) async {
      final req = await http.openUrl(method, Uri.parse('http://127.0.0.1:$port$path'));
      if (token != null) req.headers.set('authorization', 'Bearer $token');
      if (origin != null) req.headers.set('origin', origin);
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode(body));
      }
      final res = await req.close();
      return (res.statusCode, await utf8.decoder.bind(res).join());
    }

    expect((await call('GET', '/api', token: null)).$1, 401);
    expect((await call('GET', '/api', token: 'errado')).$1, 401);
    expect((await call('GET', '/api', origin: 'https://site-mau.com')).$1, 403);
    expect((await call('GET', '/api', origin: 'http://localhost:3000')).$1, 200);

    final init = await call('POST', '/mcp', body: {
      'jsonrpc': '2.0', 'id': 1, 'method': 'initialize',
      'params': {'protocolVersion': '2025-06-18', 'capabilities': {}, 'clientInfo': {'name': 't', 'version': '1'}},
    });
    expect(init.$1, 200);
    expect(jsonDecode(init.$2)['result']['protocolVersion'], '2025-06-18');
    expect((await call('POST', '/mcp', body: {'jsonrpc': '2.0', 'method': 'notifications/initialized'})).$1, 202);

    final list = jsonDecode((await call('POST', '/mcp', body: {'jsonrpc': '2.0', 'id': 2, 'method': 'tools/list'})).$2);
    final names = [for (final t in list['result']['tools']) t['name']];
    expect(names, containsAll(['ver_projeto', 'adicionar_componente', 'perguntar_assistente']));
    expect(names, isNot(contains('consultar_agente')));
    expect(list['result']['tools'][0]['inputSchema'], isA<Map>());

    final add = jsonDecode((await call('POST', '/mcp', body: {
      'jsonrpc': '2.0', 'id': 3, 'method': 'tools/call',
      'params': {'name': 'adicionar_componente', 'arguments': {'tipo': 'TLabel', 'nome': 'LabelMcp', 'propriedades': {'Caption': 'via MCP'}}},
    })).$2);
    expect(add['result']['isError'], false);
    expect(ctl.active!.root.find('LabelMcp')!.props['Caption'], 'via MCP');

    final estado = await call('GET', '/api/estado');
    expect(estado.$2, contains('LabelMcp: TLabel'));

    final rest = jsonDecode((await call('POST', '/api/ferramentas/ler_codigo', body: {})).$2);
    expect(rest['resultado'], contains('class TForm1 extends TForm1Base'));

    // Pedir ao assistente pela API local (usa a API falsa)
    api.scripts.add(Script([text('Olá, agente.')], 'end_turn'));
    final ask = jsonDecode((await call('POST', '/api/assistente', body: {'mensagem': 'olá'})).$2);
    expect(ask['resposta'], 'Olá, agente.');
    expect(a.items.first.origin, 'agente externo');

    expect(jsonDecode((await call('POST', '/mcp', body: {'jsonrpc': '2.0', 'id': 9, 'method': 'coisa'})).$2)['error']['code'], -32601);
    http.close(force: true);
    await services.server.stop();
  });

  test('agente externo por webhook e pela API do Claude', () async {
    final hook = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    hook.listen((req) async {
      final body = jsonDecode(await utf8.decoder.bind(req).join()) as Map;
      req.response
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({'resposta': 'recebi: ${body['pergunta']}'}));
      await req.response.close();
    });
    final r1 = await consultExternalAgent(
        ExternalAgent(name: 'eco', url: 'http://127.0.0.1:${hook.port}/'), 'quanto é 6×7?');
    expect(r1, 'recebi: quanto é 6×7?');
    await hook.close(force: true);

    // Tipo "anthropic": usa a mesma API (aqui a falsa), sem streaming.
    final fake = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    fake.listen((req) async {
      await utf8.decoder.bind(req).join();
      req.response
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({
          'content': [text('42')],
          'stop_reason': 'end_turn',
        }));
      await req.response.close();
    });
    final r2 = await consultExternalAgent(
        ExternalAgent(
            name: 'outro',
            kind: 'anthropic',
            url: 'http://127.0.0.1:${fake.port}',
            keyEnc: 'b64:${base64Encode(utf8.encode('k'))}'),
        '6×7?');
    expect(r2, '42');
    await fake.close(force: true);

    final (_, a) = await setup(api);
    a.settings.agents.add(ExternalAgent(name: 'eco', url: 'http://127.0.0.1:1/', description: 'testes'));
    final defs = a.tools.definitions(edits: true, agents: a.settings.agents);
    final consult = defs.firstWhere((d) => d['name'] == 'consultar_agente');
    expect(jsonEncode(consult), contains('"enum":["eco"]'));
    final ro = a.tools.definitions(edits: false, agents: const []);
    expect(ro.map((d) => d['name']), ['ver_projeto', 'ler_formulario', 'ler_codigo', 'ler_mensagens']);
  });
}
