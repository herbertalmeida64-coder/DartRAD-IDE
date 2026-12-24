// m5-ide-1-3-21. Leading e Trailing ligam controlos do próprio formulário.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TNavigationRail _rail(TForm f) {
  final rail = f.add(TNavigationRail()..align = TAlign.alLeft);
  rail.add(TNavItem()..caption = 'Início'..icon = Icons.home);
  rail.add(TNavItem()..caption = 'Agenda'..icon = Icons.calendar_today);
  return rail;
}

void main() {
  testWidgets('a linha dos destinos cabe ao recolher mesmo sem botão flutuante', (tester) async {
    final f = TForm()..titleBar = false;
    final rail = _rail(f)..extended = true;
    final bar = find.byType(NavigationRail);
    await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
    await tester.pumpAndSettle();
    expect(tester.getSize(bar).width, 256);
    rail.extended = false;
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(tester.getSize(bar).width, 80);
    await tester.pump(const Duration(milliseconds: 75));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getCenter(find.byIcon(Icons.home)).dx, closeTo(tester.getCenter(bar).dx, 0.1));
    await tester.tap(find.byIcon(Icons.calendar_today));
    await tester.pumpAndSettle();
    expect(rail.itemIndex, 1);
  });

  testWidgets('o FAB muda com a faixa, preserva a legenda e recebe o toque uma só vez', (tester) async {
    final f = TForm()..titleBar = false;
    final rail = _rail(f);
    final fab = f.add(TButton()
      ..style = TButtonStyle.bsFab
      ..icon = Icons.add
      ..caption = 'Criar');
    var clicks = 0;
    fab.onClick = (_) {
      clicks++;
      rail.extended = !rail.extended;
    };
    final foot = f.add(TLabel()..caption = 'Fim'..width = 56);
    rail
      ..leading = fab
      ..trailing = foot;
    await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
    await tester.pumpAndSettle();
    final bar = find.byType(NavigationRail);
    expect(tester.widget<NavigationRail>(bar).leading, isNotNull);
    expect(tester.widget<NavigationRail>(bar).trailing, isNotNull);
    expect(tester.getSize(bar).width, 80);
    expect(find.text('Fim'), findsOneWidget);
    expect(tester.getCenter(find.text('Fim')).dy, greaterThan(tester.getCenter(find.byIcon(Icons.home)).dy));
    expect(tester.getCenter(find.byIcon(Icons.add)).dy, lessThan(tester.getCenter(find.byIcon(Icons.home)).dy));
    expect(find.text('Criar'), findsNothing);
    expect(fab.caption, 'Criar');
    for (final expanded in [true, false]) {
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 75));
      expect(find.byType(FloatingActionButton), findsNWidgets(2));
      expect(find.ancestor(of: find.text('Criar'), matching: find.byType(AnimatedSwitcher)), findsWidgets);
      await tester.pumpAndSettle();
      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(tester.getSize(bar).width, expanded ? 256 : 80);
      expect(find.text('Criar'), expanded ? findsOneWidget : findsNothing);
      expect(fab.caption, 'Criar');
    }
    expect(clicks, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('uma referência muda de sítio e volta ao proprietário ao limpar', (tester) async {
    final f = TForm()..titleBar = false;
    final rail = _rail(f)..width = 192;
    final parent = f.add(TPanel()..align = TAlign.alClient);
    final child = parent.add(TLabel()..caption = 'Estado');
    await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
    await tester.pumpAndSettle();
    final inside = find.descendant(of: find.byType(NavigationRail), matching: find.text('Estado'));
    rail.setProperty('trailing', child);
    await tester.pumpAndSettle();
    expect(inside, findsOneWidget);
    expect(find.text('Estado'), findsOneWidget);
    expect(child.parent, same(parent));
    child.visible = false;
    await tester.pumpAndSettle();
    expect(find.text('Estado'), findsNothing);
    child.visible = true;
    rail.setProperty('trailing', null);
    await tester.pumpAndSettle();
    expect(inside, findsNothing);
    expect(find.text('Estado'), findsOneWidget);
    expect(rail.width, 192);
    rail.leading = child;
    await tester.pumpAndSettle();
    expect(inside, findsOneWidget);
    f.remove(rail);
    await tester.pumpAndSettle();
    expect(find.text('Estado'), findsOneWidget);
    expect(rail.leading, isNull);
  });

  test('inspetor, espelho, código gerado e Ajuda nos dois idiomas', () {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    addTearDown(ctl.dispose);
    ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'),
        [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
    final doc = ctl.active!;
    final rail = ctl.addComponent('TNavigationRail', doc.root, Offset.zero)!;
    final button = ctl.addComponent('TButton', doc.root, Offset.zero)!;
    final label = ctl.addComponent('TLabel', doc.root, Offset.zero)!;
    for (final entry in {'Leading': button, 'Trailing': label}.entries) {
      final pd = rail.meta.prop(entry.key)!;
      expect(pd.type, PType.component);
      expect(pd.enumType, 'TControl');
      expect(compIsA(entry.value.type, pd.enumType!), isTrue);
      expect(compIsA('TTimer', pd.enumType!), isFalse);
      expect(compIsA('TNavItem', pd.enumType!), isFalse);
      ctl.setProp(rail, pd, entry.value.name);
      final code = generateFormBase(decodeForm(encodeForm(doc.root)));
      expect(code, contains('${fieldName(rail.name)}.${pd.dart} = ${fieldName(entry.value.name)};'));
      for (final lang in ['pt', 'en']) {
        expect(referenceMarkdown(rail.type, lang: lang), contains(entry.key));
      }
    }
    for (final rebuild in [false, true]) {
      if (rebuild) doc.rebuildMirror();
      final rt = doc.mirror[rail] as TNavigationRail;
      expect(rt.leading, same(doc.mirror[button]));
      expect(rt.trailing, same(doc.mirror[label]));
    }
  });

  test('a faixa recusa referências fora do formulário, a si própria e ao seu contentor', () {
    final f = TForm();
    final parent = f.add(TPanel());
    final rail = parent.add(TNavigationRail());
    for (final invalid in [rail, parent, TForm().add(TButton())]) {
      rail.setProperty('leading', invalid);
      expect(rail.leading, isNull);
    }
  });

  test('o espelho e o código distinguem Width omitida de uma largura explícita', () {
    final root = newFormModel('Form1');
    final rail = CompModel(type: 'TNavigationRail', name: 'Rail1', props: {'Extended': true})..parent = root;
    root.children.add(rail);
    final doc = FormDoc(root: root, code: initialUserUnit('Form1'));
    addTearDown(doc.code.dispose);
    addTearDown(doc.codeFocus.dispose);
    expect((doc.mirror[rail] as TNavigationRail).width, 256);
    expect(componentConstructionCode(rail).join(), isNot(contains('..width =')));
    rail.props['Width'] = 75;
    doc.rebuildMirror();
    expect((doc.mirror[rail] as TNavigationRail).width, 75);
    expect(componentConstructionCode(rail).join(), contains('..width = 75'));
  });
}
