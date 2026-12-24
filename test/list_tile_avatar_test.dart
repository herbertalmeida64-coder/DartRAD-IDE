// TListTile com avatar à esquerda (AvatarColor, AvatarText, AvatarImage): o caso do
// testing_app/FormHome, um ListTile com leading: CircleAvatar(backgroundColor: …). Fica com a altura
// e o texto no mesmo sítio que o do Flutter. Sem avatar, fica como era (o Icon).
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _side(WidgetTester tester, TListTile tile, Widget reference) async {
  tester.view.physicalSize = const Size(400, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 100;
  f
      .add(
        TFlowPanel()
          ..padding = 0
          ..gap = 0
          ..setBounds(0, 0, 400, 100),
      )
      .add(tile..setBounds(0, 0, 360, 56));
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      home: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 100, child: TFormView(form: f)),
          Builder(
            builder: (context) => Theme(
              data: Theme.of(context)
                  .copyWith(visualDensity: VisualDensity.standard, materialTapTargetSize: MaterialTapTargetSize.padded),
              child: Material(child: reference),
            ),
          ),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('AvatarColor: o CircleAvatar do Flutter, com a mesma altura e o texto no mesmo sítio', (tester) async {
    await _side(
      tester,
      TListTile()
        ..caption = 'Item 3'
        ..avatarColor = Colors.blue,
      const ListTile(
        leading: CircleAvatar(backgroundColor: Colors.blue),
        title: Text('Item 3'),
      ),
    );
    final avatars = find.byType(CircleAvatar);
    expect(avatars, findsNWidgets(2));
    expect(tester.widget<CircleAvatar>(avatars.at(0)).backgroundColor, Colors.blue);
    expect(tester.getSize(avatars.at(0)), tester.getSize(avatars.at(1)));
    final tiles = find.byType(ListTile);
    expect(tester.getSize(tiles.at(0)).height, tester.getSize(tiles.at(1)).height);
    final ours = tester.getRect(find.text('Item 3').at(0));
    final theirs = tester.getRect(find.text('Item 3').at(1));
    expect(ours.left, theirs.left);
    expect(ours.top - tester.getTopLeft(tiles.at(0)).dy, theirs.top - tester.getTopLeft(tiles.at(1)).dy);
  });

  testWidgets('AvatarText: a letra dentro do avatar, com a cor do tema; o avatar ganha ao Icon', (tester) async {
    await _side(
      tester,
      TListTile()
        ..caption = 'Maria'
        ..icon = Icons.person
        ..avatarText = 'M',
      const SizedBox(),
    );
    expect(find.descendant(of: find.byType(CircleAvatar), matching: find.text('M')), findsOneWidget);
    expect(tester.widget<CircleAvatar>(find.byType(CircleAvatar)).backgroundColor, isNull);
    expect(find.byIcon(Icons.person), findsNothing);
  });

  testWidgets('sem avatar fica o Icon, como era', (tester) async {
    await _side(
      tester,
      TListTile()
        ..caption = 'Maria'
        ..icon = Icons.person,
      const SizedBox(),
    );
    expect(find.byType(CircleAvatar), findsNothing);
    expect(find.byIcon(Icons.person), findsOneWidget);
  });

  test('metadados, ajuda e código gerado (igual sem avatar)', () {
    expect(radMeta['TListTile']!.prop('AvatarColor')!.def, 'clDefault');
    expect(radMeta['TListTile']!.prop('AvatarText')!.def, '');
    expect(radMeta['TListTile']!.prop('AvatarImage')!.def, '');
    expect(propHelp('TListTile', 'AvatarColor', lang: 'pt'), contains('CircleAvatar'));
    expect(propHelp('TListTile', 'AvatarColor', lang: 'en'), contains('CircleAvatar'));
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TListTile', name: 'C1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(plain, isNot(contains('avatar')));
    expect(generateFormBase(form({'AvatarColor': 'clDefault', 'AvatarText': ''})), plain);
    expect(generateFormBase(form({'AvatarText': 'M'})), contains("..avatarText = 'M'"));
    expect(generateFormBase(form({'AvatarColor': 'clRed'})), contains('..avatarColor = clRed'));
  });
}
