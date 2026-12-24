// m5-ide-1-3-20. IconButton.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final style in [
    TButtonStyle.bsText, TButtonStyle.bsFilled, TButtonStyle.bsElevated, TButtonStyle.bsOutlined,
  ]) {
    testWidgets('botão de ícone $style em posição fixa, também com dimensões dadas', (tester) async {
      var taps = 0;
      final form = TForm()..titleBar = false;
      final control = form.add(TIconButton()
        ..style = style
        ..icon = Icons.add
        ..onClick = (_) => taps++);
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(useMaterial3: true, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
        home: TFormView(form: form),
      ));
      await tester.pumpAndSettle();
      final slot = find.byWidgetPredicate((w) => w is LayoutId && w.id == control);
      final button = find.descendant(of: slot, matching: find.byType(IconButton));
      expect(tester.getSize(slot), const Size.square(48));
      expect(tester.getSize(button), const Size.square(48));
      expect(tester.getSize(find.byIcon(Icons.add)), const Size.square(24));
      await tester.tapAt(tester.getRect(button).bottomCenter - const Offset(0, 2));
      await tester.pumpAndSettle();
      expect(taps, 1);
      control
        ..width = 75
        ..height = 25
        ..iconSize = 16;
      await tester.pumpAndSettle();
      expect(tester.getSize(slot), const Size(75, 25));
      expect(tester.getSize(find.byIcon(Icons.add)), const Size.square(16));
    });
  }

  testWidgets('a caixa de TIconButton conserva as alturas dadas e repõe a natural no inspetor', (tester) async {
    final form = TForm()..titleBar = false;
    final control = form.add(TIconButton()..width = 360);
    final prop = metaOf('TIconButton').prop('Height')!;
    await tester.pumpWidget(MaterialApp(home: Material(child: RadLayout(container: form))));
    final slot = find.byWidgetPredicate((w) => w is LayoutId && w.id == control);
    for (final height in [25, 64, null]) {
      FormDoc.applyToMirror(control, prop, height);
      await tester.pumpAndSettle();
      expect(tester.getSize(slot).height, height ?? 48);
    }
  });

  test('o .rform conserva os bytes e o código distingue Height 25 da omissão', () {
    final form = newFormModel('Form1');
    final child = CompModel(type: 'TIconButton', name: 'C1')
      ..parent = form
      ..props.addAll({'Width': 75});
    form.children.add(child);
    for (final height in [25, 64, null]) {
      if (height == null) {
        child.props.remove('Height');
      } else {
        child.props['Height'] = height;
      }
      final bytes = encodeForm(form);
      final model = decodeForm(bytes);
      final code = generateFormBase(model);
      expect(encodeForm(model), bytes);
      expect(code, contains('..width = 75'));
      if (height == null) {
        expect(code, isNot(contains('..height = ')));
      } else {
        expect(code, contains('..height = $height'));
      }
    }
  });
}
