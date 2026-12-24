// navigation_rail.0.dart pede elevation: 0. Sem esse argumento o próprio
// FloatingActionButton continua a escolher a elevação que o tema lhe dá.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('o FAB da faixa mantém a elevação zero ao expandir e recolher', (tester) async {
    final form = TForm()..titleBar = false;
    final rail = form.add(TNavigationRail()..align = TAlign.alLeft);
    rail.add(TNavItem()..caption = 'A'..icon = Icons.home);
    rail.add(TNavItem()..caption = 'B'..icon = Icons.book);
    final button = form.add(TButton()
      ..style = TButtonStyle.bsFab
      ..icon = Icons.add
      ..caption = 'Criar'
      ..setProperty('elevation', 0));
    rail.leading = button;
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    for (final expanded in [false, true, false]) {
      rail.extended = expanded;
      await tester.pumpAndSettle();
      final fab = tester.widget<FloatingActionButton>(find.byType(FloatingActionButton));
      expect(fab.isExtended, expanded);
      expect(fab.elevation, 0);
    }
  });

  for (final style in [TButtonStyle.bsFab, TButtonStyle.bsFabSmall, TButtonStyle.bsFabLarge]) {
    testWidgets('$style distingue o tema de uma elevação explícita', (tester) async {
      final form = TForm()..titleBar = false;
      final button = form.add(TButton()
        ..style = style
        ..icon = Icons.add
        ..setBounds(0, 0, 120, 120));
      await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
      double? elevation() => tester.widget<FloatingActionButton>(find.byType(FloatingActionButton)).elevation;
      expect(elevation(), isNull);
      expect(button.elevation, -1);
      button.elevation = 3.5;
      await tester.pumpAndSettle();
      expect(elevation(), 3.5);
      for (final value in [0, 2.5, -1, double.nan, double.infinity]) {
        button.setProperty('elevation', value);
        await tester.pumpAndSettle();
        expect(elevation(), value.isFinite && value >= 0 ? value : null);
      }
      expect(tester.takeException(), isNull);
    });
  }

  test('o formulário antigo não ganha uma elevação e o zero explícito chega ao Dart', () {
    final root = newFormModel('Form1');
    final button = CompModel(type: 'TButton', name: 'Fab1', props: {'Style': 'bsFab'})..parent = root;
    root.children.add(button);
    final old = encodeForm(root);
    expect(encodeForm(decodeForm(old)), old);
    expect(generateFormBase(decodeForm(old)), isNot(contains('..elevation = ')));
    expect(metaOf('TButton').prop('Elevation')?.def, -1);
    button.props['Elevation'] = 0;
    final copy = decodeForm(encodeForm(root));
    expect(copy.children.single.prop('Elevation'), 0);
    expect(generateFormBase(copy), contains('..elevation = 0'));
    button.props['Elevation'] = -1.0;
    expect(encodeForm(root), old);
    expect(generateFormBase(root), isNot(contains('..elevation = ')));
    expect(button.props['Elevation'], -1.0);
  });

  test('a Ajuda dos dois idiomas explica a elevação do FAB', () {
    for (final lang in ['pt', 'en']) {
      final page = referenceMarkdown('TButton', lang: lang)!;
      final row = page.split('\n').singleWhere((line) => line.startsWith('| Elevation |'));
      expect(row, contains('bsFab'));
      expect(row, contains('-1'));
      expect(row, contains('0'));
    }
  });
}
