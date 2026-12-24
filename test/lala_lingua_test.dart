// C2, item 1 (11/12): o assistente responde na língua do IDE. As instruções mandavam sempre «português de Portugal»,
// e com o IDE em inglês o 9B respondeu em português. Agora a língua vai no pedido, pela língua do IDE; uma língua
// pedida pelo utilizador na pergunta ganha.
import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/assistant_tools.dart';
import 'package:dartrad_studio/assistant/jarvis.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:flutter_test/flutter_test.dart';

String _pedidoLala() {
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  ctl.loadInMemory(RadProject(dir: r'C:\x', name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
    (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
  ]);
  return Assistant(ctl, AssistantSettings()).jarvisPromptFor('Como leio um JSON?', const []);
}

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('as instruções fixas já não mandam a língua (vai no pedido, pela língua do IDE)', () {
    expect(jarvisInstructions, isNot(contains('português de Portugal')));
    expect(assistantSystemPrompt, isNot(contains('português de Portugal')));
  });

  test('IDE em português: o pedido do LaLa e o do Claude pedem português de Portugal, não do Brasil', () {
    ideLanguage.value = 'pt';
    for (final (onde, texto) in [('LaLa', _pedidoLala()), ('Claude', assistantSystemPromptFor())]) {
      expect(texto, contains('Responde em português de Portugal (não do Brasil)'), reason: onde);
      expect(texto, isNot(contains('Answer in English')), reason: onde);
    }
  });

  test('IDE em inglês: o pedido do LaLa e o do Claude pedem inglês', () {
    ideLanguage.value = 'en';
    for (final (onde, texto) in [('LaLa', _pedidoLala()), ('Claude', assistantSystemPromptFor())]) {
      expect(texto, contains('Answer in English'), reason: onde);
      expect(texto, isNot(contains('português de Portugal')), reason: onde);
    }
  });

  test('a língua pedida pelo utilizador ganha (fica dito no pedido)', () {
    for (final lang in ['pt', 'en']) {
      ideLanguage.value = lang;
      expect(responseLanguageLine().toLowerCase(), anyOf(contains('salvo se'), contains('unless')), reason: lang);
    }
  });
}
