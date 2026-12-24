import 'dart:convert';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('o formulário antigo conserva os bytes e só gera stacked quando está ativo', () {
    final antigo = const JsonEncoder.withIndent('  ').convert({
      'format': 'dartrad-form/1',
      'form': {
        'type': 'TForm', 'name': 'Form1',
        'children': [
          {'type': 'TChart', 'name': 'Chart1', 'props': {'Values': ['Jan=2;3']}},
        ],
      },
    });
    final form = decodeForm(antigo);
    expect(encodeForm(form), antigo);
    expect(metaOf('TChart').prop('Stacked')!.def, false);
    expect(TChart().stacked, false);
    final codigo = generateFormBase(form);
    expect(codigo, isNot(contains('..stacked')));
    form.children.single.props['Stacked'] = false;
    expect(generateFormBase(form), codigo);
    form.children.single.props['Stacked'] = true;
    expect(generateFormBase(form), contains('..stacked = true'));
  });

  testWidgets('uma única série de barras empilhadas também se identifica na legenda automática', (tester) async {
    final chart = TChart()
      ..stacked = true;
    chart.series.assign(['Vendas']);
    chart.values.assign(['Jan=2']);
    await tester.pumpWidget(MaterialApp(home: Material(child: Builder(builder: chart.build))));
    expect(find.text('Vendas'), findsOneWidget);
    chart.showLegend = false;
    await tester.pump();
    expect(find.text('Vendas'), findsNothing);
  });

  testWidgets('uma barra a zero continua a mostrar o total e distingue a série sem valor', (tester) async {
    final chart = TChart()
      ..stacked = true
      ..showLegend = false
      ..showValues = false
      ..showTooltips = true;
    chart.series.assign(['Primeira', 'Segunda', 'Terceira']);
    chart.values.assign(['Dia=0;;0']);
    await tester.pumpWidget(MaterialApp(home: Material(child: Builder(builder: chart.build))));
    final desenho = find.byWidgetPredicate((w) => w is CustomPaint && w.painter != null && w.child is SizedBox);
    final r = tester.getRect(desenho);
    // Margem do eixo Y à esquerda, rótulo da categoria por baixo da linha do zero.
    await tester.tapAt(Offset(r.center.dx + 12, r.bottom - 22));
    await tester.pump();
    expect(find.text('Total · Dia: 0\nPrimeira: 0\nTerceira: 0'), findsOneWidget);
  });

  for (final empilhado in [false, true]) {
    testWidgets('geometria, legenda e toque com Stacked=$empilhado', (tester) async {
      final chart = TChart()
        ..stacked = empilhado
        ..showValues = false
        ..showTooltips = true;
      chart.series.assign([
        'A;color=#AA0000', 'B;color=#00AA00', 'C;color=#0000AA', 'D;color=#AAAA00',
        'E;kind=ckLine;color=#AA00AA', 'F;kind=ckArea;color=#00AAAA',
      ]);
      chart.values.assign(['Jan=2;4;-3;-1;1;-2']);
      await tester.pumpWidget(MaterialApp(home: Material(child: Builder(builder: chart.build))));
      final desenho = find.byWidgetPredicate((w) => w is CustomPaint && w.painter != null && w.child is SizedBox);
      final canvas = TestRecordingCanvas();
      final quadro = tester.getRect(desenho);
      tester.widget<CustomPaint>(desenho).painter!.paint(canvas, quadro.size);
      // (as chaves são as cores em ARGB de 32 bits: um Color gravado no canvas não é == a um const Color do mesmo valor)
      final barras = <int, Rect>{};
      final pontos = <int, Offset>{};
      for (final chamada in canvas.invocations) {
        final args = chamada.invocation.positionalArguments;
        switch (chamada.invocation.memberName) {
          case #drawRect:
            barras[(args[1] as Paint).color.toARGB32()] = args[0] as Rect;
          case #drawRRect:
            barras[(args[1] as Paint).color.toARGB32()] = (args[0] as RRect).outerRect;
          case #drawCircle:
            pontos[(args[2] as Paint).color.toARGB32()] = args[0] as Offset;
        }
      }
      final a = barras[0xFFAA0000]!;
      final b = barras[0xFF00AA00]!;
      final c = barras[0xFF0000AA]!;
      final d = barras[0xFFAAAA00]!;
      for (final nome in ['A', 'B', 'C', 'D', 'E', 'F']) {
        expect(find.text(nome), findsOneWidget);
      }
      expect(pontos[0xFFAA00AA]!.dy, closeTo(a.center.dy, .01));
      expect(pontos[0xFF00AAAA]!.dy, closeTo(c.top + c.height * 2 / 3, .01));
      if (empilhado) {
        expect([b.left, c.left, d.left], everyElement(closeTo(a.left, .01)));
        expect(b.bottom, closeTo(a.top, .01));
        expect(c.top, closeTo(a.bottom, .01));
        expect(d.top, closeTo(c.bottom, .01));
        expect(b.height, closeTo(a.height * 2, .01));
        expect(b.top, greaterThanOrEqualTo(0));
        expect(d.bottom, lessThanOrEqualTo(quadro.height));
      } else {
        expect(a.right, lessThan(b.left));
        expect(a.bottom, b.bottom);
        expect(c.top, d.top);
      }
      await tester.tapAt(quadro.topLeft + b.center);
      await tester.pump();
      expect((chart.pointSeries, chart.pointIndex), (1, 0));
      if (empilhado) {
        const dica = 'Total · Jan: 2\nA: 2\nB: 4\nC: -3\nD: -1';
        expect(find.text(dica), findsOneWidget);
        await tester.tapAt(quadro.topLeft + d.center);
        await tester.pump();
        expect((chart.pointSeries, chart.pointIndex), (3, 0));
        expect(find.text(dica), findsOneWidget);
      } else {
        expect(find.text('B · Jan: 4'), findsOneWidget);
      }
    });
  }
}
