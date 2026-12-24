// Ícones Material: TIcon, TIconButton, Icon no TButton, o código gerado, o
// seletor do inspetor e a validação nas ferramentas do assistente.
import 'package:dartrad_studio/assistant/assistant_tools.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/material_icons.g.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/dialogs.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('o mapa do IDE tem os ícones e as variantes; nome → IconData', () {
    expect(radMaterialIcons.length, greaterThan(8000));
    expect(radMaterialIcons['church'], Icons.church);
    expect(radMaterialIcons['menu_book_outlined'], Icons.menu_book_outlined);
    final pd = metaOf('TButton').prop('Icon')!;
    expect(jsonToRuntime(pd, 'call'), Icons.call);
    expect(jsonToRuntime(pd, ''), isNull);
  });

  test('código gerado: Icons.nome (a app não precisa do mapa)', () {
    final form = CompModel.fromJson({
      'type': 'TForm',
      'name': 'Form1',
      'children': [
        {'type': 'TButton', 'name': 'BtnCall', 'props': {'Caption': 'Ligar', 'Icon': 'call', 'IconPosition': 'ipRight'}},
        {'type': 'TIcon', 'name': 'IconChurch', 'props': {'Icon': 'church', 'IconColor': 'clPrimary', 'IconSize': 32}},
        {'type': 'TIconButton', 'name': 'BtnSettings', 'props': {'Hint': 'Configurações'}},
      ],
    });
    final g = generateFormBase(form);
    expect(g, contains('..icon = Icons.call'));
    expect(g, contains('..iconPosition = TIconPosition.ipRight'));
    expect(g, contains('..icon = Icons.church'));
    expect(g, contains('..iconColor = clPrimary'));
    expect(g, contains('..iconSize = 32'));
    expect(g, isNot(contains('Icons.settings')), reason: 'o ícone por omissão não se escreve');
  });

  testWidgets('runtime: TButton com ícone, TIcon com cor do tema, TIconButton com dica', (tester) async {
    final semantics = tester.ensureSemantics();
    final f = TForm()..titleBar = false;
    f.add(TButton()
      ..caption = 'Ligar'
      ..icon = Icons.call
      ..width = 120
      ..height = 40);
    f.add(TIcon()
      ..icon = Icons.church
      ..iconColor = clPrimary
      ..top = 50);
    var clicks = 0;
    f.add(TIconButton()
      ..hint = 'Configurações'
      ..top = 100
      ..onClick = (_) => clicks++);
    await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
    await tester.pumpAndSettle();

    expect(find.descendant(of: find.byType(ElevatedButton), matching: find.byIcon(Icons.call)), findsOneWidget);
    expect(find.text('Ligar'), findsOneWidget);
    final church = tester.widget<Icon>(find.byIcon(Icons.church));
    expect(church.color, radTheme().colorScheme.primary);
    expect(find.byTooltip('Configurações'), findsOneWidget);
    expect(find.bySemanticsLabel('Configurações'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.settings));
    expect(clicks, 1);
    semantics.dispose();
  });

  testWidgets('seletor de ícones: pesquisar e escolher', (tester) async {
    String? picked = 'x';
    await tester.pumpWidget(MaterialApp(
      theme: ideTheme(),
      home: Builder(
        builder: (c) => TextButton(
          onPressed: () async => picked = await showIconPicker(c, 'church'),
          child: const Text('abrir'),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'menu book');
    await tester.pumpAndSettle();
    expect(find.text('menu_book'), findsOneWidget);
    expect(find.text('church'), findsNothing);
    await tester.tap(find.text('menu_book'));
    await tester.pumpAndSettle();
    expect(picked, 'menu_book');
  });

  test('assistente: Icon aceita nomes Material e recusa inventados', () {
    final pd = metaOf('TIcon').prop('Icon')!;
    expect(AssistantTools.convert(pd, 'church'), 'church');
    expect(() => AssistantTools.convert(pd, 'igreja'), throwsA(anything));
  });
}
