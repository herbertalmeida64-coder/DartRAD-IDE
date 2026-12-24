// m5-ide-1-2-3: o editor do WidgetCode de um TWidgetHost (lib/ui/widget_code_editor.dart). Com o realce do Dart, e
// validado pelo analisador: com erros não se grava (o OK fica desligado e o erro aparece por baixo); vazio grava-se;
// Cancelar devolve null.
import 'package:dartrad_studio/ide/code_highlight.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:dartrad_studio/ui/widget_code_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<String? Function()> _abrir(WidgetTester tester, String code) async {
  String? r = 'por-abrir';
  await tester.pumpWidget(MaterialApp(
    theme: ideTheme(),
    home: Builder(
      builder: (c) => TextButton(
        onPressed: () async => r = await showWidgetCodeEditor(c, 'Host1.WidgetCode', code),
        child: const Text('abrir'),
      ),
    ),
  ));
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return () => r;
}

FilledButton _ok(WidgetTester tester) => tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'OK'));

void main() {
  testWidgets('abre com o código, com o realce do Dart, e o OK devolve o código mudado', (tester) async {
    final r = await _abrir(tester, "Text('olá')");
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller, isA<DartCodeController>(), reason: 'o realce do Dart');
    expect(field.controller!.text, "Text('olá')");
    await tester.enterText(find.byType(TextField), "Text('adeus')");
    await tester.pump();
    expect(_ok(tester).onPressed, isNotNull);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(r(), "Text('adeus')");
  });

  testWidgets('código que o analisador não lê: o erro aparece por baixo e o OK fica desligado', (tester) async {
    await _abrir(tester, "Text('olá')");
    await tester.enterText(find.byType(TextField), "Text('olá'");
    await tester.pump();
    expect(find.textContaining('Não se grava'), findsOneWidget);
    expect(_ok(tester).onPressed, isNull);
    await tester.enterText(find.byType(TextField), "Text('olá')");
    await tester.pump();
    expect(find.textContaining('Não se grava'), findsNothing);
    expect(_ok(tester).onPressed, isNotNull);
  });

  testWidgets('vazio grava-se (o host fica sem código); Cancelar devolve null', (tester) async {
    final r = await _abrir(tester, "Text('olá')");
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(r(), '');
    final c = await _abrir(tester, "Text('olá')");
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(c(), isNull);
  });

  testWidgets('os CR do Windows saem do código devolvido', (tester) async {
    final r = await _abrir(tester, "Text('olá')");
    await tester.enterText(find.byType(TextField), "Column(children: [\r\n  Text('a'),\r\n])");
    await tester.pump();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(r(), "Column(children: [\n  Text('a'),\n])");
  });
}
