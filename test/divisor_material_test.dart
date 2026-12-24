// m5-ide-1-3-18. O separador autónomo da unidade visuals.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_visuals.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a caixa do separador autónomo acompanha o Divider Material', (tester) async {
    final panel = (TForm()..m3Metrics = true).add(TFlowPanel()..alignItems = TFlowAlign.faStart);
    final divider = panel.add(TDivider()..width = 180);
    await tester.pumpWidget(MaterialApp(home: Material(child: Builder(builder: panel.build))));
    expect(tester.getSize(find.byKey(ObjectKey(divider))).height, 16);
    expect(tester.getSize(find.byType(Divider)).height, 16);
    expect(tester.widget<Divider>(find.byType(Divider)).thickness, 1);
    divider.orientation = TDividerOrientation.doVertical;
    FormDoc.applyToMirror(divider, metaOf('TDivider').prop('Width')!, null);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(ObjectKey(divider))).width, 16);
  });

  testWidgets('a caixa de TDivider conserva as alturas dadas e repõe a natural no inspetor', (tester) async {
    final form = TForm()..m3Metrics = true..titleBar = false;
    final control = form.add(TDivider()..width = 360);
    final prop = metaOf('TDivider').prop('Height')!;
    await tester.pumpWidget(MaterialApp(home: Material(child: RadLayout(container: form))));
    final slot = find.byWidgetPredicate((w) => w is LayoutId && w.id == control);
    for (final height in [25, 64, null]) {
      FormDoc.applyToMirror(control, prop, height);
      await tester.pumpAndSettle();
      expect(tester.getSize(slot).height, height ?? 16);
    }
  });

  test('o .rform conserva os bytes e o código distingue Height 25 da omissão', () {
    final form = newFormModel('Form1');
    final child = CompModel(type: 'TDivider', name: 'C1')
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
