// m5-ide-1-4-33: o TSegmentedButton tem um estilo Cupertino segmentado (ssCupertino: CupertinoSegmentedControl) e
// deslizante (ssCupertinoSliding: CupertinoSlidingSegmentedControl), com a propriedade Style no meta e a ajuda pt/en.
// Por omissão é ssMaterial (a barra de hoje) e não se grava: os formulários já gravados não mudam. A seleção é o
// ItemIndex e o evento é o OnChange, como no Material.
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<TSegmentedButton> _show(WidgetTester tester, TSegmentedStyle style) async {
  final f = TForm()..titleBar = false;
  final s = TSegmentedButton()
    ..items.text = 'Claro\nEscuro\nAuto'
    ..style = style
    ..width = 300
    ..height = 40;
  f.add(s);
  tester.view.physicalSize = const Size(400, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
  await tester.pumpAndSettle();
  return s;
}

void main() {
  testWidgets('por omissão desenha a barra do DartRAD (nada muda)', (tester) async {
    await _show(tester, TSegmentedStyle.ssMaterial);
    expect(find.byType(CupertinoSegmentedControl<int>), findsNothing);
    expect(find.byType(CupertinoSlidingSegmentedControl<int>), findsNothing);
    expect(find.text('Escuro'), findsOneWidget);
  });

  testWidgets('ssCupertino desenha o CupertinoSegmentedControl e o toque escolhe a opção', (tester) async {
    var mudancas = 0;
    final s = await _show(tester, TSegmentedStyle.ssCupertino);
    s.onChange = (_) => mudancas++;
    expect(find.byType(CupertinoSegmentedControl<int>), findsOneWidget);
    await tester.tap(find.text('Escuro'));
    await tester.pumpAndSettle();
    expect(s.itemIndex, 1);
    expect(mudancas, 1);
  });

  testWidgets('ssCupertinoSliding desenha o CupertinoSlidingSegmentedControl e o toque escolhe a opção', (tester) async {
    var mudancas = 0;
    final s = await _show(tester, TSegmentedStyle.ssCupertinoSliding);
    s.onChange = (_) => mudancas++;
    expect(find.byType(CupertinoSlidingSegmentedControl<int>), findsOneWidget);
    await tester.tap(find.text('Auto'));
    await tester.pumpAndSettle();
    expect(s.itemIndex, 2);
    expect(mudancas, 1);
  });

  testWidgets('desativado, o toque não muda nada', (tester) async {
    final s = await _show(tester, TSegmentedStyle.ssCupertino);
    s.enabled = false;
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escuro'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(s.itemIndex, 0);
  });

  test('o meta tem o Style (ssMaterial por omissão) e a ajuda pt e en', () {
    final p = metaOf('TSegmentedButton').props.firstWhere((x) => x.key == 'Style');
    expect(p.def, 'ssMaterial');
    expect(p.enumType, 'TSegmentedStyle');
    expect(radEnumNames['TSegmentedStyle'], ['ssMaterial', 'ssCupertino', 'ssCupertinoSliding']);
    expect(propHelp('TSegmentedButton', 'Style'), contains('CupertinoSegmentedControl'));
    expect(propHelp('TSegmentedButton', 'Style', lang: 'en'), contains('CupertinoSlidingSegmentedControl'));
  });

  test('um TSegmentedButton gravado antes não ganha o Style', () {
    final c = CompModel(type: 'TSegmentedButton', name: 'SegmentedButton1')..props['ItemIndex'] = 1;
    expect(c.toJson()['props'], isNot(contains('Style')));
  });

  for (final estilo in [TSegmentedStyle.ssCupertino, TSegmentedStyle.ssCupertinoSliding]) {
    testWidgets('com uma só opção, $estilo cai na barra do DartRAD (o controlo do iOS exige 2 ou mais)', (tester) async {
      final f = TForm()..titleBar = false;
      final s = TSegmentedButton()
        ..items.text = 'Única'
        ..style = estilo
        ..width = 300
        ..height = 40;
      f.add(s);
      tester.view.physicalSize = const Size(400, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(CupertinoSegmentedControl<int>), findsNothing);
      expect(find.byType(CupertinoSlidingSegmentedControl<int>), findsNothing);
      expect(find.text('Única'), findsOneWidget);
    });
  }
}
