// Secções no TScrollBox (1-1-17, fatia 1): o TScrollHeader é o SliverAppBar (o cabeçalho que recolhe)
// e o TScrollSection é uma secção, ssBox (o SliverToBoxAdapter) ou ssList (uma SliverList preguiçosa).
// Sem eles o TScrollBox fica o SingleChildScrollView de sempre. As alturas comparam-se com as do
// SliverAppBar do Flutter, recolhido e expandido.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _w = 400.0, _h = 600.0;

/// Um formulário com um TScrollBox que enche a janela.
Future<TScrollBox> _show(WidgetTester tester, void Function(TScrollBox sb) fill) async {
  tester.view.physicalSize = const Size(_w, _h);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = _w
    ..height = _h;
  final sb = f.add(TScrollBox()
    ..name = 'Rolo'
    ..align = TAlign.alClient
    ..padding = 0
    ..gap = 0);
  fill(sb);
  await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
  await tester.pumpAndSettle();
  return sb;
}

/// Muitas linhas de 50 de altura, para haver o que rolar.
TScrollSection _linhas(int n, {TSectionKind kind = TSectionKind.ssBox}) {
  final s = TScrollSection()..kind = kind;
  for (var i = 0; i < n; i++) {
    s.add(TLabel()
      ..caption = 'Linha $i'
      ..autoSize = false
      ..height = 50);
  }
  return s;
}

/// A altura do cabeçalho à vista (o AppBar que o SliverAppBar desenha).
double _barra(WidgetTester tester) => tester.getSize(find.byType(AppBar).first).height;

/// A mesma barra do Flutter, numa CustomScrollView: a altura aberta e a rolada 300 píxeis.
Future<(double, double)> _flutter(WidgetTester tester, Widget bar) async {
  final c = ScrollController();
  addTearDown(c.dispose);
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: CustomScrollView(
        controller: c,
        slivers: [
          bar,
          SliverList.builder(itemCount: 60, itemBuilder: (context, i) => SizedBox(height: 50, child: Text('x$i'))),
        ],
      ),
    ),
  ));
  await tester.pumpAndSettle();
  final aberta = _barra(tester);
  c.jumpTo(300);
  await tester.pumpAndSettle();
  return (aberta, _barra(tester));
}

Future<(double, double)> _nossa(WidgetTester tester, TScrollHeaderKind kind) async {
  await _show(tester, (sb) {
    sb
      ..add(TScrollHeader()
        ..caption = 'Título'
        ..kind = kind
        ..pinned = true)
      ..add(_linhas(60));
  });
  final aberta = _barra(tester);
  await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
  await tester.pumpAndSettle();
  return (aberta, _barra(tester));
}

