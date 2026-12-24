// Candidata 1.2. Os valores entram pelo mesmo caminho do inspetor para permitir
// a contraprova no runtime anterior às alterações, sem o modificar.
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/ide/registry_ui.dart' show jsonToRuntime;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Centros das barras que o gráfico pintou, em coordenadas do ecrã.
List<Offset> _centers(WidgetTester tester) {
  final plot = find.byWidgetPredicate((w) => w is CustomPaint && w.painter != null && w.child is SizedBox);
  final area = tester.getRect(plot);
  final canvas = TestRecordingCanvas();
  tester.widget<CustomPaint>(plot).painter!.paint(canvas, area.size);
  return [
    for (final call in canvas.invocations)
      if (call.invocation.memberName == #drawRRect)
        area.topLeft + (call.invocation.positionalArguments.first as RRect).outerRect.center
      else if (call.invocation.memberName == #drawRect)
        area.topLeft + (call.invocation.positionalArguments.first as Rect).center,
  ];
}

const _colors = [Colors.red, Colors.indigo, Colors.green, Colors.amber, Colors.teal];
const _lengths = [48.0, 54.0, 60.0, 88.0, 65.0];

Future<void> _show(WidgetTester tester, Widget content) async {
  await tester.pumpWidget(MaterialApp(
    home: Material(child: Center(child: SizedBox.square(dimension: 240, child: content))),
  ));
  await tester.pumpAndSettle();
}

void main() {
  // A segunda barra arredonda para mil. A terceira mantém os cêntimos.
  for (final (format, expected) in [
    ('pt_PT|€', ['999,99\u00a0€', '1\u00a0000,00\u00a0€', '1\u00a0234,56\u00a0€']),
    (r'pt_BR|R$', ['R\$\u00a0999,99', 'R\$\u00a01.000,00', 'R\$\u00a01.234,56']),
    (r'en|$', [r'$999.99', r'$1,000.00', r'$1,234.56']),
  ]) {
    testWidgets('TChart: o toque muda a dica em $format, incluindo a passagem para mil', (tester) async {
      final chart = TChart()
        ..showLegend = false
        ..showValues = false
        ..showTooltips = true
        ..yAxisFormat = '0.0k'
        ..setProperty('tooltipFormat', '{x}: {valor}')
        ..setProperty('tooltipValueFormat', format);
      chart.values.assign(['A=999.99', 'B=999.999', 'C=1234.56']);
      await tester.pumpWidget(MaterialApp(home: Material(child: Builder(builder: chart.build))));
      await tester.pumpAndSettle();
      final bars = _centers(tester);
      expect(bars, hasLength(3));
      const names = ['A', 'B', 'C'];
      for (final i in [0, 1, 2]) {
        final tip = find.text('${names[i]}: ${expected[i]}');
        expect(tip, findsNothing);
        await tester.tapAt(bars[i]);
        await tester.pumpAndSettle();
        expect(tip, findsOneWidget);
        final bounds = tester.getRect(tip);
        expect(bounds.intersect(tester.getRect(find.byType(Material).first)), bounds);
        expect(bounds.isEmpty, isFalse);
        if (i > 0) expect(find.text('${names[i - 1]}: ${expected[i - 1]}'), findsNothing);
      }
    });
  }

  for (final (name, main, alignment) in [
    ('fjSpaceAround', MainAxisAlignment.spaceAround, WrapAlignment.spaceAround),
    ('fjSpaceEvenly', MainAxisAlignment.spaceEvenly, WrapAlignment.spaceEvenly),
  ]) {
    for (final row in [true, false]) {
      for (final wrap in [false, true]) {
        final direction = row ? TFlowDirection.fdRow : TFlowDirection.fdColumn;
        testWidgets('TFlowPanel $name $direction Wrap=$wrap coincide com o Flutter', (tester) async {
          final panel = TFlowPanel()
            ..setBounds(0, 0, 240, 240)
            ..autoSize = false
            ..direction = direction
            ..wrap = wrap
            ..alignItems = TFlowAlign.faStart
            ..gap = 9
            ..padding = 0;
          final prop = metaOf('TFlowPanel').prop('Justify')!;
          panel.setProperty(prop.dart, jsonToRuntime(prop, name));
          final boxes = <Widget>[];
          // Com Wrap, três retângulos na primeira faixa e dois na segunda.
          for (var i = 0; i < (wrap ? 5 : 3); i++) {
            final width = row ? _lengths[i] : 28.0;
            final height = row ? 28.0 : _lengths[i];
            panel.add(TPanel()
              ..setBounds(0, 0, width, height)
              ..bevelOuter = TBevelCut.bvNone
              ..color = _colors[i]);
            boxes.add(SizedBox(
              key: ValueKey(i),
              width: width,
              height: height,
              child: ColoredBox(color: _colors[i]),
            ));
          }
          final reference = wrap
              ? Wrap(
                  direction: row ? Axis.horizontal : Axis.vertical,
                  alignment: alignment,
                  spacing: 9,
                  runSpacing: 9,
                  children: boxes,
                )
              : Flex(
                  direction: row ? Axis.horizontal : Axis.vertical,
                  mainAxisAlignment: main,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 9,
                  children: boxes,
                );
          await _show(tester, reference);
          final expected = [for (var i = 0; i < boxes.length; i++) tester.getRect(find.byKey(ValueKey(i)))];
          await _show(tester, Builder(builder: panel.build));
          for (var i = 0; i < boxes.length; i++) {
            final painted = find.byWidgetPredicate((w) =>
                w is DecoratedBox && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).color == _colors[i]);
            expect(tester.getRect(painted), rectMoreOrLessEquals(expected[i]), reason: 'filho $i');
          }
        });
      }
    }
  }
}
