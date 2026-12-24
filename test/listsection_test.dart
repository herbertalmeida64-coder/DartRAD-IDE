// m5-ide-1-3-48. Secções de lista iOS no formulário, no espelho e no código.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/cupertino.dart' show CupertinoListSection, CupertinoListTile;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a secção agrupada conserva as posições do iOS e o toque', (tester) async {
    Widget screen(Widget child) => MaterialApp(home: Material(child: SingleChildScrollView(child: child)));
    await tester.pumpWidget(screen(CupertinoListSection.insetGrouped(
      header: const Text('Preferências'),
      footer: const Text('Fim'),
      children: const [
        CupertinoListTile(title: Text('Conta')),
        CupertinoListTile(title: Text('Dados')),
      ],
    )));
    final original = tester.getRect(find.byType(CupertinoListSection));
    final rows = find.byType(CupertinoListTile);
    final first = tester.getRect(rows.first);
    final last = tester.getRect(rows.last);
    var taps = 0;
    final section = createRuntime('TListSection') as TFlowContainer;
    section
      ..setProperty('insetGrouped', true)
      ..setProperty('header', 'Preferências')
      ..setProperty('footer', 'Fim');
    for (final caption in ['Conta', 'Dados']) {
      section.add(TListTile()
        ..style = TListTileStyle.lsCupertino
        ..caption = caption
        ..onClick = (_) => taps++);
    }
    await tester.pumpWidget(screen(Builder(builder: section.build)));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(CupertinoListSection)), original);
    expect(tester.getRect(rows.first), first);
    expect(tester.getRect(rows.last), last);
    expect(find.text('Preferências'), findsOneWidget);
    expect(find.text('Fim'), findsOneWidget);
    await tester.tap(find.text('Dados'));
    await tester.pumpAndSettle();
    expect(taps, 1);
    section.controls.last.visible = false;
    await tester.pumpAndSettle();
    expect(rows, findsOneWidget);
  });

  testWidgets('uma secção vazia admite filhos e alterna o estilo', (tester) async {
    final section = createRuntime('TListSection') as TFlowContainer;
    await tester.pumpWidget(MaterialApp(home: Material(child: Builder(builder: section.build))));
    expect(tester.takeException(), isNull);
    section.add(TListTile()
      ..style = TListTileStyle.lsCupertino
      ..caption = 'Conta');
    await tester.pumpAndSettle();
    expect(find.text('Conta'), findsOneWidget);
    final plain = tester.getTopLeft(find.byType(CupertinoListTile));
    section.color = Colors.teal;
    section.setProperty('insetGrouped', true);
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoListSection>(find.byType(CupertinoListSection)).backgroundColor, Colors.teal);
    expect(tester.getTopLeft(find.byType(CupertinoListTile)).dx, greaterThan(plain.dx));
    expect(tester.takeException(), isNull);
  });

  test('a paleta, o formulário e o código incluem a secção e a linha existente', () {
    final meta = metaOf('TListSection');
    expect(meta.container && meta.flow, isTrue);
    expect(meta.prop('InsetGrouped')?.def, false);
    final form = newFormModel('Form1');
    final section = CompModel(type: 'TListSection', name: 'Group1')
      ..parent = form
      ..props.addAll({'Header': 'Conta', 'Footer': 'Fim', 'InsetGrouped': true});
    form.children.add(section);
    section.children.add(CompModel(type: 'TListTile', name: 'Row1')
      ..parent = section
      ..props.addAll({'Style': 'lsCupertino', 'Caption': 'Dados'}));
    final bytes = encodeForm(form);
    final copy = decodeForm(bytes);
    expect(encodeForm(copy), bytes);
    final code = generateFormBase(copy);
    for (final part in ['TListSection()', '..insetGrouped = true', "..header = 'Conta'", "..footer = 'Fim'", 'TListTileStyle.lsCupertino']) {
      expect(code, contains(part));
    }
  });
}
