// Decisão do Líder (10/12): o Claude e a nuvem levam o catálogo inteiro; quando o catálogo inteiro passa o teto
// de 20000 (com folga: a partir de 18500), passam também à seleção por relevância, com uma folga maior que a dos
// modelos locais (até 24 tipos, e 18000 caracteres), em vez de um teto novo. O teto é const: os testes medem o
// gatilho passando outro teto às funções (o parâmetro `ceiling`). Os testes NÃO dependem do tamanho real do
// catálogo (que cresce com cada componente): o que mede o real é só o teste do teto, no fim.
import 'dart:io';

import 'package:dartrad_studio/assistant/anthropic_client.dart';
import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/form_from_description.dart';
import 'package:dartrad_studio/assistant/providers.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';

class _ClaudeFalso extends ClaudeClient {
  _ClaudeFalso(this.vistos) : super(apiKey: 'k');
  final List<String> vistos;

  @override
  Future<ClaudeTurn> stream(
    Map<String, Object?> body, {
    List<String> betas = const [],
    ClaudeListener? listener,
    CancelToken? cancel,
  }) async {
    vistos.add('${body['system']}');
    return ClaudeTurn()..content.add({'type': 'text', 'text': '{"componentes": []}'});
  }
}

/// Um teto em que o catálogo inteiro, qualquer que seja o tamanho, já não tem a folga.
const _tetoApertado = formSpecCloudMargin + 1;

/// Um teto em que o catálogo inteiro, qualquer que seja o tamanho, tem folga de sobra.
const _tetoFolgado = 1 << 30;

