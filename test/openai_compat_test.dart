// m5-ide-1-2-8: o cliente dos fornecedores compatíveis com a OpenAI (chat completions com tools e SSE)
// e a conversa do assistente por ele, contra um servidor falso local (FakeOpenAi, em 127.0.0.1).
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/anthropic_client.dart' show CancelToken;
import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/openai_compat_client.dart';
import 'package:dartrad_studio/assistant/providers.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uma resposta do servidor falso: o código, os cabeçalhos e o corpo (SSE em pedaços, ou JSON).
class Resposta {
  Resposta.sse(this.chunks,
      {this.status = 200, this.headers = const {}, this.comentarios = false, this.atraso = Duration.zero})
      : json = null,
        texto = null;
  Resposta.json(this.json, {this.status = 200, this.headers = const {}})
      : chunks = null,
        texto = null,
        comentarios = false,
        atraso = Duration.zero;
  Resposta.html(this.texto)
      : status = 200,
        headers = const {},
        chunks = null,
        json = null,
        comentarios = false,
        atraso = Duration.zero;
  final int status;
  final Map<String, String> headers;
  final List<Map<String, Object?>>? chunks;
  final Object? json;
  final String? texto;
  final bool comentarios;

  /// Espera antes de cada pedaço (para o limite de tempo total).
  final Duration atraso;
}

class FakeOpenAi {
  late HttpServer server;
  final respostas = <Resposta>[];
  final pedidos = <({String metodo, String caminho, HttpHeaders headers, Map<String, Object?>? corpo})>[];

  String get url => 'http://127.0.0.1:${server.port}/v1';

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(_handle);
  }

  Future<void> _handle(HttpRequest req) async {
    final texto = await utf8.decoder.bind(req).join();
    pedidos.add((
      metodo: req.method,
      caminho: req.uri.path,
      headers: req.headers,
      corpo: texto.isEmpty ? null : jsonDecode(texto) as Map<String, Object?>,
    ));
    final r = respostas.isEmpty ? Resposta.json({'erro': 'sem guião'}, status: 500) : respostas.removeAt(0);
    req.response.statusCode = r.status;
    r.headers.forEach(req.response.headers.set);
    if (r.chunks != null) {
      req.response.headers.contentType = ContentType('text', 'event-stream', charset: 'utf-8');
      if (r.comentarios) req.response.write(': OPENROUTER PROCESSING\n\n');
      try {
        for (final c in r.chunks!) {
          if (r.atraso > Duration.zero) await Future<void>.delayed(r.atraso);
          req.response.write('data: ${jsonEncode(c)}\n\n');
          await req.response.flush();
        }
        req.response.write('data: [DONE]\n\n');
      } on Object {
        return; // o cliente desligou
      }
    } else if (r.texto != null) {
      req.response.headers.contentType = ContentType.html;
      req.response.write(r.texto);
    } else {
      req.response.headers.contentType = ContentType.json;
      req.response.write(jsonEncode(r.json));
    }
    await req.response.close();
  }
}

Map<String, Object?> texto(String t) => {
      'choices': [
        {'index': 0, 'delta': {'content': t}, 'finish_reason': null},
      ],
    };
Map<String, Object?> fim(String motivo) => {
      'choices': [
        {'index': 0, 'delta': <String, Object?>{}, 'finish_reason': motivo},
      ],
    };

/// Uma tool_call em pedaços: o id e o nome no 1.º, os argumentos repartidos nos seguintes.
List<Map<String, Object?>> chamada(int index, String id, String nome, Map<String, Object?> args) {
  final j = jsonEncode(args);
  return [
    {
      'choices': [
        {
          'index': 0,
          'delta': {
            'tool_calls': [
              {'index': index, 'id': id, 'type': 'function', 'function': {'name': nome, 'arguments': ''}},
            ],
          },
        },
      ],
    },
    for (var k = 0; k < j.length; k += 5)
      {
        'choices': [
          {
            'index': 0,
            'delta': {
              'tool_calls': [
                {'index': index, 'function': {'arguments': j.substring(k, k + 5 > j.length ? j.length : k + 5)}},
              ],
            },
          },
        ],
      },
  ];
}

