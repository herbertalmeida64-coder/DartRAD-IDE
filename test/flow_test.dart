// Layout que flui (TScrollBox, TFlowPanel, TGridPanel) e o aspeto de caixa dos
// painéis: no runtime (posições reais) e no designer (arrastar muda a ordem).
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um ecrã de telemóvel: título, cartão e grelha de 7 cartões dentro de um TScrollBox.
(TForm, TScrollBox, TGridPanel, List<TPanel>) _screen() {
  final f = TForm()
    ..width = 400
    ..height = 800
    ..titleBar = false;
  final scroll = f.add(TScrollBox()
    ..align = TAlign.alClient
    ..padding = 16
    ..gap = 12);
  scroll.add(TLabel()
    ..caption = 'Igreja Anglicana Tenda'
    ..fontSize = 22
    ..height = 999); // não conta: AutoSize (num contentor que flui, a altura é a do texto)
  scroll.add(TPanel()
    ..caption = 'Herói'
    ..height = 50
    ..bevelOuter = TBevelCut.bvNone);
  final grid = scroll.add(TGridPanel()
    ..padding = 0
    ..gap = 12
    ..itemHeight = 100
    ..centerItems = true);
  final cards = [
    for (var i = 1; i <= 7; i++)
      grid.add(TPanel()
        ..caption = 'C$i'
        ..borderRadius = 16
        ..bevelOuter = TBevelCut.bvNone),
  ];
  return (f, scroll, grid, cards);
}

