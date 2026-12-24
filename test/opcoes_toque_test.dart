// m5-ide-1-4-3. O alvo do toque é a caixa da opção inteira.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_inputs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final metrics in [false, true]) {
    for (final target in MaterialTapTargetSize.values) {
      testWidgets('largura em linha sem legenda, medidas=$metrics, alvo=$target', (tester) async {
        final form = TForm()..m3Metrics = metrics;
        final row = form.add(TFlowPanel()
          ..direction = TFlowDirection.fdRow
          ..alignItems = TFlowAlign.faStart
          ..gap = 0
          ..padding = 0);
        final check = row.add(TCheckBox());
        final radio = row.add(TRadioButton());
        final after = row.add(TPanel()..width = 30);
        const checkKey = ValueKey('checkbox');
        const radioKey = ValueKey('radio');
        Future<void> draw() => tester.pumpWidget(MaterialApp(
          theme: ThemeData(useMaterial3: true, materialTapTargetSize: target, visualDensity: VisualDensity.standard),
          home: Material(child: Column(children: [
            Checkbox(key: checkKey, value: false, onChanged: (_) {}),
            RadioGroup<int>(groupValue: 1, onChanged: (_) {}, child: const Radio<int>(key: radioKey, value: 1)),
            Builder(builder: row.build),
          ])),
        ));
        await draw();
        await tester.pumpAndSettle();
        Rect bounds(TControl c) => tester.getRect(find.byKey(ObjectKey(c)));
        expect(bounds(check).width, metrics ? tester.getSize(find.byKey(checkKey)).width : 75);
        expect(bounds(radio).width, metrics ? tester.getSize(find.byKey(radioKey)).width : 75);
        expect(bounds(radio).left, bounds(check).right);
        expect(bounds(after).left, bounds(radio).right);
        check.caption = 'Sim';
        radio.caption = 'Hoje';
        await draw();
        await tester.pumpAndSettle();
        expect((bounds(check).width, bounds(radio).width), (75, 75));
        check.caption = '';
        radio.caption = '';
        check.width = 75;
        radio.width = 60;
        await draw();
        await tester.pumpAndSettle();
        expect((bounds(check).width, bounds(radio).width), (75, 60));
      });
    }
  }

  for (final row in [false, true]) {
    for (final auto in [true, false]) {
      testWidgets('opções em ${row ? "linha" : "coluna"} sem Height, AutoSize=$auto', (tester) async {
        final panel = TFlowPanel()
          ..direction = row ? TFlowDirection.fdRow : TFlowDirection.fdColumn
          ..alignItems = TFlowAlign.faStart
          ..gap = 0
          ..padding = 0;
        (TForm()..m3Metrics = true).add(panel);
        final check = panel.add(TCheckBox()
          ..autoSize = auto
          ..width = 160
          ..caption = 'Avisos');
        final radio = panel.add(TRadioButton()
          ..autoSize = auto
          ..width = 160
          ..caption = 'Hoje');
        final other = panel.add(TRadioButton()
          ..autoSize = auto
          ..width = 160
          ..caption = 'Ontem'
          ..checked = true);
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(
            useMaterial3: true,
            visualDensity: VisualDensity.standard,
            materialTapTargetSize: MaterialTapTargetSize.padded,
          ),
          home: Material(child: Column(children: [
            Checkbox(value: false, onChanged: (_) {}),
            RadioGroup<int>(groupValue: 1, onChanged: (_) {}, child: const Radio<int>(value: 1)),
            Builder(builder: panel.build),
          ])),
        ));
        await tester.pumpAndSettle();
        final native = [find.byType(Checkbox), find.byType(Radio<int>)];
        final controls = [check, radio];
        for (var i = 0; i < controls.length; i++) {
          final reference = tester.getSize(native[i]).height;
          expect(reference, 48);
          final box = tester.getRect(find.byKey(ObjectKey(controls[i])));
          expect(box.height, reference);
          await tester.tapAt(box.bottomCenter - const Offset(0, 2));
          await tester.pumpAndSettle();
        }
        expect(check.checked, isTrue);
        expect(radio.checked, isTrue);
        expect(other.checked, isFalse);
      });
    }
  }

  testWidgets('sem medidas do Flutter a altura fixa continua em 25, inclusive por código', (tester) async {
    final check = TCheckBox()..width = 160;
    final radio = TRadioButton()..width = 160..top = 90;
    expect((check.height, radio.height), (25, 25));
    final form = TForm()..titleBar = false..m3Metrics = false;
    form.add(check);
    form.add(radio);
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    await tester.pumpAndSettle();
    for (final c in [check, radio]) {
      expect(c.height, 25);
      final slot = find.byWidgetPredicate((w) => w is LayoutId && w.id == c);
      expect(tester.getSize(slot).height, 25);
    }
  });

  testWidgets('no formulário, alturas dadas e apagadas no inspetor', (tester) async {
    final form = TForm()..titleBar = false..m3Metrics = true;
    final check = form.add(TCheckBox()..width = 160);
    final radio = form.add(TRadioButton()
      ..width = 160
      ..top = 90);
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    for (final height in [25, 40, 64, null]) {
      for (final c in [check, radio]) {
        FormDoc.applyToMirror(c, metaOf(c.className).prop('Height')!, height);
      }
      await tester.pumpAndSettle();
      for (final c in [check, radio]) {
        expect(c.height, height ?? 48);
        final slot = find.byWidgetPredicate((w) => w is LayoutId && w.id == c);
        expect(tester.getSize(slot).height, height ?? 48);
      }
    }
  });

  for (final type in ['TCheckBox', 'TRadioButton']) {
    test('$type conserva os bytes do formulário e as alturas explícitas no código', () {
      final form = newFormModel('Form1');
      final child = CompModel(type: type, name: 'C1')
        ..parent = form
        ..props.addAll({'AutoSize': false});
      form.children.add(child);
      for (final width in [null, 75, 60]) {
        if (width != null) child.props['Width'] = width;
        final input = encodeForm(form);
        final copy = decodeForm(input);
        expect(generateFormBase(copy, m3Metrics: true).contains('..width = '), width != null);
        expect(generateFormBase(copy).contains('..width = '), width == 60);
        expect(encodeForm(copy), input);
      }
      child.props.remove('Width');
      for (final height in [25, 64, null]) {
        if (height == null) {
          child.props.remove('Height');
        } else {
          child.props['Height'] = height;
        }
        final bytes = encodeForm(form);
        final model = decodeForm(bytes);
        final code = generateFormBase(model, m3Metrics: true);
        final legacy = generateFormBase(model, m3Metrics: false);
        expect(legacy.contains('..height = '), height == 64);
        expect(encodeForm(model), bytes);
        if (height == null) {
          expect(code, isNot(contains('..height = ')));
        } else {
          expect(code, contains('..height = $height'));
        }
      }
    });
  }
}