const _chave = 'sk-SEGREDO-do-teste';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Os testes do Flutter trocam o HttpClient por um falso (400); aqui é preciso o real.
  HttpOverrides.global = null;
  late FakeOpenAi api;
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('dartrad_compat');
    api = FakeOpenAi();
    await api.start();
  });
  tearDown(() async {
    await api.server.close(force: true);
    await tmp.delete(recursive: true);
  });

  OpenAiCompatClient cliente(String preset, {int maxBytes = 8 << 20}) => OpenAiCompatClient(
      baseUrl: api.url, apiKey: _chave, model: 'modelo-x', preset: presetById(preset)!, maxBytes: maxBytes);

  group('cliente', () {
    test('streaming de texto: o Bearer, o modelo, o limite da predefinição e nada que dê 400', () async {
      api.respostas.add(Resposta.sse([texto('Ol'), texto('á'), fim('stop')], comentarios: true));
      final pedacos = <String>[];
      final t = await cliente('deepseek').complete(
          messages: [
            {'role': 'user', 'content': 'oi'},
          ],
          maxTokens: 100,
          onText: pedacos.add);
      expect(t.text, 'Olá');
      expect(pedacos, ['Ol', 'á']);
      expect(t.finishReason, 'stop');
      final p = api.pedidos.single;
      expect(p.caminho, '/v1/chat/completions');
      expect(p.headers.value('authorization'), 'Bearer $_chave');
      expect(p.corpo!['model'], 'modelo-x');
      expect(p.corpo!['stream'], isTrue);
      expect(p.corpo!['max_tokens'], 100);
      for (final k in ['n', 'logprobs', 'logit_bias', 'top_logprobs', 'max_completion_tokens']) {
        expect(p.corpo!.containsKey(k), isFalse, reason: k);
      }
    });

    test('a OpenAI usa o max_completion_tokens; o Outro não manda tool_choice nem chave vazia', () async {
      api.respostas.addAll([
        Resposta.sse([texto('a'), fim('stop')]),
        Resposta.sse([texto('b'), fim('stop')]),
      ]);
      final tools = [
        {
          'type': 'function',
          'function': {'name': 'f', 'description': 'd', 'parameters': {'type': 'object'}},
        },
      ];
      await cliente('openai').complete(messages: const [], tools: tools, maxTokens: 50);
      expect(api.pedidos[0].corpo!['max_completion_tokens'], 50);
      expect(api.pedidos[0].corpo!.containsKey('max_tokens'), isFalse);
      expect(api.pedidos[0].corpo!['tool_choice'], 'auto');
      await OpenAiCompatClient(baseUrl: api.url, apiKey: null, model: 'm', preset: presetById('outro')!)
          .complete(messages: const [], tools: tools, maxTokens: 50);
      expect(api.pedidos[1].corpo!.containsKey('tool_choice'), isFalse);
      expect(api.pedidos[1].headers.value('authorization'), isNull);
    });

    test('as tool_calls em pedaços juntam-se pelo index (duas em paralelo)', () async {
      api.respostas.add(Resposta.sse([
        texto('Vou ver.'),
        ...chamada(0, 'c1', 'ler_formulario', {'nome': 'Form1'}),
        ...chamada(1, 'c2', 'listar_formularios', {}),
        fim('tool_calls'),
      ]));
      final t = await cliente('groq').complete(messages: const [], maxTokens: 10);
      expect(t.text, 'Vou ver.');
      expect(t.finishReason, 'tool_calls');
      expect([for (final c in t.toolCalls) (c.id, c.name, c.arguments)], [
        ('c1', 'ler_formulario', '{"nome":"Form1"}'),
        ('c2', 'listar_formularios', '{}'),
      ]);
    });

    test('sem streaming: lê a message.tool_calls e o reasoning_content (DeepSeek)', () async {
      api.respostas.add(Resposta.json({
        'choices': [
          {
            'index': 0,
            'finish_reason': 'tool_calls',
            'message': {
              'role': 'assistant',
              'content': null,
              'reasoning_content': 'pensei',
              'tool_calls': [
                {'id': 'c9', 'type': 'function', 'function': {'name': 'f', 'arguments': '{"a":1}'}},
              ],
            },
          },
        ],
      }));
      final t = await cliente('deepseek').complete(messages: const [], maxTokens: 10, stream: false);
      expect(api.pedidos.single.corpo!['stream'], isFalse);
      expect(t.toolCalls.single.arguments, '{"a":1}');
      expect(t.reasoning, 'pensei');
      expect(t.assistantMessage()['reasoning_content'], 'pensei');
      expect((t.assistantMessage()['tool_calls'] as List).single, containsPair('id', 'c9'));
    });

    test('um erro nunca leva a chave, mesmo que o servidor a devolva', () async {
      api.respostas.add(Resposta.json({
        'error': {'message': 'Incorrect API key provided: $_chave', 'type': 'invalid_request_error'},
      }, status: 401));
      final e = await cliente('openai')
          .complete(messages: const [], maxTokens: 1)
          .then<Object?>((_) => null, onError: (Object e) => e);
      expect(e, isA<CompatApiError>());
      expect('$e', isNot(contains(_chave)));
      expect((e as CompatApiError).status, 401);
      expect(e.friendly, contains('401'));
    });

    test('o 429 com retry-after volta a tentar (até 2 vezes) antes de começar', () async {
      api.respostas.addAll([
        Resposta.json({'error': {'message': 'devagar'}}, status: 429, headers: {'retry-after': '1'}),
        Resposta.sse([texto('ok'), fim('stop')]),
      ]);
      final t = await cliente('mistral').complete(messages: const [], maxTokens: 1);
      expect(t.text, 'ok');
      expect(api.pedidos.length, 2);
    });

    test('uma resposta maior do que o limite pára com erro', () async {
      api.respostas.add(Resposta.sse([texto('x' * 5000), fim('stop')]));
      expect(cliente('groq', maxBytes: 1000).complete(messages: const [], maxTokens: 1), throwsA(isA<CompatApiError>()));
    });

    test('um redirecionamento não se segue', () async {
      api.respostas.add(Resposta.json({}, status: 302, headers: {'location': 'https://outro.exemplo.com/v1'}));
      final e = await cliente('openai')
          .complete(messages: const [], maxTokens: 1)
          .then<Object?>((_) => null, onError: (Object e) => e);
      expect(e, isA<CompatApiError>());
      expect(api.pedidos.length, 1);
    });

    test('um URL base inseguro nem cria o cliente', () {
      expect(
          () => OpenAiCompatClient(
              baseUrl: 'http://api.exemplo.com/v1', apiKey: 'k', model: 'm', preset: presetById('openai')!),
          throwsArgumentError);
    });

    test('cancelar interrompe', () async {
      api.respostas.add(Resposta.sse([texto('a'), fim('stop')]));
      final c = CancelToken()..cancel();
      expect(cliente('openai').complete(messages: const [], maxTokens: 1, cancel: c), throwsA(isA<CompatCancelled>()));
    });

    test('a lista de modelos vem do GET /models', () async {
      api.respostas.add(Resposta.json({
        'data': [
          {'id': 'b-modelo'},
          {'id': 'a-modelo'},
        ],
      }));
      expect(await cliente('openai').models(), ['a-modelo', 'b-modelo']);
      expect(api.pedidos.single.metodo, 'GET');
      expect(api.pedidos.single.caminho, '/v1/models');
    });

    test('o limite de tempo total aborta o pedido (não o deixa a correr por trás)', () async {
      api.respostas.add(Resposta.sse([for (var i = 0; i < 30; i++) texto('x'), fim('stop')],
          atraso: const Duration(milliseconds: 200)));
      final c = OpenAiCompatClient(
          baseUrl: api.url, apiKey: _chave, model: 'm', preset: presetById('groq')!, total: const Duration(seconds: 1));
      final vistos = <String>[];
      final w = Stopwatch()..start();
      await expectLater(c.complete(messages: const [], maxTokens: 1, onText: vistos.add), throwsA(isA<CompatApiError>()));
      expect(w.elapsed, lessThan(const Duration(seconds: 3)));
      final antes = vistos.length;
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(vistos.length, antes, reason: 'depois de abortar não chega mais texto');
    });

    test('um index de tool_call absurdo pára com erro (não aloca sem fim)', () async {
      api.respostas.add(Resposta.sse([
        {
          'choices': [
            {
              'index': 0,
              'delta': {
                'tool_calls': [
                  {'index': 1000000000, 'id': 'c', 'function': {'name': 'f', 'arguments': '{}'}},
                ],
              },
            },
          ],
        },
        fim('tool_calls'),
      ]));
      expect(cliente('groq').complete(messages: const [], maxTokens: 1), throwsA(isA<CompatApiError>()));
    });

    test('chamadas paralelas todas com index 0 mas ids diferentes (o Gemini) ficam separadas', () async {
      api.respostas.add(Resposta.sse([
        ...chamada(0, 'a', 'f', {'x': 1}),
        ...chamada(0, 'b', 'g', {'y': 2}),
        fim('tool_calls'),
      ]));
      final t = await cliente('gemini').complete(messages: const [], maxTokens: 1);
      expect([for (final c in t.toolCalls) (c.id, c.name, c.arguments)], [
        ('a', 'f', '{"x":1}'),
        ('b', 'g', '{"y":2}'),
      ]);
    });

    test('um /models que não é JSON dá a lista vazia', () async {
      api.respostas.add(Resposta.html('<html>não</html>'));
      expect(await cliente('openai').models(), isEmpty);
    });

    test('uma resposta sem texto nem ferramentas volta ao histórico com o texto vazio, não null', () {
      expect(CompatTurn().assistantMessage()['content'], '');
    });

    test('o corpo de um erro lê-se só até ao limite em bytes (não os MB que um servidor hostil mande)', () async {
      expect(OpenAiCompatClient.maxErrorBytesDefault, 64 * 1024);
      // Um JSON válido maior do que o limite: cortado, já não se lê como JSON e fica o texto cru.
      api.respostas.add(Resposta.json({
        'error': {'message': 'INICIO${'x' * 3000}'},
      }, status: 400));
      final c = OpenAiCompatClient(
          baseUrl: api.url, apiKey: _chave, model: 'm', preset: presetById('groq')!, maxErrorBytes: 100);
      final e = await c
          .complete(messages: const [], maxTokens: 1)
          .then<Object?>((_) => null, onError: (Object e) => e);
      expect(e, isA<CompatApiError>());
      final m = (e as CompatApiError).message;
      expect(m, startsWith('{"error"'), reason: 'não se leu o JSON inteiro');
      expect(m.length, lessThanOrEqualTo(100));
    });

    test('no próprio PC, nunca pelo proxy do ambiente (o HTTP_PROXY); fora, o do sistema', () {
      expect(OpenAiCompatClient.proxyFor('http://127.0.0.1:11434/v1'), 'DIRECT');
      expect(OpenAiCompatClient.proxyFor('http://localhost:1234/v1'), 'DIRECT');
      expect(OpenAiCompatClient.proxyFor('http://[::1]:1234/v1'), 'DIRECT');
      expect(OpenAiCompatClient.proxyFor('https://api.openai.com/v1'), isNull);
    });

    test('as ferramentas do Claude passam ao formato da OpenAI', () {
      final r = toOpenAiTools([
        {'name': 'f', 'description': 'd', 'input_schema': {'type': 'object', 'properties': <String, Object?>{}}},
      ]);
      expect(r.single, {
        'type': 'function',
        'function': {'name': 'f', 'description': 'd', 'parameters': {'type': 'object', 'properties': <String, Object?>{}}},
      });
    });
  });

  group('o assistente com um fornecedor compatível', () {
    Future<(StudioController, Assistant, CompatProvider)> montar() async {
      final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
      final proj = RadProject(dir: tmp.path, name: 'Teste', forms: ['Form1'], mainForm: 'Form1');
      ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
      final p = CompatProvider(id: 'groq-1', preset: 'groq', name: 'Groq', baseUrl: api.url, model: 'modelo-x',
          keyEnc: 'b64:${base64Encode(utf8.encode(_chave))}');
      final s = AssistantSettings()
        ..storageFile = File('${tmp.path}${Platform.pathSeparator}assistente.json')
        ..providers.add(p);
      s.activeProvider = 'groq-1';
      return (ctl, Assistant(ctl, s), p);
    }

    test('a conversa corre uma ferramenta e acaba; o reverter desfaz', () async {
      final (ctl, a, _) = await montar();
      api.respostas.addAll([
        Resposta.sse([
          ...chamada(0, 'c1', 'adicionar_componente', {
            'tipo': 'TButton',
            'nome': 'BtnOk',
            'propriedades': {'Caption': 'OK'},
          }),
          fim('tool_calls'),
        ]),
        Resposta.sse([texto('Feito.'), fim('stop')]),
      ]);
      final r = await a.send('Põe um botão OK');
      expect(r, 'Feito.');
      expect(ctl.active!.root.find('BtnOk')!.props['Caption'], 'OK');
      final segundo = api.pedidos[1].corpo!;
      final msgs = segundo['messages'] as List;
      expect((msgs.first as Map)['role'], 'system');
      expect(msgs.last, containsPair('role', 'tool'));
      expect(msgs.last, containsPair('tool_call_id', 'c1'));
      expect(segundo['tools'], isNotEmpty);
      expect(a.canRevert, isTrue);
      a.revertLastTurn();
      expect(ctl.active!.root.find('BtnOk'), isNull);
    });

    test('o modelo recusa as ferramentas (400): repete sem elas, avisa e marca o fornecedor', () async {
      final (_, a, p) = await montar();
      api.respostas.addAll([
        Resposta.json({'error': {'message': 'tools not supported'}}, status: 400),
        Resposta.sse([texto('Só texto.'), fim('stop')]),
      ]);
      expect(await a.send('Olá'), 'Só texto.');
      expect(api.pedidos[1].corpo!.containsKey('tools'), isFalse);
      expect(p.tools, isFalse);
      expect(a.items.map((i) => i.text), contains(contains('não aceita ferramentas')));
    });

    test('o modelo só corre as ferramentas oferecidas (nunca o consultar_agente; nenhuma sem tools)', () async {
      final (ctl, a, p) = await montar();
      api.respostas.addAll([
        Resposta.sse([
          ...chamada(0, 'c1', 'consultar_agente', {'agente': 'x', 'pergunta': 'y'}),
          fim('tool_calls'),
        ]),
        Resposta.sse([texto('Pronto.'), fim('stop')]),
      ]);
      await a.send('Olá');
      final tool = (api.pedidos[1].corpo!['messages'] as List).last as Map;
      expect(tool['content'], contains('não foi oferecida'));
      p.tools = false;
      api.respostas.addAll([
        Resposta.sse([
          ...chamada(0, 'c2', 'adicionar_componente', {'tipo': 'TButton', 'nome': 'BtnX'}),
          fim('tool_calls'),
        ]),
        Resposta.sse([texto('Só texto.'), fim('stop')]),
      ]);
      await a.send('Põe um botão');
      expect(ctl.active!.root.find('BtnX'), isNull, reason: 'sem tools, nenhuma ferramenta corre');
    });

    test('um 400 que não fala de ferramentas não as desliga', () async {
      final (_, a, p) = await montar();
      api.respostas.add(Resposta.json({'error': {'message': 'max_tokens is too large'}}, status: 400));
      await a.send('Olá');
      expect(p.tools, isTrue);
      expect(api.pedidos.length, 1);
      expect(a.items.last.kind, ChatKind.error);
    });

    test('uma resposta cortada (length) avisa e não ecoa argumentos gigantes', () async {
      final (_, a, _) = await montar();
      api.respostas.addAll([
        Resposta.sse([
          {
            'choices': [
              {
                'index': 0,
                'delta': {
                  'tool_calls': [
                    {'index': 0, 'id': 'c1', 'function': {'name': 'ver_projeto', 'arguments': '{"a":"${'x' * 5000}'}},
                  ],
                },
              },
            ],
          },
          fim('length'),
        ]),
      ]);
      await a.send('Olá');
      expect(a.items.map((i) => i.text), contains(contains('cortada')));
      expect(api.pedidos.length, 1, reason: 'a resposta cortada não continua o ciclo');
    });

    test('o testProvider também pede a confirmação do 1.º uso (a chave não vai para um host novo sem aviso)',
        () async {
      final (_, a, p) = await montar();
      p.baseUrl = 'https://api.exemplo.invalid/v1';
      final r = await a.testProvider(p);
      expect(r.ok, isFalse);
      expect(r.error, contains('Confirma'));
      expect(api.pedidos, isEmpty);
    });

    test('sem a confirmação do 1.º uso não se manda nada (o aviso de que o código sai do PC)', () async {
      final (_, a, p) = await montar();
      p.baseUrl = 'https://api.exemplo.invalid/v1';
      expect(p.needsConfirmation, isTrue);
      await a.send('Olá');
      await expectLater(a.generateOnce('s', 'u'), throwsStateError);
      expect(api.pedidos, isEmpty);
      expect(a.items.last.text, contains('Confirma'));
    });

    test('o formulário a partir de descrição passa pelo fornecedor ativo', () async {
      final (_, a, _) = await montar();
      api.respostas.add(Resposta.sse([texto('{"form"'), texto(': 1}'), fim('stop')]));
      final vistos = <String>[];
      final r = await a.generateOnce('sistema', 'descrição', onText: vistos.add);
      expect(r, '{"form": 1}');
      expect(vistos.last, '{"form": 1}');
      final msgs = api.pedidos.single.corpo!['messages'] as List;
      expect(msgs, [
        {'role': 'system', 'content': 'sistema'},
        {'role': 'user', 'content': 'descrição'},
      ]);
      expect(api.pedidos.single.corpo!.containsKey('tools'), isFalse);
    });

    test('a chave em falta: mensagem para o utilizador, sem pedido', () async {
      final (_, a, p) = await montar();
      p.keyEnc = null;
      await a.send('Olá');
      expect(api.pedidos, isEmpty);
      expect(a.items.last.text, contains('chave'));
    });

    test('o testProvider diz se liga, se as ferramentas funcionam e os modelos', () async {
      final (_, a, p) = await montar();
      api.respostas.addAll([
        Resposta.json({
          'data': [
            {'id': 'modelo-x'},
          ],
        }),
        Resposta.sse([texto('OK'), fim('stop')]),
      ]);
      final r = await a.testProvider(p);
      expect(r.ok, isTrue);
      expect(r.toolsOk, isTrue);
      expect(r.models, ['modelo-x']);
      expect(r.error, isNull);
      expect(api.pedidos[1].corpo!['tools'], isNotEmpty);
    });
  });
}
