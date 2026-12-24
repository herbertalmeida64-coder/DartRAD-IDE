// Secções do TScrollBox (1-1-17, fatia 3): ssGrid (o SliverGrid) e ssFill (o SliverFillRemaining).
// As medidas comparam-se com as do Flutter na mesma janela.
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _w = 400.0, _h = 600.0;

void _janela(WidgetTester tester) {
  tester.view.physicalSize = const Size(_w, _h);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _show(WidgetTester tester, void Function(TScrollBox sb) fill) async {
  _janela(tester);
  final f = TForm()
    ..titleBar = false
    ..width = _w
    ..height = _h;
  final sb = f.add(TScrollBox()
    ..align = TAlign.alClient
    ..padding = 0
    ..gap = 0);
  fill(sb);
  await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

/// Uma caixa que se encontra pelo nome (o Semantics cobre o componente todo).
TPanel _caixa(String nome) => TPanel()
  ..name = nome
  ..semanticLabel = nome
  ..caption = nome
  ..bevelOuter = TBevelCut.bvNone
  ..height = 50;

Finder _da(String nome) => find.byWidgetPredicate((w) => w is Semantics && w.properties.label == nome);

/// A célula [i] de uma grelha do Flutter com estas medidas.
Future<Rect> _flutterGrid(WidgetTester tester, SliverGridDelegate d, int i) async {
  _janela(tester);
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverGrid(
            gridDelegate: d,
            delegate: SliverChildBuilderDelegate((context, i) => SizedBox(key: ValueKey('g$i')), childCount: 6),
          ),
        ],
      ),
    ),
  ));
  await tester.pumpAndSettle();
  return tester.getRect(find.byKey(ValueKey('g$i')));
}

void main() {
  group('ssGrid', () {
    testWidgets('Columns e ItemHeight: as células do SliverGrid.count com mainAxisExtent', (tester) async {
      const d = SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisExtent: 70,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
      );
      final ref = [for (final i in [0, 4]) await _flutterGrid(tester, d, i)];
      await _show(tester, (sb) {
        final s = sb.add(TScrollSection()
          ..kind = TSectionKind.ssGrid
          ..columns = 3
          ..itemHeight = 70
          ..gap = 10
          ..padding = 0);
        for (var i = 0; i < 6; i++) {
          s.add(_caixa('C$i'));
        }
      });
      expect(tester.getRect(_da('C0')), ref[0]);
      expect(tester.getRect(_da('C4')), ref[1]);
    });

    testWidgets('sem ItemHeight as células são quadradas (o aspeto 1 do Flutter)', (tester) async {
      await _show(tester, (sb) {
        final s = sb.add(TScrollSection()
          ..kind = TSectionKind.ssGrid
          ..columns = 2
          ..gap = 0
          ..padding = 0);
        s.add(_caixa('Q'));
      });
      expect(tester.getSize(_da('Q')), const Size(200, 200));
    });

    testWidgets('MinItemWidth: tantas colunas quantas couberem, como o TGridPanel', (tester) async {
      await _show(tester, (sb) {
        final s = sb.add(TScrollSection()
          ..kind = TSectionKind.ssGrid
          ..minItemWidth = 150
          ..itemHeight = 50
          ..gap = 0
          ..padding = 0);
        for (var i = 0; i < 3; i++) {
          s.add(_caixa('M$i'));
        }
      });
      expect(tester.getSize(_da('M0')).width, 200, reason: '400 / 150 = 2 colunas');
      expect(tester.getTopLeft(_da('M2')).dy, greaterThan(tester.getTopLeft(_da('M0')).dy));
    });

    testWidgets('um TItemList numa ssGrid dá os itens como células, preguiçosas', (tester) async {
      await _show(tester, (sb) {
        final s = sb.add(TScrollSection()
          ..kind = TSectionKind.ssGrid
          ..columns = 2
          ..itemHeight = 60
          ..gap = 0
          ..padding = 0);
        final list = s.add(TItemList()..itemCount = 10000);
        list.template = (item) {
          item.add(TLabel()..name = 'L');
        };
        list.onItem = (item) {
          (item['L']! as TLabel).caption = 'Item ${item.index}';
        };
      });
      expect(find.text('Item 0'), findsOneWidget);
      expect(find.text('Item 1'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Item 1')).dx, greaterThanOrEqualTo(200));
      expect(find.textContaining('Item ', skipOffstage: false).evaluate().length, lessThan(60));
    });
  });

  group('ssFill', () {
    testWidgets('enche o resto da vista, como o SliverFillRemaining', (tester) async {
      _janela(tester);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: CustomScrollView(
            slivers: [
              const SliverAppBar(title: Text('T'), pinned: true),
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
              SliverFillRemaining(child: Container(key: const ValueKey('ref'))),
            ],
          ),
        ),
      ));
      await tester.pumpAndSettle();
      final ref = tester.getRect(find.byKey(const ValueKey('ref')));
      await _show(tester, (sb) {
        sb
          ..add(TScrollHeader()
            ..caption = 'T'
            ..pinned = true)
          ..add(TPanel()
            ..bevelOuter = TBevelCut.bvNone
            ..height = 100)
          ..add(TScrollSection()
            ..name = 'Resto'
            ..semanticLabel = 'Resto'
            ..kind = TSectionKind.ssFill
            ..padding = 0
            ..add(TLabel()..caption = 'Vazio'));
      });
      expect(tester.getRect(_da('Resto')), ref);
    });

    testWidgets('um filho alClient estica na altura que sobra', (tester) async {
      await _show(tester, (sb) {
        sb.add(TScrollSection()
          ..kind = TSectionKind.ssFill
          ..padding = 0
          ..gap = 0
          ..add(_caixa('Cima'))
          ..add(_caixa('Meio')..align = TAlign.alClient));
      });
      expect(tester.getSize(_da('Meio')).height, _h - 50);
    });
  });

  test('metadados e ajuda', () {
    expect(radEnumNames['TSectionKind'], ['ssBox', 'ssList', 'ssGrid', 'ssFill']);
    final s = radMeta['TScrollSection']!;
    expect(s.prop('Columns')?.def, 2);
    expect(s.prop('MinItemWidth')?.def, 0);
    expect(s.prop('ItemHeight')?.def, 0);
    for (final p in ['Columns', 'MinItemWidth', 'ItemHeight']) {
      expect(propHelp('TScrollSection', p, lang: 'pt'), isNotEmpty, reason: p);
      expect(propHelp('TScrollSection', p, lang: 'en'), isNotEmpty, reason: p);
    }
    expect(propHelp('TScrollSection', 'Kind', lang: 'pt'), contains('ssGrid'));
    expect(propHelp('TScrollSection', 'Kind', lang: 'en'), contains('ssFill'));
  });
}
