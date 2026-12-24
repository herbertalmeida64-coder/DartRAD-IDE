import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('menu da app: Ctrl+Q e F1 chamam o OnClick dos itens', (tester) async {
    final f = TForm()..caption = 'Teste';
    final menu = f.add(TMainMenu());
    final fich = menu.add(TMenuItem()..caption = '&Ficheiro');
    final sair = fich.add(TMenuItem()
      ..caption = '&Sair'
      ..shortCut = 'Ctrl+Q');
    final sobre = fich.add(TMenuItem()
      ..caption = 'Sobre'
      ..shortCut = 'F1');
    final desligado = fich.add(TMenuItem()
      ..caption = 'Desligado'
      ..shortCut = 'Ctrl+D'
      ..enabled = false);
    final clicked = <String>[];
    for (final it in [sair, sobre, desligado]) {
      it.onClick = (s) => clicked.add((s as TMenuItem).caption);
    }
    await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
    await tester.pumpAndSettle();
    expect(find.text('Ficheiro'), findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.f1);
    expect(clicked, ['&Sair', 'Sobre']);

    // Pelo rato: abrir Ficheiro e clicar em Sair
    await tester.tap(find.text('Ficheiro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    expect(clicked.last, '&Sair');
  });
}
