// m5-ide-1-4-8. O TTrackBar segue o Slider com a opção do projeto «Medidas fiéis ao
// Flutter» (m3Metrics); sem ela os projetos existentes ficam iguais.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('TTrackBar sem Height mede o mesmo que o Slider M3 e aceita toque na margem', (tester) async {
    final form = TForm()..m3Metrics = true;
    final panel = form.add(TFlowPanel()..alignItems = TFlowAlign.faStart);
    final control = panel.add(TTrackBar()
      ..width = 320
      ..position = 5);
    const native = ValueKey('referência');
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(useMaterial3: true, platform: TargetPlatform.android, visualDensity: VisualDensity.standard),
      home: Material(child: Column(children: [
        SizedBox(
          width: 320,
          child: Slider(key: native, value: 5, max: 10, divisions: 10, onChanged: (_) {}),
        ),
        Builder(builder: panel.build),
      ])),
    ));
    await tester.pumpAndSettle();
    final reference = tester.getSize(find.byKey(native));
    final slot = find.byKey(ObjectKey(control));
    final slider = find.descendant(of: slot, matching: find.byType(Slider));
    expect(tester.getSize(slot), reference);
    expect(tester.getSize(slider), reference);
    final rect = tester.getRect(slider);
    await tester.tapAt(rect.bottomLeft + Offset(rect.width / 4, -2));
    await tester.pumpAndSettle();
    expect(control.position, lessThan(5));
  });

  testWidgets('a caixa de TTrackBar conserva as alturas dadas e repõe a natural no inspetor', (tester) async {
    final form = TForm()
      ..titleBar = false
      ..m3Metrics = true;
    final control = form.add(TTrackBar()..width = 360);
    final prop = metaOf('TTrackBar').prop('Height')!;
    const native = ValueKey('referência');
    await tester.pumpWidget(MaterialApp(home: Material(child: Column(children: [
      SizedBox(width: 360, child: Slider(key: native, value: 0, onChanged: (_) {})),
      Expanded(child: RadLayout(container: form)),
    ]))));
    final natural = tester.getSize(find.byKey(native)).height;
    final slot = find.byWidgetPredicate((w) => w is LayoutId && w.id == control);
    for (final height in [25, 64, null]) {
      FormDoc.applyToMirror(control, prop, height);
      await tester.pumpAndSettle();
      expect(tester.getSize(slot).height, height ?? natural);
    }
  });

  test('o .rform conserva os bytes e o código distingue Height 25 da omissão', () {
    final form = newFormModel('Form1');
    final child = CompModel(type: 'TTrackBar', name: 'C1')
      ..parent = form
      ..props.addAll({'Width': 360});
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
      if (height == null) {
        expect(code, isNot(contains('..height = ')));
      } else {
        expect(code, contains('..height = $height'));
      }
    }
  });

  test('sem a opção o TTrackBar sem Height continua com a altura de sempre e o código não distingue 25', () {
    expect(TForm().add(TTrackBar()).height, 25);
    final form = newFormModel('Form1');
    form.children.add(CompModel(type: 'TTrackBar', name: 'C1')
      ..parent = form
      ..props.addAll({'Width': 360, 'Height': 25}));
    expect(generateFormBase(form), isNot(contains('..height = ')));
    expect(generateFormBase(form, m3Metrics: true), contains('..height = 25'));
  });
}
