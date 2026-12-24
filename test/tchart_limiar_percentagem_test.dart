import 'dart:convert';
import 'dart:math' as math;

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<(int, List<Offset>)> _paint(WidgetTester tester, TChartKind kind, {double? threshold, bool show = true}) async {
  final chart = TChart()
    ..kind = kind
    ..showLegend = false
    ..showValues = show;
  if (threshold != null) chart.setProperty('minValueLabelPercent', threshold);
  // Total 100000: os primeiros dois pontos separam 0,3 rad de uma aproximação a 4,8%.
  chart.values.assign(['A=4770', 'B=4775', 'C=7990', 'D=8000', 'E=8010', 'F=66455']);
  await tester.pumpWidget(MaterialApp(home: Material(child: Builder(builder: chart.build))));
  final plot = find.byWidgetPredicate((w) => w is CustomPaint && w.painter != null && w.child is SizedBox);
  final canvas = TestRecordingCanvas();
  tester.widget<CustomPaint>(plot).painter!.paint(canvas, tester.getSize(plot));
  final arcs = canvas.invocations.where((c) => c.invocation.memberName == #drawArc).length;
  final origins = [
    for (final c in canvas.invocations)
      if (c.invocation.memberName == #drawParagraph) c.invocation.positionalArguments[1] as Offset,
  ];
  return (arcs, origins);
}

void main() {
  test('o valor por omissão do inspetor equivale ao ângulo de 0,3 radianos', () {
    expect(metaOf('TChart').prop('MinValueLabelPercent')?.def, closeTo(0.3 * 100 / (2 * math.pi), 1e-12));
  });

  test('o formulário antigo conserva os bytes e o código gerado', () {
    final old = const JsonEncoder.withIndent('  ').convert({
      'format': 'dartrad-form/1',
      'form': {
        'type': 'TForm', 'name': 'Form1',
        'children': [
          {'type': 'TChart', 'name': 'Chart1', 'props': {'Kind': 'ckDonut'}},
        ],
      },
    });
    final form = decodeForm(old);
    expect(encodeForm(form), old);
    final code = generateFormBase(form);
    expect(code, isNot(contains('..minValueLabelPercent')));
    form.children.single.props['MinValueLabelPercent'] = metaOf('TChart').prop('MinValueLabelPercent')?.def;
    expect(generateFormBase(form), code);
    form.children.single.props['MinValueLabelPercent'] = 8;
    expect(generateFormBase(form), contains('..minValueLabelPercent = 8'));
  });

  for (final kind in [TChartKind.ckPie, TChartKind.ckDonut]) {
    testWidgets('a omissão e o limiar do ServiceMix em ${kind.name}', (tester) async {
      final original = await _paint(tester, kind);
      expect(original.$1, 6);
      expect(original.$2, hasLength(5));
      final serviceMix = await _paint(tester, kind, threshold: 8);
      expect(serviceMix.$1, original.$1);
      expect(serviceMix.$2, orderedEquals(original.$2.skip(2)));
      final hidden = await _paint(tester, kind, threshold: 0, show: false);
      expect(hidden.$2, isEmpty);
    });
  }
}
