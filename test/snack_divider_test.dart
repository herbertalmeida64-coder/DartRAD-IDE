// m5-ide-1-3-18. SnackBar e Divider.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (message, action, height) in [
    ('Pronto', null, 48), ('Pronto', 'Abrir', 48), ('Aviso\nSegunda linha', 'Abrir', 68),
  ]) {
    testWidgets('a mensagem flutuante mede $height px com ação $action', (tester) async {
      await tester.pumpWidget(MaterialApp(
        navigatorKey: radNavigatorKey,
        theme: ThemeData(useMaterial3: true, platform: TargetPlatform.android, visualDensity: VisualDensity.standard),
        home: const Scaffold(),
      ));
      showSnackBar(message, action: action);
      await tester.pumpAndSettle();
      final face = find.descendant(of: find.byType(SnackBar), matching: find.byType(Material)).first;
      expect(tester.getSize(face).height, height);
      if (action != null) expect(find.text(action), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold))).removeCurrentSnackBar();
      await tester.pumpAndSettle();
    });
  }

  testWidgets('a linha de 1 px ocupa 16, o espaço mantém 8 e o valor dado vence', (tester) async {
    final form = TForm()..m3Metrics = true..titleBar = false;
    final list = form.add(TItemList()
      ..itemCount = 2
      ..align = TAlign.alClient
      ..template = (item) { item.add(TLabel()..caption = 'Nome'); }
      ..separator = TItemSeparator.isGap);
    expect(list.separatorSize, 8);
    list.separator = TItemSeparator.isDivider;
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    await tester.pumpAndSettle();
    final divider = find.byType(Divider);
    expect(tester.getSize(divider).height, 16);
    expect(tester.widget<Divider>(divider).thickness, 1);
    list.separatorSize = 8;
    await tester.pumpAndSettle();
    expect(tester.getSize(divider).height, 8);
  });

  test('o código distingue SeparatorSize 8 de omissão sem alterar o formulário', () {
    final form = newFormModel('Form1');
    form.children.add(CompModel(type: 'TItemList', name: 'List1')
      ..parent = form
      ..props.addAll({'Separator': 'isDivider', 'SeparatorSize': 8}));
    final bytes = encodeForm(form);
    final copy = decodeForm(bytes);
    expect(encodeForm(copy), bytes);
    expect(generateFormBase(copy, m3Metrics: true), contains('..separatorSize = 8'));
  });
}
