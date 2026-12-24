// O corpo de um TForm com psCupertino fica por baixo da barra translúcida, como no
// CupertinoPageScaffold com a CupertinoNavigationBar de omissão: começa no topo da página, e a
// altura da barra vai no MediaQuery.padding, que um TScrollBox usa como margem de cima (como o
// ListView). Antes, o corpo começava depois da barra e descia 22 a 46 px no cupertino_gallery.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _size = Size(390, 700);

void _janela(WidgetTester tester) {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// A página do Flutter: a barra translúcida de omissão e [child] como corpo.
Future<void> _flutter(WidgetTester tester, Widget child) async {
  _janela(tester);
  await tester.pumpWidget(MaterialApp(
    theme: radTheme(),
    home: CupertinoPageScaffold(navigationBar: const CupertinoNavigationBar(middle: Text('T')), child: child),
  ));
  await tester.pumpAndSettle();
}

Future<void> _nossa(WidgetTester tester, void Function(TForm f) fill, {TPageStyle style = TPageStyle.psCupertino}) async {
  _janela(tester);
  final f = TForm()
    ..caption = 'T'
    ..width = _size.width
    ..height = 600
    ..pageStyle = style;
  fill(f);
  await tester.pumpWidget(RadApp(title: 'App', form: f));
  await tester.pumpAndSettle();
}

TPanel _caixa(String nome, {double h = 50}) => TPanel()
  ..name = nome
  ..semanticLabel = nome
  ..bevelOuter = TBevelCut.bvNone
  ..height = h;

Finder _da(String nome) => find.byWidgetPredicate((w) => w is Semantics && w.properties.label == nome);

void main() {
  testWidgets('a barra é translúcida, como a do Flutter', (tester) async {
    await _flutter(tester, const SizedBox.expand());
    final ref = tester.widget<CupertinoNavigationBar>(find.byType(CupertinoNavigationBar)).backgroundColor;
    await _nossa(tester, (f) {});
    expect(tester.widget<CupertinoNavigationBar>(find.byType(CupertinoNavigationBar)).backgroundColor, ref);
  });

  testWidgets('um alClient enche a página toda, por baixo da barra (o SizedBox.expand do original)', (tester) async {
    await _flutter(tester, const SizedBox.expand(key: ValueKey('ref')));
    final ref = tester.getRect(find.byKey(const ValueKey('ref')));
    await _nossa(tester, (f) => f.add(_caixa('Tudo')..align = TAlign.alClient));
    expect(tester.getRect(_da('Tudo')), ref);
  });

  testWidgets('ao centro fica o centro da página (o Center do original)', (tester) async {
    await _flutter(tester, const Center(child: SizedBox(key: ValueKey('ref'), width: 100, height: 40)));
    final ref = tester.getRect(find.byKey(const ValueKey('ref')));
    await _nossa(tester, (f) {
      f.add(TFlowPanel()
        ..align = TAlign.alClient
        ..autoSize = false
        ..padding = 0
        ..justify = TFlowJustify.fjCenter
        ..alignItems = TFlowAlign.faCenter
        ..add(_caixa('Meio', h: 40)..width = 100));
    });
    expect(tester.getRect(_da('Meio')), ref);
  });

  testWidgets('um TScrollBox começa depois da barra e rola por baixo dela (o ListView do original)', (tester) async {
    await _flutter(
      tester,
      ListView(children: [for (var i = 0; i < 30; i++) SizedBox(key: ValueKey('r$i'), height: 50)]),
    );
    final primeiro = tester.getRect(find.byKey(const ValueKey('r0')));
    await tester.drag(find.byType(ListView), const Offset(0, -30));
    await tester.pumpAndSettle();
    final rolado = tester.getRect(find.byKey(const ValueKey('r0')));

    await _nossa(tester, (f) {
      final sb = f.add(TScrollBox()
        ..align = TAlign.alClient
        ..padding = 0
        ..gap = 0);
      for (var i = 0; i < 30; i++) {
        sb.add(_caixa('L$i'));
      }
    });
    expect(tester.getRect(_da('L0')), primeiro);
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -30));
    await tester.pumpAndSettle();
    expect(tester.getRect(_da('L0')), rolado);
  });

  testWidgets('sem barra (TitleBar desligado), o corpo fica dentro da área segura, como antes', (tester) async {
    await _nossa(tester, (f) {
      f
        ..titleBar = false
        ..add(_caixa('Tudo')..align = TAlign.alClient);
    });
    expect(tester.getRect(_da('Tudo')).top, 0);
  });

  testWidgets('no Material nada muda: o corpo começa depois da AppBar', (tester) async {
    await _nossa(tester, (f) => f.add(_caixa('Tudo')..align = TAlign.alClient), style: TPageStyle.psMaterial);
    expect(tester.getRect(_da('Tudo')).top, tester.getRect(find.byType(AppBar)).bottom);
  });
}
