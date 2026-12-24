// m5-ide-1-3-67: o envelope do pedido ao modelo (o que o Assistant monta em _generateCompat e _generateLala)
// sai para funções PÚBLICAS, sem mudar o comportamento, para o banco do LaLa chamar as mesmas.
//
// Cada teste compara BYTE A BYTE (jsonEncode) com o envelope de antes da extração, reescrito aqui à mão como
// referência (_corpoDeAntes e _mensagemLalaDeAntes são o código que estava dentro dos métodos privados).
// Os que passam pelo Assistant (FakeOpenAi e uma ponte falsa) provam que o pedido que sai de verdade é o mesmo.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/form_from_description.dart';
import 'package:dartrad_studio/assistant/form_spec_envelope.dart';
import 'package:dartrad_studio/assistant/providers.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'openai_compat_test.dart' show FakeOpenAi, Resposta, fim, texto;

/// O corpo que _generateCompat mandava (chaves pela ordem de OpenAiCompatClient.complete, sem ferramentas); desde a
/// m5-ide-1-3-68, num fornecedor local o pedido do formulário leva também reasoning_effort «none» no fim.
Map<String, Object?> _corpoDeAntes(CompatProvider p, String system, String user, FormSpecOutput mode,
    {bool thinkingOff = true}) {
  final local = isLocalUrl(p.baseUrl);
  return {
    'model': p.model,
    'messages': [
      {'role': 'system', 'content': formSpecSystemFor(system, user, local: local, pares: mode == FormSpecOutput.schema)},
      {'role': 'user', 'content': user},
    ],
    p.presetInfo.tokenParam: 16000,
    'stream': true,
    if (mode == FormSpecOutput.schema)
      'response_format': {
        'type': 'json_schema',
        'json_schema': {'name': 'formulario', 'strict': true, 'schema': formSpecSchemaFor(user, local: local)},
      }
    else if (mode == FormSpecOutput.json)
      'response_format': {'type': 'json_object'},
    if (thinkingOff && local && isFormSpecRequest(system)) 'reasoning_effort': 'none',
  };
}

