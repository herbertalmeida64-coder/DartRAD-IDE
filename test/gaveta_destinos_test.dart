// m5-ide-1-3-49. Dois grupos de destinos do exemplo material_3_demo.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a gaveta no corpo preserva os grupos sem contar os cabeçalhos', (tester) async {
    addTearDown(tester.view.reset);
    const names = ['Inbox', 'Outbox', 'Favorites', 'Trash', 'Family', 'School', 'Work'];
    final form = TForm()..titleBar = false;
    final drawer = form.add(TDrawer()
      ..setProperty('inline', true)
      ..width = 304
      ..height = 800);
    final changes = <int>[];
    final bar = drawer.add(TNavigationBar()..style = TNavBarStyle.nbDrawer);
    bar.onChange = (_) => changes.add(bar.itemIndex);
    for (var i = 0; i < names.length; i++) {
      bar.add(TNavItem()
        ..caption = names[i]
        ..icon = Icons.bookmark_border
        ..selectedIcon = Icons.bookmark
        ..setProperty('sectionHeader', i == 0 ? 'Mail' : (i == 4 ? 'Labels' : ''))
        ..setProperty('dividerBefore', i == 4));
    }
    for (final size in [const Size(400, 1000), const Size(1280, 900)]) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationDrawer), findsOneWidget);
      expect(find.byType(Drawer), findsOneWidget);
      expect(find.byType(Divider), findsOneWidget);
      expect(tester.widget<Scaffold>(find.byType(Scaffold).first).drawer, isNull);
      var last = double.negativeInfinity;
      for (final title in ['Mail', ...names.take(4), 'Labels', ...names.skip(4)]) {
        final y = tester.getCenter(find.text(title)).dy;
        expect(y, greaterThan(last));
        last = y;
      }
      changes.clear();
      for (final i in [5, 1]) {
        await tester.tap(find.text(names[i]));
        await tester.pumpAndSettle();
        expect(bar.itemIndex, i);
        expect(tester.widget<NavigationDrawer>(find.byType(NavigationDrawer)).selectedIndex, i);
        expect(tester.getCenter(find.byIcon(Icons.bookmark)).dy, closeTo(tester.getCenter(find.text(names[i])).dy, 1));
      }
      expect(changes, [5, 1]);
      bar.visible = false;
      await tester.pumpAndSettle();
      expect(find.byType(NavigationDrawer), findsNothing);
      bar.visible = true;
      await tester.pumpAndSettle();
      expect(find.byType(NavigationDrawer), findsOneWidget);
    }
  });

  test('o modo normal continua por omissão e os grupos sobrevivem à gravação', () {
    expect(metaOf('TDrawer').prop('Inline')?.def, false);
    final form = newFormModel('Form1');
    final drawer = CompModel(type: 'TDrawer', name: 'Drawer1')..parent = form;
    form.children.add(drawer);
    final old = encodeForm(form);
    expect(encodeForm(decodeForm(old)), old);
    expect(generateFormBase(decodeForm(old)), isNot(contains('..inline')));
    drawer.props['Inline'] = true;
    final nav = CompModel(type: 'TNavigationBar', name: 'Bar1')
      ..parent = drawer
      ..props['Style'] = 'nbDrawer';
    drawer.children.add(nav);
    nav.children.add(CompModel(type: 'TNavItem', name: 'Item1')
      ..parent = nav
      ..props.addAll({'SectionHeader': 'Labels', 'DividerBefore': true, 'Caption': 'School'}));
    final bytes = encodeForm(form);
    final model = decodeForm(bytes);
    expect(encodeForm(model), bytes);
    final code = generateFormBase(model);
    expect(code, contains('..inline = true'));
    expect(code, contains('..dividerBefore = true'));
    expect(code, contains("..sectionHeader = 'Labels'"));
  });
}
