// O 2.º passo do TChart B: a cor de cada barra ou fatia (PointColors), a dica ao tocar (ShowTooltips) e o
// OnPointClick, com a série e o ponto tocados.
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TForm _form() => TForm()..titleBar = false;

Future<void> _show(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(420, 320);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

/// O desenho do gráfico (o CustomPaint que tem pintor, dentro dele).
Finder get _desenho =>
    find.byWidgetPredicate((w) => w is CustomPaint && w.child is SizedBox && '${w.painter}'.contains('Painter'));

TChart _barras(TForm f) {
  final c = f.add(TChart()..setBounds(0, 0, 316, 216))..showValues = false;
  c.values.assign(['A=10', 'B=20', 'C=5']);
  return c;
}

/// O meio da coluna [i] de [n], junto à base (todas as barras lá chegam).
Offset _barra(WidgetTester tester, int i, int n) {
  final r = tester.getRect(_desenho);
  return Offset(r.left + r.width / n * (i + .5), r.bottom - 22);
}

void main() {
  group('PointColors', () {
    test('uma cor por ponto, pela ordem ou pelo rótulo', () {
      final r = radParseChartPointColors(['clRed', '', 'C=#00ff00', 'D=azul']);
      expect(r.items.of(0, 'A'), radNamedColors['clRed']);
      expect(r.items.of(1, 'B'), isNull);
      expect(r.items.of(2, 'C'), const Color(0xFF00FF00));
      expect(r.problems.single, contains('PointColors, linha 4'));
    });

    testWidgets('as barras ficam com as cores dadas', (tester) async {
      final f = _form();
      final c = _barras(f);
      c.pointColors.assign(['#ff0000', 'C=#0000ff']);
      c.seriesColor = const Color(0xFF00FF00);
      await _show(tester, f);
      expect(
        _desenho,
        paints
          ..rrect(color: const Color(0xFFFF0000))
          ..rrect(color: const Color(0xFF00FF00))
          ..rrect(color: const Color(0xFF0000FF)),
      );
    });

    testWidgets('também no gráfico com as propriedades novas, com uma só série', (tester) async {
      final f = _form();
      final c = _barras(f)..yAxisMax = '40';
      c.pointColors.assign(['B=#0000ff']);
      c.seriesColor = const Color(0xFF00FF00);
      await _show(tester, f);
      expect(
        _desenho,
        paints
          ..rrect(color: const Color(0xFF00FF00))
          ..rrect(color: const Color(0xFF0000FF)),
      );
    });
  });

  group('dicas e OnPointClick', () {
    testWidgets('tocar numa barra mostra o rótulo e o valor e diz o ponto; tocar fora esconde', (tester) async {
      final f = _form();
      final c = _barras(f)..showTooltips = true;
      final toques = <(int, int)>[];
      c.onPointClick = (s) => toques.add((c.pointSeries, c.pointIndex));
      await _show(tester, f);
      await tester.tapAt(_barra(tester, 1, 3));
      await tester.pump();
      expect(toques, [(0, 1)]);
      expect(find.text('B: 20'), findsOneWidget);
      await tester.tapAt(tester.getRect(_desenho).topLeft + const Offset(1, 1));
      await tester.pump();
      expect(find.text('B: 20'), findsNothing);
      expect(toques, hasLength(1));
    });

    testWidgets('sem ShowTooltips o evento acontece na mesma e não há dica; o OnClick continua', (tester) async {
      final f = _form();
      final c = _barras(f);
      var cliques = 0, pontos = 0;
      c.onClick = (s) => cliques++;
      c.onPointClick = (s) => pontos++;
      await _show(tester, f);
      await tester.tapAt(_barra(tester, 0, 3));
      await tester.pumpAndSettle();
      expect((cliques, pontos), (1, 1));
      expect(find.textContaining('A:'), findsNothing);
      // Fora de qualquer barra: só o OnClick.
      await tester.tapAt(tester.getRect(_desenho).topLeft + const Offset(1, 1));
      await tester.pumpAndSettle();
      expect((cliques, pontos), (2, 1));
    });

    testWidgets('com várias séries a dica diz a série', (tester) async {
      final f = _form();
      final c = f.add(TChart()..setBounds(0, 0, 316, 216))
        ..kind = TChartKind.ckBar
        ..showTooltips = true
        ..showValues = false
        ..legendPosition = TLegendPosition.lpTop;
      c.series.assign(['Planeado', 'Executado']);
      c.values.assign(['Jan=10;8']);
      await _show(tester, f);
      final r = tester.getRect(_desenho);
      // À direita do meio do quadro (a margem do eixo Y fica à esquerda): a 2.ª barra do grupo.
      await tester.tapAt(Offset(r.center.dx + 28, r.bottom - 30));
      await tester.pump();
      expect((c.pointSeries, c.pointIndex), (1, 0));
      expect(find.text('Executado · Jan: 8'), findsOneWidget);
    });

    testWidgets('na circular toca-se na fatia', (tester) async {
      final f = _form();
      final c = _barras(f)
        ..kind = TChartKind.ckPie
        ..showLegend = false
        ..showTooltips = true;
      await _show(tester, f);
      // A 1.ª fatia (10 de 35) começa em cima e anda no sentido dos ponteiros.
      await tester.tapAt(tester.getCenter(_desenho) + const Offset(20, -40));
      await tester.pump();
      expect((c.pointSeries, c.pointIndex), (0, 0));
      expect(find.text('A: 10'), findsOneWidget);
    });
  });

  test('o inspetor tem as duas propriedades e o evento', () {
    final m = radMeta['TChart']!;
    expect(m.props.map((p) => p.key), containsAll(['PointColors', 'ShowTooltips']));
    expect(m.events, containsAll(['OnClick', 'OnPointClick']));
  });
}
