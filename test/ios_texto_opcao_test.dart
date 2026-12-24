// m5-ide-1-3-65: a página iOS (psCupertino) do DartRAD é um CupertinoPageScaffold dentro de um Scaffold do
// Material, e o texto herdava o bodyMedium do M3 (14, altura 1,43). Com «Medidas Material 3» passa a herdar o
// estilo do CupertinoApp (CupertinoSystemText 17, sem altura de linha); sem a opção fica como estava.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<TextStyle> _estiloDoTexto(WidgetTester tester, {required bool m3, TPageStyle page = TPageStyle.psCupertino}) async {
  tester.view.physicalSize = const Size(390, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..caption = 'T'
    ..width = 390
    ..height = 600
    ..pageStyle = page
    ..m3Metrics = m3;
  f.add(TLabel()
    ..caption = 'Texto'
    ..parentFont = true
    ..autoSize = true);
  await tester.pumpWidget(RadApp(title: 'App', form: f));
  await tester.pumpAndSettle();
  return DefaultTextStyle.of(tester.element(find.text('Texto'))).style;
}

void main() {
  testWidgets('com a opção, o texto da página iOS tem o estilo do CupertinoApp (17, sem altura de linha)', (tester) async {
    final style = await _estiloDoTexto(tester, m3: true);
    expect(style.fontSize, 17);
    expect(style.height, isNull);
    expect(style.letterSpacing, closeTo(-0.41, 0.001));
  });

  testWidgets('sem a opção, o texto da página iOS fica como estava (bodyMedium do Material)', (tester) async {
    final style = await _estiloDoTexto(tester, m3: false);
    expect(style.fontSize, 14);
    expect(style.height, closeTo(1.43, 0.001));
  });

  testWidgets('a página Material não muda com a opção', (tester) async {
    final com = await _estiloDoTexto(tester, m3: true, page: TPageStyle.psMaterial);
    final sem = await _estiloDoTexto(tester, m3: false, page: TPageStyle.psMaterial);
    expect(com.fontSize, sem.fontSize);
    expect(com.height, sem.height);
  });
}
