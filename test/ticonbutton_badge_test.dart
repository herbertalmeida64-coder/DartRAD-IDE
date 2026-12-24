// Badge no botão de ícone. Usa setProperty como o designer para também correr antes da implementação.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, TIconButton button) async {
  await tester.pumpWidget(MaterialApp(
    theme: radTheme(),
    home: Scaffold(body: Center(child: SizedBox.square(dimension: 120, child: Builder(builder: button.build)))),
  ));
  await tester.pumpAndSettle();
}

void main() {
  test('o formulário antigo conserva os bytes e o texto vazio não muda o código', () {
    const old = '''
{
  "format": "dartrad-form/1",
  "form": {
    "type": "TForm",
    "name": "Form1",
    "children": [
      {
        "type": "TIconButton",
        "name": "Btn1",
        "props": {
          "Icon": "mail",
          "Hint": "Correio"
        }
      }
    ]
  }
}''';
    final form = decodeForm(old);
    final original = generateFormBase(form);
    expect(encodeForm(form), old);
    expect(original, isNot(contains('..badge')));
    form.children.single.props['Badge'] = '';
    expect(generateFormBase(form), original);
  });

  test('o inspetor e o código guardam a contagem inteira, mesmo acima do limite', () {
    final prop = metaOf('TIconButton').prop('Badge');
    expect(prop?.type, PType.string);
    expect(prop?.def, '');
    final form = newFormModel('Form1');
    form.children.add(CompModel(type: 'TIconButton', name: 'Btn1', props: {'Badge': '1234'}));
    final saved = decodeForm(encodeForm(form));
    expect(saved.children.single.prop('Badge'), '1234');
    expect(generateFormBase(saved), contains("..badge = '1234'"));
  });

  for (final lang in ['pt', 'en']) {
    test('a dica e a Ajuda explicam o limite em $lang', () {
      expect(propHelp('TIconButton', 'Badge', lang: lang), contains('999+'));
      expect(referenceMarkdown('TIconButton', lang: lang), contains('999+'));
    });
  }

  for (final style in TButtonStyle.values) {
    testWidgets('$style mantém a posição e o clique e usa o Badge Material sobre o ícone', (tester) async {
      var clicks = 0;
      final button = TIconButton()
        ..style = style
        ..icon = Icons.mail
        ..onClick = (_) => clicks++;
      await _show(tester, button);
      final icon = find.byIcon(Icons.mail);
      final before = tester.getRect(icon);
      expect(find.byType(Badge), findsNothing);
      button.setProperty('badge', '1000');
      await tester.pumpAndSettle();
      expect(find.text('999+'), findsOneWidget);
      final badge = tester.widget<Badge>(find.byType(Badge));
      expect(badge.child, same(tester.widget<Icon>(icon)));
      expect(tester.getRect(icon), before);
      await tester.tap(icon);
      await tester.pumpAndSettle();
      expect(clicks, 1);
      button.setProperty('badge', '');
      await tester.pumpAndSettle();
      expect(find.byType(Badge), findsNothing);
      expect(tester.getRect(icon), before);
    });
  }

  testWidgets('só se abreviam contagens decimais acima de 999', (tester) async {
    final button = TIconButton()..hint = 'Correio';
    await _show(tester, button);
    for (final entry in const {
      '0': '0',
      '007': '007',
      '999': '999',
      '000999': '000999',
      '001000': '999+',
      '123456789012345678901234567890': '999+',
      '1000x': '1000x',
      'Novo': 'Novo',
    }.entries) {
      button.setProperty('badge', entry.key);
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget, reason: entry.key);
      expect(find.byTooltip('Correio'), findsOneWidget);
    }
  });

  testWidgets('o distintivo também acompanha as ações na barra de título', (tester) async {
    final form = TForm()..titleBar = true;
    final button = form.add(TIconButton()
      ..inTitleBar = true
      ..setProperty('badge', '12'));
    await tester.pumpWidget(RadApp(title: 'App', form: form));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('12')), findsOneWidget);
    button.setProperty('badge', '1024');
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('999+')), findsOneWidget);
  });
}
