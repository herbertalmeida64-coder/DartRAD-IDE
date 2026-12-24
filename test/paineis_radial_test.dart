// O gradiente radial e os arcos nos cantos dos painéis (peça 3 da 1.1, a partir da resposta do GPT 6.2 Astra
// de 09/12; o diário de uma app-piloto: o halo da Nossa Igreja, o palco do Culto, o arco do destaque).
import 'dart:ui' as ui;

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('o gradiente', () {
    test('sem a segunda cor: nenhum gradiente (a cor sozinha)', () {
      expect(radBoxGradient(color: Colors.red, color2: null, angle: 90, kind: TGradientKind.gkRadial,
          center: Alignment.center, radius: 0.5), isNull);
    });

    test('linear: o de sempre (ângulo 90 = de cima para baixo)', () {
      final g = radBoxGradient(color: Colors.white, color2: Colors.black, angle: 90, kind: TGradientKind.gkLinear,
          center: Alignment.center, radius: 0.5)! as LinearGradient;
      expect(g.colors, [Colors.white, Colors.black]);
      expect((g.begin as Alignment).y, closeTo(-1, 1e-9));
      expect((g.end as Alignment).y, closeTo(1, 1e-9));
    });

    test('radial: do centro e com o raio dados, da primeira cor para a segunda', () {
      final g = radBoxGradient(color: Colors.white, color2: Colors.black, angle: 90, kind: TGradientKind.gkRadial,
          center: const Alignment(-0.5, -1), radius: 0.8)! as RadialGradient;
      expect(g.center, const Alignment(-0.5, -1));
      expect(g.radius, 0.8);
      expect(g.colors, [Colors.white, Colors.black]);
    });

    test('um raio impossível (0, negativo, infinito) volta a 0,5', () {
      for (final r in [0.0, -1.0, double.infinity, double.nan]) {
        final g = radBoxGradient(color: Colors.white, color2: Colors.black, angle: 0, kind: TGradientKind.gkRadial,
            center: Alignment.center, radius: r)! as RadialGradient;
        expect(g.radius, 0.5, reason: '$r');
      }
    });

    test('um centro impossível (infinito, NaN; por ex. 1e400 num .rform) volta ao meio, só nesse eixo', () {
      for (final (x, y, ex, ey) in [
        (double.infinity, 0.3, 0.0, 0.3),
        (-0.5, double.negativeInfinity, -0.5, 0.0),
        (double.nan, double.nan, 0.0, 0.0),
      ]) {
        final g = radBoxGradient(color: Colors.white, color2: Colors.black, angle: 0, kind: TGradientKind.gkRadial,
            center: Alignment(x, y), radius: 0.5)! as RadialGradient;
        expect(g.center, Alignment(ex, ey), reason: '($x, $y)');
      }
    });

    test('sem a primeira cor, o radial começa transparente (como o linear)', () {
      final g = radBoxGradient(color: null, color2: Colors.black, angle: 0, kind: TGradientKind.gkRadial,
          center: Alignment.center, radius: 0.5)! as RadialGradient;
      expect(g.colors.first, const Color(0x00000000));
    });
  });

  group('os arcos no canto', () {
    // Da resposta do GPT: o recorte pelos cantos arredondados tira a tinta que ficaria fora do painel.
    testWidgets('desenham-se no canto de cima à direita e o canto arredondado recorta-os', (t) async {
      final recorder = ui.PictureRecorder();
      const cantos = BorderRadius.all(Radius.circular(50));
      const RadCornerArcsPainter(Colors.amber, cantos).paint(Canvas(recorder), const Size(100, 100));
      final picture = recorder.endRecording();
      final image = await t.runAsync(() => picture.toImage(100, 100));
      final data = await t.runAsync(() => image!.toByteData(format: ui.ImageByteFormat.rawRgba));
      int alfa(int x, int y) => data!.getUint8(4 * (y * 100 + x) + 3);
      expect(alfa(65, 0), 0, reason: 'fora do canto arredondado: recortado');
      expect(alfa(70, 29), greaterThan(0), reason: 'o arco grande passa aqui');
      expect(alfa(10, 90), 0, reason: 'o resto do painel não leva tinta');
      image!.dispose();
      picture.dispose();
    });

    test('só repinta quando muda a cor ou os cantos', () {
      const a = RadCornerArcsPainter(Colors.amber, BorderRadius.zero);
      expect(a.shouldRepaint(const RadCornerArcsPainter(Colors.amber, BorderRadius.zero)), isFalse);
      expect(a.shouldRepaint(const RadCornerArcsPainter(Colors.red, BorderRadius.zero)), isTrue);
    });

    testWidgets('um TPanel com CornerArcs desenha os arcos; sem eles, não', (t) async {
      Future<int> arcos(bool com) async {
        final p = TPanel()
          ..width = 200
          ..height = 120
          ..borderRadius = 20
          ..cornerArcs = com;
        await t.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: p.createWidget))));
        return find
            .byWidgetPredicate((w) => w is CustomPaint && w.painter is RadCornerArcsPainter)
            .evaluate()
            .length;
      }

      expect(await arcos(true), 1);
      expect(await arcos(false), 0);
    });

    testWidgets('os arcos ficam por baixo dos filhos (o texto do painel pinta-se por cima)', (t) async {
      final p = TPanel()
        ..width = 200
        ..height = 120
        ..borderRadius = 20
        ..cornerArcs = true;
      p.add(TLabel()..caption = 'Conteúdo');
      await t.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: p.createWidget))));
      final pintor = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is RadCornerArcsPainter);
      expect(find.descendant(of: pintor, matching: find.text('Conteúdo')), findsOneWidget);
      expect((t.widget(pintor) as CustomPaint).foregroundPainter, isNull);
    });

    testWidgets('no caminho animado (AnimationDuration) também há arcos, e na cor terciária do tema', (t) async {
      final p = TPanel()
        ..width = 200
        ..height = 120
        ..borderRadius = 20
        ..animationDuration = 200
        ..cornerArcs = true;
      await t.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: p.createWidget))));
      final pintor = t.widget<CustomPaint>(
          find.byWidgetPredicate((w) => w is CustomPaint && w.painter is RadCornerArcsPainter));
      final cor = Theme.of(t.element(find.byType(Scaffold))).colorScheme.tertiary;
      expect((pintor.painter! as RadCornerArcsPainter).color, cor);
    });
  });

  group('os arcos configuráveis', () {
    // Pinta o painter numa caixa 100x100 sem cantos arredondados e devolve o alfa (x, y).
    Future<int Function(int, int)> pinta(WidgetTester t, RadCornerArcsPainter pintor) async {
      final recorder = ui.PictureRecorder();
      pintor.paint(Canvas(recorder), const Size(100, 100));
      final picture = recorder.endRecording();
      final image = await t.runAsync(() => picture.toImage(100, 100));
      final data = await t.runAsync(() => image!.toByteData(format: ui.ImageByteFormat.rawRgba));
      return (int x, int y) => data!.getUint8(4 * (y * 100 + x) + 3);
    }

    testWidgets('cada canto leva o arco no seu canto', (t) async {
      // O arco maior tem raio 42; a 42 do canto, na diagonal (30, 30), há tinta.
      const pontos = {
        TArcCorner.acTopRight: [(70, 30), (30, 70)],
        TArcCorner.acTopLeft: [(30, 30), (70, 70)],
        TArcCorner.acBottomLeft: [(30, 70), (70, 30)],
        TArcCorner.acBottomRight: [(70, 70), (30, 30)],
      };
      for (final e in pontos.entries) {
        final alfa = await pinta(
            t, RadCornerArcsPainter(Colors.amber, BorderRadius.zero, corner: e.key, strokeWidth: 3));
        expect(alfa(e.value[0].$1, e.value[0].$2), greaterThan(0), reason: '${e.key}: no canto dele');
        expect(alfa(e.value[1].$1, e.value[1].$2), 0, reason: '${e.key}: não no canto oposto');
      }
    });

    testWidgets('o número de arcos: 0 nada, 1 só o maior, 3 acrescenta um mais pequeno', (t) async {
      int tinta(int Function(int, int) alfa) =>
          [for (var y = 0; y < 100; y++) for (var x = 0; x < 100; x++) alfa(x, y)].where((a) => a > 0).length;
      final zero = await pinta(t, const RadCornerArcsPainter(Colors.amber, BorderRadius.zero, count: 0));
      final um = await pinta(t, const RadCornerArcsPainter(Colors.amber, BorderRadius.zero, count: 1));
      final dois = await pinta(t, const RadCornerArcsPainter(Colors.amber, BorderRadius.zero));
      final tres = await pinta(t, const RadCornerArcsPainter(Colors.amber, BorderRadius.zero, count: 3));
      expect(tinta(zero), 0);
      expect(tinta(um), greaterThan(0));
      expect(tinta(dois), greaterThan(tinta(um)));
      expect(tinta(tres), greaterThan(tinta(dois)));
    });

    testWidgets('o raio e a espessura mudam o desenho; os omissos dão o desenho de sempre', (t) async {
      final base = await pinta(t, const RadCornerArcsPainter(Colors.amber, BorderRadius.zero));
      final igual = await pinta(t,
          const RadCornerArcsPainter(Colors.amber, BorderRadius.zero, radius: 0.42, strokeWidth: 1.5, count: 2));
      final maior = await pinta(t, const RadCornerArcsPainter(Colors.amber, BorderRadius.zero, radius: 0.8, count: 1));
      final grosso = await pinta(t, const RadCornerArcsPainter(Colors.amber, BorderRadius.zero, strokeWidth: 8, count: 1));
      final fino = await pinta(t, const RadCornerArcsPainter(Colors.amber, BorderRadius.zero, count: 1));
      for (var y = 0; y < 100; y++) {
        for (var x = 0; x < 100; x++) {
          expect(igual(x, y), base(x, y));
        }
      }
      // Raio 0,8: passa a 80 do canto (43, 57 está a 80 de (100, 0)), onde o de 0,42 não chegava.
      expect(maior(43, 57), greaterThan(0));
      expect(fino(43, 57), 0);
      // Traço grosso apanha o pixel ao lado do arco de 42 (a 45 do canto: 4 px de folga).
      expect(grosso(68, 32), greaterThan(0));
      expect(fino(68, 32), 0);
    });

    testWidgets('valores alheios (NaN, infinito, negativos, enormes) não rebentam nem pintam o infinito', (t) async {
      final base = await pinta(t, const RadCornerArcsPainter(Colors.amber, BorderRadius.zero));
      // NaN e infinito: o desenho de sempre.
      for (final v in [double.nan, double.infinity, double.negativeInfinity]) {
        final alfa = await pinta(t, RadCornerArcsPainter(Colors.amber, BorderRadius.zero, radius: v, strokeWidth: v));
        for (var y = 0; y < 100; y++) {
          for (var x = 0; x < 100; x++) {
            expect(alfa(x, y), base(x, y), reason: 'v=$v em ($x,$y)');
          }
        }
      }
      // Espessura 0 ou negativa: nada (e não um fio de 1 px); raio negativo: nada de jeito, sem rebentar.
      for (final w in [0.0, -3.0]) {
        final alfa = await pinta(t, RadCornerArcsPainter(Colors.amber, BorderRadius.zero, strokeWidth: w));
        for (var y = 0; y < 100; y += 3) {
          for (var x = 0; x < 100; x += 3) {
            expect(alfa(x, y), 0, reason: 'w=$w');
          }
        }
      }
      await pinta(t, const RadCornerArcsPainter(Colors.amber, BorderRadius.zero, radius: -3));
      await pinta(t, const RadCornerArcsPainter(Colors.amber, BorderRadius.zero, radius: 1e300));
      // count enorme é limitado a 8 arcos: com raio 2 o 9.º cairia em tinta visível.
      const grande = Colors.amber;
      final muitos =
          await pinta(t, const RadCornerArcsPainter(grande, BorderRadius.zero, radius: 1.5, count: 1 << 30));
      final oito = await pinta(t, const RadCornerArcsPainter(grande, BorderRadius.zero, radius: 1.5, count: 8));
      final nove = await pinta(t, const RadCornerArcsPainter(grande, BorderRadius.zero, radius: 1.5, count: 9));
      var difNove = 0;
      for (var y = 0; y < 100; y++) {
        for (var x = 0; x < 100; x++) {
          expect(muitos(x, y), oito(x, y));
          if (nove(x, y) != oito(x, y)) difNove++;
        }
      }
      expect(difNove, 0, reason: 'o teto é 8: pedir 9 dá o mesmo que 8');
    });

    test('o Count do componente com NaN ou infinito não rebenta e volta ao habitual', () {
      final p = TPanel()..cornerArcsCount = double.nan;
      expect(p.cornerArcsCount, 2);
      p.cornerArcsCount = double.infinity;
      expect(p.cornerArcsCount, 2);
      p.cornerArcsCount = 1e9;
      expect(p.cornerArcsCount, 8);
      p.cornerArcsCount = -4;
      expect(p.cornerArcsCount, 0);
    });

    test('só repinta quando muda o canto, o raio, a espessura ou o número', () {
      const a = RadCornerArcsPainter(Colors.amber, BorderRadius.zero);
      expect(a.shouldRepaint(const RadCornerArcsPainter(Colors.amber, BorderRadius.zero)), isFalse);
      expect(a.shouldRepaint(const RadCornerArcsPainter(Colors.amber, BorderRadius.zero, corner: TArcCorner.acTopLeft)), isTrue);
      expect(a.shouldRepaint(const RadCornerArcsPainter(Colors.amber, BorderRadius.zero, radius: 0.5)), isTrue);
      expect(a.shouldRepaint(const RadCornerArcsPainter(Colors.amber, BorderRadius.zero, strokeWidth: 2)), isTrue);
      expect(a.shouldRepaint(const RadCornerArcsPainter(Colors.amber, BorderRadius.zero, count: 3)), isTrue);
    });

    testWidgets('o TPanel e o TFlowPanel passam as propriedades ao pintor', (t) async {
      for (final dynamic p in [TPanel(), TFlowPanel()]) {
        p
          ..width = 200
          ..height = 120
          ..cornerArcs = true
          ..cornerArcsCorner = TArcCorner.acBottomLeft
          ..cornerArcsRadius = 0.6
          ..cornerArcsWidth = 3
          ..cornerArcsCount = 4;
        await t.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: p.createWidget))));
        final pintor = t
            .widget<CustomPaint>(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is RadCornerArcsPainter))
            .painter! as RadCornerArcsPainter;
        expect(pintor.corner, TArcCorner.acBottomLeft, reason: '${p.className}');
        expect(pintor.radius, 0.6, reason: '${p.className}');
        expect(pintor.strokeWidth, 3, reason: '${p.className}');
        expect(pintor.count, 4, reason: '${p.className}');
      }
    });
  });

  group('o inspetor, o designer e o código gerado', () {
    test('as propriedades novas estão nos painéis (o grupo da caixa), com os valores por omissão', () {
      for (final tipo in ['TPanel', 'TFlowPanel', 'TGridPanel', 'TScrollBox']) {
        final props = {for (final p in radMeta[tipo]!.props) p.key: p};
        expect(props['GradientKind']?.def, 'gkLinear', reason: tipo);
        expect(props['GradientCenterX']?.def, 0, reason: tipo);
        expect(props['GradientCenterY']?.def, 0, reason: tipo);
        expect(props['GradientRadius']?.def, 0.5, reason: tipo);
        expect(props['CornerArcs']?.def, false, reason: tipo);
        expect(props['CornerArcColor']?.def, 'clDefault', reason: tipo);
        expect(props['CornerArcsCorner']?.def, 'acTopRight', reason: tipo);
        expect(props['CornerArcsRadius']?.def, 0.42, reason: tipo);
        expect(props['CornerArcsWidth']?.def, 1.5, reason: tipo);
        expect(props['CornerArcsCount']?.def, 2, reason: tipo);
      }
      expect(radEnumNames['TGradientKind'], ['gkLinear', 'gkRadial']);
      expect(runtimeEnums['TGradientKind'], TGradientKind.values);
      expect(radEnumNames['TArcCorner'], ['acTopRight', 'acTopLeft', 'acBottomLeft', 'acBottomRight']);
      expect(runtimeEnums['TArcCorner'], TArcCorner.values);
    });

    test('o código gerado escreve o radial, o centro, o raio e os arcos', () {
      final form = CompModel(type: 'TForm', name: 'Form1')
        ..children.add(CompModel(type: 'TPanel', name: 'Halo')
          ..props.addAll({
            'Color2': '#3E0F4B',
            'GradientKind': 'gkRadial',
            'GradientCenterX': 0.5,
            'GradientCenterY': -0.6,
            'GradientRadius': 0.9,
            'CornerArcs': true,
            'CornerArcColor': '#E9CF4E',
            'CornerArcsCorner': 'acBottomLeft',
            'CornerArcsCount': 3,
          }));
      final code = generateFormBase(form);
      expect(code, contains('gradientKind = TGradientKind.gkRadial'));
      expect(code, contains('gradientCenterX = 0.5'));
      expect(code, contains('gradientCenterY = -0.6'));
      expect(code, contains('gradientRadius = 0.9'));
      expect(code, contains('cornerArcs = true'));
      expect(code, contains('cornerArcColor = const Color(0xFFE9CF4E)'));
      expect(code, contains('cornerArcsCorner = TArcCorner.acBottomLeft'));
      expect(code, contains('cornerArcsCount = 3'));
    });
  });
}
