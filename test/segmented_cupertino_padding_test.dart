// m4-importador-1-4-13b. Os recuos do seletor são independentes dos do rótulo.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, TSegmentedButton control) async {
  final form = TForm()..titleBar = false;
  control
    ..items.text = 'Midnight\nViridian\nCerulean'
    ..width = 388
    ..height = 40;
  form.add(control);
  await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: form)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('clássico atualiza a cor das opções livres e repõe o tema', (tester) async {
    final control = TSegmentedButton()
      ..style = TSegmentedStyle.ssCupertino
      ..cupertinoOuterPadding = 12;
    await _show(tester, control);
    CupertinoSegmentedControl<int> bar() => tester.widget(find.byType(CupertinoSegmentedControl<int>));
    Color? ink() => DefaultTextStyle.of(tester.element(find.text('Viridian'))).style.color;
    final original = ink();
    expect(bar().selectedColor, isNull);
    for (final color in [const Color(0xff191970), const Color(0xff007ba7)]) {
      control.selectedColor = color;
      await tester.pumpAndSettle();
      expect(bar().selectedColor, color);
      expect(ink(), color);
      expect(bar().padding, const EdgeInsets.symmetric(horizontal: 12));
    }
    control.selectedColor = null;
    await tester.pumpAndSettle();
    expect(bar().selectedColor, isNull);
    expect(ink(), original);
  });

  testWidgets('deslizante atualiza a seleção independentemente da pista', (tester) async {
    final control = TSegmentedButton()..style = TSegmentedStyle.ssCupertinoSliding;
    await _show(tester, control);
    CupertinoSlidingSegmentedControl<int> bar() => tester.widget(find.byType(CupertinoSlidingSegmentedControl<int>));
    final original = bar();
    control.thumbColor = const Color(0xff191970);
    await tester.pumpAndSettle();
    expect(bar().thumbColor, const Color(0xff191970));
    expect(bar().backgroundColor, original.backgroundColor);
    control
      ..cupertinoTrackColor = CupertinoColors.systemGrey2
      ..thumbColor = const Color(0xff40826d);
    await tester.pumpAndSettle();
    expect(bar().thumbColor, const Color(0xff40826d));
    expect(bar().backgroundColor, CupertinoColors.systemGrey2);
    control.thumbColor = null;
    await tester.pumpAndSettle();
    expect(bar().thumbColor, original.thumbColor);
    expect(bar().backgroundColor, CupertinoColors.systemGrey2);
  });

  for (final style in [TSegmentedStyle.ssCupertino, TSegmentedStyle.ssCupertinoSliding]) {
    testWidgets('$style encolhe e centra só com métricas e recuos pedidos', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const key = ValueKey('seletor');
      final control = TSegmentedButton()
        ..items.text = 'A\nB\nC'
        ..style = style;
      Future<void> show() async {
        await tester.pumpWidget(MaterialApp(
          home: Material(child: Center(child: SizedBox(key: key, child: Builder(builder: control.build)))),
        ));
        await tester.pumpAndSettle();
      }

      final box = find.byKey(key);
      control.flutterMetrics = true;
      await show();
      expect(tester.getSize(box).width, 1280);
      control
        ..flutterMetrics = false
        ..cupertinoItemPadding = 20;
      await show();
      expect(tester.getSize(box).width, 1280);
      control.flutterMetrics = true;
      await show();
      final bar = style == TSegmentedStyle.ssCupertino
          ? find.byType(CupertinoSegmentedControl<int>)
          : find.byType(CupertinoSlidingSegmentedControl<int>);
      expect(tester.getSize(box).width, lessThan(1280));
      expect(tester.getSize(box), tester.getSize(bar));
      expect(tester.getCenter(bar), const Offset(640, 450));
      // O conversor também escreve o recuo quando coincide com o valor do designer.
      control.cupertinoItemPadding = 8;
      await tester.pumpAndSettle();
      expect(tester.getSize(box).width, lessThan(1280));
      expect(tester.getCenter(bar), const Offset(640, 450));
    });
  }

  testWidgets('clássico conserva as omissões e aceita recuos independentes', (tester) async {
    final control = TSegmentedButton()..style = TSegmentedStyle.ssCupertino;
    await _show(tester, control);
    CupertinoSegmentedControl<int> bar() => tester.widget(find.byType(CupertinoSegmentedControl<int>));
    expect(bar().padding, isNull);
    expect((bar().children[0] as Padding).padding, const EdgeInsets.symmetric(horizontal: 8));
    control
      ..cupertinoItemPadding = 20
      ..cupertinoOuterPadding = 12;
    await tester.pumpAndSettle();
    expect(bar().padding, const EdgeInsets.symmetric(horizontal: 12));
    for (final item in bar().children.values.cast<Padding>()) {
      expect(item.padding, const EdgeInsets.symmetric(horizontal: 20));
      expect((item.child! as Text).style, isNull);
    }
    control
      ..cupertinoItemPadding = double.nan
      ..cupertinoOuterPadding = -1;
    await tester.pumpAndSettle();
    expect(bar().padding, isNull);
    expect((bar().children[0] as Padding).padding, const EdgeInsets.symmetric(horizontal: 8));
  });

  testWidgets('deslizante mantém o peso nativo quando só se pede a cor', (tester) async {
    final control = TSegmentedButton()
      ..style = TSegmentedStyle.ssCupertinoSliding
      ..fontColor = Colors.white;
    await _show(tester, control);
    CupertinoSlidingSegmentedControl<int> bar() => tester.widget(find.byType(CupertinoSlidingSegmentedControl<int>));
    TextStyle? label() => ((bar().children[0] as Padding).child! as Text).style;
    expect(label()!.fontSize, 14);
    final original = bar();
    control
      ..cupertinoInheritFont = true
      ..cupertinoTrackColor = CupertinoColors.systemGrey2
      ..cupertinoItemPadding = 20;
    await tester.pumpAndSettle();
    expect(bar().padding, original.padding);
    expect(bar().backgroundColor, CupertinoColors.systemGrey2);
    expect((bar().children[0] as Padding).padding, const EdgeInsets.symmetric(horizontal: 20));
    expect(label(), const TextStyle(color: Colors.white));
    control
      ..fontSize = 18
      ..cupertinoOuterPadding = 0
      ..cupertinoTrackColor = null;
    await tester.pumpAndSettle();
    expect(label()!.fontSize, 18);
    expect(bar().padding, const EdgeInsets.symmetric(vertical: 2));
    expect(bar().backgroundColor, original.backgroundColor);
  });
}