void main() {
  test('as alturas são as do app_bar.dart do Flutter, em constantes com nome', () {
    expect(radHeaderSmallHeight, kToolbarHeight);
    expect(radHeaderMediumCollapsed, 64);
    expect(radHeaderMediumExpanded, 112);
    expect(radHeaderLargeCollapsed, 64);
    expect(radHeaderLargeExpanded, 152);
  });

  testWidgets('sem cabeçalho nem secções fica o SingleChildScrollView de sempre', (tester) async {
    await _show(tester, (sb) => sb.add(TLabel()..caption = 'Só um texto'));
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(find.byType(CustomScrollView), findsNothing);
  });

  group('o cabeçalho, recolhido e expandido, como o SliverAppBar', () {
    for (final (kind, ref, aberta, fechada) in [
      (TScrollHeaderKind.shMedium, const SliverAppBar.medium(title: Text('Título'), pinned: true), 112.0, 64.0),
      (TScrollHeaderKind.shLarge, const SliverAppBar.large(title: Text('Título'), pinned: true), 152.0, 64.0),
      (TScrollHeaderKind.shSmall, const SliverAppBar(title: Text('Título'), pinned: true), 56.0, 56.0),
    ]) {
      testWidgets(kind.name, (tester) async {
        final f = await _flutter(tester, ref);
        expect(f, (aberta, fechada), reason: 'o Flutter');
        expect(await _nossa(tester, kind), f);
      });
    }

    testWidgets('sem Pinned o cabeçalho sai com o conteúdo', (tester) async {
      await _show(tester, (sb) {
        sb
          ..add(TScrollHeader()..caption = 'Título')
          ..add(_linhas(60));
      });
      expect(find.text('Título'), findsOneWidget);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.text('Título'), findsNothing);
    });

    testWidgets('com Floating e Snap faz o mesmo que o SliverAppBar do Flutter, com os mesmos gestos', (tester) async {
      // Os gestos: rolar 400 para baixo e 200 para cima; mede-se onde fica a barra.
      Future<Rect> gestos() async {
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(CustomScrollView), const Offset(0, 200));
        await tester.pumpAndSettle();
        return tester.getRect(find.byType(AppBar, skipOffstage: false).first);
      }

      for (final snap in [false, true]) {
        tester.view.physicalSize = const Size(_w, _h);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                SliverAppBar(title: const Text('Título'), floating: true, snap: snap),
                SliverList.builder(itemCount: 60, itemBuilder: (context, i) => SizedBox(height: 50, child: Text('x$i'))),
              ],
            ),
          ),
        ));
        final ref = await gestos();
        await _show(tester, (sb) {
          sb
            ..add(TScrollHeader()
              ..caption = 'Título'
              ..floating = !snap
              ..snap = snap) // o Snap liga o Floating sozinho
            ..add(_linhas(60));
        });
        expect(await gestos(), ref, reason: 'snap: $snap');
      }
    });

    testWidgets('ExpandedHeight muda a altura aberta', (tester) async {
      await _show(tester, (sb) {
        sb
          ..add(TScrollHeader()
            ..caption = 'Título'
            ..kind = TScrollHeaderKind.shMedium
            ..expandedHeight = 180)
          ..add(_linhas(60));
      });
      expect(_barra(tester), 180);
    });

    testWidgets('os filhos do cabeçalho são as ações, à direita', (tester) async {
      await _show(tester, (sb) {
        sb
          ..add(TScrollHeader()
            ..caption = 'Título'
            ..add(TButton()..caption = 'Ok'))
          ..add(_linhas(3));
      });
      expect(find.text('Ok'), findsOneWidget);
      expect(tester.getCenter(find.text('Ok')).dx, greaterThan(_w / 2));
    });
  });

  group('secções', () {
    testWidgets('ssBox e filhos soltos ficam pela ordem, por baixo do cabeçalho', (tester) async {
      await _show(tester, (sb) {
        sb
          ..add(TScrollHeader()
            ..caption = 'Título'
            ..pinned = true)
          ..add(TLabel()..caption = 'Solto')
          ..add(_linhas(2));
      });
      final topo = tester.getBottomLeft(find.byType(AppBar).first).dy;
      expect(tester.getTopLeft(find.text('Solto')).dy, greaterThanOrEqualTo(topo));
      expect(tester.getTopLeft(find.text('Linha 0')).dy, greaterThan(tester.getTopLeft(find.text('Solto')).dy));
      expect(tester.getTopLeft(find.text('Linha 1')).dy, greaterThan(tester.getTopLeft(find.text('Linha 0')).dy));
    });

    testWidgets('ssList é preguiçosa: com 1000 linhas só constrói as que se veem', (tester) async {
      await _show(tester, (sb) => sb.add(_linhas(1000, kind: TSectionKind.ssList)));
      expect(find.text('Linha 0'), findsOneWidget);
      expect(find.textContaining('Linha ', skipOffstage: false).evaluate().length, lessThan(40));
    });

    testWidgets('um TItemList numa ssList passa a SliverList.builder (preguiçoso, sem rolar por si)', (tester) async {
      await _show(tester, (sb) {
        final s = sb.add(TScrollSection()..kind = TSectionKind.ssList);
        s.add(TLabel()..caption = 'Antes');
        final list = s.add(TItemList()..itemCount = 10000);
        list.template = (item) {
          item.add(TLabel()..name = 'L');
        };
        list.onItem = (item) {
          (item['L']! as TLabel).caption = 'Item ${item.index}';
        };
      });
      expect(find.text('Antes'), findsOneWidget);
      expect(find.text('Item 0'), findsOneWidget);
      expect(find.textContaining('Item ', skipOffstage: false).evaluate().length, lessThan(60));
      expect(find.byType(ListView), findsNothing, reason: 'os itens vão na rolagem do TScrollBox');
      expect(tester.getTopLeft(find.text('Item 0')).dy, greaterThan(tester.getTopLeft(find.text('Antes')).dy));
    });
  });

  test('metadados, ajuda, registo e código gerado', () {
    final h = radMeta['TScrollHeader']!;
    final s = radMeta['TScrollSection']!;
    expect(h.container, isTrue);
    expect(s.container, isTrue);
    expect(h.prop('Kind')?.enumType, 'TScrollHeaderKind');
    expect(h.prop('Kind')?.def, 'shSmall');
    for (final p in ['Pinned', 'Floating', 'Snap']) {
      expect(h.prop(p)?.def, false, reason: p);
    }
    expect(h.prop('ExpandedHeight')?.def, 0);
    expect(s.prop('Kind')?.enumType, 'TSectionKind');
    expect(s.prop('Kind')?.def, 'ssBox');
    expect(radEnumNames['TSectionKind'], ['ssBox', 'ssList', 'ssGrid', 'ssFill']);
    expect(runtimeEnums['TScrollHeaderKind'], TScrollHeaderKind.values);
    expect(runtimeEnums['TSectionKind'], TSectionKind.values);
    for (final (type, props) in [
      ('TScrollHeader', ['Kind', 'Pinned', 'Floating', 'Snap', 'ExpandedHeight']),
      ('TScrollSection', ['Kind']),
    ]) {
      for (final p in props) {
        expect(propHelp(type, p, lang: 'pt'), isNotEmpty, reason: '$type.$p');
        expect(propHelp(type, p, lang: 'en'), isNotEmpty, reason: '$type.$p');
      }
    }
    expect(createRuntime('TScrollHeader'), isA<TScrollHeader>());
    expect(createRuntime('TScrollSection'), isA<TScrollSection>());

    final form = newFormModel('Form1');
    final sb = CompModel(type: 'TScrollBox', name: 'ScrollBox1', props: {});
    final head = CompModel(type: 'TScrollHeader', name: 'ScrollHeader1', props: {'Kind': 'shLarge', 'Pinned': true});
    final sec = CompModel(type: 'TScrollSection', name: 'ScrollSection1', props: {'Kind': 'ssList'});
    form.children.add(sb);
    sb.parent = form;
    for (final k in [head, sec]) {
      sb.children.add(k);
      k.parent = sb;
    }
    final code = generateFormBase(form);
    expect(code, contains('TScrollHeader()'));
    expect(code, contains('..kind = TScrollHeaderKind.shLarge'));
    expect(code, contains('..pinned = true'));
    expect(code, contains('..kind = TSectionKind.ssList'));
  });
}