Future<void> _show(WidgetTester tester, TForm f, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

StudioController _ctl() {
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  ctl.loadInMemory(RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1'),
      [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
  return ctl;
}

void main() {
  testWidgets('TScrollBox: filhos em coluna com Padding e Gap; o TLabel mede o texto', (tester) async {
    final (f, _, _, _) = _screen();
    await _show(tester, f, const Size(400, 800));

    final title = tester.getRect(find.text('Igreja Anglicana Tenda'));
    expect(title.top, 16, reason: 'Padding no topo');
    expect(title.left, 16);
    final hero = tester.getRect(find.ancestor(of: find.text('Herói'), matching: find.byType(DecoratedBox)).first);
    expect(hero.top, closeTo(title.bottom + 12, 0.5), reason: 'Gap depois do título');
    expect(hero.width, 400 - 32, reason: 'faStretch: largura do contentor sem o Padding');
    expect(hero.height, 50);
  });

  testWidgets('TGridPanel: 2 colunas no telemóvel, 4 no computador; a última linha ao centro', (tester) async {
    final (f, _, _, _) = _screen();
    await _show(tester, f, const Size(400, 800));
    // Os cartões têm BorderRadius: o ClipRRect tem o tamanho do cartão.
    Rect card(int i) => tester.getRect(find.ancestor(of: find.text('C$i'), matching: find.byType(ClipRRect)).first);

    final w = ((400 - 32 - 12) / 2).floorToDouble();
    expect(card(1).width, w);
    expect(card(1).height, 100, reason: 'ItemHeight');
    expect(card(2).left, closeTo(card(1).right + 12, 0.5), reason: 'C2 ao lado de C1');
    expect(card(3).top, closeTo(card(1).bottom + 12, 0.5), reason: 'C3 na linha seguinte');
    expect(card(7).center.dx, closeTo(200, 1), reason: 'CenterItems: C7 sozinho, ao meio');

    await _show(tester, f, const Size(1100, 800));
    expect(card(4).top, card(1).top, reason: '4 colunas a partir de 1000 px');
    expect(card(5).top, greaterThan(card(1).top));
  });

  testWidgets('TGridPanel sem ItemHeight: cada linha com a altura do cartão mais alto', (tester) async {
    final f = TForm()
      ..width = 400
      ..height = 800
      ..titleBar = false;
    final grid = f.add(TGridPanel()
      ..align = TAlign.alClient
      ..padding = 0
      ..gap = 10);
    // Cartões em coluna (TFlowPanel): crescem com o texto.
    for (final t in ['Curto', 'Um texto bem comprido que ocupa três ou quatro linhas na coluna', 'C', 'D']) {
      final card = grid.add(TFlowPanel()..padding = 4);
      card.add(TLabel()
        ..caption = t
        ..wordWrap = true);
    }
    await _show(tester, f, const Size(400, 800));
    Rect cardOf(String t) => tester.getRect(find.ancestor(of: find.text(t), matching: find.byType(RadFlow)).first);
    final a = cardOf('Curto'), b = cardOf('Um texto bem comprido que ocupa três ou quatro linhas na coluna');
    expect(b.height, greaterThan(60), reason: 'o comprido mede várias linhas');
    expect(a.height, b.height, reason: 'mesma linha, mesma altura');
    final c = cardOf('C');
    expect(c.top, closeTo(b.bottom + 10, 0.5));
    expect(c.height, lessThan(b.height), reason: 'a linha de baixo tem a sua própria altura');
  });
  testWidgets('TPanel com OnClick reage como cartão; OnRefresh ao puxar para baixo', (tester) async {
    final (f, scroll, _, cards) = _screen();
    final clicks = <String>[];
    cards[1].onClick = (s) => clicks.add((s as TPanel).caption);
    var refreshed = 0;
    scroll.onRefresh = (s) async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      refreshed++;
    };
    await _show(tester, f, const Size(400, 800));

    expect(find.ancestor(of: find.text('C2'), matching: find.byType(InkWell)), findsOneWidget);
    await tester.tap(find.ancestor(of: find.text('C2'), matching: find.byType(InkWell)));
    await tester.pumpAndSettle();
    expect(clicks, ['C2']);

    await tester.fling(find.text('Igreja Anglicana Tenda'), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(refreshed, 1);
  });

  testWidgets('gradiente, contorno e sombra vão para a decoração', (tester) async {
    final f = TForm()..titleBar = false;
    f.add(TPanel()
      ..caption = 'G'
      ..width = 200
      ..height = 100
      ..color = const Color(0xFF6C217E)
      ..color2 = const Color(0xFFC4A501)
      ..gradientAngle = 0
      ..borderColor = const Color(0xFF000000)
      ..borderWidth = 2
      ..elevation = 4);
    await _show(tester, f, const Size(400, 300));
    final box = tester.widgetList<DecoratedBox>(find.ancestor(of: find.text('G'), matching: find.byType(DecoratedBox)))
        .map((d) => d.decoration)
        .whereType<BoxDecoration>()
        .firstWhere((d) => d.gradient != null);
    final g = box.gradient! as LinearGradient;
    expect(g.colors, [const Color(0xFF6C217E), const Color(0xFFC4A501)]);
    expect(g.begin, const Alignment(-1, 0), reason: '0 graus = da esquerda para a direita');
    expect((box.border! as Border).top.width, 2);
    expect(box.boxShadow, hasLength(1));
  });

  testWidgets('designer: a paleta insere na posição do clique; arrastar e as setas mudam a ordem', (tester) async {
    final ctl = _ctl();
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
    await tester.pumpAndSettle();
    final o = tester.getTopLeft(find.byType(RadLayout).first);

    // Um TScrollBox a encher o formulário
    ctl.setTool('TScrollBox');
    await tester.tapAt(o + const Offset(8, 8));
    await tester.pumpAndSettle();
    final sb = ctl.active!.root.find('ScrollBox1')!;
    ctl.setProp(sb, sb.meta.prop('Align')!, 'alClient');
    await tester.pumpAndSettle();
    expect(sb.meta.flow, isTrue);

    Future<void> add(String type, Offset at) async {
      ctl.setTool(type);
      await tester.tapAt(at);
      await tester.pumpAndSettle();
    }

    // O texto dos botões também aparece no inspetor e na árvore: procurar só no designer.
    Finder btn(String n) => find.descendant(of: find.byType(RadFlow), matching: find.text(n));

    // Três botões: o terceiro é posto ANTES do primeiro (clique acima dele)
    await add('TButton', o + const Offset(100, 200));
    await add('TButton', o + const Offset(100, 300));
    final b1 = tester.getRect(btn('Button1'));
    await add('TButton', Offset(b1.center.dx, b1.top - 2));
    List<String> order() => [for (final c in sb.children) c.name];
    expect(order(), ['Button3', 'Button1', 'Button2']);
    for (final c in sb.children) {
      expect(identical(c.parent, sb), isTrue);
    }

    // Arrastar o Button3 para baixo do Button2
    final from = tester.getCenter(btn('Button3'));
    final to = tester.getRect(btn('Button2')).bottomCenter + const Offset(0, 10);
    final g = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 500));
    await g.moveTo(from + const Offset(0, 20));
    await g.moveTo(to);
    await g.up();
    await tester.pumpAndSettle();
    expect(order(), ['Button1', 'Button2', 'Button3']);
    expect(tester.getRect(btn('Button3')).top, greaterThan(tester.getRect(btn('Button2')).top));

    // Seta para cima: o Button3 sobe um lugar; Ctrl+Z desfaz
    ctl.select(sb.find('Button3'));
    ctl.nudge(0, -8);
    await tester.pumpAndSettle();
    expect(order(), ['Button1', 'Button3', 'Button2']);
    ctl.undo();
    await tester.pumpAndSettle();
    expect([for (final c in ctl.active!.root.find('ScrollBox1')!.children) c.name], ['Button1', 'Button2', 'Button3']);

    // O código gerado acrescenta-os pela mesma ordem
    final code = generateFormBase(ctl.active!.root);
    expect(code.indexOf('scrollBox1.add(button1)'), lessThan(code.indexOf('scrollBox1.add(button2)')));
    expect(code.indexOf('scrollBox1.add(button2)'), lessThan(code.indexOf('scrollBox1.add(button3)')));
    expect(code, contains('..align = TAlign.alClient'));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  });
}
