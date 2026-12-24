// «Novo formulário a partir de descrição» com um modelo local (Ollama, LM Studio): o pedido leva o
// response_format json_schema, com as propriedades como lista de pares {nome, valor}, e recua
// esquema → json → texto só se o servidor recusar o formato. O Claude e a nuvem ficam como estão.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/anthropic_client.dart' show CancelToken;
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

/// O catálogo inteiro (o que a nuvem e o Claude levam) cresce com cada componente novo; os fornecedores locais
/// levam a seleção, que fica abaixo de 13500 (test/form_catalog_select_test.dart).
const _fullCatalogCeiling = 20000;

const _porPares = '''
{"caption": "Inscrição", "componentes": [
  {"tipo": "TScrollBox", "nome": "ScrollCorpo", "propriedades": [{"nome": "Align", "valor": "alClient"}], "filhos": [
    {"tipo": "TEdit", "nome": "EditNome", "propriedades": [{"nome": "TextHint", "valor": "Nome"}], "filhos": []},
    {"tipo": "TComboBox", "nome": "ComboTipo", "propriedades": [{"nome": "Items", "valor": "A\\nB"}], "filhos": []},
    {"tipo": "TButton", "nome": "BtnGravar", "propriedades": [{"nome": "Caption", "valor": "Gravar"}], "filhos": []}
  ]}
], "eventos": [{"componente": "BtnGravar", "evento": "OnClick", "codigo": "showSnackBar('Gravado');"}]}
''';

