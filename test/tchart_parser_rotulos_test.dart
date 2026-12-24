import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Values conserva ; e a quebra de linha dentro de um item, apara espaços e aceita vírgula', () {
    final chart = TChart();
    chart.values.assign(['  um;dois\ntrês  =1,25']);
    expect(chart.points, [('um;dois\ntrês', 1.25)]);
    chart.series.assign(['Primeira', 'Segunda']);
    chart.values.assign(['  um;dois\ntrês  =1,25;-2,5']);
    expect(chart.seriesData[0].points, [('um;dois\ntrês', 1.25)]);
    expect(chart.seriesData[1].points, [('um;dois\ntrês', -2.5)]);
  });

  test('Text separa os registos na quebra de linha, mesmo dentro de um rótulo', () {
    final chart = TChart();
    chart.values.text = 'Norte\nSul=2,5';
    expect(chart.points, [('', 0.0), ('Sul', 2.5)]);
    chart.referenceLines.text = 'h=2,5;Norte\nSul;dash';
    final refs = radParseChartRefs(chart.referenceLines.items);
    expect(refs.items.single.label, 'Norte');
    expect(refs.items.single.dash, isFalse);
    expect(refs.problems.single, contains('linha 2'));
  });

  test('o primeiro = termina o rótulo, mesmo que haja outro antes dos números', () {
    final chart = TChart();
    chart.values.assign(['A=B=1,5']);
    expect(chart.points, [('A', 0.0)]);
    chart.series.assign(['Primeira', 'Segunda']);
    chart.values.assign(['A=B=1,5;2']);
    expect(chart.seriesData[0].points, [('A', null)]);
    expect(chart.seriesData[1].points, [('A', 2.0)]);
  });

  test('ReferenceLines apara espaços, conserva a quebra de linha e aceita a vírgula decimal', () {
    final refs = radParseChartRefs(['h=1,25;  Alvo\nmensal  ;dash', 'v=A=B;  em A=B  ']);
    expect(refs.problems, isEmpty);
    expect(refs.items[0].at, '1,25');
    expect(refs.items[0].label, 'Alvo\nmensal');
    expect(refs.items[0].dash, isTrue);
    expect(refs.items[1].at, 'A=B');
    expect(refs.items[1].label, 'em A=B');
  });

  test('ReferenceLines perde texto depois de ; e lê um prefixo de letras seguido de = como opção', () {
    final refs = radParseChartRefs(['h=2;um;dois;dash', 'v=Mar;A=B', 'h=3;dash']);
    expect(refs.items.map((r) => r.label), ['um', '']);
    expect(refs.items.every((r) => r.dash), isTrue);
    expect(refs.problems.single, contains('A=B'));
  });
}
