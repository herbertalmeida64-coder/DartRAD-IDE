// O guião --dartrad-drive escolhe itens (m4-importador-1-1-9, achados 3 e 4 da prova do zero):
// {"menu": "ItemAbrir"} escolhe um item do TMainMenu (ou de um TPopupMenu), e
// {"select": {"Lista": "Ana"}} escolhe pelo texto, ou pela posição (0, 1…), num TListView, TListBox,
// TComboBox, TRadioGroup ou TSegmentedButton, com os mesmos eventos que o toque de uma pessoa.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/widgets.dart' show IconData, Size;

import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<String> lines;
  setUp(() => lines = []);

  Future<int> drive(WidgetTester tester, Object steps) => RadDrive(
    script: jsonEncode(steps),
    log: lines.add,
    save: (path, png) async {},
    pause: (d) => tester.pump(d),
    capture: () async => Uint8List.fromList([1]),
  ).run();

  Future<void> show(WidgetTester tester, TForm f) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(RadApp(title: 'App', form: f));
    await tester.pumpAndSettle();
  }

  TForm form() => TForm()
    ..name = 'Form1'
    ..titleBar = false
    ..width = 800
    ..height = 900;

  group('menu', () {
    testWidgets('escolhe um item do menu principal: corre o OnClick', (tester) async {
      final f = form();
      final mm = f.add(TMainMenu()..name = 'MainMenu1');
      final ficheiro = mm.add(TMenuItem()
        ..name = 'MenuFicheiro'
        ..caption = 'Ficheiro');
      final abrir = ficheiro.add(TMenuItem()
        ..name = 'MenuAbrir'
        ..caption = 'Abrir');
      var abertos = 0;
      abrir.onClick = (_) => abertos++;
      await show(tester, f);
      expect(await drive(tester, [{'menu': 'MenuAbrir'}]), 0, reason: lines.join('\n'));
      expect(abertos, 1);
      expect(lines.first, 'ok 1 menu MenuAbrir');
    });

    testWidgets('um item desligado, ou dentro de um desligado, falha e não corre', (tester) async {
      final f = form();
      final mm = f.add(TMainMenu()..name = 'MainMenu1');
      final ficheiro = mm.add(TMenuItem()
        ..name = 'MenuFicheiro'
        ..caption = 'Ficheiro'
        ..enabled = false);
      var n = 0;
      ficheiro.add(TMenuItem()
        ..name = 'MenuAbrir'
        ..caption = 'Abrir'
        ..onClick = (_) => n++);
      await show(tester, f);
      expect(await drive(tester, [{'menu': 'MenuAbrir'}]), 1);
      expect(n, 0);
      expect(lines.join('\n'), contains('desligado'));
    });

    testWidgets('um item escondido falha', (tester) async {
      final f = form();
      final mm = f.add(TMainMenu()..name = 'MainMenu1');
      mm.add(TMenuItem()
        ..name = 'MenuSair'
        ..caption = 'Sair'
        ..visible = false);
      await show(tester, f);
      expect(await drive(tester, [{'menu': 'MenuSair'}]), 1);
      expect(lines.join('\n'), contains('escondido'));
    });

    testWidgets('um item de um TPopupMenu também se escolhe', (tester) async {
      final f = form();
      final pm = f.add(TPopupMenu()..name = 'PopupMenu1');
      var n = 0;
      pm.add(TMenuItem()
        ..name = 'MenuCopiar'
        ..caption = 'Copiar'
        ..onClick = (_) => n++);
      await show(tester, f);
      expect(await drive(tester, [{'menu': 'MenuCopiar'}]), 0, reason: lines.join('\n'));
      expect(n, 1);
    });

    testWidgets('um item com subitens, ou um separador, não se escolhe (abre-se, não se clica)', (tester) async {
      final f = form();
      final mm = f.add(TMainMenu()..name = 'MainMenu1');
      var n = 0;
      final ficheiro = mm.add(TMenuItem()
        ..name = 'MenuFicheiro'
        ..caption = 'Ficheiro'
        ..onClick = (_) => n++);
      ficheiro.add(TMenuItem()
        ..name = 'MenuAbrir'
        ..caption = 'Abrir');
      ficheiro.add(TMenuItem()
        ..name = 'MenuSep'
        ..caption = '-');
      await show(tester, f);
      expect(await drive(tester, [{'menu': 'MenuFicheiro'}]), 1);
      expect(lines.join('\n'), contains('subitens'));
      lines.clear();
      expect(await drive(tester, [{'menu': 'MenuSep'}]), 1);
      expect(lines.join('\n'), contains('separador'));
      expect(n, 0);
    });

    testWidgets('num TPopupMenu, o OnPopup corre antes (e pode desligar o item)', (tester) async {
      final f = form();
      final pm = f.add(TPopupMenu()..name = 'PopupMenu1');
      var n = 0;
      final colar = pm.add(TMenuItem()
        ..name = 'MenuColar'
        ..caption = 'Colar'
        ..onClick = (_) => n++);
      pm.onPopup = (_) => colar.enabled = false;
      await show(tester, f);
      expect(await drive(tester, [{'menu': 'MenuColar'}]), 1);
      expect(n, 0);
      expect(lines.join('\n'), contains('desligado'));
    });

    testWidgets('com uma caixa aberta por cima, o menu e o select falham (como o toque)', (tester) async {
      final f = form();
      final mm = f.add(TMainMenu()..name = 'MainMenu1');
      var n = 0;
      mm.add(TMenuItem()
        ..name = 'MenuSair'
        ..caption = 'Sair'
        ..onClick = (_) => n++);
      final combo = f.add(TComboBox()
        ..name = 'Combo'
        ..setBounds(0, 0, 300, 40));
      combo.items.assign(['Lisboa', 'Porto']);
      await show(tester, f);
      unawaited(showMessage('Olá'));
      await tester.pumpAndSettle();
      expect(await drive(tester, [{'menu': 'MenuSair'}]), 1);
      lines.clear();
      expect(await drive(tester, [{'select': {'Combo': 'Porto'}}]), 1);
      expect(lines.join('\n'), contains('tapado'));
      expect(n, 0);
      expect(combo.itemIndex, -1);
    });

    testWidgets('"menu" num componente que não é item de menu: falha com o motivo', (tester) async {
      final f = form()
        ..add(TButton()
          ..name = 'Button1'
          ..setBounds(10, 10, 100, 32));
      await show(tester, f);
      expect(await drive(tester, [{'menu': 'Button1'}]), 1);
      expect(lines.join('\n'), contains('não é um item de menu'));
    });
  });

  group('select', () {
    testWidgets('TListView: pelo título ou pela posição; corre o OnItemClick', (tester) async {
      final f = form();
      final lista = f.add(TListView()
        ..name = 'Lista'
        ..setBounds(0, 0, 400, 300));
      lista.items = [TListItem(title: 'Ana'), TListItem(title: 'Rui'), TListItem(title: 'Eva')];
      final tocados = <String>[];
      lista.onItemClick = (_) => tocados.add(lista.selectedItem!.title);
      await show(tester, f);
      expect(
        await drive(tester, [
          {'select': {'Lista': 'Rui'}},
          {'select': {'Lista': 2}},
          {'expect': {'Lista.itemIndex': 2}},
        ]),
        0,
        reason: lines.join('\n'),
      );
      expect(tocados, ['Rui', 'Eva']);
    });

    testWidgets('TListView: um item desligado falha', (tester) async {
      final f = form();
      final lista = f.add(TListView()
        ..name = 'Lista'
        ..setBounds(0, 0, 400, 300));
      lista.items = [TListItem(title: 'Ana'), TListItem(title: 'Rui', enabled: false)];
      var n = 0;
      lista.onItemClick = (_) => n++;
      await show(tester, f);
      expect(await drive(tester, [{'select': {'Lista': 'Rui'}}]), 1);
      expect(n, 0);
    });

    testWidgets('TListView sem OnItemClick não reage ao toque: o select falha', (tester) async {
      final f = form();
      final lista = f.add(TListView()
        ..name = 'Lista'
        ..setBounds(0, 0, 400, 300));
      lista.items = [TListItem(title: 'Ana')];
      await show(tester, f);
      expect(await drive(tester, [{'select': {'Lista': 'Ana'}}]), 1);
      expect(lines.join('\n'), contains('OnItemClick'));
    });

    testWidgets('TComboBox: muda o itemIndex e corre o OnChange (só se mudar)', (tester) async {
      final f = form();
      final combo = f.add(TComboBox()
        ..name = 'Combo'
        ..setBounds(0, 0, 300, 40));
      combo.items.assign(['Lisboa', 'Porto', 'Faro']);
      var mudancas = 0;
      combo.onChange = (_) => mudancas++;
      await show(tester, f);
      expect(
        await drive(tester, [
          {'select': {'Combo': 'Porto'}},
          {'select': {'Combo': 'Porto'}},
          {'expect': {'Combo.itemIndex': 1}},
        ]),
        0,
        reason: lines.join('\n'),
      );
      expect(mudancas, 1);
    });

    testWidgets('TRadioGroup e TListBox: escolhem e correm o OnClick', (tester) async {
      final f = form();
      final grupo = f.add(TRadioGroup()
        ..name = 'Grupo'
        ..setBounds(0, 0, 300, 120));
      grupo.items.assign(['Claro', 'Escuro']);
      final caixa = f.add(TListBox()
        ..name = 'Caixa'
        ..setBounds(0, 140, 300, 120));
      caixa.items.assign(['Um', 'Dois', 'Três']);
      final cliques = <String>[];
      grupo.onClick = (_) => cliques.add('grupo ${grupo.itemIndex}');
      caixa.onClick = (_) => cliques.add('caixa ${caixa.itemIndex}');
      await show(tester, f);
      expect(
        await drive(tester, [
          {'select': {'Grupo': 'Escuro', 'Caixa': 'Três'}},
        ]),
        0,
        reason: lines.join('\n'),
      );
      expect(cliques, ['grupo 1', 'caixa 2']);
    });

    testWidgets('TSegmentedButton: escolhe; com MultiSelect liga e desliga', (tester) async {
      final f = form();
      final seg = f.add(TSegmentedButton()
        ..name = 'Seg'
        ..setBounds(0, 0, 400, 40));
      seg.items.assign(['Dia', 'Semana', 'Mês']);
      final multi = f.add(TSegmentedButton()
        ..name = 'Filtros'
        ..multiSelect = true
        ..setBounds(0, 60, 400, 40));
      multi.items.assign(['A', 'B', 'C']);
      var mudancas = 0;
      seg.onChange = (_) => mudancas++;
      await show(tester, f);
      expect(
        await drive(tester, [
          {'select': {'Seg': 'Mês', 'Filtros': 'B'}},
          {'select': {'Filtros': 'C'}},
          {'select': {'Filtros': 'B'}},
          {'expect': {'Seg.itemIndex': 2}},
        ]),
        0,
        reason: lines.join('\n'),
      );
      expect(mudancas, 1);
      expect(multi.selectedItems, ['C']);
    });

    testWidgets('sem diferença de maiúsculas, se só uma opção servir', (tester) async {
      final f = form();
      final combo = f.add(TComboBox()
        ..name = 'Combo'
        ..setBounds(0, 0, 300, 40));
      combo.items.assign(['Lisboa', 'Porto']);
      await show(tester, f);
      expect(await drive(tester, [{'select': {'Combo': 'porto'}}]), 0, reason: lines.join('\n'));
      expect(combo.itemIndex, 1);
    });

    testWidgets('uma opção que não existe falha e diz as que há', (tester) async {
      final f = form();
      final combo = f.add(TComboBox()
        ..name = 'Combo'
        ..setBounds(0, 0, 300, 40));
      combo.items.assign(['Lisboa', 'Porto']);
      await show(tester, f);
      expect(await drive(tester, [{'select': {'Combo': 'Braga'}}]), 1);
      expect(lines.join('\n'), allOf(contains('Braga'), contains('Lisboa'), contains('Porto')));
      lines.clear();
      expect(await drive(tester, [{'select': {'Combo': 5}}]), 1);
      expect(lines.join('\n'), contains('5'));
    });

    testWidgets('desligado, ou num componente sem itens, falha', (tester) async {
      final f = form();
      final combo = f.add(TComboBox()
        ..name = 'Combo'
        ..enabled = false
        ..setBounds(0, 0, 300, 40));
      combo.items.assign(['Lisboa']);
      f.add(TButton()
        ..name = 'Button1'
        ..setBounds(0, 60, 100, 32));
      await show(tester, f);
      expect(await drive(tester, [{'select': {'Combo': 'Lisboa'}}]), 1);
      expect(lines.join('\n'), contains('desligado'));
      lines.clear();
      expect(await drive(tester, [{'select': {'Button1': 0}}]), 1);
      expect(lines.join('\n'), contains('não tem itens'));
    });
  });

  testWidgets('o toque num TChip mais estreito do que a caixa chega ao chip todo (com ícone)', (tester) async {
    final f = form();
    final chip = f.add(TChip()
      ..name = 'Chip'
      ..caption = 'Ok'
      ..icon = const IconData(0xe5ca, fontFamily: 'MaterialIcons')
      ..kind = TChipKind.ckAction
      ..setBounds(0, 0, 400, 40));
    var cliques = 0;
    chip.onClick = (_) => cliques++;
    await show(tester, f);
    expect(await drive(tester, [{'click': 'Chip'}]), 0, reason: lines.join('\n'));
    expect(cliques, 1);
  });

  test('o guião recusa um select ou um menu mal escritos, antes de correr', () async {
    for (final mau in [
      [{'select': 'Combo'}],
      [{'select': {'Combo': true}}],
      [{'select': {'Combo': -1}}],
      [{'select': {'Combo': ''}}],
      [{'menu': ''}],
      [{'menu': 3}],
    ]) {
      final log = <String>[];
      final r = await RadDrive(script: jsonEncode(mau), log: log.add, save: (_, _) async {}).run();
      expect(r, 2, reason: '$mau');
      expect(log.single, startsWith('INVALIDO'));
    }
  });
}
