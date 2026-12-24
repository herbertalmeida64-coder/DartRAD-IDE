// m5-ide-1-3-51. A aplicação decide o que fazer com um gesto sobre a linha.
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget page(TListView list, {TextDirection direction = TextDirection.ltr}) =>
      MaterialApp(home: Material(child: Directionality(textDirection: direction, child: Builder(builder: list.build))));

  testWidgets('sem eventos não há gestos nem alterações na lista', (tester) async {
    final list = TListView()..lines.assign(['Um', 'Dois']);
    await tester.pumpWidget(page(list));
    expect(find.byType(Dismissible), findsNothing);
    expect(metaOf('TListView').events, containsAll(['OnSwipeLeft', 'OnSwipeRight']));
  });

  for (final direction in TextDirection.values) {
    testWidgets('o sentido físico e o índice são os da linha em $direction', (tester) async {
      final gestures = <String>[];
      final list = TListView()
        ..items = [
          TListItem(title: 'Igual', section: 'A'),
          TListItem(title: 'Igual', section: 'B'),
          TListItem(title: 'Parado', enabled: false),
        ];
      list.onSwipeLeft = (sender) {
        gestures.add('L${list.itemIndex}:${list.selectedItem!.section}');
      };
      list.onSwipeRight = (sender) {
        gestures.add('R${list.itemIndex}:${list.selectedItem!.section}');
      };
      await tester.pumpWidget(page(list, direction: direction));
      expect(find.byType(Dismissible), findsNWidgets(2));
      await tester.drag(find.text('Igual').last, const Offset(-540, 0));
      await tester.pumpAndSettle();
      await tester.drag(find.text('Igual').first, const Offset(540, 0));
      await tester.pumpAndSettle();
      expect(gestures, ['L1:B', 'R0:A']);
      expect(find.text('Igual'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('um evento pode retirar a linha e o sentido sem ação fica livre', (tester) async {
    final list = TListView()..lines.assign(['Um', 'Dois']);
    list.onSwipeLeft = (sender) {
      expect(list.selectedItem!.title, 'Dois');
      list.lines.assign(['Um']);
    };
    await tester.pumpWidget(page(list));
    await tester.drag(find.text('Dois'), const Offset(540, 0));
    await tester.pumpAndSettle();
    expect(find.text('Dois'), findsOneWidget);
    await tester.drag(find.text('Dois'), const Offset(-540, 0));
    await tester.pumpAndSettle();
    expect(find.text('Dois'), findsNothing);
    expect(find.text('Um'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a lista reordenável preserva o toque e permite deslizar', (tester) async {
    final events = <String>[];
    final list = TListView()
      ..reorderable = true
      ..items = [TListItem(title: 'Um'), TListItem(title: 'Dois')]
      ..onItemClick = ((_) => events.add('toque'))
      ..onSwipeRight = (_) => events.add('direita');
    await tester.pumpWidget(page(list));
    await tester.tap(find.text('Um'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('Dois'), const Offset(540, 0));
    await tester.pumpAndSettle();
    expect(events, ['toque', 'direita']);
    expect(list.itemIndex, 1);
    list.enabled = false;
    await tester.pumpAndSettle();
    expect(find.byType(Dismissible), findsNothing);
  });
}
