// m5-ide-1-3-13. TComboBox.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a lista com rótulo em fluxo mede o mesmo que o DropdownMenu Material', (tester) async {
    final panel = (TForm()..m3Metrics = true).add(TFlowPanel()..alignItems = TFlowAlign.faStart);
    final combo = panel.add(TComboBox()
      ..width = 320
      ..label = 'País'
      ..items.add('Portugal'));
    const native = ValueKey('referência');
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(useMaterial3: true, platform: TargetPlatform.android, visualDensity: VisualDensity.standard),
      home: Material(child: Column(children: [
        const SizedBox(
          width: 320,
          child: DropdownMenu<int>(
            key: native,
            expandedInsets: EdgeInsets.zero,
            label: Text('País'),
            dropdownMenuEntries: [DropdownMenuEntry(value: 0, label: 'Portugal')],
          ),
        ),
        Builder(builder: panel.build),
      ])),
    ));
    await tester.pumpAndSettle();
    final slot = find.byKey(ObjectKey(combo));
    expect(tester.getSize(slot).height, 56);
    final field = find.descendant(of: slot, matching: find.byType(DropdownMenu<int>));
    expect(tester.getSize(field), tester.getSize(find.byKey(native)));
  });

  testWidgets('a caixa de TComboBox conserva as alturas dadas e repõe a natural no inspetor', (tester) async {
    final form = TForm()..m3Metrics = true..titleBar = false;
    final control = form.add(TComboBox()..width = 360);
    final prop = metaOf('TComboBox').prop('Height')!;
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
    final child = CompModel(type: 'TComboBox', name: 'C1')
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
}
