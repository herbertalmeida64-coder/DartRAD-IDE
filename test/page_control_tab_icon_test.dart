import 'dart:convert';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('o formulário antigo conserva os bytes e só gera a posição e o tamanho escolhidos', () {
    final antigo = const JsonEncoder.withIndent('  ').convert({
      'format': 'dartrad-form/1',
      'form': {
        'type': 'TForm',
        'name': 'Form1',
        'children': [
          {
            'type': 'TPageControl',
            'name': 'Abas',
            'children': [
              {'type': 'TTabSheet', 'name': 'Livros', 'props': {'Caption': 'Livros', 'Icon': 'list'}},
            ],
          },
        ],
      },
    });
    final form = decodeForm(antigo);
    expect(encodeForm(form), antigo);
    final codigo = generateFormBase(form);
    expect(codigo, isNot(contains('..tabIconPosition')));
    expect(codigo, isNot(contains('..iconSize')));
    final abas = form.children.single;
    final pagina = abas.children.single;
    abas.props['TabIconPosition'] = 'tipLeft';
    pagina.props['IconSize'] = 0;
    expect(generateFormBase(form), codigo);
    abas.props['TabIconPosition'] = 'tipTop';
    pagina.props['IconSize'] = 16;
    final comIcone = generateFormBase(form);
    expect(comIcone, contains('..tabIconPosition = TTabIconPosition.tipTop'));
    expect(comIcone, contains('..iconSize = 16'));
  });

  testWidgets('FormRoutedTabs coloca o ícone sobre o texto na faixa de 72 px', (tester) async {
    final pc = TPageControl()
      ..tabsFill = true
      ..tabsOnly = true
      ..tabIconPosition = TTabIconPosition.tipTop;
    for (final (nome, icone) in [('Início', Icons.home), ('Busca', Icons.search), ('Perfil', Icons.person)]) {
      pc.add(TTabSheet()..caption = nome..icon = icone);
    }
    await tester.pumpWidget(MaterialApp(home: Material(child: Builder(builder: pc.build))));
    for (final pagina in pc.pages) {
      final icone = tester.getRect(find.byIcon(pagina.icon!));
      final texto = tester.getRect(find.text(pagina.caption));
      expect(icone.size, const Size.square(24));
      expect(icone.center.dx, closeTo(texto.center.dx, 1));
      expect(texto.top - icone.bottom, closeTo(10, 0.1));
      final toque = find.ancestor(of: find.byIcon(pagina.icon!), matching: find.byType(GestureDetector)).first;
      expect(tester.getSize(toque).height, 72);
    }
  });

  testWidgets('uma aba antiga conserva o ícone à esquerda e a medida escolhida tem precedência', (tester) async {
    final pc = TPageControl()..tabsFill = true;
    pc.add(TTabSheet()..caption = 'Antiga'..icon = Icons.home);
    pc.add(TTabSheet()..caption = 'Outra'..icon = Icons.person..iconSize = 16);
    await tester.pumpWidget(MaterialApp(home: Material(child: Builder(builder: pc.build))));
    expect(tester.getSize(find.byIcon(Icons.home)), const Size.square(18));
    expect(tester.getRect(find.byIcon(Icons.home)).right, lessThan(tester.getRect(find.text('Antiga')).left));
    expect(tester.getSize(find.byIcon(Icons.person)), const Size.square(16));
    final prop = metaOf('TPageControl').prop('TabIconPosition')!;
    expect(jsonToRuntime(prop, prop.def), TTabIconPosition.tipLeft);
    expect(jsonToRuntime(prop, 'tipTop'), TTabIconPosition.tipTop);
  });

  test('o IconSize da aba tem teto de 128 (um valor enorme ou Infinity não estraga o layout)', () {
    final aba = TTabSheet();
    expect(aba.iconSize, 0);
    for (final (dado, esperado) in [
      (16.0, 16.0),
      (128.0, 128.0),
      (129.0, 128.0),
      (1e9, 128.0),
      (double.infinity, 128.0),
      (-5.0, 0.0),
      (double.negativeInfinity, 0.0),
      (double.nan, 0.0),
    ]) {
      aba.iconSize = dado;
      expect(aba.iconSize, esperado, reason: '$dado');
    }
  });

  testWidgets('um IconSize enorme desenha o ícone da aba com 128, no máximo', (tester) async {
    final abas = TPageControl()
      ..width = 360
      ..height = 240;
    final aba = abas.add(TTabSheet()
      ..caption = 'Livros'
      ..icon = Icons.list
      ..iconSize = double.infinity);
    aba.add(TLabel()..caption = 'Conteúdo');
    await tester.pumpWidget(MaterialApp(home: Material(child: Builder(builder: abas.build))));
    await tester.pump();
    expect(tester.takeException(), isNull);
    final tamanhos = [for (final i in tester.widgetList<Icon>(find.byIcon(Icons.list))) i.size];
    expect(tamanhos, isNotEmpty);
    expect(tamanhos, everyElement(lessThanOrEqualTo(128.0)));
  });
}
