// m4-importador-1-1-26: a regra do fl_chart para o TChart. Os 12 casos de aceitação (TC01 a TC12) da
// tabela do ponto 4 do parecer da Consultora (pacote-agente-externo\PARECER-1312-TC1-tchart.md), aprovados
// como testes da regra pelo Líder a 14/12, com as condições a) a f). O código dos casos é nosso: a
// Consultora não mandou os ficheiros dela.
//
// Os que convertem: TC01 (barras agrupadas com X 10 e 13), TC02 (curva S em akNumber, com referências),
// TC07 (donut com as percentagens do TChart), TC11 (o ramo chart: de um cartão) e TC12 (uma barra por
// grupo com as cores do tema). Os outros ficam em host, com a nota que diz porquê.
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um ecrã sem estado com [fields] (`final List<X> nome;`) e o [build] dado; as classes de dados
/// dos casos vão em [extra].
String _screen(String fields, String build, {String extra = ''}) => '''
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class Lote {
  const Lote(this.nome, this.a, this.b);
  final String nome;
  final double a, b;
}

class Ponto {
  const Ponto(this.x, this.y);
  final double x, y;
}

class Curva {
  const Curva(this.x, this.plano, this.feito);
  final double x, plano, feito;
}

$extra

class Grafico extends StatelessWidget {
  const Grafico({super.key, required this.dados});
  $fields

  @override
  Widget build(BuildContext context) {
    $build
  }
}
''';

ImportedScreen _import(String fields, String build, {String extra = ''}) =>
    importFlutterSource(_screen(fields, build, extra: extra)).screens.firstWhere((s) => s.className == 'Grafico');

List<CompModel> _charts(ImportedScreen s) => s.form.descendants.where((c) => c.type == 'TChart').toList();

bool _hostedChart(ImportedScreen s, String widget) =>
    _charts(s).isEmpty && s.code.contains('$widget(');

String _notes(ImportedScreen s) => s.todos.join('\n');

