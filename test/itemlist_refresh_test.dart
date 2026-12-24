// TItemList.refresh(): refaz os itens à vista quando os dados do código mudam sem o itemCount mudar
// (como o TWidgetHost.refresh). O importador usa-o para as listas com builder.
import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/insight.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('refresh() refaz os itens à vista com os dados novos (o itemCount igual)', (tester) async {
    final nomes = ['Ana', 'Rui', 'Eva'];
    final f = TForm()
      ..titleBar = false
      ..width = 300
      ..height = 400;
    final list = f.add(TItemList()
      ..itemCount = nomes.length
      ..setBounds(0, 0, 300, 400));
    list.template = (item) {
      item.add(TLabel()..name = 'Nome');
    };
    list.onItem = (item) {
      (item['Nome']! as TLabel).caption = nomes[item.index];
    };
    await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
    await tester.pumpAndSettle();
    expect(find.text('Rui'), findsOneWidget);

    nomes[1] = 'Rita';
    await tester.pump();
    expect(find.text('Rita'), findsNothing, reason: 'sem refresh, a lista não sabe que os dados mudaram');

    list.refresh();
    await tester.pump();
    expect(find.text('Rita'), findsOneWidget);
    expect(find.text('Rui'), findsNothing);
    expect(find.text('Ana'), findsOneWidget);
  });

  test('no insight e na referência, em pt e en', () {
    expect(membersOf('TItemList').any((m) => m.name == 'refresh'), isTrue);
    expect(referenceMarkdown('TItemList', lang: 'pt'), contains('Refaz os itens à vista'));
    expect(referenceMarkdown('TItemList', lang: 'en'), contains('Rebuilds the items on screen'));
  });
}
