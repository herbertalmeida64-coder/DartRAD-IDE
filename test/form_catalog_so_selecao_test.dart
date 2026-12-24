// Decisão do Líder (10/12): nenhum fornecedor LOCAL recebe o catálogo inteiro, nem pelo assistente (Ollama, LM
// Studio) nem pela ponte da LaLa; levam a seleção por relevância, que mede ≤ 13500 mesmo com todos os
// componentes novos dentro (este teste percorre o catálogo todo: cobre a L1a e, quando entrarem, a L1b, a L1c…).
//
// NOTA (decisão do Líder, 10/12): o teto de 20000 do catálogo INTEIRO (nuvem e Claude) não se sobe outra vez.
// Quando os lotes L4 a L6 levarem o catálogo inteiro perto dos 20000, a nuvem passa a receber também a seleção
// por relevância (com folga maior) em vez de um teto novo.
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/form_from_description.dart';
import 'package:dartrad_studio/assistant/providers.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'openai_compat_test.dart' show FakeOpenAi, Resposta, fim, texto;

/// O teto do catálogo inteiro (a nuvem e o Claude): não se sobe; ver a nota acima.
const _tetoCatalogoInteiro = 20000;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  late FakeOpenAi api;
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('dartrad_so_selecao');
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

  const descricao = 'um ecrã de inscrição com nome e email';
  final inteiro = formSpecSystemPrompt();

  test('o catálogo inteiro cabe no teto de 20000 (e passa dos 13500: por isso os locais levam a seleção)', () {
    expect(inteiro.length, lessThan(_tetoCatalogoInteiro));
    expect(formSpecSystemPrompt(pares: true).length, lessThan(_tetoCatalogoInteiro));
    expect(inteiro.length, greaterThan(formSpecBudget), reason: 'se deixar de passar, a seleção já não faz falta: rever');
  });

  for (final (nome, recusas) in [
    ('esquema', 0),
    ('json (o servidor recusou o esquema)', 1),
    ('texto (recusou o esquema e o json)', 2),
  ]) {
    test('Ollama e LM Studio, modo $nome: o pedido nunca leva o catálogo inteiro', () async {
      for (var i = 0; i < recusas; i++) {
        api.respostas.add(Resposta.json({
          'error': {'message': "'response_format.type' must be 'json_schema' or 'text'"},
        }, status: 400));
      }
      api.respostas.add(Resposta.sse([texto('{"componentes": []}'), fim('stop')]));
      final p = CompatProvider(id: 'local-1', preset: 'outro', name: 'Ollama', baseUrl: api.url, model: 'qwen3:4b');
      final s = definicoes()..providers.add(p);
      s.activeProvider = 'local-1';
      await Assistant(controlador(), s).generateOnce(inteiro, formSpecUserPrompt(descricao, 'FormA'));
      expect(api.pedidos, hasLength(recusas + 1));
      for (final pedido in api.pedidos) {
        final sistema = ((pedido.corpo!['messages'] as List)[0] as Map)['content'] as String;
        expect(sistema.length, lessThanOrEqualTo(formSpecBudget));
        expect(sistema.length, lessThan(inteiro.length));
        expect(sistema, isNot(contains('TSupabaseTable:')), reason: 'um tipo que a descrição não pede');
        expect(sistema, contains('TEdit:'));
      }
    });
  }

  test('o LaLa (direto ao Ollama) também leva a seleção, nunca o catálogo inteiro', () async {
    api.respostas.add(Resposta.sse([texto('{"componentes": []}'), fim('stop')]));
    final a = Assistant(controlador(), definicoes(), lalaOllamaUrl: api.url);
    expect(a.settings.provider, 'jarvis');
    await a.generateOnce(inteiro, formSpecUserPrompt(descricao, 'FormA'));
    expect(api.pedidos, hasLength(1));
    final mensagens = api.pedidos.single.corpo!['messages'] as List;
    final pedido = '${(mensagens.first as Map)['content']}';
    expect(pedido, isNot(contains('TSupabaseTable:')));
    expect(pedido, contains('TEdit:'));
    expect(pedido.length, lessThan(inteiro.length));
    expect(pedido.length, lessThanOrEqualTo(formSpecBudget + 400));
  });

  test('um prompt que não é o do formulário não se reduz no LaLa', () async {
    api.respostas.add(Resposta.sse([texto('ok'), fim('stop')]));
    await Assistant(controlador(), definicoes(), lalaOllamaUrl: api.url).generateOnce('outro sistema', 'u');
    final mensagens = api.pedidos.single.corpo!['messages'] as List;
    expect('${(mensagens.first as Map)['content']}', startsWith('outro sistema'));
  });

  group('a seleção mede ≤ 13500 com todos os componentes do catálogo', () {
    final tipos = [for (final m in radComponents) m.type];

    test('uma descrição com o nome de cada tipo, um a um', () {
      for (final t in tipos) {
        final sel = relevantTypes('um ecrã com $t');
        expect(formSpecSystemPrompt(types: sel).length, lessThanOrEqualTo(formSpecBudget), reason: t);
        expect(formSpecSystemPrompt(pares: true, types: sel).length, lessThanOrEqualTo(formSpecBudget), reason: t);
      }
    });

    test('uma descrição que nomeia todos os tipos de uma vez, e a vazia', () {
      for (final d in [tipos.join(' '), '']) {
        final sel = relevantTypes(d);
        expect(sel.length, lessThanOrEqualTo(18));
        expect(formSpecSystemPrompt(types: sel).length, lessThanOrEqualTo(formSpecBudget));
        expect(formSpecSystemPrompt(pares: true, types: sel).length, lessThanOrEqualTo(formSpecBudget));
      }
    });

    test('os componentes das unidades opcionais também entram na seleção quando se pedem', () {
      final catalogo = formSpecCatalog();
      for (final t in tipos.where((t) => radMeta[t]!.unit != null && RegExp('^$t[ :]', multiLine: true).hasMatch(catalogo))) {
        expect(relevantTypes('um ecrã com $t'), contains(t), reason: t);
      }
    });
  });
}