Map<String, Object?> _recusa(String msg) => {
  'error': {'message': msg},
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  late FakeOpenAi api;
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('dartrad_localschema');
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

  group('o esquema', () {
    test('lista os tipos do catálogo, as propriedades como pares e é estrito', () {
      final s = formSpecSchema();
      expect(() => jsonEncode(s), returnsNormally);
      expect(s['additionalProperties'], isFalse);
      expect(s['required'], unorderedEquals(['caption', 'componentes', 'eventos']));
      final defs = s[r'$defs'] as Map;
      // Um ramo por tipo (m5-ide-1-2-12): o tipo é um enum de um só valor em cada ramo.
      final ramos = ((defs['componente'] as Map)['oneOf'] as List).cast<Map>();
      final tipos = [for (final b in ramos) (((b['properties'] as Map)['tipo'] as Map)['enum'] as List).single];
      expect(tipos, containsAll(['TButton', 'TEdit', 'TScrollBox']));
      expect(tipos, isNot(contains('TMenuItem')));
      final comp = ramos[tipos.indexOf('TButton')];
      expect(comp['additionalProperties'], isFalse);
      expect(comp['required'], unorderedEquals(['tipo', 'nome', 'propriedades', 'filhos']));
      final props = comp['properties'] as Map;
      final pares = props['propriedades'] as Map;
      expect(pares['type'], 'array');
      final par = pares['items'] as Map;
      expect(par['required'], unorderedEquals(['nome', 'valor']));
      expect(((par['properties'] as Map)['valor'] as Map)['anyOf'], hasLength(4));
      expect(((props['filhos'] as Map)['items'] as Map)[r'$ref'], r'#/$defs/componente');
    });

    test('o pedido do modo esquema fala de pares e cabe abaixo do teto do catálogo inteiro', () {
      final p = formSpecSystemPrompt(pares: true);
      expect(p.length, lessThan(_fullCatalogCeiling));
      expect(p, contains('"nome": "Caption"'));
      expect(p, contains('"valor"'));
      // as listas de texto vão com a quebra de linha de JSON (barra e n), não com duas barras
      expect(p, contains(r'"A\nB"'));
      expect(p, isNot(contains(r'\\n')));
      expect(p, contains('TScrollBox [contentor]'));
      // (o teto vale também para o pedido de sempre: o PopupMenu, que está em todos os visuais, diz-se uma vez)
      expect(formSpecSystemPrompt().length, lessThan(_fullCatalogCeiling));
      expect(formSpecSystemPrompt(), contains('Hint, PopupMenu, Color'));
      expect(RegExp(r'[:,] PopupMenu\b').hasMatch(formSpecCatalog()), isFalse);
      expect(formSpecSystemPrompt(), isNot(contains('"valor"')));
      expect(isFormSpecRequest(formSpecSystemPrompt()), isTrue);
      expect(isFormSpecRequest('sistema'), isFalse);
    });
  });

  group('a leitura dos pares', () {
    test('uma lista de pares dá o mesmo formulário que um objeto', () {
      final r = parseFormSpec(_porPares, formName: 'FormA');
      expect(r.warnings, isEmpty);
      final nomes = r.root.descendants.map((c) => c.name).toList();
      expect(nomes, ['ScrollCorpo', 'EditNome', 'ComboTipo', 'BtnGravar']);
      expect(r.root.find('ScrollCorpo')!.props['Align'], 'alClient');
      expect(r.root.find('EditNome')!.props['TextHint'], 'Nome');
      expect(r.root.find('ComboTipo')!.props['Items'], ['A', 'B']);
      expect(r.root.find('BtnGravar')!.events['OnClick'], isNotEmpty);
      expect(r.code, isNot(contains('showSnackBar'))); // só o esqueleto (lala-1-1-7)
    });

    test('um par repetido, um par sem nome e uma propriedade que não existe avisam e ficam de fora', () {
      const spec = '''
{"caption": "X", "componentes": [
  {"tipo": "TLabel", "nome": "L1", "propriedades": [
    {"nome": "Caption", "valor": "um"}, {"nome": "Caption", "valor": "dois"},
    {"nome": 5, "valor": "x"}, "solto", {"nome": "Inventada", "valor": 1}], "filhos": []}
], "eventos": []}''';
      final r = parseFormSpec(spec, formName: 'FormB');
      expect(r.root.find('L1')!.props['Caption'], 'um');
      expect(r.warnings.where((w) => w.contains('repetida')), hasLength(1));
      expect(r.warnings.where((w) => w.contains('Inventada')), hasLength(1));
      expect(r.warnings.length, greaterThanOrEqualTo(4));
    });

    test('o objeto de hoje continua a servir', () {
      const spec = '{"componentes": [{"tipo": "TButton", "nome": "B1", "propriedades": {"Caption": "Ok"}}]}';
      final r = parseFormSpec(spec, formName: 'FormC');
      expect(r.root.find('B1')!.props['Caption'], 'Ok');
    });
  });

  group('o cliente', () {
    OpenAiCompatClient cliente() =>
        OpenAiCompatClient(baseUrl: api.url, apiKey: null, model: 'm', preset: presetById('outro')!);

    test('manda o response_format só quando se pede', () async {
      api.respostas
        ..add(Resposta.sse([texto('a'), fim('stop')]))
        ..add(Resposta.sse([texto('b'), fim('stop')]));
      const fmt = {
        'type': 'json_schema',
        'json_schema': {
          'name': 'x',
          'strict': true,
          'schema': {'type': 'object'},
        },
      };
      await cliente().complete(messages: const [], maxTokens: 10);
      await cliente().complete(messages: const [], maxTokens: 10, responseFormat: fmt);
      expect(corpo(0).containsKey('response_format'), isFalse);
      expect(corpo(1)['response_format'], fmt);
    });

    test('um 400 que fala do formato é «formato recusado»; outro não', () {
      expect(CompatApiError(400, 'response_format.type must be json_schema or text').rejectsFormat, isTrue);
      expect(CompatApiError(422, "unsupported: 'json_schema'").rejectsFormat, isTrue);
      expect(CompatApiError(400, 'Invalid parameter: response_format').rejectsFormat, isTrue);
      expect(CompatApiError(400, 'JSON schema is not supported').rejectsFormat, isTrue);
      expect(CompatApiError(422, 'json-schema não suportado').rejectsFormat, isTrue);
      expect(CompatApiError(400, 'context length exceeded').rejectsFormat, isFalse);
      expect(CompatApiError(500, 'response_format').rejectsFormat, isFalse);
      expect(CompatApiError(401, 'response_format').rejectsFormat, isFalse);
    });
  });

  group('quem leva a seleção do catálogo e quem leva o catálogo inteiro', () {
    final inteiro = formSpecSystemPrompt();
    final pedido = formSpecUserPrompt('um ecrã de login com email e senha', 'FormA');

    test('o fornecedor local leva só os tipos relevantes; o da nuvem e o Claude levam tudo', () {
      // (o teto injetado: o teste não depende do tamanho real do catálogo, que cresce com cada componente)
      expect(formSpecSystemFor(inteiro, pedido, local: false, ceiling: 1 << 30), inteiro);
      final sel = formSpecSystemFor(inteiro, pedido, local: true);
      expect(sel.length, lessThan(inteiro.length));
      expect(sel, contains('TEdit'));
      expect(sel, isNot(contains('TSupabaseTable')));
      expect(formSpecSystemFor(inteiro, pedido, local: false, pares: true, ceiling: 1 << 30), formSpecSystemPrompt(pares: true));
      expect(formSpecSystemFor(inteiro, pedido, local: true, pares: true).length, lessThan(sel.length + 2000));
    });

    test('só o pedido do formulário se reduz; outro prompt, mesmo num fornecedor local, fica como está', () {
      expect(formSpecSystemFor('outro prompt', pedido, local: true), 'outro prompt');
    });

    test('o esquema do fornecedor local acompanha a seleção; o da nuvem não existe (vai em texto)', () {
      final t = relevantTypes(formSpecDescription(pedido));
      expect(formSpecSchemaFor(pedido, local: true), formSpecSchema(types: t));
      expect(formSpecSchemaFor(pedido, local: false), formSpecSchema());
    });

    test('o URL do fornecedor decide: o PC leva a seleção, a nuvem não', () {
      expect(formCatalogIsSelectedFor('http://127.0.0.1:11434/v1'), isTrue);
      expect(formCatalogIsSelectedFor('http://localhost:1234/v1'), isTrue);
      expect(formCatalogIsSelectedFor('https://api.openai.com/v1', ceiling: 1 << 30), isFalse);
      expect(formCatalogIsSelectedFor('https://api.groq.com/openai/v1', ceiling: 1 << 30), isFalse);
    });
  });

  group('o assistente com um fornecedor local', () {
    test('o formulário vai com json_schema estrito, o pedido dos pares e devolve o texto', () async {
      api.respostas.add(Resposta.sse([texto(_porPares), fim('stop')]));
      final vistos = <String>[];
      final r = await assistente().generateOnce(
        formSpecSystemPrompt(),
        formSpecUserPrompt('um ecrã de inscrição', 'FormA'),
        onText: vistos.add,
      );
      expect(r, _porPares);
      expect(vistos.last, _porPares);
      expect(api.pedidos, hasLength(1));
      final b = corpo(0);
      final fmt = b['response_format'] as Map;
      expect(fmt['type'], 'json_schema');
      final js = fmt['json_schema'] as Map;
      expect(js['strict'], isTrue);
      expect(js['name'], 'formulario');
      // O fornecedor é local: o pedido leva só os tipos que a descrição pede (e o esquema acompanha).
      final tipos = relevantTypes('um ecrã de inscrição');
      expect(js['schema'], formSpecSchema(types: tipos));
      final msgs = b['messages'] as List;
      expect((msgs[0] as Map)['content'], formSpecSystemPrompt(pares: true, types: tipos));
      expect(((msgs[0] as Map)['content'] as String).length, lessThan(formSpecSystemPrompt(pares: true).length));
      expect((msgs[1] as Map)['content'], startsWith('Formulário FormA'));
      expect(b.containsKey('tools'), isFalse);
      expect(parseFormSpec(r, formName: 'FormA').root.find('BtnGravar'), isNotNull);
    });

    test('o servidor recusa o esquema: tenta json_object e depois texto, com o pedido de objeto', () async {
      api.respostas
        ..add(Resposta.json(_recusa("'response_format.type' must be 'json_schema' or 'text'"), status: 400))
        ..add(Resposta.json(_recusa("'response_format.type' must be 'json_schema' or 'text'"), status: 400))
        ..add(Resposta.sse([texto('{"componentes": []}'), fim('stop')]));
      final r = await assistente().generateOnce(formSpecSystemPrompt(), 'u');
      expect(r, '{"componentes": []}');
      expect(api.pedidos, hasLength(3));
      expect((corpo(0)['response_format'] as Map)['type'], 'json_schema');
      expect(corpo(1)['response_format'], {'type': 'json_object'});
      expect(corpo(2).containsKey('response_format'), isFalse);
      // O recuo para json e texto volta ao pedido de hoje (objeto, não pares).
      final tipos = relevantTypes('u');
      expect(((corpo(0)['messages'] as List)[0] as Map)['content'], formSpecSystemPrompt(pares: true, types: tipos));
      expect(((corpo(1)['messages'] as List)[0] as Map)['content'], formSpecSystemPrompt(types: tipos));
      expect(((corpo(2)['messages'] as List)[0] as Map)['content'], formSpecSystemPrompt(types: tipos));
    });

    test('esquema recusado e json aceite: fica por aí', () async {
      api.respostas
        ..add(Resposta.json(_recusa('json_schema is not supported by this model'), status: 400))
        ..add(Resposta.sse([texto('{"componentes": []}'), fim('stop')]));
      await assistente().generateOnce(formSpecSystemPrompt(), 'u');
      expect(api.pedidos, hasLength(2));
      expect(corpo(1)['response_format'], {'type': 'json_object'});
    });

    test('um 400 que não é do formato não recua nem repete', () async {
      api.respostas.add(Resposta.json(_recusa('context length exceeded'), status: 400));
      await expectLater(assistente().generateOnce(formSpecSystemPrompt(), 'u'), throwsStateError);
      expect(api.pedidos, hasLength(1));
    });

    test('um erro temporário (500) repete o mesmo pedido e não recua de modo', () async {
      api.respostas
        ..add(Resposta.json(_recusa('x'), status: 500))
        ..add(Resposta.json(_recusa('x'), status: 500))
        ..add(Resposta.json(_recusa('x'), status: 500));
      await expectLater(assistente().generateOnce(formSpecSystemPrompt(), 'u'), throwsStateError);
      expect(api.pedidos, hasLength(3));
      for (final p in api.pedidos) {
        expect((p.corpo!['response_format'] as Map)['type'], 'json_schema');
      }
    }, timeout: const Timeout(Duration(seconds: 30)));

    test('cancelar no meio não recua', () async {
      api.respostas.add(Resposta.sse([texto('{"a"'), fim('stop')], atraso: const Duration(milliseconds: 300)));
      final c = CancelToken();
      final f = assistente().generateOnce(formSpecSystemPrompt(), 'u', cancel: c);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      c.cancel();
      await expectLater(f, throwsStateError);
      expect(api.pedidos, hasLength(1));
    });

    test('um pedido que não é o do formulário não leva formato', () async {
      api.respostas.add(Resposta.sse([texto('ok'), fim('stop')]));
      await assistente().generateOnce('sistema', 'u');
      expect(corpo(0).containsKey('response_format'), isFalse);
    });
  });

  group('onde se usa', () {
    test('só no próprio PC (Ollama, LM Studio); a nuvem fica com o texto de hoje', () {
      expect(formSpecModesFor('http://127.0.0.1:11434/v1'), [
        FormSpecOutput.schema,
        FormSpecOutput.json,
        FormSpecOutput.text,
      ]);
      expect(formSpecModesFor('http://localhost:1234/v1'), hasLength(3));
      expect(formSpecModesFor('https://api.openai.com/v1'), [FormSpecOutput.text]);
      expect(formSpecModesFor('https://api.groq.com/openai/v1'), [FormSpecOutput.text]);
    });
  });
}
