// m4-importador-1-2-15: o reservedSize dos rótulos da esquerda passa ao YAxisWidth do TChart (do Produto 2,
// m4-importador-1-2-11), e uma linha com minX −0,5 e maxX n − 0,5 em categorias (os pontos ao meio de cada
// faixa, como o TChart já os põe) converte. Assim o CountAndTicketChart de um projeto real, dois painéis
// alinhados pela largura do eixo Y e pelo meio passo, deixa o host (DECISÃO B do Líder, 14/12).
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

String _screen(String build, {String extra = ''}) => '''
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class Lote {
  const Lote(this.nome, this.a, this.b);
  final String nome;
  final double a, b;
}

$extra

class Grafico extends StatelessWidget {
  const Grafico({super.key, required this.dados});
  final List<Lote> dados;

  @override
  Widget build(BuildContext context) {
    $build
  }
}
''';

ImportedScreen _import(String build, {String extra = ''}) =>
    importFlutterSource(_screen(build, extra: extra)).screens.firstWhere((s) => s.className == 'Grafico');

List<CompModel> _charts(ImportedScreen s) => s.form.descendants.where((c) => c.type == 'TChart').toList();

String _notes(ImportedScreen s) => s.todos.join('\n');

/// Os títulos de uma função da app, como o `_titles` de um projeto real: o rótulo do X pelo `bottom` e a
/// largura dos rótulos da esquerda pelo `reserved` (44 por omissão).
const _app = '''
String _mes(int m) => const ['Jan', 'Fev', 'Mar'][m % 3];
FlTitlesData _eixos(BuildContext context, {required String Function(int) bottom, double reserved = 44}) =>
    FlTitlesData(
      bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true,
          getTitlesWidget: (v, meta) => SideTitleWidget(meta: meta, child: Text(bottom(v.toInt()))))),
      leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: reserved,
          getTitlesWidget: (v, meta) => Text(v.toInt().toString()))),
    );
''';

void main() {
  group('YAxisWidth', () {
    test('o reservedSize escrito nos rótulos da esquerda passa ao YAxisWidth', () {
      final s = _import('''
    return BarChart(BarChartData(
      titlesData: const FlTitlesData(leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 52))),
      barGroups: [for (var i = 0; i < dados.length; i++) BarChartGroupData(x: i, barRods: [BarChartRodData(toY: dados[i].a)])],
    ));''');
      expect(_charts(s).single.props['YAxisWidth'], 52, reason: '${_notes(s)}\n${s.code}');
    });

    test('pela função da app: o reserved da chamada, ou o valor por omissão do parâmetro', () {
      final s = _import('''
    return Column(children: [
      Expanded(child: BarChart(BarChartData(
        titlesData: _eixos(context, bottom: (i) => _mes(i)),
        barGroups: [for (var i = 0; i < dados.length; i++) BarChartGroupData(x: i, barRods: [BarChartRodData(toY: dados[i].a)])],
      ))),
      Expanded(child: BarChart(BarChartData(
        titlesData: _eixos(context, bottom: (i) => _mes(i), reserved: 60),
        barGroups: [for (var i = 0; i < dados.length; i++) BarChartGroupData(x: i, barRods: [BarChartRodData(toY: dados[i].b)])],
      ))),
    ]);''', extra: _app);
      final c = _charts(s);
      expect(c, hasLength(2), reason: '${_notes(s)}\n${s.code}');
      expect(c[0].props['YAxisWidth'], 44);
      expect(c[1].props['YAxisWidth'], 60);
    });

    test('reservedSize: 1e999 (infinito) fica automático, sem fazer cair o import', () {
      final s = _import('''
    return BarChart(BarChartData(
      titlesData: const FlTitlesData(leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 1e999))),
      barGroups: [for (var i = 0; i < dados.length; i++) BarChartGroupData(x: i, barRods: [BarChartRodData(toY: dados[i].a)])],
    ));''');
      expect(_charts(s).single.props.containsKey('YAxisWidth'), isFalse);
    });

    test('sem os rótulos da esquerda à vista o YAxisWidth fica automático', () {
      final s = _import('''
    return BarChart(BarChartData(
      titlesData: const FlTitlesData(leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false, reservedSize: 52))),
      barGroups: [for (var i = 0; i < dados.length; i++) BarChartGroupData(x: i, barRods: [BarChartRodData(toY: dados[i].a)])],
    ));''');
      expect(_charts(s).single.props.containsKey('YAxisWidth'), isFalse);
    });
  });

  group('o CountAndTicket do studio_vieira', () {
    test('barras e linha a meio passo, com a mesma largura do eixo Y: dois TChart, sem host', () {
      final s = _import('''
    return Column(children: [
      Expanded(flex: 3, child: BarChart(BarChartData(
        titlesData: _eixos(context, bottom: (_) => '', reserved: 44),
        barGroups: [for (var i = 0; i < dados.length; i++) BarChartGroupData(x: i, barRods: [BarChartRodData(toY: dados[i].a)])],
      ))),
      const SizedBox(height: 8),
      Expanded(flex: 2, child: LineChart(LineChartData(
        minX: -0.5,
        maxX: dados.length - 0.5,
        titlesData: _eixos(context, bottom: (i) => i >= 0 && i < dados.length ? _mes(i) : '', reserved: 44),
        lineBarsData: [
          LineChartBarData(spots: [for (var i = 0; i < dados.length; i++) if (dados[i].a > 0) FlSpot(i.toDouble(), dados[i].b)]),
        ],
      ))),
    ]);''', extra: _app);
      final c = _charts(s);
      expect(c, hasLength(2), reason: '${_notes(s)}\n${s.code}');
      expect(c[0].props['YAxisWidth'], 44);
      expect(c[1].props['YAxisWidth'], 44);
      // (os pontos ao meio de cada faixa: as categorias do TChart, não números)
      expect(c[1].props.containsKey('XAxisKind'), isFalse);
      expect(c[1].props['EmptyAsGap'], isTrue);
      expect(_notes(s), isNot(contains('alinhados com outro painel')));
      expect(_notes(s), isNot(contains('O outro painel do mesmo cartão fica num host')));
    });

    test('o meio passo sem categorias, ou com outro fim, continua no host com a nota', () {
      final s = _import('''
    return Column(children: [
      Expanded(child: LineChart(LineChartData(minX: -0.5, maxX: dados.length - 0.5, lineBarsData: [
        LineChartBarData(spots: [for (var i = 0; i < dados.length; i++) FlSpot(i.toDouble(), dados[i].a)]),
      ]))),
      Expanded(child: LineChart(LineChartData(minX: -0.5, maxX: dados.length + 0.5,
        titlesData: _eixos(context, bottom: (i) => _mes(i)),
        lineBarsData: [
          LineChartBarData(spots: [for (var i = 0; i < dados.length; i++) FlSpot(i.toDouble(), dados[i].b)]),
        ],
      ))),
    ]);''', extra: _app);
      expect(_charts(s), isEmpty, reason: s.code);
      expect(_notes(s), contains('alinhados com outro painel'));
    });
  });
}
