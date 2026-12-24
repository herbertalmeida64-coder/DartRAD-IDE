// O TChart com várias séries, eixo numérico e de datas, intervalo e formato do Y, linhas de referência e
// legenda (o desenho reports/desenho-tchart-b.md): a leitura das linhas de Series e ReferenceLines, os
// formatos, os dados de cada série (Values com vários números, ou os campos do TDataSource) e o desenho.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TForm _form() => TForm()..titleBar = false;

/// Como o designer: só o que a série precisa do delegado (moldura, imagens e os avisos).
class _Design implements RadDesignDelegate {
  @override
  Widget wrap(TComponent component, Widget child) => child;
  @override
  ImageProvider? resolveImage(String path) => null;
  @override
  Widget webImagePlaceholder(String url) => const SizedBox();
  @override
  void userChanged(TComponent component, String prop) {}
  @override
  void select(TComponent component) {}
  @override
  List<String> problemsOf(TComponent component) => const [];
  @override
  TComponent? createComponent(String className) => createRuntime(className);
}

Future<void> _show(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(420, 320);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

void main() {
  group('Series: a leitura das linhas', () {
    test('título e opções (field, kind, dash, color)', () {
      final r = radParseChartSeries(['Planeado;field=planeado;kind=ckLine;dash;color=clGray', 'Executado;field=exec;kind=ckArea']);
      expect(r.problems, isEmpty);
      expect(r.items.map((s) => s.title), ['Planeado', 'Executado']);
      expect(r.items[0].field, 'planeado');
      expect(r.items[0].kind, TChartKind.ckLine);
      expect(r.items[0].dash, isTrue);
      expect(r.items[0].color, clGray);
      expect(r.items[1].kind, TChartKind.ckArea);
      expect(r.items[1].dash, isFalse);
      expect(r.items[1].color, isNull);
    });

    test('só o título; clDefault e vazio são sem cor; #rrggbb; linhas vazias são ignoradas', () {
      final r = radParseChartSeries(['A', '', 'B;color=clDefault', 'C;color=#FF8000']);
      expect(r.problems, isEmpty);
      expect(r.items.map((s) => s.title), ['A', 'B', 'C']);
      expect(r.items[1].color, isNull);
      expect(r.items[2].color, const Color(0xFFFF8000));
    });

    test('uma linha que não se entende é ignorada e fica nos problemas, sem rebentar', () {
      final r = radParseChartSeries(['Boa;field=x', 'Má;kind=ckPie', 'Pior;cor=vermelho', 'Outra;color=azulao']);
      expect(r.items.map((s) => s.title), ['Boa']);
      expect(r.problems, hasLength(3));
      expect(r.problems[0], contains('2'));
      expect(r.problems[1], contains('3'));
      expect(r.problems[2], contains('4'));
    });
  });

  group('ReferenceLines: a leitura das linhas', () {
    test('h= e v=, rótulo e opções, na ordem que vier', () {
      final r = radParseChartRefs(['h=1250000;Contrato;color=clRed;dash', 'v=now;Hoje', 'v=2026-12-09', 'h=5;dash;Meta']);
      expect(r.problems, isEmpty);
      expect(r.items[0].horizontal, isTrue);
      expect(r.items[0].at, '1250000');
      expect(r.items[0].label, 'Contrato');
      expect(r.items[0].color, clRed);
      expect(r.items[0].dash, isTrue);
      expect(r.items[1].horizontal, isFalse);
      expect(r.items[1].at, 'now');
      expect(r.items[1].label, 'Hoje');
      expect(r.items[2].label, '');
      expect(r.items[3].label, 'Meta');
      expect(r.items[3].dash, isTrue);
    });

    test('sem h=/v=, h= sem número ou opção desconhecida: ignorada com aviso', () {
      final r = radParseChartRefs(['x=3', 'h=abc;Meta', 'h=3;cor=1', 'v=', 'h=7;Ok']);
      expect(r.items.map((i) => i.at), ['7']);
      expect(r.problems, hasLength(4));
    });
  });

  group('os formatos', () {
    test('números: casas decimais e o sufixo k ou M', () {
      expect(radChartFormatNumber(1234.567, '0'), '1235');
      expect(radChartFormatNumber(1234.567, '0.0'), '1234.6');
      expect(radChartFormatNumber(1234.567, '0.00'), '1234.57');
      expect(radChartFormatNumber(12500, '0k'), '13k');
      expect(radChartFormatNumber(12500, '0.0k'), '12.5k');
      expect(radChartFormatNumber(2500000, '0.0M'), '2.5M');
      expect(radChartFormatNumber(-3, '0'), '-3');
    });

    test('datas: dd, d, MM, MMM, yyyy e yy', () {
      final d = DateTime(2026, 3, 9);
      expect(radChartFormatDate(d, 'dd/MM'), '09/03');
      expect(radChartFormatDate(d, 'd/M/yy'), '9/3/26');
      expect(radChartFormatDate(d, 'MMM yyyy'), 'mar 2026');
      expect(radChartFormatDate(d, 'dd/MM/yyyy'), '09/03/2026');
    });
  });

  group('os dados de cada série', () {
    test('Values com vários números: a 1.ª série lê o v1, a 2.ª o v2; o que falta é null', () {
      final c = TChart();
      c.series.assign(['Planeado', 'Executado']);
      c.values.assign(['Jan=1;10', 'Fev=2;20,5', 'Mar=3']);
      final s = c.seriesData;
      expect(s.map((x) => x.title), ['Planeado', 'Executado']);
      expect(s[0].points, [('Jan', 1.0), ('Fev', 2.0), ('Mar', 3.0)]);
      expect(s[1].points, [('Jan', 10.0), ('Fev', 20.5), ('Mar', null)]);
    });

    test('sem Series: uma série só, com os pontos de hoje', () {
      final c = TChart();
      c.values.assign(['Jan=12', 'Fev = 7,5', '3']);
      expect(c.seriesData, hasLength(1));
      expect(c.seriesData.single.points, [('Jan', 12.0), ('Fev', 7.5), ('', 3.0)]);
    });

    test('com TDataSource: o campo de cada série, e o ValueField para a que não tem field', () async {
      final t = TMemTable()
        ..jsonData = '[{"d": "2026-01-01", "p": 10, "e": "4,5"}, {"d": "2026-01-02", "p": 20, "e": 9}]';
      await t.open();
      final c = TChart()
        ..dataSource = (TDataSource()..dataSet = t)
        ..labelField = 'd'
        ..valueField = 'p';
      c.series.assign(['Planeado', 'Executado;field=e']);
      final s = c.seriesData;
      expect(s[0].points, [('2026-01-01', 10.0), ('2026-01-02', 20.0)]);
      expect(s[1].points, [('2026-01-01', 4.5), ('2026-01-02', 9.0)]);
    });

    test('os avisos do designer: linhas que não se entendem e campos que não existem nos dados', () async {
      final t = TMemTable()..jsonData = '[{"d": "x", "p": 1}]';
      await t.open();
      final c = TChart()
        ..dataSource = (TDataSource()..dataSet = t)
        ..labelField = 'd'
        ..valueField = 'p';
      c.series.assign(['A;field=p', 'B;field=nao_existe', 'C;kind=ckPie']);
      c.referenceLines.assign(['h=3;Meta', 'q=1']);
      final p = c.designProblems;
      expect(p.any((l) => l.contains('nao_existe')), isTrue);
      expect(p.any((l) => l.contains('Series') && l.contains('3')), isTrue);
      expect(p.any((l) => l.contains('ReferenceLines') && l.contains('2')), isTrue);
      expect(p.any((l) => l.contains('«p»') || l.contains('field=p')), isFalse);
    });

    test('sem registos nos dados não há aviso de campos (ainda não se sabe quais são)', () async {
      final t = TMemTable()..jsonData = '[]';
      await t.open();
      final c = TChart()..dataSource = (TDataSource()..dataSet = t);
      c.series.assign(['B;field=nao_existe']);
      expect(c.designProblems, isEmpty);
    });
  });

  group('o desenho', () {
    testWidgets('duas séries de tipos diferentes, eixo de datas, referências e legenda em baixo', (tester) async {
      final f = _form();
      final c = f.add(
        TChart()
          ..setBounds(0, 0, 400, 300)
          ..kind = TChartKind.ckLine
          ..xAxisKind = TChartAxisKind.akDate
          ..xAxisFormat = 'dd/MM'
          ..yAxisMin = '0'
          ..yAxisMax = '100'
          ..yAxisFormat = '0k',
      );
      c.series.assign(['Planeado;kind=ckLine;dash;color=clGray', 'Executado;kind=ckArea']);
      c.referenceLines.assign(['v=now;Hoje', 'h=80;Contrato;color=clRed;dash']);
      final hoje = DateTime.now();
      String iso(int d) => hoje.add(Duration(days: d)).toIso8601String().substring(0, 10);
      c.values.assign(['${iso(-10)}=10;5', '${iso(-5)}=40;30', '${iso(0)}=60;55', '${iso(5)}=90']);
      await _show(tester, f);
      expect(tester.takeException(), isNull);
      expect(find.text('Planeado'), findsOneWidget);
      expect(find.text('Executado'), findsOneWidget);
    });

    testWidgets('todas as combinações de tipo e eixo desenham-se sem erros (também sem dados)', (tester) async {
      for (final k in TChartKind.values) {
        for (final x in TChartAxisKind.values) {
          for (final lp in TLegendPosition.values) {
            final f = _form();
            final c = f.add(
              TChart()
                ..setBounds(0, 0, 360, 240)
                ..kind = k
                ..xAxisKind = x
                ..legendPosition = lp,
            );
            c.series.assign(['A', 'B;kind=ckBar', 'C;kind=ckArea;dash']);
            c.referenceLines.assign(['h=5;Meta', 'v=2;Dois']);
            c.values.assign(['1=3;4;5', '2=-1;2;8', '3=7;1', '2026-01-05=2;2;2']);
            await _show(tester, f);
            expect(tester.takeException(), isNull, reason: '$k $x $lp');
            c.values.assign([]);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: '$k $x $lp vazio');
          }
        }
      }
    });

    testWidgets('a curva S do pvcraft e as barras lado a lado (imagens de referência)', (tester) async {
      Future<void> shot(TChart c, String name) async {
        tester.view.physicalSize = const Size(420, 300);
        tester.view.devicePixelRatio = 1;
        final f = _form();
        f.add(c..setBounds(0, 0, 420, 300));
        final key = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            theme: radTheme(),
            home: RepaintBoundary(key: key, child: TFormView(form: f)),
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(find.byKey(key), matchesGoldenFile('goldens/tchart/$name.png'));
      }

      addTearDown(tester.view.reset);
      final s = TChart()
        ..kind = TChartKind.ckLine
        ..xAxisKind = TChartAxisKind.akDate
        ..xAxisFormat = 'dd/MM'
        ..showValues = false
        ..yAxisFormat = '0k';
      s.series.assign(['Planeado;dash;color=clGray', 'Executado;kind=ckArea']);
      s.referenceLines.assign(['v=2026-01-20;Hoje', 'h=90000;Contrato;color=clRed;dash']);
      s.values.assign([
        '2026-01-01=0;0',
        '2026-01-10=20000;18000',
        '2026-01-20=50000;47000',
        '2026-01-31=95000',
        '2026-02-15=120000',
      ]);
      await shot(s, 'serie_curva_s');
      final b = TChart()..kind = TChartKind.ckBar;
      b.series.assign(['Receitas', 'Despesas;color=clRed', 'Saldo;kind=ckLine']);
      b.values.assign(['Jan=10;6;4', 'Fev=12;9;3', 'Mar=8;10;-2']);
      await shot(b, 'serie_barras_lado_a_lado');
    });

    testWidgets('várias séries com uma só linha de Series ainda desenham a série única', (tester) async {
      final f = _form();
      final c = f.add(TChart()..setBounds(0, 0, 300, 200)..kind = TChartKind.ckBar);
      c.series.assign(['Só uma']);
      c.values.assign(['Jan=3', 'Fev=5']);
      await _show(tester, f);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a legenda: com várias séries mostra os títulos; ShowLegend desligado esconde-os', (tester) async {
      final f = _form();
      final c = f.add(TChart()..setBounds(0, 0, 360, 240));
      c.series.assign(['Alfa', 'Beta']);
      c.values.assign(['a=1;2', 'b=3;4']);
      await _show(tester, f);
      expect(find.text('Alfa'), findsOneWidget);
      c.showLegend = false;
      await tester.pumpAndSettle();
      expect(find.text('Alfa'), findsNothing);
    });
  });

  group('o designer e o código gerado', () {
    testWidgets('ligado a dados sem registos desenha três pontos de exemplo por série e mostra o aviso', (tester) async {
      final t = TMemTable()..jsonData = '[]';
      await t.open();
      final f = _form();
      final c = f.add(
        TChart()
          ..setBounds(0, 0, 400, 300)
          ..dataSource = (TDataSource()..dataSet = t)
          ..labelField = 'd'
          ..valueField = 'p',
      );
      c.series.assign(['Alfa', 'Beta', 'Má;kind=ckPie']);
      tester.view.physicalSize = const Size(420, 320);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: radTheme(),
          home: RadDesign(delegate: _Design(), child: TFormView(form: f)),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Alfa'), findsOneWidget);
      expect(find.textContaining('Series, linha 3'), findsOneWidget);
      final seriesComPontos = c.seriesData;
      expect(seriesComPontos.first.points, isEmpty, reason: 'o exemplo é só do desenho, não dos dados');
    });

    testWidgets('na app (sem designer) os avisos não aparecem', (tester) async {
      final f = _form();
      final c = f.add(TChart()..setBounds(0, 0, 400, 300));
      c.series.assign(['Má;kind=ckPie']);
      await _show(tester, f);
      expect(find.textContaining('Series, linha'), findsNothing);
    });

    test('o código gerado escreve as listas e os enums', () {
      final form = newFormModel('Form1');
      form.children.add(
        CompModel(
          type: 'TChart',
          name: 'Chart1',
          props: {
            'Series': ['Planeado;dash', 'Executado;kind=ckArea'],
            'ReferenceLines': ['v=now;Hoje'],
            'XAxisKind': 'akDate',
            'LegendPosition': 'lpTop',
            'YAxisMin': '0',
          },
        ),
      );
      for (final c in form.children) {
        c.parent = form;
      }
      final code = generateFormBase(form);
      expect(code, contains('xAxisKind = TChartAxisKind.akDate'));
      expect(code, contains('legendPosition = TLegendPosition.lpTop'));
      expect(code, contains("yAxisMin = '0'"));
      expect(code, contains('Planeado;dash'));
      expect(code, contains('v=now;Hoje'));
    });
  });

  group('texto e números não confiáveis', () {
    test('NaN, Infinity e 1e999 não são números; o texto entre plicas fica como está', () {
      final c = TChart();
      c.series.assign(['A', 'B']);
      c.values.assign(['x=NaN;Infinity', 'y=1e999;3']);
      expect(c.seriesData[0].points, [('x', null), ('y', null)]);
      expect(c.seriesData[1].points, [('x', null), ('y', 3.0)]);
      expect(radChartFormatDate(DateTime(2026, 3, 9), "dd 'de' MMM"), '09 de mar');
      expect(radChartFormatNumber(1.5, '0.${'0' * 40}'), hasLength(greaterThan(3)));
    });

    test('há tetos: 32 séries e 5000 pontos', () {
      final c = TChart();
      c.series.assign([for (var i = 0; i < 100; i++) 'S$i']);
      c.values.assign([for (var i = 0; i < 9000; i++) '$i=1']);
      expect(c.seriesData, hasLength(32));
      expect(c.seriesData.first.points, hasLength(5000));
      expect(c.designProblems.single, contains('32'));
    });

    test('os pontos cujo rótulo não é data nem número ficam nos avisos', () {
      final c = TChart()..xAxisKind = TChartAxisKind.akDate;
      c.series.assign(['A']);
      c.values.assign(['2026-01-01=1', 'ontem=2', '1700-01-01=3']);
      expect(c.designProblems.single, contains('2 pontos ignorados'));
    });

    testWidgets('intervalos e valores absurdos desenham-se sem rebentar nem bloquear', (tester) async {
      final casos = <void Function(TChart)>[
        (c) => c..yAxisMin = 'NaN'..yAxisMax = '1e999',
        (c) => c..yAxisMin = '-1e15'..yAxisMax = '1e15',
        (c) => c..yAxisMin = '5'..yAxisMax = '5',
        (c) => c..yAxisMin = '9'..yAxisMax = '1',
        (c) => c..yAxisFormat = '0.${'0' * 40}',
        (c) => c..yAxisFormat = 'só texto',
        (c) => c..legendPosition = TLegendPosition.lpRight,
        (c) {
          c.yAxisMax = '100';
          c.series.assign(['A;dash', 'B;kind=ckArea;dash']);
          c.values.assign(['a=1e14;5', 'b=-1e14;7', 'c=3;9']);
        },
        (c) {
          c.xAxisKind = TChartAxisKind.akDate;
          c.values.assign(['2026-01-01=1', '2026-01-01=2']);
          c.referenceLines.assign(['v=now;Hoje', 'v=1999-01-01', 'h=1e300', 'h=NaN']);
        },
      ];
      for (var i = 0; i < casos.length; i++) {
        final f = _form();
        final c = f.add(TChart()..setBounds(0, 0, 360, 240)..kind = TChartKind.ckLine);
        c.values.assign(['a=1', 'b=4', 'c=2']);
        casos[i](c);
        await _show(tester, f);
        expect(tester.takeException(), isNull, reason: 'caso $i');
      }
    });
  });
}
