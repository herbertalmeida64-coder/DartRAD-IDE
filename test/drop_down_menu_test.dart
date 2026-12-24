// Menu no clique de um botão: DropDownMenu no TButton e no TIconButton, popupAt(controlo),
// Icon no TMenuItem (menu de contexto e TMainMenu) e o click da automação num item de um
// menu aberto.
import 'dart:convert';
import 'dart:typed_data';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

({TForm form, TPopupMenu menu, TButton button, TIconButton iconButton, List<String> log}) _form() {
  final f = TForm()
    ..name = 'Form1'
    ..caption = 'Teste'
    ..width = 600
    ..height = 400;
  final log = <String>[];
  final menu = f.add(TPopupMenu()..name = 'PopupMenu1');
  menu.add(
    TMenuItem()
      ..name = 'miEditar'
      ..caption = 'Editar'
      ..icon = Icons.edit
      ..onClick = (_) => log.add('Editar'),
  );
  menu.add(
    TMenuItem()
      ..name = 'miApagar'
      ..caption = 'Apagar'
      ..onClick = (_) => log.add('Apagar'),
  );
  final b = f.add(
    TButton()
      ..name = 'Button1'
      ..caption = 'Mais'
      ..setBounds(200, 100, 120, 32)
      ..dropDownMenu = menu,
  );
  b.onClick = (_) => log.add('clique');
  final ib = f.add(
    TIconButton()
      ..name = 'IconButton1'
      ..hint = 'Opções'
      ..setBounds(400, 200, 48, 48)
      ..dropDownMenu = menu,
  );
  return (form: f, menu: menu, button: b, iconButton: ib, log: log);
}

