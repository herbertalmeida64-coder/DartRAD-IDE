// m4-importador-1-4-6. O Switch dentro do FittedBox pode medir 48 e ser
// pintado mais pequeno. Medimos também a área de toque e a escala no ecrã.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _native = ValueKey('Flutter');
const _flow = ValueKey('Fluxo');

Future<void> _show(WidgetTester tester, TSwitch control, {
  bool row = false,
  bool metrics = true,
  MaterialTapTargetSize target = MaterialTapTargetSize.padded,
}) async {
  final panel = TFlowPanel()
    ..direction = row ? TFlowDirection.fdRow : TFlowDirection.fdColumn
    ..alignItems = TFlowAlign.faStart
    ..padding = 0
    ..gap = 0;
  (TForm()..m3Metrics = metrics).add(panel);
  panel.add(control);
  if (row) panel.add(TLabel()..caption = 'Avisos');
  await tester.pumpWidget(MaterialApp(
    theme: radTheme().copyWith(materialTapTargetSize: target),
    home: Material(child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Switch(key: _native, value: false, onChanged: (_) {}),
        Builder(key: _flow, builder: panel.build),
      ],
    )),
  ));
  await tester.pumpAndSettle();
}

Rect _painted(WidgetTester tester) {
  final toggle = find.descendant(of: find.byKey(_flow), matching: find.byType(Switch));
  final box = tester.renderObject<RenderBox>(toggle);
  return Rect.fromPoints(box.localToGlobal(Offset.zero), box.localToGlobal(box.size.bottomRight(Offset.zero)));
}

void main() {
  testWidgets('sem medidas Material 3 mantém a escala anterior', (tester) async {
    final control = TSwitch()..width = 60;
    await _show(tester, control, metrics: false);
    expect(tester.getSize(find.byKey(ObjectKey(control))).height, 32);
    expect(_painted(tester).height, closeTo(25, 0.01));
  });

  for (final row in [false, true]) {
    testWidgets('TSwitch sem Height mede 48 como o Switch do Flutter, ${row ? "em linha" : "isolado"}', (tester) async {
      final control = TSwitch()..width = 60;
      await _show(tester, control, row: row);
      final reference = tester.getSize(find.byKey(_native));
      expect(reference.height, 48);
      final bounds = tester.getRect(find.byKey(ObjectKey(control)));
      expect(bounds.height, reference.height);
      expect(_painted(tester).size, reference);
      if (row) {
        expect(tester.getRect(find.text('Avisos')).left, closeTo(bounds.right, 0.01));
      }
      // A extremidade inferior também faz parte da área de toque.
      await tester.tapAt(bounds.bottomCenter - const Offset(0, 2));
      await tester.pumpAndSettle();
      expect(control.checked, isTrue);
    });
  }

  testWidgets('sem Height respeita a área de toque compacta do tema', (tester) async {
    final control = TSwitch()..width = 60;
    await _show(tester, control, target: MaterialTapTargetSize.shrinkWrap);
    final reference = tester.getSize(find.byKey(_native));
    expect(reference.height, 40);
    expect(tester.getSize(find.byKey(ObjectKey(control))).height, reference.height);
    expect(_painted(tester).size, reference);
  });

  testWidgets('numa coluna estreita o interruptor cabe sem transbordar', (tester) async {
    final control = TSwitch()..width = 48;
    await _show(tester, control);
    final bounds = tester.getRect(find.byKey(ObjectKey(control)));
    expect(_painted(tester).width, lessThanOrEqualTo(bounds.width));
    await tester.tapAt(bounds.center);
    await tester.pumpAndSettle();
    expect(control.checked, isTrue);
  });

  testWidgets('uma altura explícita conserva o tamanho e a escala anteriores', (tester) async {
    final control = TSwitch()
      ..width = 60
      ..height = 40;
    await _show(tester, control);
    for (final (height, area, painted) in [(40, 40, 40), (32, 32, 32), (25, 32, 25), (56, 40, 40)]) {
      control.height = height;
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byKey(ObjectKey(control))).height, area, reason: 'Height $height');
      expect(_painted(tester).height, closeTo(painted, 0.01), reason: 'Height $height');
    }
    control.autoSize = false;
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(ObjectKey(control))).height, 56);
  });

  testWidgets('o espelho distingue Height 25 de uma altura apagada no inspetor', (tester) async {
    final control = TSwitch()..width = 60;
    final prop = metaOf('TSwitch').prop('Height')!;
    FormDoc.applyToMirror(control, prop, 25);
    await _show(tester, control);
    expect(_painted(tester).height, closeTo(25, 0.01));
    FormDoc.applyToMirror(control, prop, null);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(ObjectKey(control))).height, 48);
  });

  test('o .rform conserva os bytes e o gerador só escreve as alturas dadas, incluindo 25', () {
    const original = '''
{
  "format": "dartrad-form/1",
  "form": {
    "type": "TForm",
    "name": "Form1",
    "children": [
      {
        "type": "TSwitch",
        "name": "Switch1",
        "props": {
          "Width": 60,
          "Height": 40
        }
      }
    ]
  }
}''';
    for (final height in [40, 25, null]) {
      final input = height == null
          ? original.replaceFirst(',\n          "Height": 40', '')
          : original.replaceFirst('"Height": 40', '"Height": $height');
      final form = decodeForm(input);
      final code = generateFormBase(form, m3Metrics: true);
      expect(encodeForm(form), input);
      if (height == null) {
        expect(code, isNot(contains('..height = ')));
      } else {
        expect(code, contains('..height = $height'));
      }
    }
  });
}