void main() {
  group('convertem', () {
    test('TC01: dois grupos com X 10 e 13 e duas barras: duas séries ckBar, os rótulos dos X', () {
      final s = _import('final List<Lote> dados;', '''
    return BarChart(BarChartData(
      barGroups: [
        for (var i = 0; i < dados.length; i++)
          BarChartGroupData(x: 10 + 3 * i, barRods: [
            BarChartRodData(toY: dados[i].a, color: Colors.blue),
            BarChartRodData(toY: dados[i].b, color: Colors.orange),
          ]),
      ],
      titlesData: FlTitlesData(bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true,
          getTitlesWidget: (v, m) => Text('Lote \${v.toInt()}')))),
    ));''');
      final c = _charts(s).single;
      expect(c.props['Kind'], 'ckBar');
      expect(c.props['Series'], hasLength(2));
      // (os valores calculam-se no _updateTexts: abrem e mudam com os dados, numa só passagem)
      expect(s.code, contains('.values.assign(linhas);'));
      expect(s.code, contains("'Lote \${(10 + 3 * i)}'"));
    });

    test('TC02: curva S em akNumber, uma linha tracejada e uma área, e as referências calculadas', () {
      final s = _import('final List<Curva> dados;\n  final double hoje, contrato;', '''
    return LineChart(LineChartData(
      minY: 0,
      lineBarsData: [
        LineChartBarData(spots: [for (final p in dados) FlSpot(p.x, p.plano)], dashArray: [6, 4]),
        LineChartBarData(spots: [for (final p in dados) FlSpot(p.x, p.feito)], belowBarData: BarAreaData(show: true)),
      ],
      extraLinesData: ExtraLinesData(
        verticalLines: [VerticalLine(x: hoje, label: VerticalLineLabel(show: true, labelResolver: (_) => 'hoje'))],
        horizontalLines: [HorizontalLine(y: contrato, label: HorizontalLineLabel(show: true, labelResolver: (_) => 'contrato'))],
      ),
    ));''');
      final c = _charts(s).single;
      expect(c.props['XAxisKind'], 'akNumber');
      final series = (c.props['Series'] as List).cast<String>();
      expect(series[0], allOf(contains('kind=ckLine'), contains('dash')));
      expect(series[1], contains('kind=ckArea'));
      expect(c.props['YAxisMin'], '0');
      expect(s.code, contains('.referenceLines.assign(['));
      expect(s.code, contains("'v=\$hoje;hoje'"));
      expect(s.code, contains("'h=\$contrato;contrato'"));
    });

    test('TC07: donut com os valores 2 e 6: ckDonut, as percentagens são as do TChart', () {
      final s = _import('final List<Lote> dados;', '''
    final total = dados.fold<double>(0, (t, d) => t + d.a);
    return PieChart(PieChartData(centerSpaceRadius: 40, sections: [
      for (final d in dados)
        PieChartSectionData(value: d.a, color: Colors.teal, title: '\${(d.a * 100 / total).round()}%'),
    ]));''');
      final c = _charts(s).single;
      expect(c.props['Kind'], 'ckDonut');
      expect(s.code, contains('.values.assign(linhas);'));
      // (as percentagens dos títulos: o TChart escreve as dele, por cima das fatias)
      expect(c.props['ShowValues'], isTrue);
    });

    test('TC11: o cartão que mostra o chart: uma vez fica em host estruturado e o gráfico converte', () {
      final s = _import('final List<Ponto> dados;', '''
    return Cartao(titulo: 'Evolução', chart: LineChart(LineChartData(lineBarsData: [
      LineChartBarData(spots: [for (final p in dados) FlSpot(p.x, p.y)]),
    ])));''', extra: '''
class Cartao extends StatelessWidget {
  const Cartao({super.key, required this.titulo, required this.chart});
  final String titulo;
  final Widget chart;
  @override
  Widget build(BuildContext context) => Card(child: Column(children: [Text(titulo), SizedBox(height: 200, child: chart)]));
}''');
      expect(_charts(s), hasLength(1));
      expect(_charts(s).single.props['Kind'], 'ckLine');
    }, skip: 'o host estruturado de vários ramos precisa dos tipos resolvidos (pub get), que este teste não tem; a medida é a fidelidade do studio_vieira');

    test('TC12: uma barra por grupo com a cor do tema: uma ckBar, as cores por ponto do mesmo cálculo', () {
      final s = _import('final List<Lote> dados;', '''
    final cs = Theme.of(context).colorScheme;
    return BarChart(BarChartData(barGroups: [
      for (var i = 0; i < dados.length; i++)
        BarChartGroupData(x: i, barRods: [BarChartRodData(toY: dados[i].a, color: i.isEven ? cs.primary : cs.tertiary)]),
    ]));''');
      final c = _charts(s).single;
      expect(c.props['Kind'], 'ckBar');
      expect(c.props.containsKey('Series'), isFalse, reason: 'uma série');
      // (condição a: valores e cores na mesma passagem)
      expect(s.code, contains('.pointColors.assign(cores);'));
    });
  });

  group('ficam em host, com a nota', () {
    test('TC03: uma linha com FlSpot.nullSpot', () {
      final s = _import('final List<Ponto> dados;', '''
    return LineChart(LineChartData(lineBarsData: [
      LineChartBarData(spots: [FlSpot(0, 1), FlSpot.nullSpot, FlSpot(2, 3)]),
    ]));''');
      expect(_hostedChart(s, 'LineChart'), isTrue);
      expect(_notes(s), contains('A linha tem uma lacuna que o formato de destino não representa.'));
    });

    test('TC04: séries com grelhas X distintas', () {
      final s = _import('final List<Ponto> dados;', '''
    return LineChart(LineChartData(lineBarsData: [
      LineChartBarData(spots: const [FlSpot(0, 1), FlSpot(2, 2), FlSpot(5, 3)]),
      LineChartBarData(spots: const [FlSpot(0, 2), FlSpot(3, 1), FlSpot(5, 4)]),
    ]));''');
      expect(_hostedChart(s, 'LineChart'), isTrue);
      expect(_notes(s), contains('As séries usam grelhas X distintas.'));
    });

    test('TC05: uma barra empilhada descendente com um intervalo vazio', () {
      final s = _import('final List<Lote> dados;', '''
    return BarChart(BarChartData(barGroups: [
      BarChartGroupData(x: 0, barRods: [
        BarChartRodData(fromY: 2, toY: -6, rodStackItems: [
          BarChartRodStackItem(2, -1, Colors.red),
          BarChartRodStackItem(-4, -6, Colors.blue),
        ]),
      ]),
    ]));''');
      expect(_hostedChart(s, 'BarChart'), isTrue);
      expect(_notes(s), contains('A barra empilhada exige preservar os intervalos de cada segmento.'));
    });

    test('TC06: o número de barras por grupo varia', () {
      final s = _import('final List<Lote> dados;', '''
    return BarChart(BarChartData(barGroups: [
      for (var i = 0; i < dados.length; i++)
        BarChartGroupData(x: i, barRods: [
          BarChartRodData(toY: dados[i].a),
          if (dados[i].b > 0) BarChartRodData(toY: dados[i].b),
        ]),
    ]));''');
      expect(_hostedChart(s, 'BarChart'), isTrue);
      expect(_notes(s), contains('O número de barras por grupo varia em execução.'));
    });

    test('TC08: donut com um título e um marcador com informação própria', () {
      final s = _import('final List<Lote> dados;', '''
    return PieChart(PieChartData(centerSpaceRadius: 40, sections: [
      for (final d in dados)
        PieChartSectionData(value: d.a, title: 'Estimado',
            badgeWidget: const Text('Sem validação')),
    ]));''');
      expect(_hostedChart(s, 'PieChart'), isTrue);
      expect(_notes(s), contains('A fatia contém um título e um marcador com informação própria.'));
    });

    test('TC09: uma dica personalizada e uma ação ao tocar no ponto', () {
      final s = _import('final List<Ponto> dados;\n  final void Function(int) abrir;', '''
    return LineChart(LineChartData(
      lineBarsData: [LineChartBarData(spots: [for (final p in dados) FlSpot(p.x, p.y)])],
      lineTouchData: LineTouchData(
        touchCallback: (e, r) { final s = r?.lineBarSpots?.first; if (s != null) abrir(s.spotIndex); },
        touchTooltipData: LineTouchTooltipData(getTooltipItems: (spots) => [
          for (final s in spots) LineTooltipItem('Meta: \${s.y.toStringAsFixed(1)} kWh', const TextStyle()),
        ]),
      ),
    ));''');
      expect(_hostedChart(s, 'LineChart'), isTrue);
      expect(_notes(s), contains('O gráfico tem uma dica personalizada e executa uma ação ao tocar no ponto.'));
    });

    test('TC10: um rótulo com =, ; ou uma quebra de linha', () {
      final s = _import('final List<Lote> dados;', '''
    return BarChart(BarChartData(
      barGroups: [for (var i = 0; i < dados.length; i++) BarChartGroupData(x: i, barRods: [BarChartRodData(toY: dados[i].a)])],
      titlesData: FlTitlesData(bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true,
          getTitlesWidget: (v, m) => Text('a=b;c\\nd')))),
    ));''');
      expect(_hostedChart(s, 'BarChart'), isTrue);
      expect(_notes(s), contains('O rótulo não pode ser serializado sem perda.'));
    });

    test('o CountAndTicket do studio_vieira: títulos de uma função da app e uma linha filtrada ficam no host', () {
      // (DECISÃO A do Líder, 14/12: o cartão fica inteiro no host; separar os painéis mentia no desenho)
      final s = _import('final List<Lote> dados;', '''
    return Column(children: [
      Expanded(child: BarChart(BarChartData(
        titlesData: _titulos(),
        barGroups: [for (var i = 0; i < dados.length; i++) BarChartGroupData(x: i, barRods: [BarChartRodData(toY: dados[i].a)])],
      ))),
      Expanded(child: LineChart(LineChartData(minX: -0.5, maxX: dados.length - 0.5, lineBarsData: [
        LineChartBarData(spots: [for (var i = 0; i < dados.length; i++) if (dados[i].a > 0) FlSpot(i.toDouble(), dados[i].b)]),
      ]))),
    ]);''', extra: 'FlTitlesData _titulos() => const FlTitlesData();');
      expect(_charts(s), isEmpty);
      expect(_notes(s), contains('os títulos dos eixos vêm de _titulos(),'));
      // (com as lacunas da m4-importador-1-1-51 a linha converteria sozinha: o alinhamento com as barras a
      // mantém no host)
      expect(_notes(s), contains('alinhados com outro painel'));
    });

    // (DECISÃO B do Líder, 14/12, condição e por equivalência: a dica converte só se mostrar o rótulo do X, o nome
    // da série e o valor, com uma unidade; nada mais)
    test('dica equivalente: rótulo, valor e unidade convertem, com a nota da forma', () {
      final s = _import('final List<Lote> dados;', '''
    return BarChart(BarChartData(
      barGroups: [for (var i = 0; i < dados.length; i++) BarChartGroupData(x: i, barRods: [BarChartRodData(toY: dados[i].a)])],
      barTouchData: BarTouchData(touchTooltipData: BarTouchTooltipData(getTooltipItem: (g, gi, rod, ri) =>
          BarTooltipItem('\${dados[gi].nome}\\n\${rod.toY} atendimentos', const TextStyle()))),
    ));''');
      final c = _charts(s).single;
      expect(c.props['ShowTooltips'], isTrue);
      expect(_notes(s), contains('A dica do gráfico passou à do TChart'));
    });

    test('dica com mais informação (outro campo, uma data): fica no host', () {
      final s = _import('final List<Lote> dados;', '''
    return BarChart(BarChartData(
      barGroups: [for (var i = 0; i < dados.length; i++) BarChartGroupData(x: i, barRods: [BarChartRodData(toY: dados[i].a)])],
      barTouchData: BarTouchData(touchTooltipData: BarTouchTooltipData(getTooltipItem: (g, gi, rod, ri) =>
          BarTooltipItem('\${dados[gi].nome} · auto \${gi + 1}\\n\${rod.toY} €\\ndesde 01/2026', const TextStyle()))),
    ));''');
      expect(_hostedChart(s, 'BarChart'), isTrue, reason: '${_notes(s)}\n${s.code}');
      expect(_notes(s), contains('o TChart não a reproduz'));
    });
  });

  // (2.ª entrega: os títulos de uma função da app, como o _titles de um projeto real)
  group('títulos de uma função da app', () {
    const app = '''
String _mes(int m) => const ['Jan', 'Fev', 'Mar'][m % 3];
String _curto(double v) => v >= 1000 ? '\${(v / 1000).toStringAsFixed(1)}k' : v.toStringAsFixed(0);
FlTitlesData _eixos(BuildContext context, {required String Function(int) bottom, String Function(double)? left}) =>
    FlTitlesData(
      bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true,
          getTitlesWidget: (v, meta) => SideTitleWidget(meta: meta, child: Text(bottom(v.toInt()))))),
      leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true,
          getTitlesWidget: (v, meta) => Text(left == null ? v.toInt().toString() : left(v)))),
    );
''';

    test('o rótulo do X vem do bottom: da chamada, e o formato do Y fica numa nota', () {
      final s = _import('final List<Lote> dados;', '''
    return BarChart(BarChartData(
      titlesData: _eixos(context, bottom: (i) => i < dados.length ? _mes(i) : '', left: _curto),
      barGroups: [
        for (var i = 0; i < dados.length; i++)
          BarChartGroupData(x: i, barRods: [BarChartRodData(toY: dados[i].a)]),
      ],
    ));''', extra: app);
      expect(_charts(s), hasLength(1), reason: '${_notes(s)}\n${s.code}');
      expect(s.code, contains("'\${(i) < dados.length ? _mes((i)) : ''}'"), reason: s.code);
      expect(_notes(s), contains('Rótulos do eixo em valor completo em vez de 1.2k'));
      expect(_notes(s), contains('`_curto`'));
    });

    test('uma função da app que faz mais do que passar o rótulo fica no host, com a nota', () {
      final s = _import('final List<Lote> dados;', '''
    return BarChart(BarChartData(
      titlesData: _outros(context),
      barGroups: [
        for (var i = 0; i < dados.length; i++)
          BarChartGroupData(x: i, barRods: [BarChartRodData(toY: dados[i].a)]),
      ],
    ));''', extra: '''
FlTitlesData _outros(BuildContext context) => FlTitlesData(bottomTitles: AxisTitles(sideTitles: SideTitles(
    showTitles: true, getTitlesWidget: (v, meta) => Text(DateTime(2026, v.toInt()).toString()))));
''');
      expect(_hostedChart(s, 'BarChart'), isTrue, reason: s.code);
      expect(_notes(s), contains('os títulos dos eixos vêm de _outros(context),'));
    });
  });

  // (2.ª entrega: o ProfitChart de um projeto real, três barras por mês de um for sobre registos)
  test('as barras de um for sobre uma lista escrita de registos: uma série por registo, com negativos', () {
    final s = _import('final List<Lote> dados;', '''
    return BarChart(BarChartData(barGroups: [
      for (var i = 0; i < dados.length; i++)
        BarChartGroupData(x: i, barRods: [
          for (final (v, c) in [(dados[i].a, Colors.blue), (dados[i].b, Colors.red), (dados[i].a - dados[i].b, Colors.green)])
            BarChartRodData(toY: v, color: c),
        ]),
    ]));''');
    final c = _charts(s).single;
    expect(c.props['Series'], hasLength(3));
    expect(s.code, contains(r'=${(dados[i].a)};${(dados[i].b)};${(dados[i].a - dados[i].b)}'), reason: s.code);
  });

  // (2.ª entrega: o RevenueByAreaChart de um projeto real, uma barra empilhada de dois segmentos contíguos)
  test('uma barra de segmentos contíguos a partir de zero: Stacked, uma série por segmento com a altura dele', () {
    final s = _import('final List<Lote> dados;', '''
    return BarChart(BarChartData(barGroups: [
      for (var i = 0; i < dados.length; i++)
        BarChartGroupData(x: i, barRods: [
          BarChartRodData(toY: dados[i].a + dados[i].b, rodStackItems: [
            BarChartRodStackItem(0, dados[i].a, Colors.amber),
            BarChartRodStackItem(dados[i].a, dados[i].a + dados[i].b, Colors.pink),
          ]),
        ]),
    ]));''');
    final c = _charts(s).single;
    expect(c.props['Stacked'], isTrue);
    expect(c.props['Series'], hasLength(2));
    expect(s.code, contains(r'=${dados[i].a};${(dados[i].a + dados[i].b) - (dados[i].a)}'), reason: s.code);
  });

  // (m4-importador-1-1-51: o YearComparisonChart de um projeto real, linhas de uma função local com lacunas)
  test('linhas de uma função local do build com valores null: EmptyAsGap, campo vazio onde não há ponto', () {
    final s = _import('final List<Lote> dados;\n  final List<double?> a, b;', '''
    LineChartBarData linha(List<double?> v, Color c, {bool tracejada = false}) => LineChartBarData(
          spots: [for (var i = 0; i < 12; i++) if (v[i] != null) FlSpot(i.toDouble(), v[i]!)],
          color: c,
          dashArray: tracejada ? [6, 4] : null,
        );
    return LineChart(LineChartData(lineBarsData: [linha(a, Colors.blue), linha(b, Colors.red, tracejada: true)]));''');
    final c = _charts(s).single;
    expect(c.props['EmptyAsGap'], isTrue);
    final series = (c.props['Series'] as List).cast<String>();
    expect(series[0], isNot(contains('dash')));
    expect(series[1], contains('dash'));
    expect(s.code, contains(r"${((a)[i] != null) ? ((a)[i]!) : ''}"), reason: s.code);
  });

  // (MEDIUM da Segurança no dec666c8: a troca em série dava `((a))` e a série mostrava os dados da outra)
  test('os parâmetros trocados numa só passagem: linha(b, a) com nomes do build iguais aos da função', () {
    final s = _import('final List<Lote> dados;\n  final List<double?> a, b;', '''
    LineChartBarData linha(List<double?> a, List<double?> b) => LineChartBarData(
          spots: [for (var i = 0; i < 12; i++) if (a[i] != null) FlSpot(i.toDouble(), a[i]!)],
        );
    return LineChart(LineChartData(lineBarsData: [linha(b, a)]));''');
    expect(_charts(s), hasLength(1), reason: s.code);
    expect(s.code, contains(r"${((b)[i] != null) ? ((b)[i]!) : ''}"), reason: s.code);
  });

  // (DECISÃO A do Líder: o CountAndTicketChart de um projeto real fica inteiro no host; com os títulos da app as
  // barras converteriam sozinhas e a linha, alinhada a meio passo, não)
  test('dois painéis de um cartão: se um fica no host, o outro também fica, com a nota', () {
    final s = _import('final List<Lote> dados;', '''
    return Column(children: [
      Expanded(flex: 3, child: BarChart(BarChartData(
        titlesData: _eixos2(context, bottom: (_) => ''),
        barGroups: [for (var i = 0; i < dados.length; i++) BarChartGroupData(x: i, barRods: [BarChartRodData(toY: dados[i].a)])],
      ))),
      const SizedBox(height: 8),
      Expanded(flex: 2, child: LineChart(LineChartData(minX: -0.5, maxX: dados.length - 0.5, lineBarsData: [
        LineChartBarData(spots: [for (var i = 0; i < dados.length; i++) if (dados[i].a > 0) FlSpot(i.toDouble(), dados[i].b)]),
      ]))),
    ]);''', extra: '''
FlTitlesData _eixos2(BuildContext context, {required String Function(int) bottom}) => FlTitlesData(
    bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true,
        getTitlesWidget: (v, meta) => SideTitleWidget(meta: meta, child: Text(bottom(v.toInt()))))));
''');
    expect(_charts(s), isEmpty, reason: s.code);
    expect(_notes(s), contains('O outro painel do mesmo cartão fica num host'));
    expect(_notes(s), contains('alinhados com outro painel'));
  });

  // (peça 7: a dica é equivalente com os nomes das séries do original; DECISÃO B do Líder, condição e)
  group('dica com os nomes das séries', () {
    test('Profit: os nomes vêm de uma lista escrita indexada na dica', () {
      final s = _import('final List<Lote> dados;', '''
    return BarChart(BarChartData(
      barTouchData: BarTouchData(touchTooltipData: BarTouchTooltipData(getTooltipItem: (g, gi, rod, ri) {
        final nome = ['Faturamento', 'Despesas'][ri];
        return BarTooltipItem('\${dados[gi].nome}\\n\$nome \${rod.toY} €', const TextStyle());
      })),
      barGroups: [
        for (var i = 0; i < dados.length; i++)
          BarChartGroupData(x: i, barRods: [BarChartRodData(toY: dados[i].a), BarChartRodData(toY: dados[i].b)]),
      ],
    ));''');
      final c = _charts(s).single;
      final series = (c.props['Series'] as List).cast<String>();
      expect(series[0], startsWith('Faturamento;'));
      expect(series[1], startsWith('Despesas;'));
    });

    test('YearComparison: os nomes vêm de barIndex == 0 ? a : b e vão para o bloco', () {
      final s = _import('final List<Ponto> dados;\n  final int anoA, anoB;', '''
    return LineChart(LineChartData(
      lineTouchData: LineTouchData(touchTooltipData: LineTouchTooltipData(getTooltipItems: (spots) => [
        for (final p in spots) LineTooltipItem('\${p.x} \${p.barIndex == 0 ? anoA : anoB}\\n\${p.y} €', const TextStyle()),
      ])),
      lineBarsData: [
        LineChartBarData(spots: [for (final p in dados) FlSpot(p.x, p.y)]),
        LineChartBarData(spots: [for (final p in dados) FlSpot(p.x, p.y * 2)], dashArray: [6, 4]),
      ],
    ));''');
      expect(_charts(s), hasLength(1), reason: '${_notes(s)}\n${s.code}');
      expect(s.code, contains(r".series.assign(['${(anoA).toString()"), reason: s.code);
    });

    test('Stacked: os nomes vêm das palavras da dica, com o total', () {
      final s = _import('final List<Lote> dados;', '''
    return BarChart(BarChartData(
      barTouchData: BarTouchData(touchTooltipData: BarTouchTooltipData(getTooltipItem: (g, gi, rod, ri) =>
          BarTooltipItem('\${dados[gi].nome}\\nBarbearia \${dados[gi].a}\\nNails \${dados[gi].b}\\nTotal \${rod.toY}', const TextStyle()))),
      barGroups: [
        for (var i = 0; i < dados.length; i++)
          BarChartGroupData(x: i, barRods: [
            BarChartRodData(toY: dados[i].a + dados[i].b, rodStackItems: [
              BarChartRodStackItem(0, dados[i].a, Colors.amber),
              BarChartRodStackItem(dados[i].a, dados[i].a + dados[i].b, Colors.pink),
            ]),
          ]),
      ],
    ));''');
      final c = _charts(s).single;
      final series = (c.props['Series'] as List).cast<String>();
      expect(series[0], startsWith('Barbearia;'));
      expect(series[1], startsWith('Nails;'));
    });

    test('várias séries sem os nomes na dica: fica no host', () {
      final s = _import('final List<Lote> dados;', '''
    return BarChart(BarChartData(
      barTouchData: BarTouchData(touchTooltipData: BarTouchTooltipData(getTooltipItem: (g, gi, rod, ri) =>
          BarTooltipItem('\${dados[gi].nome}\\n\${rod.toY} €', const TextStyle()))),
      barGroups: [
        for (var i = 0; i < dados.length; i++)
          BarChartGroupData(x: i, barRods: [BarChartRodData(toY: dados[i].a), BarChartRodData(toY: dados[i].b)]),
      ],
    ));''');
      expect(_hostedChart(s, 'BarChart'), isTrue, reason: s.code);
    });
  });

  group('rótulos (MEDIUM 3 e 4 da Segurança no 62f94fd3)', () {
    test('uma linha de referência com uma aspa no rótulo fica em host, com a nota', () {
      final s = _import('final List<Curva> dados;\n  final double contrato;', '''
    return LineChart(LineChartData(
      lineBarsData: [LineChartBarData(spots: [for (final p in dados) FlSpot(p.x, p.plano)])],
      extraLinesData: ExtraLinesData(horizontalLines: [
        HorizontalLine(y: contrato, label: HorizontalLineLabel(show: true, labelResolver: (_) => "Média 'semanal'")),
      ]),
    ));''');
      expect(_hostedChart(s, 'LineChart'), isTrue, reason: s.code);
      expect(_notes(s), contains('linha de referência'));
    });

    test('um rótulo que vem dos dados perde o =, o ; e as quebras de linha antes de ir para os Values', () {
      final s = _import('final List<Lote> dados;', '''
    return BarChart(BarChartData(
      barGroups: [
        for (var i = 0; i < dados.length; i++)
          BarChartGroupData(x: i, barRods: [BarChartRodData(toY: dados[i].a)]),
      ],
      titlesData: FlTitlesData(bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true,
          getTitlesWidget: (v, m) => Text(dados[v.toInt()].nome)))),
    ));''');
      expect(_charts(s), hasLength(1), reason: s.code);
      expect(s.code, contains(r".replaceAll(RegExp(r'[=;\r\n]'), ' ')}="));
    });
  });

  // O ServiceMixChart de um projeto real: o título fica vazio abaixo de 8% (MinValueLabelPercent, adb7c7f0).
  group('fatias pequenas sem rótulo (MinValueLabelPercent)', () {
    ImportedScreen pie(String title) => _import('final List<Lote> dados;', '''
    final total = dados.fold<double>(0, (t, d) => t + d.a);
    return PieChart(PieChartData(centerSpaceRadius: 40, sections: [
      for (final d in dados)
        PieChartSectionData(value: d.a, color: Colors.teal, title: $title),
    ]));''');

    test('o título do ServiceMix (total == 0 || p < 8 ? vazio : p%) converte, com MinValueLabelPercent 8', () {
      final s = pie(r"total == 0 || d.a * 100 / total < 8 ? '' : '${(d.a * 100 / total).round()}%'");
      final c = _charts(s).single;
      expect(c.props['Kind'], 'ckDonut');
      expect(c.props['ShowValues'], isTrue);
      expect(c.props['MinValueLabelPercent'], 8);
    });

    test('sem o total == 0 e com o limiar 5.5: MinValueLabelPercent 5.5', () {
      final s = pie(r"d.a * 100 / total < 5.5 ? '' : '${(d.a * 100 / total).round()}%'");
      expect(_charts(s).single.props['MinValueLabelPercent'], 5.5);
    });

    test('um limiar sobre outra conta que não a do título fica em host, com a nota', () {
      final s = pie(r"d.b < 8 ? '' : '${(d.a * 100 / total).round()}%'");
      expect(_hostedChart(s, 'PieChart'), isTrue, reason: s.code);
      expect(_notes(s), contains('A fatia contém um título e um marcador com informação própria.'));
    });

    test('um título escrito no ramo pequeno, ou um limiar acima de 100, fica em host', () {
      expect(_hostedChart(pie(r"d.a * 100 / total < 8 ? 'pouco' : '${(d.a * 100 / total).round()}%'"), 'PieChart'),
          isTrue);
      expect(_hostedChart(pie(r"d.a * 100 / total < 120 ? '' : '${(d.a * 100 / total).round()}%'"), 'PieChart'),
          isTrue);
    });

    test('duas fatias escritas, uma com limiar e outra com a percentagem simples, ficam em host (LOW da Segurança)', () {
      for (final (t1, t2) in [
        (r"total == 0 || dados[0].a * 100 / total < 8 ? '' : '${(dados[0].a * 100 / total).round()}%'",
            r"'${(dados[1].a * 100 / total).round()}%'"),
        (r"'${(dados[0].a * 100 / total).round()}%'",
            r"total == 0 || dados[1].a * 100 / total < 8 ? '' : '${(dados[1].a * 100 / total).round()}%'"),
      ]) {
        final s = _import('final List<Lote> dados;', '''
    final total = dados.fold<double>(0, (t, d) => t + d.a);
    return PieChart(PieChartData(sections: [
      PieChartSectionData(value: dados[0].a, title: $t1),
      PieChartSectionData(value: dados[1].a, title: $t2),
    ]));''');
        expect(_hostedChart(s, 'PieChart'), isTrue, reason: s.code);
      }
    });

    test('duas fatias escritas com o mesmo limiar convertem', () {
      final s = _import('final List<Lote> dados;', '''
    final total = dados.fold<double>(0, (t, d) => t + d.a);
    return PieChart(PieChartData(sections: [
      PieChartSectionData(value: dados[0].a, title: dados[0].a * 100 / total < 8 ? '' : '\${(dados[0].a * 100 / total).round()}%'),
      PieChartSectionData(value: dados[1].a, title: dados[1].a * 100 / total < 8 ? '' : '\${(dados[1].a * 100 / total).round()}%'),
    ]));''');
      expect(_charts(s).single.props['MinValueLabelPercent'], 8);
    });

    test('um total == 0 sobre outra variável que não a do divisor fica em host', () {
      final s = pie(r"dados.isEmpty || d.a * 100 / total < 8 ? '' : '${(d.a * 100 / total).round()}%'");
      expect(_hostedChart(s, 'PieChart'), isTrue, reason: s.code);
    });
  });
}
