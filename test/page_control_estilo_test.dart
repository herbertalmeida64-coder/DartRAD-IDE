// TPageControl: as abas em pílula e segmentadas (TabStyle), a partir da resposta do GPT 6.2 Astra (09/12) e da
// barra de abas duma app real (a faixa com raio 16 e a aba ativa numa pílula branca de raio 12).
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TPageControl _abas(TForm f, TTabStyle estilo) {
  final pc = f.add(TPageControl()
    ..align = TAlign.alClient
    ..tabsFill = true
    ..tabBarHeight = 48
    ..tabStyle = estilo);
  for (final c in ['Hoje', 'Arquivo', 'Favoritos']) {
    pc.add(TTabSheet()..caption = c);
  }
  return pc;
}

Future<ColorScheme> _mostrar(WidgetTester t, TForm f) async {
  t.view.physicalSize = const Size(400, 700);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
  await t.pumpAndSettle();
  return Theme.of(t.element(find.text('Hoje'))).colorScheme;
}

/// A caixa da aba com este texto (o AnimatedContainer das abas em pílula e segmentadas).
BoxDecoration? _caixa(WidgetTester t, String texto) {
  final c = t.widget<AnimatedContainer>(find.ancestor(of: find.text(texto), matching: find.byType(AnimatedContainer)));
  return c.decoration as BoxDecoration?;
}

void main() {
  testWidgets('tsPill: a faixa no surfaceContainer com raio 16, a aba ativa branca com raio 12', (t) async {
    final f = TForm()..titleBar = false;
    _abas(f, TTabStyle.tsPill);
    final cs = await _mostrar(t, f);
    expect(_caixa(t, 'Hoje')!.color, cs.surfaceContainerLowest);
    expect(_caixa(t, 'Hoje')!.borderRadius, BorderRadius.circular(12));
    expect(_caixa(t, 'Arquivo')!.color, Colors.transparent);
    final faixa = t.widgetList<DecoratedBox>(find.byType(DecoratedBox)).map((d) => d.decoration).whereType<BoxDecoration>()
        .where((d) => d.color == cs.surfaceContainer && d.borderRadius == BorderRadius.circular(16));
    expect(faixa, hasLength(1));
  });

  testWidgets('tocar noutra aba muda o ActivePageIndex, corre o OnChange e muda a pílula', (t) async {
    final f = TForm()..titleBar = false;
    final pc = _abas(f, TTabStyle.tsPill);
    var mudou = 0;
    pc.onChange = (_) => mudou++;
    final cs = await _mostrar(t, f);
    await t.tap(find.text('Favoritos'));
    await t.pumpAndSettle();
    expect(pc.activePageIndex, 2);
    expect(mudou, 1);
    expect(_caixa(t, 'Favoritos')!.color, cs.surfaceContainerLowest);
    expect(_caixa(t, 'Hoje')!.color, Colors.transparent);
  });

  testWidgets('tsSegmented: contorno na faixa e a aba ativa no contentor secundário', (t) async {
    final f = TForm()..titleBar = false;
    _abas(f, TTabStyle.tsSegmented);
    final cs = await _mostrar(t, f);
    expect(_caixa(t, 'Hoje')!.color, cs.secondaryContainer);
    final faixa = t.widgetList<DecoratedBox>(find.byType(DecoratedBox)).map((d) => d.decoration).whereType<BoxDecoration>()
        .where((d) => d.color == cs.surfaceContainerHigh && d.border != null);
    expect(faixa, hasLength(1));
  });

  testWidgets('com a altura por omissão (28) a faixa em pílula sobe a 40 e a pílula fica com 32', (t) async {
    final f = TForm()..titleBar = false;
    _abas(f, TTabStyle.tsPill).tabBarHeight = 28;
    await _mostrar(t, f);
    final caixa = t.getRect(find.ancestor(of: find.text('Hoje'), matching: find.byType(AnimatedContainer)));
    expect(caixa.height, 32);
  });

  testWidgets('sem TabsFill (as abas numa fila que desliza) a pílula também anda e a sombra não se corta', (t) async {
    final f = TForm()..titleBar = false;
    final pc = _abas(f, TTabStyle.tsPill)..tabsFill = false;
    final cs = await _mostrar(t, f);
    expect(t.widget<ListView>(find.byType(ListView)).clipBehavior, Clip.none);
    await t.tap(find.text('Arquivo'));
    await t.pump(const Duration(milliseconds: 90));
    expect(pc.activePageIndex, 1, reason: 'a meio da animação já mudou');
    await t.pumpAndSettle();
    expect(_caixa(t, 'Arquivo')!.color, cs.surfaceContainerLowest);
  });

  testWidgets('no tema escuro a pílula escolhida é a mais clara (surfaceContainerHighest)', (t) async {
    final f = TForm()..titleBar = false;
    _abas(f, TTabStyle.tsPill);
    t.view.physicalSize = const Size(400, 700);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: radTheme(brightness: Brightness.dark), home: TFormView(form: f)));
    await t.pumpAndSettle();
    final cs = Theme.of(t.element(find.text('Hoje'))).colorScheme;
    expect(cs.brightness, Brightness.dark);
    expect(_caixa(t, 'Hoje')!.color, cs.surfaceContainerHighest);
  });

  testWidgets('tsUnderline (por omissão): o sublinhado de sempre, sem pílulas', (t) async {
    final f = TForm()..titleBar = false;
    final pc = _abas(f, TTabStyle.tsUnderline);
    expect(TPageControl().tabStyle, TTabStyle.tsUnderline);
    await _mostrar(t, f);
    expect(find.byType(AnimatedContainer), findsNothing);
    expect(pc.activePageIndex, 0);
  });

  testWidgets('a aba diz ao leitor de ecrã que é um botão e se está escolhida (os três estilos)', (t) async {
    for (final estilo in TTabStyle.values) {
      final f = TForm()..titleBar = false;
      _abas(f, estilo);
      final h = t.ensureSemantics();
      await _mostrar(t, f);
      expect(t.getSemantics(find.text('Hoje')),
          isSemantics(label: 'Hoje', isButton: true, isSelected: true, isInMutuallyExclusiveGroup: true),
          reason: '$estilo');
      expect(t.getSemantics(find.text('Arquivo')), isSemantics(isButton: true, isSelected: false),
          reason: '$estilo');
      h.dispose();
    }
  });

  test('o inspetor, o designer e o código gerado conhecem o TabStyle', () {
    final p = {for (final d in radMeta['TPageControl']!.props) d.key: d};
    expect(p['TabStyle']?.def, 'tsUnderline');
    expect(radEnumNames['TTabStyle'], ['tsUnderline', 'tsPill', 'tsSegmented']);
    expect(runtimeEnums['TTabStyle'], TTabStyle.values);
    final form = CompModel(type: 'TForm', name: 'Form1')
      ..children.add(CompModel(type: 'TPageControl', name: 'Abas')..props['TabStyle'] = 'tsPill');
    expect(generateFormBase(form), contains('tabStyle = TTabStyle.tsPill'));
  });
}
