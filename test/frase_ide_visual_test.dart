// O nome DartRAD Studio vai sempre com a frase «IDE visual para apps Flutter» (en: «visual IDE for Flutter apps»):
// no Sobre e no ecrã de boas-vindas, nas duas línguas do IDE.
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/dialogs.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _about(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1200, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: ideTheme(),
    home: Builder(
      builder: (context) => TextButton(onPressed: () => showAboutDartRad(context), child: const Text('abrir')),
    ),
  ));
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
}

Future<void> _welcome(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('a frase tem tradução inglesa', () {
    ideLanguage.value = 'en';
    expect(tr('IDE visual para apps Flutter'), 'visual IDE for Flutter apps');
  });

  for (final (lang, aviso) in [
    ('pt', 'Flutter e o logótipo associado são marcas da Google LLC. Dart e o logótipo associado são marcas da Google LLC. Não somos apoiados pela Google LLC nem temos ligação a ela.'),
    ('en', 'Flutter and the related logo are trademarks of Google LLC. Dart and the related logo are trademarks of Google LLC. We are not endorsed by or affiliated with Google LLC.'),
  ]) {
    testWidgets('Sobre ($lang): o aviso de marcas da Google LLC, igual ao do site', (tester) async {
      ideLanguage.value = lang;
      await _about(tester);
      expect(find.text(aviso), findsOneWidget);
    });
  }

  for (final (lang, frase) in [('pt', 'IDE visual para apps Flutter'), ('en', 'visual IDE for Flutter apps')]) {
    testWidgets('Sobre ($lang): o nome vem com a frase', (tester) async {
      ideLanguage.value = lang;
      await _about(tester);
      expect(find.text(frase), findsOneWidget);
    });

    testWidgets('boas-vindas ($lang): o nome vem com a frase', (tester) async {
      ideLanguage.value = lang;
      await _welcome(tester);
      expect(find.text(frase), findsOneWidget);
    });
  }
}