void main() {
  late Directory tmp;

  setUp(() => tmp = Directory.systemTemp.createTempSync('dartrad_nuvem'));
  tearDown(() => tmp.deleteSync(recursive: true));

  const descricao = 'um ecrã com gráfico, mapa, tabela de dados, imagem, áudio, abas e uma lista de tarefas';

  StudioController controlador() {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    ctl.loadInMemory(RadProject(dir: tmp.path, name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    return ctl;
  }

  test('com o catálogo abaixo do teto menos a folga, a nuvem e o Claude levam o inteiro', () {
    final inteiro = formSpecSystemPrompt();
    expect(formCatalogTooBigForCloud(ceiling: _tetoFolgado), isFalse, reason: '${inteiro.length} caracteres');
    expect(formSpecSystemFor(inteiro, formSpecUserPrompt(descricao, 'F'), local: false, ceiling: _tetoFolgado), inteiro);
    expect(formSpecSystemFor(inteiro, 'u', local: false, pares: true, ceiling: _tetoFolgado), formSpecSystemPrompt(pares: true));
  });

  test('o gatilho tem folga: dispara 1500 caracteres antes do teto, nos dois pedidos', () {
    final maior = [formSpecSystemPrompt().length, formSpecSystemPrompt(pares: true).length].reduce((a, b) => a > b ? a : b);
    expect(formCatalogTooBigForCloud(ceiling: maior + formSpecCloudMargin), isFalse, reason: 'o inteiro cabe, sem folga a mais');
    expect(formCatalogTooBigForCloud(ceiling: maior + formSpecCloudMargin - 1), isTrue);
  });

  test('passado o gatilho, a nuvem leva a seleção, maior que a dos locais e dentro do orçamento da nuvem', () {
    expect(formCatalogTooBigForCloud(ceiling: _tetoApertado), isTrue);
    final inteiro = formSpecSystemPrompt();
    final user = formSpecUserPrompt(descricao, 'F');
    final nuvem = formSpecSystemFor(inteiro, user, local: false, ceiling: _tetoApertado);
    final local = formSpecSystemFor(inteiro, user, local: true);
    expect(isFormSpecRequest(inteiro), isTrue);
    expect(nuvem.length, lessThan(inteiro.length));
    expect(nuvem.length, lessThanOrEqualTo(formSpecCloudBudget));
    expect(nuvem.length, greaterThan(local.length), reason: 'a nuvem tem mais folga que os locais');
    final tiposNuvem = formSpecTypesFor(descricao, local: false);
    final tiposLocal = formSpecTypesFor(descricao, local: true);
    expect(tiposNuvem.length, greaterThan(tiposLocal.length));
    expect(tiposNuvem.length, lessThanOrEqualTo(24));
    expect(tiposLocal.length, lessThanOrEqualTo(14));
    expect(tiposNuvem, containsAll(tiposLocal));
    // O pedido com os pares (esquema) segue a mesma regra.
    expect(formSpecSystemFor(inteiro, user, local: false, pares: true, ceiling: _tetoApertado).length, lessThan(inteiro.length));
  });

  test('a seleção da nuvem nunca passa do orçamento da nuvem, nem com todos os tipos pedidos nem sem pontos', () {
    for (final d in ['', 'x', formSpecCatalog().split('\n').map((l) => l.split(RegExp('[ :]')).first).join(' ')]) {
      final t = formSpecTypesFor(d, local: false);
      expect(formSpecSystemPrompt(types: t).length, lessThanOrEqualTo(formSpecCloudBudget));
      expect(formSpecSystemPrompt(pares: true, types: t).length, lessThanOrEqualTo(formSpecCloudBudget));
      expect(t.length, lessThanOrEqualTo(28));
    }
  });

  test('os URL dizem se levam a seleção: os locais sempre, a nuvem só passado o gatilho', () {
    expect(formCatalogIsSelectedFor('http://localhost:11434/v1'), isTrue);
    expect(formCatalogIsSelectedFor('https://api.groq.com/openai/v1', ceiling: _tetoFolgado), isFalse);
    expect(formCatalogIsSelectedFor('https://api.groq.com/openai/v1', ceiling: _tetoApertado), isTrue);
    expect(formCatalogIsSelectedFor('https://api.anthropic.com', ceiling: _tetoApertado), isTrue);
  });

  test('os fornecedores dizem ao diálogo se são locais (que seleção enviaram)', () {
    final s = AssistantSettings()
      ..storageFile = File('${tmp.path}${Platform.pathSeparator}a.json')
      ..providers.add(CompatProvider(id: 'nuvem', preset: 'outro', name: 'Groq', baseUrl: 'https://api.groq.com/openai/v1', model: 'm'))
      ..providers.add(CompatProvider(id: 'local', preset: 'outro', name: 'Ollama', baseUrl: 'http://localhost:11434/v1', model: 'm'));
    final a = Assistant(controlador(), s);
    s.activeProvider = 'nuvem';
    expect(a.backend.formCatalogLocal, isFalse, reason: 'leva a seleção da nuvem (24 tipos), não a dos locais (14)');
    expect(a.backend.selectsFormCatalog, formCatalogTooBigForCloud(), reason: 'a nuvem só leva a seleção passado o gatilho');
    s.activeProvider = 'local';
    expect(a.backend.formCatalogLocal, isTrue);
    expect(a.backend.selectsFormCatalog, isTrue);
    s.activeProvider = 'claude';
    expect(a.backend.formCatalogLocal, isFalse);
    expect(a.backend.selectsFormCatalog, formCatalogTooBigForCloud(), reason: 'o Claude segue a mesma regra da nuvem');
  });

  test('o Claude manda o que o gatilho decide (o inteiro, ou a seleção da nuvem passado ele) e outro prompt fica como está', () async {
    final vistos = <String>[];
    final s = AssistantSettings()..storageFile = File('${tmp.path}${Platform.pathSeparator}b.json');
    s.activeProvider = 'claude';
    await s.setApiKey('chave-de-teste');
    final a = Assistant(controlador(), s, clientFactory: (k, u) => _ClaudeFalso(vistos));
    final inteiro = formSpecSystemPrompt();
    await a.generateOnce(inteiro, formSpecUserPrompt(descricao, 'F'));
    final pedido = formSpecUserPrompt(descricao, 'F');
    expect(vistos.single, formSpecSystemFor(inteiro, pedido, local: false));
    if (formCatalogTooBigForCloud()) {
      expect(vistos.single.length, lessThan(inteiro.length), reason: 'passado o gatilho: a seleção da nuvem');
    } else {
      expect(vistos.single, inteiro, reason: 'antes do gatilho: o catálogo inteiro');
    }
    vistos.clear();
    await a.generateOnce('outro sistema', 'u');
    expect(vistos.single, 'outro sistema');
  });

  test('acima do gatilho, o Claude e a nuvem levam a seleção por relevância (comportamento previsto, com o teto injetado)', () {
    final inteiro = formSpecSystemPrompt();
    final user = formSpecUserPrompt(descricao, 'F');
    expect(formCatalogIsSelectedFor('https://api.anthropic.com', ceiling: _tetoApertado), isTrue);
    final sel = formSpecSystemFor(inteiro, user, local: false, ceiling: _tetoApertado);
    expect(sel, isNot(inteiro));
    expect(sel.length, lessThanOrEqualTo(formSpecCloudBudget));
    final tipos = formSpecTypesFor(descricao, local: false);
    expect(tipos, isNotEmpty);
    expect(sel, contains(tipos.first), reason: 'a seleção leva os tipos que a descrição pede');
  });

  // Decisão do Líder (17/12): o teto NÃO sobe. Se o catálogo inteiro (nos dois pedidos) passar dos 20000 caracteres,
  // este teste falha: há que tirar texto ao catálogo, não mudar o teto.
  test('o catálogo inteiro nunca passa os 20000 caracteres do teto (o teto não sobe)', () {
    expect(formSpecCloudCeiling, 20000, reason: 'o teto é decisão do Líder: não se sobe');
    final sem = formSpecSystemPrompt().length;
    final pares = formSpecSystemPrompt(pares: true).length;
    expect(sem, lessThanOrEqualTo(20000), reason: 'o pedido de sempre mede $sem caracteres');
    expect(pares, lessThanOrEqualTo(20000), reason: 'o pedido dos pares mede $pares caracteres');
  });
}
