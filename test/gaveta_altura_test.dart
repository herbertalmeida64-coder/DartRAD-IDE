// m5-ide-1-3-49 e m4-importador-1-3-16. Regressão de abertura do material_3_demo.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

CompModel _drawer() => CompModel(
  type: 'TDrawer',
  name: 'Drawer1',
  props: {'Align': 'alClient', 'Inline': true, 'Width': 360, 'Padding': 0, 'Gap': 0},
  children: [
    CompModel(type: 'TNavigationBar', name: 'Bar1', props: {'Align': 'alClient', 'Style': 'nbDrawer'}),
  ],
);

void main() {
  for (final frame in [false, true]) {
    final name = frame ? 'FormNavigationDrawers' : 'FormNavigationDrawerSection';
    test('$name conserva alClient na gaveta exterior, sem altura fixa', () {
      final form = newFormModel(name);
      form.children.add(_drawer()..parent = form);
      final saved = encodeForm(form);
      final copy = decodeForm(saved);
      expect(encodeForm(copy), saved);
      final code = frame ? componentConstructionCode(copy.children.single).join('\n') : generateFormBase(copy);
      final outer = code.split('drawer1 = TDrawer()').last.split(';').first;
      expect(outer, contains('..inline = true'));
      expect(outer, contains('..align = TAlign.alClient'));
      expect(outer, isNot(contains('..height =')));
    });

    testWidgets('$name dá a altura disponível à lista nos dois tamanhos', (tester) async {
      addTearDown(tester.view.reset);
      final form = TForm()..titleBar = false;
      final TContainer owner = frame ? form.add(TFrame(form)..align = TAlign.alClient) : form;
      final drawer = owner.add(TDrawer()..inline = true);
      final model = _drawer();
      // Só aplicar o que foi escrito no formulário, como no gerado. Não fornecer Height.
      for (final pd in model.meta.props) {
        if (model.props.containsKey(pd.key)) drawer.setProperty(pd.dart, jsonToRuntime(pd, model.props[pd.key]));
      }
      final bar = drawer.add(TNavigationBar()..style = TNavBarStyle.nbDrawer..align = TAlign.alClient);
      bar.add(TNavItem()..caption = 'Inbox'..sectionHeader = 'Mail'..icon = Icons.inbox);
      bar.add(TNavItem()..caption = 'Work'..sectionHeader = 'Labels'..dividerBefore = true..icon = Icons.work);
      for (final size in [const Size(400, 1000), const Size(1280, 900)]) {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
        await tester.pumpAndSettle();
        final list = find.descendant(of: find.byType(NavigationDrawer), matching: find.byType(Scrollable));
        expect(tester.getSize(list.first).height, greaterThan(size.height / 2));
        expect(find.text('Work').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  }

  test('as gavetas laterais continuam sem alinhamento implícito', () {
    for (final side in ['dsStart', 'dsEnd']) {
      final drawer = CompModel(type: 'TDrawer', name: 'Drawer1', props: {'Side': side});
      final code = componentConstructionCode(drawer).join('\n');
      expect(code, isNot(contains('..align =')));
      expect(code, isNot(contains('..inline =')));
      if (side == 'dsEnd') expect(code, contains('..side = TDrawerSide.dsEnd'));
    }
  });
}
