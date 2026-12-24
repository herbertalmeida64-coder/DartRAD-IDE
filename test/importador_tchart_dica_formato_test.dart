import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _barras(String item, {String declaracoes = ''}) {
  final fonte =
      '''
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

$declaracoes

class Extrato extends StatelessWidget {
  const Extrato({super.key});
  @override
  Widget build(BuildContext context) => BarChart(BarChartData(
    barGroups: [BarChartGroupData(x: 0, barRods: [BarChartRodData(toY: 1234.5)])],
    barTouchData: BarTouchData(touchTooltipData: BarTouchTooltipData(
      getTooltipItem: (grupo, indice, barra, serie) => $item,
    )),
  ));
}
''';
  return importFlutterSource(fonte).screens.firstWhere((s) => s.className == 'Extrato');
}

void main() {
  test('a moeda construída no ponto e o valor literal simples conservam os formatos', () {
    final euros = _barras(
      r"""BarTooltipItem('Custo: ${NumberFormat.currency(locale: 'pt_PT', symbol: '€').format(barra.toY)}', const TextStyle())""",
    );
    final c = euros.form.descendants.singleWhere((c) => c.type == 'TChart');
    expect(c.props['TooltipFormat'], 'Custo: {valor}');
    expect(c.props['TooltipValueFormat'], 'pt_PT|€');
    final simples = _barras(r"""BarTooltipItem('Grupo ${grupo.x}: ${barra.toY}', const TextStyle())""");
    expect(
      simples.form.descendants.singleWhere((c) => c.type == 'TChart').props['TooltipFormat'],
      'Grupo {x}: {valor}',
    );
  });

  test('a dica mantém as palavras, a quebra de linha e a moeda portuguesa', () {
    final s = _barras(
      r"""BarTooltipItem('Saldo disponível\nMontante: ${moeda.format(barra.toY)}', const TextStyle())""",
      declaracoes: "final moeda = NumberFormat.currency(locale: 'pt_PT', symbol: '€');",
    );
    final chart = s.form.descendants.singleWhere((c) => c.type == 'TChart');
    expect(chart.props['TooltipFormat'], r'Saldo disponível\nMontante: {valor}');
    expect(chart.props['TooltipValueFormat'], 'pt_PT|€');
    expect(s.todos.join('\n'), isNot(contains('a forma muda')));
  });

  for (final (locale, simbolo) in [('pt_BR', r'R$'), ('en', r'$')]) {
    test('a função de moeda da biblioteca conserva o formato $locale', () {
      final s = _barras(
        r"""BarTooltipItem('Total: ${dinheiro(barra.toY)}', const TextStyle())""",
        declaracoes:
            """
final moeda = NumberFormat.currency(locale: '$locale', symbol: r'$simbolo');
String dinheiro(num valor) => moeda.format(valor);
""",
      );
      final chart = s.form.descendants.singleWhere((c) => c.type == 'TChart');
      expect(chart.props['TooltipFormat'], 'Total: {valor}');
      expect(chart.props['TooltipValueFormat'], '$locale|$simbolo');
    });
  }

  test('uma função que altera o montante não é representada como moeda do ponto', () {
    final s = _barras(
      r"""BarTooltipItem('Total: ${dinheiro(barra.toY)}', const TextStyle())""",
      declaracoes: """
final moeda = NumberFormat.currency(locale: 'pt_PT', symbol: '€');
String dinheiro(num valor) => moeda.format(valor + 10);
""",
    );
    for (final chart in s.form.descendants.where((c) => c.type == 'TChart')) {
      expect(chart.props['TooltipValueFormat'] ?? '', isEmpty);
      expect(chart.props['TooltipFormat'] ?? '', isEmpty);
    }
    expect(s.todos, isNotEmpty);
  });

  test('os dois anos da linha conservam o rótulo, a série e o valor com moeda', () {
    const src = r"""
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

final moeda = NumberFormat.currency(locale: 'pt_PT', symbol: '€');
const rotulos = ['Um', 'Dois'];
FlTitlesData eixos({required String Function(int) bottom}) => FlTitlesData(
  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true,
    getTitlesWidget: (v, meta) => Text(bottom(v.toInt())))));

class Extrato extends StatelessWidget {
  final anoA = 2023, anoB = 2024;
  @override
  Widget build(BuildContext context) => LineChart(LineChartData(
    titlesData: eixos(bottom: (i) => i >= 0 && i < 2 ? rotulos[i] : ''),
    lineBarsData: [
      LineChartBarData(spots: [for (var i = 0; i < 2; i++) FlSpot(i.toDouble(), i * 10.0)]),
      LineChartBarData(spots: [for (var i = 0; i < 2; i++) FlSpot(i.toDouble(), i * 12.0)]),
    ],
    lineTouchData: LineTouchData(touchTooltipData: LineTouchTooltipData(getTooltipItems: (pontos) => [
      for (final p in pontos) LineTooltipItem(
        '${rotulos[p.x.toInt()]} · ${p.barIndex == 0 ? anoA : anoB}\n${moeda.format(p.y)}', const TextStyle()),
    ])),
  ));
}
""";
    final s = importFlutterSource(src).screens.single;
    final c = s.form.descendants.singleWhere((c) => c.type == 'TChart');
    expect(c.props['TooltipFormat'], r'{x} · {serie}\n{valor}');
    expect(c.props['TooltipValueFormat'], 'pt_PT|€');
    expect(s.code, contains('anoA'));
    expect(s.code, contains('anoB'));
  });

  test('um locale sem equivalente ou texto com um marcador literal conserva a alternativa', () {
    for (final (locale, prefixo) in [('de_DE', 'Saldo'), ('pt_PT', '{valor}')]) {
      final s = _barras(
        "BarTooltipItem('$prefixo: \${moeda.format(barra.toY)}', const TextStyle())",
        declaracoes: "final moeda = NumberFormat.currency(locale: '$locale', symbol: '€');",
      );
      for (final chart in s.form.descendants.where((c) => c.type == 'TChart')) {
        expect(chart.props['TooltipFormat'] ?? '', isEmpty);
      }
      expect(s.todos, isNotEmpty);
    }
  });

  test('o import da biblioteca só fornece a função exposta pelo nome e prefixo certos', () {
    final tmp = Directory.systemTemp.createTempSync('dartrad_chart_dica_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    File('${tmp.path}/pubspec.yaml').writeAsStringSync('name: exemplo_dica\n');
    final lib = Directory('${tmp.path}/lib')..createSync();
    File('${lib.path}/moeda.dart').writeAsStringSync("""
import 'package:intl/intl.dart';
final moeda = NumberFormat.currency(locale: 'pt_PT', symbol: '€');
String total(num n) => moeda.format(n);
String dobro(num n) => moeda.format(n * 2);
""");
    final file = File('${lib.path}/grafico.dart')
      ..writeAsStringSync("""
import 'moeda.dart' as m show total;
void getTooltipItem() {}
""");
    expect(chartCurrencyImports(file.path, file.readAsStringSync()), {'m.total': 'pt_PT|€'});
  });
}
