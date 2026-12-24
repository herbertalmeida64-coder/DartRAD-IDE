// m5-ide-1-2-13, parte 2: Projeto ▸ Tema, com as amostras Claro e Escuro ao mesmo tempo e os avisos de contraste.
import 'package:dartrad_studio/runtime/dartrad.dart' show clHighlight;
import 'package:dartrad_studio/ui/tema_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('os esquemas Claro e Escuro nascem da semente como no runtime (radTheme), com as substituições', () {
    final base = projectSchemes();
    expect(base.light, ColorScheme.fromSeed(seedColor: clHighlight));
    expect(base.dark.brightness, Brightness.dark);
    final s = projectSchemes(seed: '#336699', error: '#FF0000');
    expect(s.light.primary, isNot(base.light.primary));
    expect(s.light.error, const Color(0xFFFF0000));
    expect(s.dark.error, const Color(0xFFFF0000), reason: 'a substituição vale nos dois modos');
    // Um texto que não é cor fica como a do DartRAD (não rebenta o diálogo).
    expect(projectSchemes(seed: 'nada').light, base.light);
  });

  test('os avisos dizem o modo, o par e a razão; o esquema da semente por omissão não tem nenhum', () {
    expect(themeContrastWarnings(projectSchemes()), isEmpty);
    final mau = projectSchemes(error: '#FFFFFF');
    final w = themeContrastWarnings(mau);
    expect(w, contains(startsWith('Claro · onError sobre error · ')));
    expect(w.every((x) => x.contains('mínimo 4,5:1')), isTrue);
  });

  testWidgets('o diálogo mostra as duas amostras, atualiza-as ao escrever e Repor volta ao herdado', (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ProjectThemeResult? r;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (c) => TextButton(
          onPressed: () async => r = await showProjectThemeDialog(c, seed: '#336699'),
          child: const Text('abrir'),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('amostra-Claro')), findsOneWidget);
    expect(find.byKey(const ValueKey('amostra-Escuro')), findsOneWidget);
    Color primaryOf(String mode) =>
        Theme.of(tester.element(find.byKey(ValueKey('dentro-$mode')))).colorScheme.primary;
    final antes = primaryOf('Claro');
    await tester.enterText(find.byKey(const ValueKey('cor-seed')), '#CC3300');
    await tester.pump();
    expect(primaryOf('Claro'), isNot(antes), reason: 'a amostra segue a semente ao vivo');
    await tester.enterText(find.byKey(const ValueKey('cor-error')), '#FFFFFF');
    await tester.pump();
    expect(find.textContaining('onError sobre error'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('repor-error')));
    await tester.pump();
    expect(find.textContaining('onError sobre error'), findsNothing);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(r!.colors, (seed: '#CC3300', secondary: '', tertiary: '', error: ''));
    expect(r!.block, isNull);
  });

  testWidgets('uma cor que não se lê fica a vermelho e o OK não aceita', (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (c) => TextButton(onPressed: () => showProjectThemeDialog(c), child: const Text('abrir')),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('cor-secondary')), 'abc');
    await tester.pump();
    expect(find.text('Cor inválida: #RRGGBB ou um nome clXxx'), findsOneWidget);
    final ok = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'OK'));
    expect(ok.onPressed, isNull);
    await tester.enterText(find.byKey(const ValueKey('cor-secondary')), 'clRed');
    await tester.pump();
    expect(find.text('Cor inválida: #RRGGBB ou um nome clXxx'), findsNothing);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'OK')).onPressed, isNotNull);
  });
}
