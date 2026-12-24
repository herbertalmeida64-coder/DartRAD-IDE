// TIconButton.InTitleBar: as ações da barra de título (as actions da AppBar do Flutter). Pela ordem da
// árvore, só as visíveis, sem ocupar lugar no corpo; com TitleBar = False o botão fica no corpo.
import 'dart:async';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, TForm f, {double width = 400}) async {
  tester.view.physicalSize = Size(width, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'App', form: f));
  await tester.pumpAndSettle();
}

TIconButton _action(String name, IconData icon) => TIconButton()
  ..name = name
  ..icon = icon
  ..inTitleBar = true
  ..setBounds(0, 0, 48, 48);

/// O formulário com uma coluna (rótulo, dois botões na barra, rótulo) e outro botão na barra num painel.
({TForm form, TIconButton add, TIconButton search, TIconButton more}) _form() {
  final f = TForm()
    ..caption = 'Contas'
    ..width = 400
    ..height = 500;
  final col = f.add(
    TFlowPanel()
      ..align = TAlign.alClient
      ..padding = 0
      ..gap = 0,
  );
  col.add(
    TLabel()
      ..caption = 'antes'
      ..setBounds(0, 0, 100, 20),
  );
  final add = col.add(_action('BtnAdd', Icons.add));
  final search = col.add(_action('BtnSearch', Icons.search));
  col.add(
    TLabel()
      ..caption = 'depois'
      ..setBounds(0, 0, 100, 20),
  );
  final more = f.add(_action('BtnMore', Icons.more_vert));
  return (form: f, add: add, search: search, more: more);
}

Finder _inBar(IconData icon) => find.descendant(of: find.byType(AppBar), matching: find.byIcon(icon));

