import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// Referência só para os testes. O lock do IDE já inclui o intl.
// ignore: depend_on_referenced_packages
import 'package:intl/intl.dart';

Finder get _plot => find.byWidgetPredicate(
  (w) => w is CustomPaint && w.painter != null && w.child is SizedBox,
);

TChart _chart(String format) => TChart()
  ..showLegend = false
  ..showTooltips = true
  ..showValues = false
  ..setProperty('tooltipFormat', format);

Future<List<Offset>> _bars(WidgetTester tester, TChart chart) async {
  await tester.pumpWidget(MaterialApp(home: Material(child: Builder(builder: chart.build))));
  final area = tester.getRect(_plot);
  final canvas = TestRecordingCanvas();
  tester.widget<CustomPaint>(_plot).painter!.paint(canvas, area.size);
  return [
    for (final call in canvas.invocations)
      if (call.invocation.memberName == #drawRRect)
        area.topLeft + (call.invocation.positionalArguments.first as RRect).outerRect.center
      else if (call.invocation.memberName == #drawRect)
        area.topLeft + (call.invocation.positionalArguments.first as Rect).center,
  ];
}

void main() {
  test('TooltipValueFormat fica vazio nos formulários antigos e sobrevive à geração', () {
    expect(metaOf('TChart').prop('TooltipValueFormat')?.def, '');
    final form = decodeForm('{"format":"dartrad-form/1","form":{"type":"TForm","name":"Form1",'
        '"children":[{"type":"TChart","name":"Chart1"}]}}');
    final before = generateFormBase(form);
    form.children.single.props['TooltipValueFormat'] = '';
    expect(generateFormBase(form), before);
    form.children.single.props['TooltipValueFormat'] = r'pt_BR|R$';
    final saved = decodeForm(encodeForm(form));
    expect(saved.children.single.prop('TooltipValueFormat'), r'pt_BR|R$');
    expect(generateFormBase(saved), contains(r"..tooltipValueFormat = 'pt_BR|R\$'"));
  });

  for (final (locale, symbol, value) in [
    ('pt_PT', '€', 1234.56),
    ('pt_PT', 'EUR', 999.999),
    ('pt_BR', r'R$', -1234567.89),
    ('en', r'$', 1234567.89),
    ('en', 'GBP', -42.125),
  ]) {
    testWidgets('a dica corresponde ao NumberFormat.currency para $locale, $symbol e $value', (tester) async {
      final chart = _chart('{x}: {valor}')
        ..yAxisFormat = '0.0k'
        ..setProperty('tooltipValueFormat', '$locale|$symbol');
      chart.values.assign(['Jan=$value']);
      final bars = await _bars(tester, chart);
      await tester.tapAt(bars.single);
      await tester.pump();
      final currency = NumberFormat.currency(locale: locale, symbol: symbol).format(value);
      if (locale == 'pt_PT' && symbol == '€') expect(currency, '1\u00a0234,56\u00a0€');
      expect(find.text('Jan: $currency'), findsOneWidget);
      expect(chart.yAxisFormat, '0.0k');
    });
  }

  for (final format in <String?>[null, '', 'fr|€', 'pt_PT|', 'en|€|extra', 'pt_BR|???']) {
    testWidgets('a omissão e os formatos inválidos conservam a dica antiga ($format)', (tester) async {
      final chart = _chart('')..yAxisFormat = '0.0k';
      if (format != null) chart.setProperty('tooltipValueFormat', format);
      chart.values.assign(['Jan=1234.56']);
      final bars = await _bars(tester, chart);
      await tester.tapAt(bars.single);
      await tester.pump();
      expect(find.text('Jan: 1.2k'), findsOneWidget);
    });
  }

  testWidgets('o total e os segmentos usam a moeda na dica empilhada', (tester) async {
    final chart = _chart('')
      ..stacked = true
      ..setProperty('tooltipValueFormat', 'pt_PT|€');
    chart.series.assign(['Norte', 'Sul']);
    chart.values.assign(['Jan=4;-2']);
    final bars = await _bars(tester, chart);
    await tester.tapAt(bars.last);
    await tester.pump();
    expect(find.text('Total · Jan: 2,00\u00a0€\nNorte: 4,00\u00a0€\nSul: -2,00\u00a0€'), findsOneWidget);
  });

  test('o inspetor regista o formato vazio e distingue marcadores desconhecidos de texto', () {
    expect(metaOf('TChart').prop('TooltipFormat')?.def, '');
    final chart = _chart('{erro} {erro} {mês} {} {texto solto} {x} {valor} {serie} {total}');
    expect(chart.designProblems.where((p) => p.contains('{erro}')), hasLength(1));
    expect(chart.designProblems.where((p) => p.contains('{mês}')), hasLength(1));
    expect(chart.designProblems.where((p) => p.contains('{texto solto}')), isEmpty);
  });

  test('o formulário conserva o formato e o código gerado protege a barra invertida', () {
    final form = decodeForm('{"format":"dartrad-form/1","form":{"type":"TForm","name":"Form1",'
        '"children":[{"type":"TChart","name":"Chart1"}]}}');
    final base = generateFormBase(form);
    form.children.single.props['TooltipFormat'] = '';
    expect(generateFormBase(form), base);
    form.children.single.props['TooltipFormat'] = r'{x}\n{valor}';
    final saved = decodeForm(encodeForm(form));
    expect(saved.children.single.prop('TooltipFormat'), r'{x}\n{valor}');
    expect(generateFormBase(saved), contains(r"..tooltipFormat = '{x}\\n{valor}'"));
  });

  testWidgets('a barra horizontal usa o nome da série e a data apresentada no eixo', (tester) async {
    final chart = _chart('{serie}\n{x}')
      ..kind = TChartKind.ckHorizontalBar
      ..xAxisKind = TChartAxisKind.akDate
      ..xAxisFormat = 'dd/MM';
    chart.series.assign(['Norte']);
    chart.values.assign(['2026-03-05=4']);
    final bars = await _bars(tester, chart);
    await tester.tapAt(bars.single);
    await tester.pump();
    expect(find.text('Norte\n05/03'), findsOneWidget);
  });

  for (final stacked in [false, true]) {
    testWidgets('o formato vazio conserva a dica existente com Stacked=$stacked', (tester) async {
      final chart = _chart('')..stacked = stacked;
      chart.series.assign(['Norte', 'Sul']);
      chart.values.assign(['Jan=4;-2']);
      final bars = await _bars(tester, chart);
      await tester.tapAt(bars.last);
      await tester.pump();
      expect(find.text(stacked ? 'Total · Jan: 2\nNorte: 4\nSul: -2' : 'Sul · Jan: -2'), findsOneWidget);
    });
  }

  testWidgets('a dica mostra a série tocada, o X, o valor e o total algébrico formatados', (tester) async {
    final chart = _chart(r'{serie} · {x}\n{valor} de {total}')
      ..stacked = true
      ..yAxisFormat = '0.00';
    chart.series.assign(['Norte', 'Sul']);
    chart.values.assign(['Jan=4;-2']);
    final bars = await _bars(tester, chart);
    await tester.tapAt(bars.last);
    await tester.pump();
    expect(find.text('Sul · Jan\n-2.00 de 2.00'), findsOneWidget);
  });

  testWidgets('texto literal, marcadores desconhecidos e valores inseridos ficam intactos', (tester) async {
    final chart = _chart(r'{x}\n{valor} {fora} {} {a + b} <b>/{serie}/{total}');
    chart.values.assign(['{valor}=42']);
    final bars = await _bars(tester, chart);
    await tester.tapAt(bars.single);
    await tester.pump();
    final tip = find.text('{valor}\n42 {fora} {} {a + b} <b>//');
    expect(tip, findsOneWidget);
    expect(tester.widget<Text>(tip).maxLines, isNull);
  });

  testWidgets('a lacuna não mostra a dica e o zero continua selecionável', (tester) async {
    final chart = _chart('valor {valor}')..emptyAsGap = true;
    chart.values.assign(['Jan=2', 'Fev=', 'Mar=0']);
    final bars = await _bars(tester, chart);
    await tester.tapAt(bars.last);
    await tester.pump();
    expect(find.text('valor 0'), findsOneWidget);
    await tester.tapAt(Offset((bars.first.dx + bars.last.dx) / 2, bars.last.dy));
    await tester.pump();
    expect(find.text('valor 0'), findsNothing);
    expect(find.text('valor '), findsNothing);
  });
}
