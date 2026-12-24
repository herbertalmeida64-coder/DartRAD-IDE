// TPopupMenu: o menu de contexto dos controlos (clique direito ou toque longo), o editor
// de menus do IDE aproveitado para ele e a ligação PopupMenu no código gerado.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

StudioController _ctl() {
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1');
  ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
  return ctl;
}

Future<void> _pump(WidgetTester tester, StudioController ctl) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: ideTheme(),
      home: StudioPage(ctl: ctl),
    ),
  );
  await tester.pumpAndSettle();
}

Future<CompModel> _place(WidgetTester tester, StudioController ctl, String type, Offset at) async {
  ctl.setTool(type);
  await tester.tapAt(tester.getTopLeft(find.byType(RadLayout).first) + at);
  await tester.pumpAndSettle();
  return ctl.selected!;
}

/// Um formulário com um botão e um painel ligados ao mesmo menu de contexto.
({TForm form, TPopupMenu menu, TButton button, List<String> log}) _form() {
  final f = TForm()..caption = 'Teste';
  final log = <String>[];
  final menu = f.add(TPopupMenu()..name = 'PopupMenu1');
  void item(TContainer parent, String caption, {bool enabled = true, String shortCut = ''}) {
    parent.add(
      TMenuItem()
        ..caption = caption
        ..enabled = enabled
        ..shortCut = shortCut
        ..onClick = (s) => log.add((s as TMenuItem).caption),
    );
  }

  item(menu, '&Copiar', shortCut: 'Ctrl+K');
  item(menu, '-');
  item(menu, 'Desligado', enabled: false);
  final mais = menu.add(TMenuItem()..caption = 'Mais');
  item(mais, 'Dentro');
  menu.add(
    TMenuItem()
      ..caption = 'Escondido'
      ..visible = false,
  );
  final b = f.add(
    TButton()
      ..caption = 'Botão'
      ..setBounds(16, 16, 120, 32)
      ..popupMenu = menu,
  );
  b.onClick = (_) => log.add('clique');
  return (form: f, menu: menu, button: b, log: log);
}

