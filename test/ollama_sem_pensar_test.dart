// m5-ide-1-3-68: no Ollama local o pedido do formulário desliga o pensamento (reasoning_effort «none»): o qwen3 pensava,
// enchia o contexto de 4096 tokens e o servidor descartava o pedido de sistema em silêncio. Só no PC (nunca na
// nuvem), só no pedido do formulário; se o servidor recusar o campo (400), repete-se sem ele e fica uma nota no
// diagnóstico (Assistant.requestNotes, não visível ao utilizador).
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/form_from_description.dart';
import 'package:dartrad_studio/assistant/openai_compat_client.dart';
import 'package:dartrad_studio/assistant/providers.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'openai_compat_test.dart' show FakeOpenAi, Resposta, fim, texto;

Map<String, Object?> _recusa(String msg) => {
  'error': {'message': msg},
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  late FakeOpenAi api;
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('dartrad_sempensar');
    api = FakeOpenAi();
    await api.start();
  });
  tearDown(() async {
    await api.server.close(force: true);
    await tmp.delete(recursive: true);
  });

  Assistant assistente() {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    ctl.loadInMemory(RadProject(dir: tmp.path, name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    final p = CompatProvider(id: 'local-1', preset: 'outro', name: 'Ollama', baseUrl: api.url, model: 'qwen3:4b');
    final s = AssistantSettings()
      ..storageFile = File('${tmp.path}${Platform.pathSeparator}assistente.json')
      ..providers.add(p);
    s.activeProvider = 'local-1';
    return Assistant(ctl, s);
  }

  Map<String, Object?> corpo(int i) => api.pedidos[i].corpo!;
  final user = formSpecUserPrompt('um ecrã de inscrição', 'FormA');

  group('quem desliga o pensamento', () {
    test('só o próprio PC (Ollama); a nuvem nunca', () {
      expect(formSpecThinkingOffFor('http://127.0.0.1:11434/v1'), isTrue);
      expect(formSpecThinkingOffFor('http://localhost:11434/v1'), isTrue);
      expect(formSpecThinkingOffFor('https://api.openai.com/v1'), isFalse);
      expect(formSpecThinkingOffFor('https://api.deepseek.com'), isFalse);
      expect(formSpecThinkingOffFor('https://generativelanguage.googleapis.com/v1beta/openai'), isFalse);
    });

    test('o erro que nomeia o reasoning_effort é «campo recusado»; outros 400 não', () {
      expect(CompatApiError(400, 'unknown field: reasoning_effort').rejectsReasoning, isTrue);
      expect(CompatApiError(422, "Unrecognized request argument supplied: reasoning_effort").rejectsReasoning, isTrue);
      expect(CompatApiError(400, 'context length exceeded').rejectsReasoning, isFalse);
      expect(CompatApiError(500, 'reasoning_effort').rejectsReasoning, isFalse);
      expect(CompatApiError(400, 'response_format.type must be json_schema').rejectsReasoning, isFalse);
    });
  });

  group('o formulário num Ollama local', () {
    test('o pedido leva reasoning_effort none, no fim do corpo, em todos os modos', () async {
      api.respostas
        ..add(Resposta.json(_recusa("'response_format.type' must be 'json_schema' or 'text'"), status: 400))
        ..add(Resposta.json(_recusa("'response_format.type' must be 'json_schema' or 'text'"), status: 400))
        ..add(Resposta.sse([texto('{"componentes": []}'), fim('stop')]));
      await assistente().generateOnce(formSpecSystemPrompt(), user);
      expect(api.pedidos, hasLength(3));
      for (final p in api.pedidos) {
        expect(p.corpo!['reasoning_effort'], 'none');
      }
      expect(corpo(0).keys.last, 'reasoning_effort');
      expect(corpo(2).keys, ['model', 'messages', 'max_tokens', 'stream', 'reasoning_effort']);
    });

    test('o servidor recusa o campo (400): repete o mesmo modo sem ele e deixa uma nota', () async {
      api.respostas
        ..add(Resposta.json(_recusa('unknown field: reasoning_effort'), status: 400))
        ..add(Resposta.sse([texto('{"componentes": []}'), fim('stop')]));
      final a = assistente();
      final r = await a.generateOnce(formSpecSystemPrompt(), user);
      expect(r, '{"componentes": []}');
      expect(api.pedidos, hasLength(2));
      expect(corpo(0)['reasoning_effort'], 'none');
      expect(corpo(1).containsKey('reasoning_effort'), isFalse);
      // o modo não recuou: continua o esquema estrito
      expect((corpo(1)['response_format'] as Map)['type'], 'json_schema');
      expect(a.requestNotes.where((n) => n.contains('reasoning_effort')), hasLength(1));
    });

    test('a recusa do campo e depois a do formato: recua o formato sem o campo', () async {
      api.respostas
        ..add(Resposta.json(_recusa('unknown field: reasoning_effort'), status: 400))
        ..add(Resposta.json(_recusa("'response_format.type' must be 'json_schema' or 'text'"), status: 400))
        ..add(Resposta.sse([texto('{"componentes": []}'), fim('stop')]));
      await assistente().generateOnce(formSpecSystemPrompt(), user);
      expect(api.pedidos, hasLength(3));
      expect(corpo(1).containsKey('reasoning_effort'), isFalse);
      expect(corpo(2).containsKey('reasoning_effort'), isFalse);
      expect((corpo(2)['response_format'] as Map)['type'], 'json_object');
    });

    test('um 400 que não é do campo nem repete nem tira o campo', () async {
      api.respostas.add(Resposta.json(_recusa('context length exceeded'), status: 400));
      await expectLater(assistente().generateOnce(formSpecSystemPrompt(), user), throwsStateError);
      expect(api.pedidos, hasLength(1));
    });

    test('sem recusa não há notas', () async {
      api.respostas.add(Resposta.sse([texto('{"componentes": []}'), fim('stop')]));
      final a = assistente();
      await a.generateOnce(formSpecSystemPrompt(), user);
      expect(a.requestNotes, isEmpty);
    });

    test('um pedido que não é o do formulário não leva o campo', () async {
      api.respostas.add(Resposta.sse([texto('ok'), fim('stop')]));
      await assistente().generateOnce('sistema', 'u');
      expect(corpo(0).containsKey('reasoning_effort'), isFalse);
    });
  });
}
