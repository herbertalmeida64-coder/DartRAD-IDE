// m5-ide-1-3-47. Medidas do menu do histórico de pilipala e conservação dos itens antigos.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a altura, o ícone, o intervalo e a letra são próprios de cada item', (tester) async {
    final form = TForm();
    final popup = form.add(TPopupMenu());
    final clicks = <String>[];
    for (final caption in ['Mais tarde', 'Remover']) {
      popup.add(TMenuItem()
        ..caption = caption
        ..icon = caption == 'Remover' ? Icons.close : Icons.schedule
        ..setProperty('itemHeight', 35)
        ..setProperty('iconSize', 16)
        ..setProperty('iconGap', 6)
        ..setProperty('fontSize', 13)
        ..onClick = (_) => clicks.add(caption));
    }
    popup.add(TMenuItem()..caption = 'Antigo'..icon = Icons.copy);
    await tester.pumpWidget(RadApp(title: 'Histórico', form: form));
    await tester.pumpAndSettle();
    final close = popup.popup(40, 100);
    await tester.pumpAndSettle();
    final first = find.text('Mais tarde');
    final second = find.text('Remover');
    final icon = find.byIcon(Icons.schedule);
    expect(tester.getSize(icon), const Size.square(16));
    expect(tester.getTopLeft(first).dx - tester.getTopRight(icon).dx, 6);
    expect(tester.getCenter(second).dy - tester.getCenter(first).dy, 35);
    expect(tester.widget<Text>(first).style?.fontSize, 13);
    // O ícone antigo de 18 fica centrado na coluna de 24.
    expect(tester.getSize(find.byIcon(Icons.copy)), const Size(24, 18));
    expect(tester.getCenter(find.text('Antigo')).dy - tester.getCenter(second).dy, 35.5);
    await tester.tap(second);
    await tester.pumpAndSettle();
    await close;
    expect(clicks, ['Remover']);
  });

  testWidgets('a segunda linha conserva o visto e o estado desativado', (tester) async {
    final form = TForm();
    final popup = form.add(TPopupMenu());
    popup.add(TMenuItem()
      ..caption = 'Conta'
      ..checked = true
      ..enabled = false
      ..setProperty('subtitle', 'Sem ligação')
      ..onClick = (_) => fail('Item desativado'));
    await tester.pumpWidget(RadApp(title: 'Conta', form: form));
    await tester.pumpAndSettle();
    final close = popup.popup(40, 100);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.text('Sem ligação'), findsOneWidget);
    await tester.tap(find.text('Sem ligação'));
    await tester.pumpAndSettle();
    expect(find.text('Sem ligação'), findsOneWidget);
    await tester.tapAt(const Offset(2, 2));
    await tester.pumpAndSettle();
    await close;
  });

  test('o formulário conserva os bytes, os valores explícitos e a omissão', () {
    final form = newFormModel('Form1');
    final menu = CompModel(type: 'TPopupMenu', name: 'Menu1')..parent = form;
    form.children.add(menu);
    final entry = CompModel(type: 'TMenuItem', name: 'Entry1')..parent = menu;
    menu.children.add(entry);
    entry.props['Caption'] = 'Histórico';
    for (final props in [
      <String, int>{},
      {'ItemHeight': 35, 'IconSize': 16, 'IconGap': 0, 'Font.Size': 13},
    ]) {
      entry.props.addAll(props);
      final bytes = encodeForm(form);
      final model = decodeForm(bytes);
      expect(encodeForm(model), bytes);
      final code = generateFormBase(model);
      for (final key in ['ItemHeight', 'IconSize', 'IconGap', 'Font.Size']) {
        final desc = metaOf('TMenuItem').prop(key);
        expect(desc, isNotNull, reason: key);
        final setter = '..${desc!.dart} = ';
        if (props.isEmpty) {
          expect(code, isNot(contains(setter)));
        } else {
          expect(code, contains('$setter${props[key]}'));
        }
      }
    }
  });
}
