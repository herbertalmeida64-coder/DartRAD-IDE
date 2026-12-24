// m5-ide-1-3-20 e -47. A margem calculada não se sobrepõe à do menu nem à do utilizador.
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('o botão do menu sem margem explícita mede o mesmo que o PopupMenuButton', (tester) async {
    final button = TIconButton()
      ..width = 24
      ..height = 24
      ..iconSize = 14
      ..icon = Icons.more_vert
      ..dropDownMenu = TPopupMenu();
    await tester.pumpWidget(MaterialApp(
      theme: radTheme(),
      home: Scaffold(body: Row(children: [
        SizedBox.square(dimension: 24, child: PopupMenuButton<int>(
          icon: const Icon(Icons.more_horiz, size: 14),
          itemBuilder: (_) => const [PopupMenuItem(value: 1, child: Text('Menu'))],
        )),
        SizedBox.square(dimension: 24, child: Builder(builder: button.build)),
      ])),
    ));
    await tester.pumpAndSettle();
    final expected = tester.getSize(find.byIcon(Icons.more_horiz));
    final icon = find.byIcon(Icons.more_vert);
    expect(tester.getSize(icon), expected);
    button.dropDownMenu = null;
    await tester.pumpAndSettle();
    expect(tester.getSize(icon), const Size.square(14));
  });

  testWidgets('o espelho conserva a margem pelo nome do menu sem ligar objetos no IDE', (tester) async {
    final button = TIconButton()
      ..width = 24
      ..height = 24
      ..iconSize = 14
      ..icon = Icons.more_vert;
    final link = metaOf('TIconButton').prop('DropDownMenu')!;
    FormDoc.applyToMirror(button, link, 'Menu1');
    await tester.pumpWidget(MaterialApp(
      theme: radTheme(),
      home: Scaffold(body: Center(child: SizedBox.square(dimension: 24, child: Builder(builder: button.build)))),
    ));
    await tester.pumpAndSettle();
    expect(button.dropDownMenu, isNull);
    final icon = find.byIcon(Icons.more_vert);
    expect(tester.getSize(icon), const Size.square(8));
    FormDoc.applyToMirror(button, link, null);
    await tester.pumpAndSettle();
    expect(tester.getSize(icon), const Size.square(14));
  });

  testWidgets('a margem automática do estilo cede à propriedade Padding e volta com -1', (tester) async {
    final button = TIconButton()
      ..width = 24
      ..height = 24
      ..iconSize = 14;
    await tester.pumpWidget(MaterialApp(
      theme: radTheme(),
      home: Scaffold(body: Center(child: SizedBox.square(dimension: 24, child: Builder(builder: button.build)))),
    ));
    await tester.pumpAndSettle();
    EdgeInsetsGeometry? margin() => tester.widget<IconButton>(find.byType(IconButton)).style?.padding?.resolve({});
    expect(margin(), const EdgeInsets.all(5));
    for (final value in [0, 2.5]) {
      button.setProperty('padding', value);
      await tester.pumpAndSettle();
      expect(margin(), isNull);
    }
    button.setProperty('padding', -1);
    await tester.pumpAndSettle();
    expect(margin(), const EdgeInsets.all(5));
  });
}
