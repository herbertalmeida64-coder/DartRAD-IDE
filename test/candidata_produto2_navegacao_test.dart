// A candidata só fica verde neste ficheiro com Side e FlexibleTitle juntos.
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/ide/registry_ui.dart' show jsonToRuntime;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void _drawer(TForm form, String side, String caption) {
  final drawer = form.add(TDrawer()..width = 240);
  final prop = metaOf('TDrawer').prop('Side');
  // No runtime antigo as duas gavetas disputam o início da barra.
  if (prop != null) drawer.setProperty(prop.dart, jsonToRuntime(prop, side));
  drawer.add(TLabel()..caption = caption);
}

// Inclui a transformação que altera a escala do título quando a barra encolhe.
Rect _title(WidgetTester tester) {
  final text = find.text('Viagens');
  expect(text, findsOneWidget);
  final box = tester.renderObject<RenderBox>(text);
  return Rect.fromPoints(box.localToGlobal(Offset.zero), box.localToGlobal(box.size.bottomRight(Offset.zero)));
}

void main() {
  for (final direction in TextDirection.values) {
    testWidgets('TDrawer dsStart e dsEnd abrem e fecham nos lados certos em $direction', (tester) async {
      tester.view.physicalSize = const Size(400, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final form = TForm();
      _drawer(form, 'dsStart', 'Pastas');
      _drawer(form, 'dsEnd', 'Filtros');
      await tester.pumpWidget(MaterialApp(
        home: Directionality(textDirection: direction, child: TFormView(form: form)),
      ));
      await tester.pumpAndSettle();
      for (final (button, label, left) in [
        (DrawerButton, 'Pastas', direction == TextDirection.ltr),
        (EndDrawerButton, 'Filtros', direction == TextDirection.rtl),
      ]) {
        final menu = find.byType(button);
        expect(tester.getCenter(menu).dx, left ? lessThan(60) : greaterThan(340));
        await tester.tap(menu);
        await tester.pumpAndSettle();
        final rect = tester.getRect(find.byType(Drawer));
        expect(rect.width, 240);
        expect(rect.left, closeTo(left ? 0 : 160, 0.01));
        expect(rect.contains(tester.getCenter(find.text(label))), isTrue);
        expect(find.text(label == 'Pastas' ? 'Filtros' : 'Pastas'), findsNothing);
        await tester.tapAt(Offset(left ? 340 : 60, 350));
        await tester.pumpAndSettle();
        expect(find.text(label), findsNothing);
      }
    });
  }

  testWidgets('FlexibleTitle recolhe, volta à escala inicial e deixa usar a seta de voltar', (tester) async {
    final form = TForm()..titleBar = false;
    final scroll = form.add(TScrollBox()
      ..align = TAlign.alClient
      ..gap = 0
      ..padding = 0);
    scroll.add(TScrollHeader()
      ..caption = 'Viagens'
      ..backButton = true
      ..pinned = true
      ..expandedHeight = 200
      ..setProperty('flexibleTitle', true));
    scroll.add(TPanel()..height = 1600);
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TFormView(form: form))),
          child: const Text('Abrir'),
        ),
      )),
    ));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    final expanded = _title(tester);
    expect(expanded.top, greaterThan(100));
    final position = Scrollable.of(tester.element(find.text('Viagens'))).position;
    position.jumpTo(240);
    await tester.pumpAndSettle();
    final collapsed = _title(tester);
    expect(collapsed.bottom, lessThanOrEqualTo(kToolbarHeight));
    expect(collapsed.top, greaterThanOrEqualTo(0));
    expect(collapsed.height, lessThan(expanded.height));
    expect(collapsed.left, greaterThanOrEqualTo(tester.getRect(find.byType(BackButton)).right));
    position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(_title(tester), rectMoreOrLessEquals(expanded, epsilon: 0.1));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Abrir'), findsOneWidget);
    expect(find.text('Viagens'), findsNothing);
  });
}
