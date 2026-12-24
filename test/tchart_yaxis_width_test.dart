import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TChart _chart(TChartKind kind, String format, List<String> rows, double? width) {
  final chart = TChart()
    ..kind = kind
    ..showLegend = false
    ..showValues = false
    ..yAxisFormat = format;
  if (width != null) chart.setProperty('yAxisWidth', width);
  chart.values.assign(rows);
  return chart;
}

Rect _grid(WidgetTester tester, Key panel) {
  final drawing = find.descendant(
    of: find.byKey(panel),
    matching: find.byWidgetPredicate((w) => w is CustomPaint && w.painter != null && w.child is SizedBox),
  );
  final area = tester.getRect(drawing);
  final canvas = TestRecordingCanvas();
  tester.widget<CustomPaint>(drawing).painter!.paint(canvas, area.size);
  final lines = [
    for (final call in canvas.invocations)
      if (call.invocation.memberName == #drawLine) call.invocation.positionalArguments,
  ];
  final grid = [
    for (final args in lines)
      if ((args[0] as Offset).dy == (args[1] as Offset).dy)
        Rect.fromPoints(area.topLeft + (args[0] as Offset), area.topLeft + (args[1] as Offset)),
  ];
  return grid.first.expandToInclude(grid.last);
}

void main() {
  test('o inspetor dá largura automática ao eixo Y por omissão', () {
    expect(metaOf('TChart').prop('YAxisWidth')?.def, 0);
  });

  testWidgets('a largura por si só reserva espaço para o eixo nas barras', (tester) async {
    const panel = ValueKey('barras');
    final chart = _chart(TChartKind.ckBar, '', ['A=4'], 44);
    await tester.pumpWidget(MaterialApp(home: Material(child: Builder(key: panel, builder: chart.build))));
    final plot = find.byWidgetPredicate((w) => w is CustomPaint && w.painter != null && w.child is SizedBox);
    expect(_grid(tester, panel).left - tester.getTopLeft(plot).dx, 44);
  });

  testWidgets('CountAndTicket alinha as grelhas das contagens e dos montantes ao pixel', (tester) async {
    const bars = ValueKey('contagens');
    const line = ValueKey('montantes');
    Future<(Rect, Rect)> measure(double? width) async {
      final counts = _chart(TChartKind.ckBar, '0', ['A=4', 'B=9'], width);
      final amounts = _chart(TChartKind.ckLine, '0.00', ['A=5432', 'B=8765'], width);
      await tester.pumpWidget(MaterialApp(home: Material(child: Column(children: [
        Expanded(flex: 3, child: Builder(key: bars, builder: counts.build)),
        Expanded(flex: 2, child: Builder(key: line, builder: amounts.build)),
      ]))));
      return (_grid(tester, bars), _grid(tester, line));
    }

    final auto = await measure(null);
    expect(auto.$1.left, lessThan(auto.$2.left));
    expect(await measure(0), auto);
    expect(await measure(-1), auto);
    expect(await measure(double.nan), auto);
    final fixed = await measure(44);
    final firstDrawing = find.descendant(
      of: find.byKey(bars),
      matching: find.byWidgetPredicate((w) => w is CustomPaint && w.painter != null && w.child is SizedBox),
    );
    expect(fixed.$1.left, tester.getTopLeft(firstDrawing).dx + 44);
    expect(fixed.$2.left, fixed.$1.left);
    expect(fixed.$2.right, fixed.$1.right);
    final narrow = await measure(100000);
    expect(narrow.$1.width, greaterThan(0));
    expect(narrow.$1.left, narrow.$2.left);
    expect(tester.takeException(), isNull);
  });
}
