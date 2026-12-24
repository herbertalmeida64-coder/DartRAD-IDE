// m5-ide-1-3-15. FAB.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (style, size) in [
    (TButtonStyle.bsFab, 56.0), (TButtonStyle.bsFabSmall, 40.0), (TButtonStyle.bsFabLarge, 96.0),
  ]) {
    testWidgets('$style sem dimensões em posição fixa', (tester) async {
      final form = TForm()..m3Metrics = true..titleBar = false;
      final button = form.add(TButton()..style = style..icon = Icons.add);
      final icon = form.add(TIconButton()..style = style..top = 150);
      await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: form)));
      for (final control in [button, icon]) {
        final slot = find.byWidgetPredicate((w) => w is LayoutId && w.id == control);
        expect(tester.getSize(slot), Size.square(size));
        expect(tester.getSize(find.descendant(of: slot, matching: find.byType(FloatingActionButton))), Size.square(size));
      }
    });
  }

  testWidgets('o FAB estendido em fluxo cresce com o texto e conserva os 56 px', (tester) async {
    final panel = (TForm()..m3Metrics = true).add(TFlowPanel()..alignItems = TFlowAlign.faStart);
    panel.add(TButton()..style = TButtonStyle.bsFab..caption = 'Novo atendimento'..icon = Icons.add);
    await tester.pumpWidget(MaterialApp(theme: radTheme(), home: Material(child: Builder(builder: panel.build))));
    final size = tester.getSize(find.byType(FloatingActionButton));
    expect(size.height, 56);
    expect(size.width, greaterThan(75));
  });

  testWidgets('a caixa de TButton conserva as alturas dadas e repõe a natural no inspetor', (tester) async {
    final form = TForm()..m3Metrics = true..titleBar = false;
    final control = form.add(TButton()..width = 360..style = TButtonStyle.bsFab);
    final prop = metaOf('TButton').prop('Height')!;
    await tester.pumpWidget(MaterialApp(home: Material(child: RadLayout(container: form))));
    final slot = find.byWidgetPredicate((w) => w is LayoutId && w.id == control);
    for (final height in [25, 64, null]) {
      FormDoc.applyToMirror(control, prop, height);
      await tester.pumpAndSettle();
      expect(tester.getSize(slot).height, height ?? 56);
    }
  });

  test('o .rform conserva os bytes e o código distingue Height 25 da omissão', () {
    final form = newFormModel('Form1');
    final child = CompModel(type: 'TButton', name: 'C1')
      ..parent = form
      ..props.addAll({'Width': 75, 'Style': 'bsFab'});
    form.children.add(child);
    for (final height in [25, 64, null]) {
      if (height == null) {
        child.props.remove('Height');
      } else {
        child.props['Height'] = height;
      }
      final bytes = encodeForm(form);
      final model = decodeForm(bytes);
      final code = generateFormBase(model, m3Metrics: true);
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
