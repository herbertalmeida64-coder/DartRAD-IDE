// O nome visível é «DartRAD IDE»: nenhum texto desenhado nos ecrãs que mostram o nome (a escolha do estilo do
// primeiro arranque, as boas-vindas e o Sobre) diz «Studio», nem partido em pedaços («DartRAD» + « Studio»).
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/dialogs.dart';
import 'package:dartrad_studio/ui/modern/style_choice.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Todo o texto desenhado (cada RichText inteiro, com os pedaços juntos).
List<String> _textos(WidgetTester t) => find
    .byWidgetPredicate((w) => w is RichText)
    .evaluate()
    .map((e) => (e.widget as RichText).text.toPlainText())
    .toList();

void _semStudio(WidgetTester t) {
  final restos = _textos(t).where((s) => s.contains('Studio')).toList();
  expect(restos, isEmpty);
  expect(_textos(t).any((s) => s.contains('DartRAD IDE')), isTrue, reason: _textos(t).join(' | '));
}

void _ecra(WidgetTester t, Size size) {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  for (final lang in ['pt', 'en']) {
    testWidgets('escolha do estilo ($lang): diz DartRAD IDE e nenhum texto tem «Studio»', (t) async {
      ideLanguage.value = lang;
      _ecra(t, const Size(1400, 1000));
      await t.pumpWidget(MaterialApp(theme: ideTheme(), home: StyleChoicePage(onContinue: (_) {})));
      await t.pumpAndSettle();
      _semStudio(t);
    });

    testWidgets('boas-vindas ($lang): diz DartRAD IDE e nenhum texto tem «Studio»', (t) async {
      ideLanguage.value = lang;
      _ecra(t, const Size(1600, 1000));
      final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
      await t.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
      await t.pumpAndSettle();
      _semStudio(t);
    });

    testWidgets('Sobre ($lang): diz DartRAD IDE e nenhum texto tem «Studio»', (t) async {
      ideLanguage.value = lang;
      _ecra(t, const Size(1200, 1000));
      await t.pumpWidget(MaterialApp(
        theme: ideTheme(),
        home: Builder(
          builder: (context) => TextButton(onPressed: () => showAboutDartRad(context), child: const Text('abrir')),
        ),
      ));
      await t.tap(find.text('abrir'));
      await t.pumpAndSettle();
      _semStudio(t);
    });
  }
}
