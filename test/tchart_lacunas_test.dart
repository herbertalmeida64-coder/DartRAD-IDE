import 'dart:convert';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Finder get _plot => find.byWidgetPredicate(
  (w) => w is CustomPaint && w.painter != null && w.child is SizedBox,
);

Future<TestRecordingCanvas> _draw(WidgetTester tester, TChart chart) async {
  await tester.pumpWidget(MaterialApp(home: Material(child: Builder(builder: chart.build))));
  final canvas = TestRecordingCanvas();
  tester.widget<CustomPaint>(_plot).painter!.paint(canvas, tester.getSize(_plot));
  return canvas;
}

Iterable<List<dynamic>> _calls(TestRecordingCanvas canvas, Symbol method) =>
    canvas.invocations.where((c) => c.invocation.memberName == method).map((c) => c.invocation.positionalArguments);

TChart _chart(TChartKind kind) => TChart()
  ..kind = kind
  ..showValues = false
  ..showTooltips = true
  ..setProperty('emptyAsGap', true);

void main() {
  test('o modelo antigo conserva os bytes, a omissão e o Dart gerado', () {
    final antigo = const JsonEncoder.withIndent('  ').convert({
      'format': 'dartrad-form/1',
      'form': {
        'type': 'TForm', 'name': 'Form1',
        'children': [
          {'type': 'TChart', 'name': 'Chart1', 'props': {'Values': ['Mar=']}},
        ],
      },
    });
    final form = decodeForm(antigo);
    expect(encodeForm(form), antigo);
    expect(metaOf('TChart').prop('EmptyAsGap')?.def, false);
    expect(TChart().emptyAsGap, isFalse);
    final codigo = generateFormBase(form);
    expect(codigo, isNot(contains('..emptyAsGap')));
    form.children.single.props['EmptyAsGap'] = false;
    expect(generateFormBase(form), codigo);
    form.children.single.props['EmptyAsGap'] = true;
    expect(generateFormBase(form), contains('..emptyAsGap = true'));
  });

  test('a leitura antiga conserva o zero implícito e a leitura nova conserva a posição da lacuna', () {
    final chart = TChart();
    chart.values.assign(['Fev=0', 'Mar=  ', 'Abr=3,5']);
    expect(chart.points, [('Fev', 0.0), ('Mar', 0.0), ('Abr', 3.5)]);
    chart.setProperty('emptyAsGap', true);
    expect(chart.seriesData.single.points, [('Fev', 0.0), ('Mar', null), ('Abr', 3.5)]);
    expect(chart.points, [('Fev', 0.0), ('Abr', 3.5)]);
    chart.setProperty('emptyAsGap', false);
    expect(chart.seriesData.single.points, [('Fev', 0.0), ('Mar', 0.0), ('Abr', 3.5)]);
  });

  for (final kind in [TChartKind.ckLine, TChartKind.ckArea]) {
    testWidgets('${kind.name} interrompe o traço e o enchimento nas lacunas', (tester) async {
      final chart = _chart(kind);
      chart.values.assign(['A=', 'B=2', 'C=4', 'D=', 'E=4', 'F=0', 'G=']);
      final canvas = await _draw(tester, chart);
      final circles = _calls(canvas, #drawCircle).map((a) => a[0] as Offset).toList();
      expect(circles, hasLength(4));
      final hole = (circles[1] + circles[2]) / 2;
      final paths = _calls(canvas, #drawPath).toList();
      expect(paths.where((a) => (a[1] as Paint).style == PaintingStyle.stroke), hasLength(2));
      expect(paths.where((a) => (a[1] as Paint).style == PaintingStyle.fill),
          hasLength(kind == TChartKind.ckArea ? 2 : 0));
      for (final args in paths) {
        final bounds = (args[0] as Path).getBounds();
        expect(bounds.right <= circles[1].dx || bounds.left >= circles[2].dx, isTrue);
      }
      final origin = tester.getTopLeft(_plot);
      await tester.tapAt(origin + hole);
      await tester.pump();
      expect(chart.pointIndex, -1);
      await tester.tapAt(origin + circles.last);
      await tester.pump();
      expect(chart.pointIndex, 5);
      expect(find.text('F: 0'), findsOneWidget);
    });
  }

  for (final kind in [TChartKind.ckBar, TChartKind.ckHorizontalBar]) {
    testWidgets('${kind.name} omite a barra vazia e conserva o índice e a dica do zero', (tester) async {
      final chart = _chart(kind);
      chart.values.assign(['A=4', 'B=', 'C=0']);
      final canvas = await _draw(tester, chart);
      final bars = _calls(canvas, #drawRRect).map((a) => (a[0] as RRect).outerRect).toList();
      expect(bars, hasLength(2));
      final origin = tester.getTopLeft(_plot);
      // A barra de valor zero tem uma dimensão nula, mas continua sensível ao toque.
      await tester.tapAt(origin + bars.last.center);
      await tester.pump();
      expect(chart.pointIndex, 2);
      expect(find.text('C: 0'), findsOneWidget);
    });
  }

  testWidgets('cada série conserva as suas lacunas; o total e a legenda ignoram as ausências', (tester) async {
    final chart = _chart(TChartKind.ckBar)..stacked = true;
    chart.series.assign(['Norte', 'Sul', 'Sem dados']);
    chart.values.assign(['Mar=12;;', 'Abr=;4;']);
    expect(chart.seriesData[0].points, [('Mar', 12.0), ('Abr', null)]);
    expect(chart.seriesData[1].points, [('Mar', null), ('Abr', 4.0)]);
    final canvas = await _draw(tester, chart);
    final bars = _calls(canvas, #drawRect).map((a) => a[0] as Rect).toList();
    expect(bars, hasLength(2));
    expect(find.text('Norte'), findsOneWidget);
    expect(find.text('Sul'), findsOneWidget);
    expect(find.text('Sem dados'), findsNothing);
    await tester.tapAt(tester.getTopLeft(_plot) + bars.last.center);
    await tester.pump();
    expect((chart.pointSeries, chart.pointIndex), (1, 1));
    expect(find.text('Total · Abr: 4\nSul: 4'), findsOneWidget);
    chart.values.assign(['Mar=12;;', 'Abr=;;']);
    await tester.pump();
    expect(find.textContaining('Total · Abr'), findsNothing);
    expect(find.text('Sul'), findsNothing);
  });

  testWidgets('a legenda circular conserva o zero explícito e omite o rótulo vazio de valor', (tester) async {
    final chart = _chart(TChartKind.ckPie);
    chart.values.assign(['Vazia=', 'Zero=0', 'Existe=5']);
    final canvas = await _draw(tester, chart);
    expect(_calls(canvas, #drawArc), hasLength(1));
    expect(find.text('Vazia'), findsNothing);
    expect(find.text('Zero'), findsOneWidget);
    expect(find.text('Existe'), findsOneWidget);
  });
}