void main() {
  testWidgets('vão para as ações da AppBar, pela ordem da árvore, e não ocupam lugar no corpo', (tester) async {
    var n = 0;
    final x = _form();
    x.add.onClick = (_) => n++;
    await _show(tester, x.form);
    for (final i in [Icons.add, Icons.search, Icons.more_vert]) {
      expect(_inBar(i), findsOneWidget, reason: '$i');
    }
    final xs = [
      for (final i in [Icons.add, Icons.search, Icons.more_vert]) tester.getCenter(_inBar(i)).dx,
    ];
    expect(xs[0] < xs[1] && xs[1] < xs[2], isTrue);
    expect(tester.getCenter(_inBar(Icons.more_vert)).dx, greaterThan(400 - 48));
    // No corpo, "depois" fica logo a seguir a "antes".
    expect(tester.getTopLeft(find.text('depois')).dy, tester.getRect(find.text('antes')).bottom);
    await tester.tap(_inBar(Icons.add));
    await tester.pumpAndSettle();
    expect(n, 1);
  });

  testWidgets('a mesma ação que a AppBar do Flutter: o mesmo sítio e o mesmo tamanho', (tester) async {
    final f = TForm()
      ..caption = 'Contas'
      ..width = 400
      ..height = 500
      ..titleBarHeight = 56;
    f.add(_action('BtnAdd', Icons.add));
    await _show(tester, f);
    final ours = tester.getRect(find.ancestor(of: _inBar(Icons.add), matching: find.byType(IconButton)).first);
    await tester.pumpWidget(
      MaterialApp(
        theme: radTheme(),
        home: Scaffold(
          appBar: AppBar(
            title: const Text('Contas'),
            actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.add))],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(ours, tester.getRect(find.byType(IconButton)));
  });

  testWidgets('só os visíveis; esconder e voltar a mostrar acompanha', (tester) async {
    final x = _form();
    x.search.visible = false;
    await _show(tester, x.form);
    expect(_inBar(Icons.search), findsNothing);
    x.search.visible = true;
    await tester.pumpAndSettle();
    expect(_inBar(Icons.search), findsOneWidget);
    x.add.icon = Icons.edit;
    await tester.pumpAndSettle();
    expect(_inBar(Icons.edit), findsOneWidget);
  });

  testWidgets('com o LargeTitle ficam na barra de 64 px; com o TitleBarHeight, ao centro da barra', (tester) async {
    final x = _form();
    x.form.largeTitle = TLargeTitle.ltLarge;
    await _show(tester, x.form);
    expect(_inBar(Icons.add), findsOneWidget);
    expect(tester.getCenter(_inBar(Icons.add)).dy, 32);
    x.form
      ..largeTitle = TLargeTitle.ltNone
      ..titleBarHeight = 44;
    await tester.pumpAndSettle();
    expect(tester.getCenter(_inBar(Icons.add)).dy, 22);
  });

  testWidgets('com TitleBar = False o botão fica onde está no corpo', (tester) async {
    final x = _form();
    x.form.titleBar = false;
    await _show(tester, x.form);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byIcon(Icons.add), findsOneWidget);
    expect(tester.getTopLeft(find.text('depois')).dy, greaterThan(tester.getRect(find.text('antes')).bottom + 90));
  });

  testWidgets('se não couberem: o título encolhe com reticências e não há erro', (tester) async {
    final f = TForm()
      ..caption = 'Um título bastante comprido para a barra'
      ..width = 360
      ..height = 500;
    for (var i = 0; i < 5; i++) {
      f.add(_action('B$i', Icons.star));
    }
    await _show(tester, f, width: 360);
    expect(tester.takeException(), isNull);
    expect(_inBar(Icons.star), findsNWidgets(5));
  });

  testWidgets('se nem sem título couberem: transbordam como na AppBar do Flutter (o aviso de transbordo)', (
    tester,
  ) async {
    final f = TForm()
      ..caption = 'Título'
      ..width = 360
      ..height = 500;
    for (var i = 0; i < 10; i++) {
      f.add(_action('B$i', Icons.star));
    }
    await _show(tester, f, width: 360);
    final e = tester.takeException();
    expect('$e', contains('overflowed'));
    expect(tester.getSize(find.text('Título')).width, 0);
    expect(tester.getRect(_inBar(Icons.star).at(9)).left, greaterThan(360));
  });

  testWidgets('designer: desenhados na barra de título, à direita, e selecionáveis lá', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1');
    ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
    await tester.pumpWidget(
      MaterialApp(
        theme: ideTheme(),
        home: StudioPage(ctl: ctl),
      ),
    );
    await tester.pumpAndSettle();
    final d = ctl.active!;
    final b = ctl.addComponent('TIconButton', d.root, const Offset(40, 40))!;
    ctl.setProp(b, b.meta.prop('Icon')!, 'search');
    await tester.pumpAndSettle();
    final inBody = find.descendant(of: find.byType(RadLayout).first, matching: find.byIcon(Icons.search));
    expect(inBody, findsOneWidget);
    ctl.setProp(b, b.meta.prop('InTitleBar')!, true);
    ctl.select(d.root);
    await tester.pumpAndSettle();
    expect(inBody, findsNothing);
    final inTitle = find.byKey(ValueKey('designer-title-action-${b.name}'));
    expect(inTitle, findsOneWidget);
    expect(find.descendant(of: inTitle, matching: find.byIcon(Icons.search)), findsOneWidget);
    // Fica na barra de título do designer, por cima do corpo do formulário.
    expect(tester.getRect(inTitle).bottom, lessThanOrEqualTo(tester.getTopLeft(find.byType(RadLayout).first).dy));
    await tester.tap(inTitle);
    await tester.pumpAndSettle();
    expect(d.selected, same(b));
  });

  testWidgets('TitleBarSide = tsLeading: à esquerda, no sítio do leading da AppBar do Flutter (o menu da gaveta)', (
    tester,
  ) async {
    final f = TForm()
      ..caption = 'Painel'
      ..width = 400
      ..height = 500
      ..titleBarHeight = 56;
    var n = 0;
    f.add(
      _action('BtnMenu', Icons.menu)
        ..titleBarSide = TTitleBarSide.tsLeading
        ..onClick = (_) => n++,
    );
    f.add(_action('BtnMore', Icons.more_vert));
    await _show(tester, f);
    final ours = tester.getRect(find.ancestor(of: _inBar(Icons.menu), matching: find.byType(IconButton)).first);
    final oursTitle = tester.getRect(find.text('Painel'));
    expect(tester.getCenter(_inBar(Icons.more_vert)).dx, greaterThan(400 - 48), reason: 'o outro fica à direita');
    await tester.tap(_inBar(Icons.menu));
    await tester.pumpAndSettle();
    expect(n, 1);
    await tester.pumpWidget(
      MaterialApp(
        theme: radTheme(),
        home: Scaffold(
          appBar: AppBar(
            leading: IconButton(onPressed: () {}, icon: const Icon(Icons.menu)),
            title: const Text('Painel'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(ours, tester.getRect(find.byType(IconButton)));
    expect(oursTitle, tester.getRect(find.text('Painel')));
  });

  testWidgets('tsLeading ganha ao botão de voltar; só um vai para a esquerda, os outros ficam nas ações', (
    tester,
  ) async {
    final home = TForm()
      ..caption = 'Início'
      ..width = 400
      ..height = 500;
    await _show(tester, home);
    final second = TForm()
      ..caption = 'Painel'
      ..width = 400
      ..height = 500;
    second.add(_action('BtnMenu', Icons.menu)..titleBarSide = TTitleBarSide.tsLeading);
    second.add(_action('BtnOther', Icons.apps)..titleBarSide = TTitleBarSide.tsLeading);
    unawaited(second.show());
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsNothing);
    expect(tester.getCenter(_inBar(Icons.menu)).dx, lessThan(56));
    expect(tester.getCenter(_inBar(Icons.apps)).dx, greaterThan(400 - 48));
  });

  testWidgets('tsLeading com TitleBar = False: fica no corpo', (tester) async {
    final f = TForm()
      ..caption = 'Painel'
      ..titleBar = false
      ..width = 400
      ..height = 500;
    f.add(_action('BtnMenu', Icons.menu)..titleBarSide = TTitleBarSide.tsLeading);
    await _show(tester, f);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byIcon(Icons.menu), findsOneWidget);
  });

  testWidgets('designer: o botão tsLeading desenhado à esquerda do Caption, os outros à direita', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1');
    ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
    await tester.pumpWidget(
      MaterialApp(
        theme: ideTheme(),
        home: StudioPage(ctl: ctl),
      ),
    );
    await tester.pumpAndSettle();
    final d = ctl.active!;
    final menu = ctl.addComponent('TIconButton', d.root, const Offset(40, 40))!;
    ctl.setProp(menu, menu.meta.prop('Icon')!, 'menu');
    ctl.setProp(menu, menu.meta.prop('InTitleBar')!, true);
    ctl.setProp(menu, menu.meta.prop('TitleBarSide')!, 'tsLeading');
    final more = ctl.addComponent('TIconButton', d.root, const Offset(40, 120))!;
    ctl.setProp(more, more.meta.prop('Icon')!, 'more_vert');
    ctl.setProp(more, more.meta.prop('InTitleBar')!, true);
    ctl.select(d.root);
    await tester.pumpAndSettle();
    final left = find.byKey(ValueKey('designer-title-action-${menu.name}'));
    final right = find.byKey(ValueKey('designer-title-action-${more.name}'));
    expect(left, findsOneWidget);
    expect(right, findsOneWidget);
    expect(tester.getRect(left).right, lessThan(tester.getRect(right).left));
    // À esquerda: logo a seguir ao ícone da janela, antes do Caption.
    final bar = find.ancestor(of: left, matching: find.byType(Row)).first;
    expect(tester.getRect(left).left - tester.getRect(bar).left, lessThan(60));
    await tester.tap(left);
    await tester.pumpAndSettle();
    expect(d.selected, same(menu));
  });

  // O TButton também vai para a esquerda (seguimento da 1.1: o importador converte o leading da barra
  // do iOS, um botão com texto, num TButton).
  TButton textAction(String name, String caption) => TButton()
    ..name = name
    ..caption = caption
    ..inTitleBar = true
    ..setBounds(0, 0, 80, 36);

  testWidgets('TButton com TitleBarSide = tsLeading: à esquerda da barra, os outros à direita', (tester) async {
    final f = TForm()
      ..caption = 'Painel'
      ..width = 400
      ..height = 500;
    var n = 0;
    f.add(
      textAction('BtnCancelar', 'Cancelar')
        ..titleBarSide = TTitleBarSide.tsLeading
        ..onClick = (_) => n++,
    );
    f.add(_action('BtnMore', Icons.more_vert));
    await _show(tester, f);
    final cancelar = find.descendant(of: find.byType(AppBar), matching: find.text('Cancelar'));
    expect(cancelar, findsOneWidget);
    expect(tester.getRect(cancelar).right, lessThan(tester.getRect(find.text('Painel')).left),
        reason: 'à esquerda do título');
    expect(tester.getCenter(_inBar(Icons.more_vert)).dx, greaterThan(400 - 48));
    await tester.tap(cancelar);
    await tester.pumpAndSettle();
    expect(n, 1);
  });

  testWidgets('só um vai para a esquerda, seja TButton ou TIconButton: o primeiro da árvore', (tester) async {
    final f = TForm()
      ..caption = 'Painel'
      ..width = 400
      ..height = 500;
    f.add(textAction('BtnCancelar', 'Cancelar')..titleBarSide = TTitleBarSide.tsLeading);
    f.add(_action('BtnMenu', Icons.menu)..titleBarSide = TTitleBarSide.tsLeading);
    await _show(tester, f);
    final cancelar = find.descendant(of: find.byType(AppBar), matching: find.text('Cancelar'));
    expect(tester.getRect(cancelar).right, lessThan(tester.getRect(find.text('Painel')).left));
    expect(tester.getCenter(_inBar(Icons.menu)).dx, greaterThan(400 - 48), reason: 'o segundo fica nas ações');
  });

  testWidgets('TButton tsLeading na página do iOS: no lado esquerdo da barra do iOS', (tester) async {
    final f = TForm()
      ..caption = 'Notas'
      ..pageStyle = TPageStyle.psCupertino
      ..width = 400
      ..height = 500;
    f.add(textAction('BtnCancelar', 'Cancelar')..titleBarSide = TTitleBarSide.tsLeading);
    f.add(textAction('BtnFeito', 'Feito'));
    await _show(tester, f);
    final titulo = tester.getRect(find.text('Notas'));
    expect(tester.getRect(find.text('Cancelar')).right, lessThan(titulo.left));
    expect(tester.getRect(find.text('Feito')).left, greaterThan(titulo.right));
  });

  testWidgets('designer: o TButton tsLeading desenhado à esquerda do Caption', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1');
    ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
    await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
    await tester.pumpAndSettle();
    final d = ctl.active!;
    final cancel = ctl.addComponent('TButton', d.root, const Offset(40, 40))!;
    ctl.setProp(cancel, cancel.meta.prop('InTitleBar')!, true);
    ctl.setProp(cancel, cancel.meta.prop('TitleBarSide')!, 'tsLeading');
    final more = ctl.addComponent('TIconButton', d.root, const Offset(40, 120))!;
    ctl.setProp(more, more.meta.prop('InTitleBar')!, true);
    ctl.select(d.root);
    await tester.pumpAndSettle();
    final left = find.byKey(ValueKey('designer-title-action-${cancel.name}'));
    final right = find.byKey(ValueKey('designer-title-action-${more.name}'));
    expect(left, findsOneWidget);
    expect(right, findsOneWidget);
    expect(tester.getRect(left).right, lessThan(tester.getRect(right).left));
    final bar = find.ancestor(of: left, matching: find.byType(Row)).first;
    expect(tester.getRect(left).left - tester.getRect(bar).left, lessThan(60));
  });

  test('TButton.TitleBarSide: por omissão tsActions, ajuda nas duas línguas, código gerado igual sem ela', () {
    expect(radMeta['TButton']!.prop('TitleBarSide')!.def, 'tsActions');
    expect(propHelp('TButton', 'TitleBarSide', lang: 'pt'), contains('leading'));
    expect(propHelp('TButton', 'TitleBarSide', lang: 'en'), contains('leading'));
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TButton', name: 'Button1')..props.addAll({'InTitleBar': true, ...props});
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(plain, isNot(contains('titleBarSide')));
    expect(generateFormBase(form({'TitleBarSide': 'tsActions'})), plain);
    expect(generateFormBase(form({'TitleBarSide': 'tsLeading'})), contains('..titleBarSide = TTitleBarSide.tsLeading'));
  });

  test('TitleBarSide: por omissão tsActions, ajuda nas duas línguas, código gerado igual sem ela', () {
    expect(radMeta['TIconButton']!.prop('TitleBarSide')!.def, 'tsActions');
    expect(propHelp('TIconButton', 'TitleBarSide', lang: 'pt'), contains('leading'));
    expect(propHelp('TIconButton', 'TitleBarSide', lang: 'en'), contains('leading'));
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TIconButton', name: 'IconButton1')..props.addAll({'InTitleBar': true, ...props});
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(plain, isNot(contains('titleBarSide')));
    expect(generateFormBase(form({'TitleBarSide': 'tsActions'})), plain);
    expect(generateFormBase(form({'TitleBarSide': 'tsLeading'})), contains('..titleBarSide = TTitleBarSide.tsLeading'));
  });

  test('código gerado: sem a propriedade fica igual; com ela, uma linha', () {
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TIconButton', name: 'IconButton1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(generateFormBase(form({'InTitleBar': false})), plain);
    expect(generateFormBase(form({'InTitleBar': true})), contains('..inTitleBar = true'));
  });

  test('metadados e ajuda', () {
    expect(radMeta['TIconButton']!.prop('InTitleBar')!.def, false);
    expect(propHelp('TIconButton', 'InTitleBar', lang: 'pt'), contains('barra'));
    expect(propHelp('TIconButton', 'InTitleBar', lang: 'en'), contains('bar'));
  });
}
