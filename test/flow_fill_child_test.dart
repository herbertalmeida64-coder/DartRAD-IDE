// Numa coluna que não estica os filhos (AlignItems ao centro, ao início ou ao fim), um filho
// com Align = alTop ou alBottom enche a largura, como no Delphi; os outros ficam onde estavam.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

({TForm form, TFlowPanel col, TEdit edit, TButton button}) _form() {
  final f = TForm()
    ..titleBar = false
    ..width = 600
    ..height = 400;
  final col = f.add(
    TFlowPanel()
      ..padding = 0
      ..gap = 10
      ..autoSize = false
      ..alignItems = TFlowAlign.faCenter
      ..setBounds(0, 0, 600, 400),
  );
  final edit = col.add(
    TEdit()
      ..text = 'campo'
      ..setBounds(0, 0, 200, 40),
  );
  final button = col.add(
    TButton()
      ..caption = 'Entrar'
      ..setBounds(0, 0, 100, 36),
  );
  return (form: f, col: col, edit: edit, button: button);
}

Future<void> _show(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(600, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'App', form: f));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('como era: numa coluna ao centro o campo tem o Width dele, ao centro', (tester) async {
    final x = _form();
    await _show(tester, x.form);
    final e = tester.getRect(find.byType(TextField));
    expect(e.width, 200);
    expect(e.center.dx, 300);
  });

  testWidgets('Align = alTop no campo: enche a largura; o botão continua ao centro com o Width dele', (tester) async {
    final x = _form();
    x.edit.align = TAlign.alTop;
    await _show(tester, x.form);
    expect(tester.takeException(), isNull);
    final e = tester.getRect(find.byType(TextField));
    expect(e.left, 0);
    expect(e.width, 600);
    final b = tester.getRect(find.byType(ElevatedButton));
    expect(b.width, 100);
    expect(b.center.dx, 300);
    expect(b.top, greaterThan(e.bottom));
  });

  testWidgets('com AlignItems faEnd e alBottom: o filho enche e o outro encosta à direita', (tester) async {
    final x = _form();
    x.col.alignItems = TFlowAlign.faEnd;
    x.edit.align = TAlign.alBottom;
    await _show(tester, x.form);
    expect(tester.getRect(find.byType(TextField)).width, 600);
    expect(tester.getRect(find.byType(ElevatedButton)).right, 600);
  });

  testWidgets('num TScrollBox ao centro também', (tester) async {
    final f = TForm()
      ..titleBar = false
      ..width = 600
      ..height = 400;
    final box = f.add(
      TScrollBox()
        ..padding = 0
        ..alignItems = TFlowAlign.faCenter
        ..align = TAlign.alClient,
    );
    box.add(
      TEdit()
        ..align = TAlign.alTop
        ..setBounds(0, 0, 200, 40),
    );
    box.add(
      TButton()
        ..caption = 'Entrar'
        ..setBounds(0, 0, 100, 36),
    );
    await _show(tester, f);
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byType(TextField)).width, 600);
    expect(tester.getRect(find.byType(ElevatedButton)).center.dx, 300);
  });
}
