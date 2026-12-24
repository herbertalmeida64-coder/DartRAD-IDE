// m5-ide-1-3-21. O mesmo destino serve na barra antiga e na faixa lateral.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('faixa expandida, indicador, escolha, destinos ocultos e modo compacto', (tester) async {
    final form = TForm()..titleBar = false;
    final rail = form.add(createRuntime('TNavigationRail') as TNavigationBar)
      ..align = TAlign.alLeft
      ..width = 256
      ..railLabels = true
      ..setProperty('extended', true)
      ..setProperty('indicatorColor', Colors.orange);
    final calls = <String>[];
    rail.add(TNavItem()..caption = 'Início'..icon = Icons.home);
    rail.add(TNavItem()..caption = 'Oculto'..visible = false);
    final item = rail.add(TNavItem()
      ..caption = 'Agenda'
      ..icon = Icons.star_outline
      ..selectedIcon = Icons.star
      ..badge = '2'
      ..onClick = (_) => calls.add('item'));
    rail.onChange = (_) => calls.add('destino ${rail.itemIndex}');
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    await tester.pumpAndSettle();
    NavigationRail widget() => tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(widget().extended, isTrue);
    expect(widget().labelType, NavigationRailLabelType.none);
    expect(widget().useIndicator, isTrue);
    expect(widget().indicatorColor, Colors.orange);
    expect(widget().destinations, hasLength(2));
    await tester.tap(find.text('Agenda'));
    await tester.pumpAndSettle();
    expect(calls, ['item', 'destino 1']);
    expect(widget().selectedIndex, 1);
    expect(find.byIcon(Icons.star), findsOneWidget);
    rail
      ..setProperty('extended', false)
      ..setProperty('useIndicator', false);
    await tester.pumpAndSettle();
    expect(widget().labelType, NavigationRailLabelType.all);
    expect(widget().useIndicator, isFalse);
    item.visible = false;
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('paleta e editor criam três destinos e deixam acrescentar outro', () {
    expect(metaOf('TNavigationRail').page, 'Layout');
    expect(radIcons['TNavigationRail'], isNotNull);
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    addTearDown(ctl.dispose);
    final root = newFormModel('Form1');
    ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'),
        [(root: root, code: initialUserUnit('Form1'))]);
    final rail = ctl.addComponent('TNavigationRail', ctl.active!.root, Offset.zero)!;
    expect(rail.children.map((c) => c.type), ['TNavItem', 'TNavItem', 'TNavItem']);
    ctl.addNavItem(rail);
    expect(rail.children, hasLength(4));
    expect(ctl.addComponent('TNavItem', ctl.active!.root, Offset.zero), isNull);
  });

  test('o exemplo gera a faixa e o nbRail antigo mantém os bytes e o tipo', () {
    final example = decodeForm(File('Docs/exemplos/FormRail.rform').readAsStringSync());
    final code = generateFormBase(example);
    expect(code, contains('TNavigationRail()'));
    expect(code, contains('..extended = true'));
    expect(code, contains('..indicatorColor = clPrimaryContainer'));
    expect(code, contains('TNavItem()'));
    final form = newFormModel('Form1');
    form.children.add(CompModel(type: 'TNavigationBar', name: 'Bar1', props: {'Style': 'nbRail'})..parent = form);
    final bytes = encodeForm(form);
    final copy = decodeForm(bytes);
    expect(encodeForm(copy), bytes);
    expect(generateFormBase(copy), contains('..style = TNavBarStyle.nbRail'));
    for (final lang in ['pt', 'en']) {
      final page = referenceMarkdown('TNavigationRail', lang: lang)!;
      for (final key in ['Extended', 'RailLabels', 'UseIndicator', 'IndicatorColor', 'OnChange']) {
        expect(page, contains(key));
      }
    }
  });
}
