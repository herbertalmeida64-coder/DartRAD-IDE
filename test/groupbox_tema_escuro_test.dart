// O título do TGroupBox no tema escuro (encontrado na verificação nas plataformas, m6-plataformas-1-3-1):
// sem fontColor, o título pintava-se a Colors.black87 também no escuro e não se lia (Web e Windows). Passa
// a ser o onSurface do tema, como o título do TRadioGroup; uma fontColor dada continua a mandar.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, TForm f, ThemeMode mode) async {
  tester.view.physicalSize = const Size(400, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      darkTheme: radTheme(brightness: Brightness.dark),
      themeMode: mode,
      home: TFormView(form: f),
    ),
  );
  await tester.pumpAndSettle();
}

TForm _form({Color? fontColor}) {
  final g = TGroupBox()
    ..caption = 'Grupo'
    ..left = 16
    ..top = 16
    ..width = 200
    ..height = 100;
  if (fontColor != null) g.fontColor = fontColor;
  return TForm()
    ..caption = 'Caixa'
    ..width = 400
    ..height = 500
    ..add(g);
}

/// A cor do título que o pintor do TGroupBox recebe.
Color? _corDoTitulo(WidgetTester tester) {
  final pintores = [
    for (final c in tester.widgetList<CustomPaint>(find.byType(CustomPaint)))
      if (c.painter != null && c.painter.runtimeType.toString() == '_GroupBoxPainter') c.painter!,
  ];
  expect(pintores, hasLength(1));
  return ((pintores.single as dynamic).style as TextStyle).color;
}

ColorScheme _cores(WidgetTester tester) => Theme.of(tester.element(find.byType(Scaffold))).colorScheme;

void main() {
  testWidgets('tema escuro: o título lê-se (onSurface do tema, não preto)', (tester) async {
    await _show(tester, _form(), ThemeMode.dark);
    final cor = _corDoTitulo(tester);
    expect(cor, _cores(tester).onSurface);
    expect(cor, isNot(Colors.black87));
  });

  testWidgets('tema claro: o onSurface do tema', (tester) async {
    await _show(tester, _form(), ThemeMode.light);
    expect(_corDoTitulo(tester), _cores(tester).onSurface);
  });

  testWidgets('uma fontColor dada continua a mandar', (tester) async {
    await _show(tester, _form(fontColor: clRed), ThemeMode.dark);
    expect(_corDoTitulo(tester), clRed);
  });
}
