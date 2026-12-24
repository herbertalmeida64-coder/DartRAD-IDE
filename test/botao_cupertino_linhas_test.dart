// m5-ide-1-3-77: com «Medidas fiéis ao Flutter» (m3Metrics), o TButton nos estilos Cupertino parte o texto em várias
// linhas, como o CupertinoButton (sem maxLines nem reticências). Sem a opção fica como sempre: uma linha com «…».
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _longo = 'Bottom Automatic mode e mais um bocado de texto para não caber';

Future<Text> _texto(WidgetTester tester, TButtonStyle style, {required bool fiel}) async {
  final f = TForm()..titleBar = false;
  if (fiel) f.m3Metrics = true;
  f.add(TButton()
    ..caption = _longo
    ..style = style
    ..width = 160);
  tester.view.physicalSize = const Size(400, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
  await tester.pumpAndSettle();
  return tester.widget<Text>(find.descendant(of: find.byType(CupertinoButton), matching: find.byType(Text)));
}

void main() {
  for (final estilo in [TButtonStyle.bsCupertino, TButtonStyle.bsCupertinoFilled]) {
    testWidgets('$estilo com Medidas fiéis: o texto parte em várias linhas', (tester) async {
      final t = await _texto(tester, estilo, fiel: true);
      expect(t.maxLines, isNull);
      expect(t.overflow, isNull);
    });

    testWidgets('$estilo sem Medidas fiéis: uma linha com reticências (igual a hoje)', (tester) async {
      final t = await _texto(tester, estilo, fiel: false);
      expect(t.maxLines, 1);
      expect(t.overflow, TextOverflow.ellipsis);
    });
  }

  testWidgets('os outros estilos não mudam com Medidas fiéis', (tester) async {
    final f = TForm()
      ..titleBar = false
      ..m3Metrics = true;
    f.add(TButton()
      ..caption = _longo
      ..width = 160);
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
    await tester.pumpAndSettle();
    final t = tester.widget<Text>(find.descendant(of: find.byType(ElevatedButton), matching: find.byType(Text)));
    expect(t.maxLines, 1);
  });
}