String _mensagemLalaDeAntes(String system, String user) => '${formSpecSystemFor(system, user, local: true)}\n\n$user';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  late FakeOpenAi api;
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('dartrad_envelope');
    api = FakeOpenAi();
    await api.start();
  });
  tearDown(() async {
    await api.server.close(force: true);
    await tmp.delete(recursive: true);
  });

  StudioController controlador() {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    ctl.loadInMemory(RadProject(dir: tmp.path, name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    return ctl;
  }

  AssistantSettings definicoes() => AssistantSettings()..storageFile = File('${tmp.path}${Platform.pathSeparator}a.json');

  final system = formSpecSystemPrompt();
  final user = formSpecUserPrompt('um ecrã de inscrição com nome e email', 'FormA');

  group('formSpecCompatBody', () {
    final locais = CompatProvider(id: 'l', preset: 'outro', name: 'Ollama', baseUrl: 'http://127.0.0.1:11434/v1', model: 'qwen3:4b');
    final nuvem = CompatProvider(id: 'n', preset: 'openai', name: 'ChatGPT', baseUrl: 'https://api.openai.com/v1', model: 'gpt-x');

    for (final mode in FormSpecOutput.values) {
      test('fornecedor local, modo ${mode.name}: igual byte a byte ao corpo de antes', () {
        expect(jsonEncode(formSpecCompatBody(locais, system, user, mode)), jsonEncode(_corpoDeAntes(locais, system, user, mode)));
      });
      test('fornecedor da nuvem, modo ${mode.name}: igual byte a byte ao corpo de antes', () {
        expect(jsonEncode(formSpecCompatBody(nuvem, system, user, mode)), jsonEncode(_corpoDeAntes(nuvem, system, user, mode)));
      });
    }

    test('só o fornecedor local leva o reasoning_effort; a nuvem nunca; thinkingOff false tira-o (o recuo do 400)', () {
      for (final mode in FormSpecOutput.values) {
        expect(formSpecCompatBody(locais, system, user, mode).containsKey('reasoning_effort'), isTrue);
        expect(formSpecCompatBody(nuvem, system, user, mode).containsKey('reasoning_effort'), isFalse);
        expect(formSpecCompatBody(locais, system, user, mode, thinkingOff: false).containsKey('reasoning_effort'), isFalse);
        expect(jsonEncode(formSpecCompatBody(locais, system, user, mode, thinkingOff: false)),
            jsonEncode(_corpoDeAntes(locais, system, user, mode, thinkingOff: false)));
      }
      expect(formSpecCompatBody(locais, 'outro sistema', 'u', FormSpecOutput.text).containsKey('reasoning_effort'), isFalse);
    });

    test('o corpo não manda temperatura, pensamento nem num_ctx; o limite vai no parâmetro do preset', () {
      final b = formSpecCompatBody(locais, system, user, FormSpecOutput.schema);
      expect(b.keys, ['model', 'messages', 'max_tokens', 'stream', 'response_format', 'reasoning_effort']);
      expect(b['reasoning_effort'], 'none');
      expect(formSpecCompatBody(nuvem, system, user, FormSpecOutput.text).keys,
          ['model', 'messages', 'max_completion_tokens', 'stream']);
      expect(b['max_tokens'], 16000);
      expect(b['stream'], isTrue);
    });
  });

  group('formSpecLalaMessages', () {
    test('uma só mensagem do utilizador: sistema da seleção local + linha em branco + pedido', () {
      final m = formSpecLalaMessages(system, user);
      expect(m, hasLength(1));
      expect(m.single.role, 'user');
      expect(m.single.text, _mensagemLalaDeAntes(system, user));
    });

    test('um prompt que não é o do formulário passa como está', () {
      expect(formSpecLalaMessages('outro sistema', 'u').single.text, _mensagemLalaDeAntes('outro sistema', 'u'));
    });
  });

  group('o Assistant manda o mesmo envelope de antes', () {
    for (final (mode, recusas) in [
      (FormSpecOutput.schema, 0),
      (FormSpecOutput.json, 1),
      (FormSpecOutput.text, 2),
    ]) {
      test('Ollama, modo ${mode.name}: o corpo que chega ao servidor é o de antes', () async {
        for (var i = 0; i < recusas; i++) {
          api.respostas.add(Resposta.json({
            'error': {'message': "'response_format.type' must be 'json_schema' or 'text'"},
          }, status: 400));
        }
        api.respostas.add(Resposta.sse([texto('{"componentes": []}'), fim('stop')]));
        final p = CompatProvider(id: 'local-1', preset: 'outro', name: 'Ollama', baseUrl: api.url, model: 'qwen3:4b');
        final s = definicoes()..providers.add(p);
        s.activeProvider = 'local-1';
        await Assistant(controlador(), s).generateOnce(system, user);
        expect(api.pedidos, hasLength(recusas + 1));
        expect(jsonEncode(api.pedidos.last.corpo), jsonEncode(_corpoDeAntes(p, system, user, mode)));
        expect(jsonEncode(api.pedidos.last.corpo), jsonEncode(formSpecCompatBody(p, system, user, mode)));
      });
    }

    test('LaLa (lala-ide-1-3-1): vai ao Ollama com o envelope do fornecedor local, e não à ponte', () async {
      api.respostas.add(Resposta.sse([texto('{"componentes": []}'), fim('stop')]));
      final a = Assistant(controlador(), definicoes(), lalaOllamaUrl: api.url);
      await a.generateOnce(system, user);
      final p = CompatProvider(id: 'x', preset: 'outro', name: 'LaLa', baseUrl: api.url, model: 'qwen3:4b');
      expect(api.pedidos, hasLength(1));
      expect(jsonEncode(api.pedidos.single.corpo), jsonEncode(formSpecCompatBody(p, system, user, FormSpecOutput.schema)));
    });
  });
}
