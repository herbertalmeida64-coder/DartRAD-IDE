// P4 da 1.3 (project_widgets e ramos do host): os avisos da faixa do designer saem do core em
// português já preenchidos; em inglês o trLinha traduz-os pelos modelos de ideLinhasEnCore.
import 'package:dartrad_studio/core/codegen.dart' show hostSlotProblems;
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_widgets.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('a classe que já não existe: em pt igual, em inglês traduzida', () {
    final c = CompModel(type: 'TWidgetHost', name: 'w1', props: {projectClassKey: 'Cartao'});
    final pt = projectWidgetProblems(c, const []);
    expect(pt, ['A classe Cartao já não existe no projeto: o w1 fica como está.']);
    ideLanguage.value = 'en';
    expect(trLinha(pt.single), 'The class Cartao no longer exists in the project: w1 stays as it is.');
  });

  test('os outros avisos dos widgets do projeto e dos ramos têm inglês', () {
    ideLanguage.value = 'en';
    const casos = {
      'O código do w1 já não é um Cartao(…) que se leia.': 'The code of w1 is no longer a readable Cartao(…).',
      'O argumento cor já não existe em Cartao.': 'The argument cor no longer exists in Cartao.',
      'Há argumentos posicionais a mais para Cartao.': 'There are too many positional arguments for Cartao.',
      'Falta o argumento obrigatório titulo de Cartao.': 'The required argument titulo of Cartao is missing.',
      "O ramo '1a' do w1 não é um nome de variável (só letras, algarismos e _).":
          "The branch '1a' of w1 is not a variable name (only letters, digits and _).",
      "O ramo 'topo' do w1 tem 2 filho(s) mas o WidgetCode não usa 'topo': ficavam calados.":
          "The branch 'topo' of w1 has 2 child(ren) but the WidgetCode does not use 'topo': they would stay silent.",
      "O b1 está no ramo 'x', que o w1 não tem (Slots: topo, fundo).":
          "b1 is in the branch 'x', which w1 does not have (Slots: topo, fundo).",
    };
    casos.forEach((pt, en) => expect(trLinha(pt), en, reason: pt));
  });

  test('os ramos do host continuam em pt no core', () {
    final h = CompModel(type: 'TWidgetHost', name: 'w1', props: {
      'Slots': ['1a']
    });
    expect(hostSlotProblems(h).first, startsWith("O ramo '1a' do w1"));
  });
}