Future<void> _rightClick(WidgetTester tester, Finder target) async {
  final g = await tester.startGesture(
    tester.getCenter(target),
    kind: PointerDeviceKind.mouse,
    buttons: kSecondaryMouseButton,
  );
  await g.up();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('clique direito abre o menu; escolher um item corre o OnClick', (tester) async {
    final x = _form();
    TComponent? popped;
    x.menu.onPopup = (s) => popped = (s as TPopupMenu).popupComponent;
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: radNavigatorKey,
        home: TFormView(form: x.form),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Copiar'), findsNothing);

    await _rightClick(tester, find.text('Botão'));
    expect(popped, same(x.button));
    expect(find.text('Copiar'), findsOneWidget);
    expect(find.text('Ctrl+K'), findsOneWidget);
    expect(find.text('Escondido'), findsNothing);
    expect(find.byType(PopupMenuDivider), findsOneWidget);

    // Um item desligado não fecha o menu nem corre nada.
    await tester.tap(find.text('Desligado'));
    await tester.pumpAndSettle();
    expect(x.log, isEmpty);
    expect(find.text('Copiar'), findsOneWidget);

    await tester.tap(find.text('Copiar'));
    await tester.pumpAndSettle();
    expect(x.log, ['&Copiar']);
    expect(find.text('Copiar'), findsNothing);

    // O clique normal continua a ser do botão.
    await tester.tap(find.text('Botão'));
    await tester.pumpAndSettle();
    expect(x.log, ['&Copiar', 'clique']);
  });

  testWidgets('toque longo abre o menu; um submenu abre os itens de dentro', (tester) async {
    final x = _form();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: radNavigatorKey,
        home: TFormView(form: x.form),
      ),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Botão'));
    await tester.pumpAndSettle();
    expect(find.text('Mais'), findsOneWidget);
    expect(x.log, isEmpty, reason: 'o toque longo não conta como clique');

    await tester.tap(find.text('Mais'));
    await tester.pumpAndSettle();
    expect(find.text('Dentro'), findsOneWidget);
    await tester.tap(find.text('Dentro'));
    await tester.pumpAndSettle();
    expect(x.log, ['Dentro']);
  });

  testWidgets('atalhos dos itens e popup(x, y) em código', (tester) async {
    final x = _form();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: radNavigatorKey,
        home: TFormView(form: x.form),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(x.log, ['&Copiar']);

    x.menu.popup(200, 150);
    await tester.pumpAndSettle();
    expect(find.text('Copiar'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5)); // fora: fecha sem escolher
    await tester.pumpAndSettle();
    expect(find.text('Copiar'), findsNothing);
    expect(x.log, ['&Copiar']);
  });

  testWidgets('sem PopupMenu, ou com o controlo desligado, o clique direito não faz nada', (tester) async {
    final x = _form();
    x.button.enabled = false;
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: radNavigatorKey,
        home: TFormView(form: x.form),
      ),
    );
    await tester.pumpAndSettle();
    await _rightClick(tester, find.text('Botão'));
    expect(find.text('Copiar'), findsNothing);
    x.button
      ..enabled = true
      ..popupMenu = null;
    await tester.pumpAndSettle();
    await _rightClick(tester, find.text('Botão'));
    expect(find.text('Copiar'), findsNothing);
  });

  test('metadados: TPopupMenu na paleta e PopupMenu em todos os controlos visuais', () {
    final m = radMeta['TPopupMenu']!;
    expect(m.page, 'Standard');
    expect(m.nonVisual, isTrue);
    expect(m.events, ['OnPopup']);
    expect(isMenuType('TPopupMenu'), isTrue);
    expect(isMenuType('TMainMenu'), isTrue);
    expect(isMenuType('TMenuItem'), isFalse);
    for (final c in radComponents.where((c) => !c.nonVisual && c.prop('Visible') != null && c.prop('Hint') != null)) {
      final p = c.prop('PopupMenu');
      expect(p, isNotNull, reason: '${c.type} sem PopupMenu');
      expect(p!.type, PType.component);
      expect(p.enumType, 'TPopupMenu');
    }
  });

  testWidgets('IDE: editor de menus no TPopupMenu, ligação no código gerado, mudar o nome', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);
    final menu = await _place(tester, ctl, 'TPopupMenu', const Offset(300, 200));
    expect(menu.type, 'TPopupMenu');
    expect(menu.name, 'PopupMenu1');
    final button = await _place(tester, ctl, 'TButton', const Offset(16, 16));

    expect(
      ctl.setMenuItems(menu, [
        MenuRow(caption: '&Copiar', name: 'MnuCopiar', shortCut: 'Ctrl+K'),
        MenuRow(caption: 'Mais', name: 'MnuMais'),
        MenuRow(caption: 'Dentro', name: 'MnuDentro', depth: 1),
      ]),
      isNull,
    );
    await tester.pumpAndSettle();
    expect(menu.children.map((c) => c.name), ['MnuCopiar', 'MnuMais']);
    // Não é um menu principal: o formulário não ganha barra de menus.
    expect(find.byType(RadMenuBar), findsNothing);

    ctl.setProp(button, button.meta.prop('PopupMenu')!, 'PopupMenu1');
    await tester.pumpAndSettle();
    var code = generateFormBase(ctl.active!.root);
    expect(code, contains('popupMenu1 = TPopupMenu()'));
    expect(code, contains('popupMenu1.add(mnuCopiar);'));
    expect(code, contains('mnuMais.add(mnuDentro);'));
    expect(code, contains('button1.popupMenu = popupMenu1;'));

    // O duplo clique no ícone abre o editor de menus (como no TMainMenu).
    final at = tester.getTopLeft(find.byType(RadLayout).first) + const Offset(300 + 16, 200 + 16);
    await tester.tapAt(at);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(at);
    await tester.pumpAndSettle();
    expect(find.textContaining('MnuDentro'), findsWidgets);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(ctl.rename(menu, 'MenuContexto'), isNull);
    code = generateFormBase(ctl.active!.root);
    expect(code, contains('button1.popupMenu = menuContexto;'));
  });
}
