// TForm.LargeTitle: o título grande do Material 3 (SliverAppBar.medium e .large). A barra tem
// 64 px e o título grande vai no topo do conteúdo que desliza; ao deslizar sai do ecrã e o
// título da barra aparece. Sem conteúdo que deslize fica aberto.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _header = ValueKey('rad-large-title');

Future<void> _show(WidgetTester tester, TForm f, {Size size = const Size(400, 600)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'App', form: f));
  await tester.pumpAndSettle();
}

TForm _form(TLargeTitle kind) => TForm()
  ..caption = 'Estudos'
  ..width = 400
  ..height = 500
  ..largeTitle = kind;

/// Um TScrollBox a encher o formulário, com conteúdo mais alto do que o ecrã.
TScrollBox _longBox(TForm f) {
  final box = f.add(
    TScrollBox()
      ..align = TAlign.alClient
      ..padding = 0
      ..gap = 0,
  );
  for (var i = 0; i < 30; i++) {
    box.add(
      TLabel()
        ..caption = 'linha $i'
        ..autoSize = false
        ..setBounds(0, 0, 200, 50),
    );
  }
  return box;
}

/// A opacidade do título da barra de cima (0 = aberto, 1 = recolhido).
double _barTitleOpacity(WidgetTester tester) => tester
    .widget<AnimatedOpacity>(find.descendant(of: find.byType(AppBar), matching: find.byType(AnimatedOpacity)))
    .opacity;

