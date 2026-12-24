// m4-importador-1-1-14: o TForm com PageStyle = psCupertino fica como uma página do iOS, o
// CupertinoPageScaffold com a CupertinoNavigationBar: o Caption no meio da barra, o botão da
// esquerda e as ações nos lados, o "voltar" do iOS quando há para onde voltar. O corpo é o mesmo.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _size = Size(390, 700);

TForm _form({TPageStyle style = TPageStyle.psCupertino}) {
  final f = TForm()
    ..caption = 'Definições'
    ..width = 390
    ..height = 600
    ..pageStyle = style;
  f.add(TLabel()
    ..caption = 'Corpo'
    ..setBounds(0, 0, 200, 20));
  return f;
}

Future<void> _show(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'App', form: f));
  await tester.pumpAndSettle();
}

/// A página de referência do Flutter, com o mesmo título e o texto no canto do corpo.
Future<void> _reference(WidgetTester tester) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      home: const CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(middle: Text('Definições')),
        // Sem SafeArea: com a barra translúcida o corpo começa no topo, por baixo dela.
        child: Align(alignment: Alignment.topLeft, child: Text('Corpo')),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('por omissão (psMaterial) fica como era: a AppBar do Material', (tester) async {
    final f = _form(style: TPageStyle.psMaterial);
    expect(TForm().pageStyle, TPageStyle.psMaterial);
    await _show(tester, f);
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byType(CupertinoNavigationBar), findsNothing);
  });

  testWidgets('psCupertino: a barra, o título e o corpo nos sítios do CupertinoPageScaffold', (tester) async {
    await _reference(tester);
    final bar = tester.getRect(find.byType(CupertinoNavigationBar));
    final title = tester.getRect(find.text('Definições'));
    final body = tester.getTopLeft(find.text('Corpo'));

    await _show(tester, _form());
    expect(find.byType(AppBar), findsNothing);
    expect(find.byType(CupertinoPageScaffold), findsOneWidget);
    expect(tester.getRect(find.byType(CupertinoNavigationBar)), bar);
    expect(tester.getRect(find.text('Definições')), title);
    expect(tester.getTopLeft(find.text('Corpo')), body);
  });

  testWidgets('o botão da esquerda e as ações da barra vão para os lados da barra do iOS', (tester) async {
    final f = _form();
    f.add(TIconButton()
      ..icon = Icons.menu
      ..inTitleBar = true
      ..titleBarSide = TTitleBarSide.tsLeading);
    var cliques = 0;
    f.add(TIconButton()
      ..icon = Icons.share
      ..inTitleBar = true).onClick = (_) => cliques++;
    await _show(tester, f);
    final bar = tester.getRect(find.byType(CupertinoNavigationBar));
    final menu = tester.getCenter(find.byIcon(Icons.menu));
    final share = tester.getCenter(find.byIcon(Icons.share));
    final onde = 'barra $bar, menu $menu, partilhar $share';
    expect(bar.contains(menu) && bar.contains(share), isTrue, reason: onde);
    expect(menu.dx, lessThan(bar.center.dx), reason: onde);
    expect(share.dx, greaterThan(bar.center.dx));
    await tester.tap(find.byIcon(Icons.share));
    expect(cliques, 1);
  });

  testWidgets('um formulário aberto por cima tem o "voltar" do iOS, que o fecha', (tester) async {
    final f = _form();
    await _show(tester, f);
    final segundo = _form()..caption = 'Conta';
    segundo.show();
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoNavigationBarBackButton), findsOneWidget);
    await tester.tap(find.byType(CupertinoNavigationBarBackButton));
    await tester.pumpAndSettle();
    expect(find.text('Conta'), findsNothing);
  });

  testWidgets('duas páginas do iOS seguidas, com ações na barra: a transição corre sem erros', (tester) async {
    final f = _form();
    f.add(TIconButton()
      ..icon = Icons.share
      ..inTitleBar = true);
    await _show(tester, f);
    final segundo = _form()..caption = 'Conta';
    segundo.add(TIconButton()
      ..icon = Icons.edit
      ..inTitleBar = true);
    segundo.show();
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull, reason: 'a meio da transição');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.edit), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('o tema clássico fica com a barra de sempre (psCupertino não se aplica)', (tester) async {
    radStyle = TRadStyle.rsClassic;
    addTearDown(() => radStyle = TRadStyle.rsMaterial);
    await _show(tester, _form());
    expect(find.byType(CupertinoNavigationBar), findsNothing);
    expect(find.byType(AppBar), findsOneWidget);
  });

  testWidgets('sem barra de título (TitleBar = False), só a página', (tester) async {
    await _show(tester, _form()..titleBar = false);
    expect(find.byType(CupertinoPageScaffold), findsOneWidget);
    expect(find.byType(CupertinoNavigationBar), findsNothing);
    expect(find.text('Corpo'), findsOneWidget);
  });

  test('metadados, ajuda, enum do designer e código gerado', () {
    final d = formMeta.prop('PageStyle');
    expect(d?.def, 'psMaterial');
    expect(d?.enumType, 'TPageStyle');
    expect(propHelp('TForm', 'PageStyle', lang: 'pt'), contains('psCupertino'));
    expect(propHelp('TForm', 'PageStyle', lang: 'en'), contains('psCupertino'));
    expect(runtimeEnums['TPageStyle'], TPageStyle.values);
    final form = newFormModel('Form1')..props['PageStyle'] = 'psCupertino';
    expect(generateFormBase(form), contains('pageStyle = TPageStyle.psCupertino'));
  });

  testWidgets('um TDrawer numa página do iOS: o botão da esquerda abre-o com open()', (tester) async {
    final f = _form();
    final gaveta = f.add(TDrawer()..setBounds(0, 0, 304, 500));
    gaveta.add(TLabel()..caption = 'Estudos');
    f.add(TIconButton()
      ..icon = Icons.menu
      ..inTitleBar = true
      ..titleBarSide = TTitleBarSide.tsLeading).onClick = (_) => gaveta.open();
    await _show(tester, f);
    expect(find.text('Estudos'), findsNothing);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('Estudos'), findsOneWidget);
    expect(tester.getSize(find.byType(Drawer)).width, 304);
  });

  testWidgets('uma página do iOS com gaveta aberta por cima de outra fica com o "voltar" do iOS', (tester) async {
    await _show(tester, _form());
    final segundo = _form()..caption = 'Conta';
    segundo.add(TDrawer()..setBounds(0, 0, 304, 500)).add(TLabel()..caption = 'Menu');
    segundo.show();
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoNavigationBarBackButton), findsOneWidget);
    expect(find.byType(BackButton), findsNothing, reason: 'não o "voltar" do Material');
  });
}
