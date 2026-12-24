// lala-ide-1-3-1 P1 (caminho B): o formulário a partir de descrição com o LaLa vai direto do IDE ao Ollama
// (127.0.0.1:11434/v1), pelo mesmo caminho do fornecedor «Outro (Ollama…)»: esquema estrito, sem pensamento, aviso de
// contexto. Nunca passa pela ponte do LaLa (sem motor, sem código de acesso, sem trinco 429).
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/form_from_description.dart';
import 'package:dartrad_studio/assistant/openai_compat_client.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'openai_compat_test.dart' show FakeOpenAi, Resposta, fim, texto;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  late FakeOpenAi api;
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('dartrad_lala_b');
    api = FakeOpenAi();
    await api.start();
  });
  tearDown(() async {
    await api.server.close(force: true);
    await tmp.delete(recursive: true);
  });

  Assistant assistente({String? ollama, String model = ''}) {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    ctl.loadInMemory(RadProject(dir: tmp.path, name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    final s = AssistantSettings()
      ..storageFile = File('${tmp.path}${Platform.pathSeparator}assistente.json')
      ..jarvisModel = model;
    // O LaLa é o fornecedor ativo por omissão. A ponte falsa conta as chamadas: tem de ficar a zero.
    return Assistant(
      ctl,
      s,
      lalaOllamaUrl: ollama ?? api.url,
    );
  }

  final user = formSpecUserPrompt('um ecrã de inscrição', 'FormA');

  test('o LaLa gera o formulário pelo Ollama: esquema estrito, sem pensamento, modelo por omissão', () async {
    api.respostas.add(Resposta.sse([texto('{"componentes": []}'), fim('stop')]));
    final a = assistente();
    expect(a.usingJarvis, isTrue);
    final out = await a.generateOnce(formSpecSystemPrompt(), user);
    expect(out, contains('componentes'));
    expect(api.pedidos, hasLength(1));
    final corpo = api.pedidos.single.corpo!;
    expect(corpo['model'], kJarvisModelPadrao);
    expect(corpo['reasoning_effort'], 'none');
    expect((corpo['response_format'] as Map)['type'], 'json_schema');
  });

  test('usa o modelo escolhido nas Opções do LaLa', () async {
    api.respostas.add(Resposta.sse([texto('{}'), fim('stop')]));
    await assistente(model: 'qwen3:8b').generateOnce(formSpecSystemPrompt(), user);
    expect(api.pedidos.single.corpo!['model'], 'qwen3:8b');
  });

  test('o aviso de contexto também vale para o LaLa, sem ponte', () async {
    final a = assistente();
    // Um servidor que não é o Ollama não diz o contexto: sem aviso, e nunca uma exceção.
    expect(await a.formRequestWarning(formSpecSystemPrompt(), user), isNull);
  });

  test('o Ollama desligado diz como o ligar, em vez de «ponte do LaLa»', () async {
    final fechado = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final porta = fechado.port;
    await fechado.close();
    final a = assistente(ollama: 'http://127.0.0.1:$porta/v1');
    await expectLater(
      a.generateOnce(formSpecSystemPrompt(), user),
      throwsA(isA<StateError>().having((e) => e.message, 'message', allOf(contains('Ollama'), isNot(contains('ponte'))))),
    );
  });

  test('um endereço que não é o próprio PC nunca recebe o pedido', () async {
    final a = assistente(ollama: 'https://exemplo.invalid/v1');
    await expectLater(a.generateOnce(formSpecSystemPrompt(), user), throwsA(isA<StateError>()));
    expect(api.pedidos, isEmpty);
  });

  test('o LaLa nunca manda ferramentas, mesmo com «permitir edições» ligado (Segurança, 2.ª revisão)', () async {
    api.respostas.add(Resposta.sse([texto('{"componentes": []}'), fim('stop')]));
    final a = assistente();
    a.settings.allowEdits = true;
    await a.generateOnce(formSpecSystemPrompt(), user);
    final corpo = api.pedidos.single.corpo!;
    expect(corpo.containsKey('tools'), isFalse);
    expect(corpo.containsKey('tool_choice'), isFalse);
  });

  test('o pedido ao Ollama local vai DIRECT (sem o proxy do ambiente) e sem redireccionamentos', () {
    expect(OpenAiCompatClient.proxyFor(lalaOllamaPadrao), 'DIRECT');
    expect(OpenAiCompatClient.proxyFor('http://[::1]:11434/v1'), 'DIRECT');
    expect(OpenAiCompatClient.proxyFor('https://exemplo.invalid/v1'), isNull);
  });
}
