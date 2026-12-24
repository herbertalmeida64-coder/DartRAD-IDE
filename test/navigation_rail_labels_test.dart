// Extensão da TNavigationRail, decisão de 16/12. O ficheiro antigo só muda
// de representação quando se edita o modo de apresentação das etiquetas.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TNavigationRail _rail(TForm form) {
  final rail = form.add(TNavigationRail()..align = TAlign.alLeft);
  rail.add(TNavItem()..caption = 'A'..icon = Icons.home);
  rail.add(TNavItem()..caption = 'B'..icon = Icons.bookmark_border..selectedIcon = Icons.book);
  return rail;
}

void _apply(TNavigationRail rail, String key, String value) =>
    FormDoc.applyToMirror(rail, metaOf('TNavigationRail').prop(key)!, value);

void main() {
  for (final (name, label) in [
    ('rlNone', NavigationRailLabelType.none),
    ('rlSelected', NavigationRailLabelType.selected),
    ('rlAll', NavigationRailLabelType.all),
  ]) {
    testWidgets('a faixa recupera $name depois de expandir e recolher', (tester) async {
      final form = TForm()..titleBar = false;
      final rail = _rail(form);
      _apply(rail, 'LabelType', name);
      await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
      NavigationRail widget() => tester.widget<NavigationRail>(find.byType(NavigationRail));
      expect(widget().labelType, label);
      rail.extended = true;
      await tester.pumpAndSettle();
      expect(widget().labelType, NavigationRailLabelType.none);
      rail.extended = false;
      await tester.pumpAndSettle();
      expect(widget().labelType, label);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Top, Center e Bottom alinham os destinos como no Flutter', (tester) async {
    final form = TForm()..titleBar = false;
    final rail = _rail(form);
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    NavigationRail widget() => tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(widget().groupAlignment, -1.0);
    final positions = <double>[];
    for (final (name, value) in [('gaTop', -1.0), ('gaCenter', 0.0), ('gaBottom', 1.0)]) {
      _apply(rail, 'GroupAlignment', name);
      await tester.pumpAndSettle();
      expect(widget().groupAlignment, value);
      positions.add(tester.getCenter(find.byIcon(Icons.home)).dy);
    }
    expect(positions[0], lessThan(positions[1]));
    expect(positions[1], lessThan(positions[2]));
  });

  testWidgets('o ponto e o texto acompanham os dois ícones sem truncar o valor guardado', (tester) async {
    final form = TForm()..titleBar = false;
    final rail = _rail(form);
    final item = rail.items.last;
    item.setProperty('badgeDot', true);
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    Badge badge() => tester.widget<Badge>(find.byType(Badge));
    expect(badge().label, isNull);
    await tester.tap(find.byIcon(Icons.bookmark_border));
    await tester.pumpAndSettle();
    expect(rail.itemIndex, 1);
    expect(find.byIcon(Icons.book), findsOneWidget);
    expect(badge().label, isNull);
    item.setProperty('badgeDot', false);
    for (final (raw, shown) in [('4', '4'), ('999', '999'), ('1000', '999+'), ('novo', 'novo')]) {
      item.badge = raw;
      await tester.pumpAndSettle();
      expect((badge().label as Text).data, shown);
      expect(item.badge, raw);
    }
    item.badge = '';
    await tester.pumpAndSettle();
    expect(find.byType(Badge), findsNothing);
  });

  test('a API anterior continua a definir o modo das etiquetas', () {
    final rail = TNavigationRail()..railLabels = true;
    expect(rail.labelType, TRailLabelType.rlAll);
    rail.setProperty('railLabels', false);
    expect(rail.labelType, TRailLabelType.rlNone);
    rail.setProperty('railLabels', true);
    expect(rail.railLabels, isTrue);
    rail.railLabels = false;
    expect(rail.labelType, TRailLabelType.rlNone);
  });

  for (final old in [true, false]) {
    test('RailLabels=$old conserva os bytes, o espelho e a edição de LabelType', () {
      final root = newFormModel('Form1');
      root.children.add(CompModel(type: 'TNavigationRail', name: 'Rail1', props: {'RailLabels': old})..parent = root);
      final bytes = encodeForm(root);
      final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
      addTearDown(ctl.dispose);
      ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'),
          [(root: decodeForm(bytes), code: initialUserUnit('Form1'))]);
      final doc = ctl.active!;
      final model = doc.root.children.single;
      final rail = doc.mirror[model] as TNavigationRail;
      expect(model.prop('LabelType'), old ? 'rlAll' : 'rlNone');
      expect(rail.railLabels, old);
      expect(encodeForm(doc.root), bytes);
      expect(generateFormBase(doc.root).contains('..railLabels = true'), old);
      expect(model.meta.prop('RailLabels'), isNull);
      final label = model.meta.prop('LabelType')!;
      ctl.setProp(model, label, 'rlSelected');
      expect(model.props.containsKey('RailLabels'), isFalse);
      expect(generateFormBase(doc.root), contains('..labelType = TRailLabelType.rlSelected'));
      ctl.setProp(model, label, null);
      expect(model.prop('LabelType'), 'rlNone');
      expect(rail.railLabels, isFalse);
    });
  }

  test('o formulário, o código e a Ajuda descrevem os novos modos e o ponto', () {
    final root = newFormModel('Form1');
    final rail = CompModel(type: 'TNavigationRail', name: 'Rail1', props: {
      'LabelType': 'rlAll', 'GroupAlignment': 'gaBottom',
    })..parent = root;
    root.children.add(rail);
    rail.children.add(CompModel(type: 'TNavItem', name: 'Item1', props: {'BadgeDot': true})..parent = rail);
    final code = generateFormBase(decodeForm(encodeForm(root)));
    expect(code, contains('..labelType = TRailLabelType.rlAll'));
    expect(code, contains('..groupAlignment = TRailGroupAlignment.gaBottom'));
    expect(code, contains('..badgeDot = true'));
    for (final lang in ['pt', 'en']) {
      final page = referenceMarkdown('TNavigationRail', lang: lang)!;
      expect(page, contains('rlSelected'));
      expect(page, contains('gaBottom'));
      expect(page, contains('RailLabels'));
      expect(referenceMarkdown('TNavItem', lang: lang), contains('BadgeDot'));
    }
  });
}
