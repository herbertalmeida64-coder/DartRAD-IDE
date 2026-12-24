// m5-ide-1-4-6. Comparação com o TextField Material 3 no mesmo ecrã.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final label in [true, false]) {
    for (final auto in [true, false]) {
      testWidgets('TEdit sem Height, LabelText=$label, AutoSize=$auto', (tester) async {
        final panel = TFlowPanel()..alignItems = TFlowAlign.faStart;
        final edit = panel.add(TEdit()
          ..flutterMetrics = true
          ..autoSize = auto
          ..width = 320
          ..textHint = 'Exemplo'
          ..labelText = label ? 'Nome' : '');
        const native = ValueKey('referência');
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(useMaterial3: true, platform: TargetPlatform.android, visualDensity: VisualDensity.standard),
          home: Material(child: Column(children: [
            SizedBox(
              width: 320,
              child: TextField(
                key: native,
                decoration: InputDecoration(labelText: label ? 'Nome' : null, hintText: 'Exemplo'),
              ),
            ),
            Builder(builder: panel.build),
          ])),
        ));
        await tester.pumpAndSettle();
        final reference = tester.getSize(find.byKey(native));
        final slot = find.byKey(ObjectKey(edit));
        final field = find.descendant(of: slot, matching: find.byType(TextField));
        expect(tester.getSize(slot), reference);
        expect(tester.getSize(field), reference);
        await tester.enterText(field, 'Rita');
        await tester.pumpAndSettle();
        expect(edit.text, 'Rita');
        expect(tester.getSize(field), reference);
      });
    }
  }

  test('sem FlutterMetrics mantém a altura antiga mesmo num projeto Material 3', () {
    final form = TForm()..m3Metrics = true;
    final edit = form.add(TEdit()..autoSize = false..labelText = 'Nome');
    expect(edit.height, 25);
    expect(radFlowHeight(edit), 25);
    edit.flutterMetrics = true;
    edit.height = 40;
    expect(radFlowHeight(edit), 40);
    edit.autoSize = true;
    expect(radFlowHeight(edit), isNull);
  });

  testWidgets('a caixa de TEdit conserva as alturas dadas e repõe a natural no inspetor', (tester) async {
    final form = TForm()..titleBar = false;
    final control = form.add(TEdit()..width = 360..labelText = 'Nome'..flutterMetrics = true);
    final prop = metaOf('TEdit').prop('Height')!;
    const native = ValueKey('referência');
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(useMaterial3: true, inputDecorationTheme: const InputDecorationTheme(
        contentPadding: EdgeInsets.symmetric(vertical: 19),
      )),
      home: Material(child: Column(children: [
        const SizedBox(width: 360, child: TextField(key: native, decoration: InputDecoration(labelText: 'Nome'))),
        Expanded(child: RadLayout(container: form)),
      ])),
    ));
    final reference = tester.getSize(find.byKey(native)).height;
    final slot = find.byWidgetPredicate((w) => w is LayoutId && w.id == control);
    expect(tester.getSize(slot).height, reference);
    for (final height in [25, 64, null]) {
      FormDoc.applyToMirror(control, prop, height);
      await tester.pumpAndSettle();
      expect(tester.getSize(slot).height, height ?? reference);
    }
  });

  testWidgets('TEdit no topo deixa ao alClient o espaço que sobra depois do TextField', (tester) async {
    final form = TForm()..titleBar = false;
    final edit = form.add(TEdit()
      ..align = TAlign.alTop
      ..flutterMetrics = true
      ..helperText = 'Obrigatório'
      ..labelText = 'Nome');
    final rest = form.add(TPanel()..align = TAlign.alClient);
    const native = ValueKey('referência');
    await tester.pumpWidget(MaterialApp(
      home: Material(child: Column(children: [
        const TextField(key: native, decoration: InputDecoration(labelText: 'Nome', helperText: 'Obrigatório')),
        Expanded(child: RadLayout(container: form)),
      ])),
    ));
    final reference = tester.getSize(find.byKey(native)).height;
    Finder slot(TControl c) => find.byWidgetPredicate((w) => w is LayoutId && w.id == c);
    expect(tester.getSize(slot(edit)).height, reference);
    expect(tester.getTopLeft(slot(rest)).dy - tester.getTopLeft(slot(edit)).dy, reference);
  });

  test('o .rform conserva os bytes e o código distingue Height 25 da omissão', () {
    final form = newFormModel('Form1');
    final child = CompModel(type: 'TEdit', name: 'C1')
      ..parent = form
      ..props.addAll({'Width': 360, 'FlutterMetrics': true});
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
      if (height == null) {
        expect(code, isNot(contains('..height = ')));
      } else {
        expect(code, contains('..height = $height'));
      }
      if (height == 25) {
        model.children.single.props.remove('FlutterMetrics');
        expect(generateFormBase(model), isNot(contains('..height = 25')));
      }
    }
  });
}