Future<void> _show(WidgetTester tester, TForm f) async {
  await tester.pumpWidget(RadApp(title: 'App', form: f));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('TButton com DropDownMenu: o clique corre o OnClick e abre o menu por baixo do botão', (tester) async {
    final x = _form();
    TComponent? popped;
    x.menu.onPopup = (s) => popped = (s as TPopupMenu).popupComponent;
    await _show(tester, x.form);
    expect(find.text('Editar'), findsNothing);

    await tester.tap(find.text('Mais'));
    await tester.pumpAndSettle();
    expect(x.log, ['clique']);
    expect(popped, same(x.button));
    expect(find.text('Editar'), findsOneWidget);

    // Ancorado: o canto de cima à esquerda do menu é o canto de baixo à esquerda do botão.
    final button = tester.getRect(find.byType(ElevatedButton));
    final menuBox = tester.getRect(find.ancestor(of: find.text('Editar'), matching: find.byType(IntrinsicWidth)).first);
    expect(menuBox.left, moreOrLessEquals(button.left, epsilon: 1));
    expect(menuBox.top, moreOrLessEquals(button.bottom, epsilon: 1));

    // O ícone do item desenha-se à esquerda do texto.
    final icon = tester.getCenter(find.byIcon(Icons.edit));
    expect(icon.dx, lessThan(tester.getTopLeft(find.text('Editar')).dx));

    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    expect(x.log, ['clique', 'Editar']);
    expect(find.text('Apagar'), findsNothing);
  });

  testWidgets('TIconButton com DropDownMenu abre o mesmo menu por baixo dele', (tester) async {
    final x = _form();
    await _show(tester, x.form);
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    expect(find.text('Apagar'), findsOneWidget);
    // O menu ancora-se à caixa do componente (48 × 48), que tem o botão ao centro.
    final box = tester.getRect(find.byType(IconButton)).inflate(4);
    final menuBox = tester.getRect(find.ancestor(of: find.text('Editar'), matching: find.byType(IntrinsicWidth)).first);
    expect(menuBox.top, moreOrLessEquals(box.bottom, epsilon: 5));
    // O botão está na metade direita do ecrã: o menu alinha pela direita dele.
    expect(menuBox.right, moreOrLessEquals(box.right, epsilon: 5));
    await tester.tap(find.text('Apagar'));
    await tester.pumpAndSettle();
    expect(x.log, ['Apagar']);
  });

  testWidgets('sem DropDownMenu o botão fica como era; desligado não abre nada', (tester) async {
    final x = _form();
    x.button.dropDownMenu = null;
    await _show(tester, x.form);
    await tester.tap(find.text('Mais'));
    await tester.pumpAndSettle();
    expect(x.log, ['clique']);
    expect(find.text('Editar'), findsNothing);

    x.button
      ..dropDownMenu = x.menu
      ..enabled = false;
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mais'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(x.log, ['clique']);
    expect(find.text('Editar'), findsNothing);
  });

  testWidgets('popupAt(controlo) abre o menu em código, por baixo do controlo', (tester) async {
    final x = _form();
    x.button.dropDownMenu = null;
    await _show(tester, x.form);
    x.menu.popupAt(x.button);
    await tester.pumpAndSettle();
    expect(x.menu.popupComponent, same(x.button));
    final button = tester.getRect(find.byType(ElevatedButton));
    final menuBox = tester.getRect(find.ancestor(of: find.text('Editar'), matching: find.byType(IntrinsicWidth)).first);
    expect(menuBox.top, moreOrLessEquals(button.bottom, epsilon: 1));
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(x.log, isEmpty);
  });

  testWidgets('na metade direita do ecrã o menu alinha pela direita do botão', (tester) async {
    final x = _form();
    x.button.setBounds(460, 100, 120, 32);
    await _show(tester, x.form);
    await tester.tap(find.text('Mais'));
    await tester.pumpAndSettle();
    final button = tester.getRect(find.byType(ElevatedButton));
    final menuBox = tester.getRect(find.ancestor(of: find.text('Editar'), matching: find.byType(IntrinsicWidth)).first);
    expect(button.left, greaterThan(400), reason: 'o botão está na metade direita (ecrã de 800)');
    expect(menuBox.right, moreOrLessEquals(button.right, epsilon: 1));
    expect(menuBox.top, moreOrLessEquals(button.bottom, epsilon: 1));
  });

  testWidgets('TMainMenu: o ícone de um item desenha-se, e os irmãos sem ícone alinham com ele', (tester) async {
    final f = TForm()
      ..name = 'Form1'
      ..width = 600
      ..height = 400;
    final mm = f.add(TMainMenu()..name = 'MainMenu1');
    final file = mm.add(TMenuItem()..caption = 'Ficheiro');
    file.add(
      TMenuItem()
        ..caption = 'Abrir'
        ..icon = Icons.folder_open,
    );
    file.add(TMenuItem()..caption = 'Sair');
    await _show(tester, f);
    await tester.tap(find.text('Ficheiro'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.folder_open), findsOneWidget);
    expect(tester.getTopLeft(find.text('Sair')).dx, tester.getTopLeft(find.text('Abrir')).dx);
  });

  testWidgets('automação: click num item do menu aberto, pelo nome; fechado, falha', (tester) async {
    final x = _form();
    await _show(tester, x.form);
    final lines = <String>[];
    Future<int> drive(List<Object> steps) => RadDrive(
      script: jsonEncode(steps),
      log: lines.add,
      save: (path, png) async {},
      pause: (d) => tester.pump(d),
      capture: () async => Uint8List.fromList([1]),
    ).run();

    expect(
      await drive([
        {'click': 'Button1'},
        {'click': 'miApagar'},
      ]),
      0,
      reason: lines.join('\n'),
    );
    expect(x.log, ['clique', 'Apagar']);

    // Com o menu fechado o item não está no ecrã.
    lines.clear();
    expect(
      await drive([
        {'click': 'miApagar', 'timeout': 0},
      ]),
      isNot(0),
    );
    expect(lines.join('\n'), contains('miApagar'));
  });

  test('metadados, ajuda e código gerado', () {
    for (final t in ['TButton', 'TIconButton']) {
      final p = radMeta[t]!.props.firstWhere((p) => p.key == 'DropDownMenu');
      expect(p.type, PType.component);
      expect(p.enumType, 'TPopupMenu');
      expect(propHelp(t, 'DropDownMenu', lang: 'pt'), isNotEmpty);
      expect(propHelp(t, 'DropDownMenu', lang: 'en'), isNotEmpty);
    }
    expect(radMeta['TMenuItem']!.props.any((p) => p.key == 'Icon' && p.type == PType.icon), isTrue);
    expect(propHelp('TMenuItem', 'Icon', lang: 'pt'), isNotEmpty);

    final root = newFormModel('Form1');
    final menu = CompModel(type: 'TPopupMenu', name: 'PopupMenu1');
    final item = CompModel(type: 'TMenuItem', name: 'MenuItem1')
      ..props['Caption'] = 'Editar'
      ..props['Icon'] = 'edit';
    menu.children.add(item);
    final b = CompModel(type: 'TButton', name: 'Button1')..props['DropDownMenu'] = 'PopupMenu1';
    root.children.addAll([menu, b]);
    final code = generateFormBase(root);
    expect(code, contains('button1.dropDownMenu = popupMenu1;'));
    expect(code, contains('Icons.edit'));
  });
}
