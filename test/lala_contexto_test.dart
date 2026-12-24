// m5-ide-1-2-10: o contexto que o IDE manda ao modelo diz que a classe base gerada (TForm1Base) não se edita e
// que o código vai na unidade do formulário; e o painel do LaLa leva as propriedades reais dos componentes do
// formulário (o 9b mandou pôr código no TForm1Base e pôs «Label» num TEdit, 11/12).
import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/assistant_tools.dart';
import 'package:dartrad_studio/assistant/form_from_description.dart';
import 'package:dartrad_studio/assistant/jarvis.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';

/// A regra, como os três contextos a têm de dizer.
void _temARegra(String contexto, String onde) {
  expect(contexto, contains('TForm1Base'), reason: onde);
  expect(contexto, contains('não se edita'), reason: onde);
  expect(contexto, contains('unidade do formulário'), reason: onde);
  expect(contexto.toLowerCase(), contains('nunca dentro da classe base'), reason: onde);
}

void main() {
  test('a regra da classe base gerada está nas instruções do LaLa', () {
    _temARegra(jarvisInstructions, 'jarvisInstructions');
  });

  test('a regra está no prompt de sistema do Claude e dos compatíveis', () {
    _temARegra(assistantSystemPrompt, 'assistantSystemPrompt');
  });

  test('a regra está no pedido de Descrever o formulário (o código dos eventos)', () {
    _temARegra(formSpecSystemPrompt(), 'formSpecSystemPrompt');
  });

  test('Descrever o formulário diz qual é a propriedade do rótulo de cada campo', () {
    final s = formSpecSystemPrompt();
    expect(s, contains('LabelText'));
    expect(s, matches(RegExp(r'TEdit e TMemo[^\n]*LabelText')));
    expect(s, matches(RegExp(r'TComboBox[^\n]*\bLabel\b')));
  });

  test('o pedido do painel do LaLa leva a regra e as propriedades reais dos componentes do formulário', () {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    final root = newFormModel('Form1')
      ..children.addAll([
        CompModel(type: 'TEdit', name: 'EditEmail'),
        CompModel(type: 'TComboBox', name: 'ComboPais'),
      ]);
    for (final c in root.children) {
      c.parent = root;
    }
    ctl.loadInMemory(RadProject(dir: r'C:\x', name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: root, code: initialUserUnit('Form1')),
    ]);
    final a = Assistant(ctl, AssistantSettings());
    final pedido = a.jarvisPromptFor('Como valido o email?', const []);
    _temARegra(pedido, 'pedido do painel');
    expect(pedido, contains('[Propriedades dos componentes deste formulário]'));
    final edit = pedido.split('\n').firstWhere((l) => l.startsWith('TEdit'), orElse: () => '');
    expect(edit, contains('LabelText'), reason: 'a linha do TEdit com as propriedades reais');
    expect(edit, isNot(matches(RegExp(r'\bLabel\b'))), reason: 'o TEdit não tem Label');
    final combo = pedido.split('\n').firstWhere((l) => l.startsWith('TComboBox'), orElse: () => '');
    expect(combo, contains('Label'));
    expect(pedido.split('\n').where((l) => l.startsWith('TButton')), isEmpty, reason: 'só os tipos do formulário');
    expect(pedido, contains('[Pedido]\nComo valido o email?'));
  });
}