void main() {
  testWidgets('sem a propriedade fica como era: barra de 44 px e nenhum título grande', (tester) async {
    final f = TForm()
      ..caption = 'Estudos'
      ..width = 400
      ..height = 500;
    _longBox(f);
    await _show(tester, f);
    expect(f.largeTitle, TLargeTitle.ltNone);
    expect(tester.getSize(find.byType(AppBar)).height, 44);
    expect(find.byKey(_header), findsNothing);
    expect(find.descendant(of: find.byType(AppBar), matching: find.byType(AnimatedOpacity)), findsNothing);
    expect(tester.getTopLeft(find.text('linha 0')).dy, 44);
  });

  testWidgets('ltLarge: 152 px aberto, título em headlineMedium com margem 16/28; ao deslizar fica nos 64', (
    tester,
  ) async {
    final f = _form(TLargeTitle.ltLarge);
    _longBox(f);
    await _show(tester, f);
    final theme = Theme.of(tester.element(find.byType(AppBar)));

    expect(tester.getSize(find.byType(AppBar)).height, 64);
    final header = tester.getRect(find.byKey(_header));
    expect(header.top, 64);
    expect(header.bottom, 152);
    expect(header.width, 400);
    final big = find.descendant(of: find.byKey(_header), matching: find.text('Estudos'));
    final bigRect = tester.getRect(big);
    expect(bigRect.left, 16);
    expect(bigRect.bottom, 152 - 28);
    expect(tester.widget<Text>(big).style!.fontSize, theme.textTheme.headlineMedium!.fontSize);
    expect(_barTitleOpacity(tester), 0);
    expect(tester.getTopLeft(find.text('linha 0')).dy, 152);

    // Desliza: o título grande sai e o da barra aparece; o conteúdo passa por baixo dos 64.
    await tester.drag(find.text('linha 3'), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(_barTitleOpacity(tester), 1);
    expect(tester.getSize(find.byType(AppBar)).height, 64);
    expect(tester.getTopLeft(find.text('linha 3')).dy, 152 + 150 - 200);

    // Volta ao topo: abre outra vez.
    await tester.drag(find.text('linha 5'), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(_barTitleOpacity(tester), 0);
    expect(tester.getRect(find.byKey(_header)).bottom, 152);
  });

  testWidgets('a barra só muda de cor quando o título grande fecha (a meio fica da cor do título)', (tester) async {
    final f = _form(TLargeTitle.ltLarge);
    _longBox(f);
    await _show(tester, f);
    Color? bar() =>
        tester.widget<Material>(find.descendant(of: find.byType(AppBar), matching: find.byType(Material)).first).color;
    Color? header() => tester.widget<Material>(find.byKey(_header)).color;
    final open = bar();
    expect(open, header());

    // A meio (44 dos 88 px): o título grande ainda se vê, a barra continua da mesma cor.
    await tester.drag(find.text('linha 3'), const Offset(0, -44));
    await tester.pumpAndSettle();
    expect(_barTitleOpacity(tester), 0);
    expect(bar(), open);

    // Fechado: a barra fica da cor de "conteúdo por baixo", como no Flutter.
    await tester.drag(find.text('linha 5'), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(_barTitleOpacity(tester), 1);
    expect(bar(), isNot(open));

    // De volta ao topo, volta à cor do título.
    await tester.drag(find.text('linha 6'), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(bar(), open);
  });

  testWidgets('ltMedium: 112 px aberto, título em headlineSmall com margem 16/20', (tester) async {
    final f = _form(TLargeTitle.ltMedium);
    _longBox(f);
    await _show(tester, f);
    final theme = Theme.of(tester.element(find.byType(AppBar)));
    expect(tester.getSize(find.byType(AppBar)).height, 64);
    expect(tester.getRect(find.byKey(_header)).bottom, 112);
    final big = find.descendant(of: find.byKey(_header), matching: find.text('Estudos'));
    final style = theme.textTheme.headlineSmall!;
    expect(tester.widget<Text>(big).style!.fontSize, style.fontSize);
    // O título não é cortado: tem a altura de uma linha. Se a linha mais a margem de baixo (20)
    // não couberem nos 48 px, a margem encolhe o que falta, como no Flutter.
    final line = style.fontSize! * style.height!;
    final rect = tester.getRect(big);
    expect(rect.left, 16);
    expect(rect.height, closeTo(line, 0.5));
    expect(rect.bottom, closeTo(112 - 20 + (rect.height + 20 - 48).clamp(0, 20), 0.01));
    expect(tester.getTopLeft(find.text('linha 0')).dy, 112);
  });

  testWidgets('com letra grande o título aberto escala no máximo 1,34 e não é cortado', (tester) async {
    final f = _form(TLargeTitle.ltLarge);
    _longBox(f);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _show(tester, f);
    final style = Theme.of(tester.element(find.byType(AppBar))).textTheme.headlineMedium!;
    final big = find.descendant(of: find.byKey(_header), matching: find.text('Estudos'));
    final rect = tester.getRect(big);
    final line = style.fontSize! * 1.34 * style.height!;
    expect(rect.height, closeTo(line, 0.5));
    expect(rect.bottom, lessThanOrEqualTo(152));
    expect(rect.top, greaterThanOrEqualTo(64));
  });

  testWidgets('o TScrollBox dentro de uma moldura (TPanel alClient) também leva o título grande e encolhe', (
    tester,
  ) async {
    final f = _form(TLargeTitle.ltLarge);
    final frame = f.add(
      TPanel()
        ..align = TAlign.alClient
        ..bevelOuter = TBevelCut.bvNone,
    );
    final box = frame.add(
      TScrollBox()
        ..align = TAlign.alClient
        ..padding = 0
        ..gap = 0,
    );
    for (var i = 0; i < 30; i++) {
      box.add(
        TLabel()
          ..caption = 'linha $i'
          ..autoSize = false
          ..setBounds(0, 0, 200, 50),
      );
    }
    await _show(tester, f);
    expect(tester.getRect(find.byKey(_header)).bottom, 152);
    expect(_barTitleOpacity(tester), 0);
    await tester.drag(find.text('linha 3'), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(_barTitleOpacity(tester), 1);
    expect(find.byKey(_header).hitTestable(), findsNothing);
  });

  testWidgets('sem conteúdo que deslize fica aberto, por cima do conteúdo', (tester) async {
    final f = _form(TLargeTitle.ltLarge);
    f.add(
      TLabel()
        ..caption = 'topo'
        ..align = TAlign.alTop
        ..setBounds(0, 0, 100, 20),
    );
    await _show(tester, f);
    expect(tester.getRect(find.byKey(_header)).bottom, 152);
    expect(tester.getTopLeft(find.text('topo')).dy, 152);
    expect(_barTitleOpacity(tester), 0);
  });

  testWidgets('quando é o formulário que desliza (AutoScroll), o título grande vai com ele', (tester) async {
    final f = _form(TLargeTitle.ltLarge)..height = 1200;
    f.add(
      TLabel()
        ..caption = 'topo'
        ..setBounds(10, 0, 100, 20),
    );
    f.add(
      TLabel()
        ..caption = 'fundo'
        ..setBounds(10, 1100, 100, 20),
    );
    await _show(tester, f);
    expect(tester.getRect(find.byKey(_header)).bottom, 152);
    expect(tester.getTopLeft(find.text('topo')).dy, 152);
    await tester.drag(find.text('topo'), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(_barTitleOpacity(tester), 1);
    expect(tester.getTopLeft(find.text('topo')).dy, 152 - 300);
  });

  testWidgets('o título grande acompanha o Caption', (tester) async {
    final f = _form(TLargeTitle.ltLarge);
    _longBox(f);
    await _show(tester, f);
    f.caption = 'Outro';
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(_header), matching: find.text('Outro')), findsOneWidget);
  });

  test('código gerado: sem a propriedade fica igual; com ela, uma linha', () {
    final plain = generateFormBase(newFormModel('Form1'));
    expect(plain, isNot(contains('largeTitle')));
    final withProp = newFormModel('Form1')..props['LargeTitle'] = 'ltNone';
    expect(generateFormBase(withProp), plain);
    final large = newFormModel('Form1')..props['LargeTitle'] = 'ltLarge';
    final code = generateFormBase(large);
    expect(code, contains('    largeTitle = TLargeTitle.ltLarge;\n'));
    expect(code.replaceFirst('    largeTitle = TLargeTitle.ltLarge;\n', ''), plain);
  });

  test('metadados e ajuda', () {
    final p = formMeta.prop('LargeTitle')!;
    expect(p.def, 'ltNone');
    expect(radEnumNames['TLargeTitle'], ['ltNone', 'ltMedium', 'ltLarge']);
    expect(propHelp('TForm', 'LargeTitle', lang: 'pt'), contains('título'));
    expect(propHelp('TForm', 'LargeTitle', lang: 'en'), contains('title'));
  });
}
