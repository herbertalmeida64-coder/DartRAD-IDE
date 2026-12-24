// m5-ide-1-3-47 e m4-importador-1-3-14. Botão do menu do histórico.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('o formulário antigo conserva os bytes e só a margem explícita gera código', () {
    final form = newFormModel('Form1');
    final button = CompModel(type: 'TIconButton', name: 'Btn1', props: {'IconSize': 14})..parent = form;
    form.children.add(button);
    final old = encodeForm(form);
    final original = generateFormBase(form);
    expect(encodeForm(decodeForm(old)), old);
    expect(original, isNot(contains('..padding')));
    final prop = metaOf('TIconButton').prop('Padding');
    expect(prop?.type, PType.number);
    expect(prop?.def, -1);
    button.props['Padding'] = -1;
    expect(generateFormBase(form), original);
    for (final value in [0, 2.5]) {
      button.props['Padding'] = value;
      final saved = decodeForm(encodeForm(form));
      expect(saved.children.single.prop('Padding'), value);
      expect(generateFormBase(saved), contains('..padding = $value'));
    }
  });

  test('a Ajuda e o inspetor distinguem a omissão do zero', () {
    for (final lang in ['pt', 'en']) {
      final hint = propHelp('TIconButton', 'Padding', lang: lang);
      expect(hint, contains('EdgeInsets.zero'));
      expect(referenceMarkdown('TIconButton', lang: lang), contains('EdgeInsets.zero'));
    }
  });

  for (final style in [TButtonStyle.bsText, TButtonStyle.bsFilled, TButtonStyle.bsOutlined, TButtonStyle.bsElevated]) {
    testWidgets('$style centra o ícone de 14 no botão de 24 sem perder o toque', (tester) async {
      var taps = 0;
      final button = TIconButton()
        ..style = style
        ..icon = Icons.more_vert_outlined
        ..iconSize = 14
        ..onClick = (_) => taps++;
      await tester.pumpWidget(MaterialApp(
        theme: radTheme(),
        home: Scaffold(body: Center(child: SizedBox.square(dimension: 24, child: Builder(builder: button.build)))),
      ));
      await tester.pumpAndSettle();
      final icon = find.byIcon(Icons.more_vert_outlined);
      final box = find.byType(IconButton);
      final before = tester.getRect(icon);
      expect(tester.widget<IconButton>(box).padding, isNull);
      button.setProperty('padding', 0);
      await tester.pumpAndSettle();
      expect(tester.getSize(icon), const Size.square(14));
      expect(tester.getSize(box), const Size.square(24));
      expect(tester.getCenter(icon), tester.getCenter(box));
      await tester.tapAt(tester.getCenter(box) + const Offset(10, 0));
      await tester.pumpAndSettle();
      expect(taps, 1);
      button.setProperty('padding', 2.5);
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(box).padding, const EdgeInsets.all(2.5));
      button.setProperty('padding', -1);
      await tester.pumpAndSettle();
      expect(tester.getRect(icon), before);
      expect(tester.widget<IconButton>(box).padding, isNull);
      expect(tester.takeException(), isNull);
    });
  }
}
