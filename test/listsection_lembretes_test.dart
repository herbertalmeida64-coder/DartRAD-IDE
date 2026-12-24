// m5-ide-1-3-48. Lembretes dos exemplos list_section_base e list_section_inset.
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/cupertino.dart' show CupertinoListSection, CupertinoListTile, CupertinoListTileChevron;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final grouped in [false, true]) {
    testWidgets('quadrado, dados adicionais, passo e toque com InsetGrouped=$grouped', (tester) async {
      addTearDown(tester.view.reset);
      const titles = ['Abrir', 'Enviar', 'Consultar'];
      const notes = ['', 'Indisponível', 'Há 12 dias'];
      const colors = [Colors.green, Colors.red, Colors.orange];
      final section = TListSection()
        ..header = 'Lembretes'
        ..insetGrouped = grouped;
      final clicks = <String>[];
      final originals = <Widget>[];
      for (var i = 0; i < titles.length; i++) {
        final title = Text(titles[i]);
        final lead = Container(width: double.infinity, height: double.infinity, color: colors[i]);
        final trail = i == 1 ? null : const CupertinoListTileChevron();
        final info = notes[i].isEmpty ? null : Text(notes[i]);
        originals.add(grouped
            ? CupertinoListTile.notched(title: title, leading: lead, additionalInfo: info, trailing: trail)
            : CupertinoListTile(title: title, leading: lead, additionalInfo: info, trailing: trail));
        section.add(TListTile()
          ..caption = titles[i]
          ..style = TListTileStyle.lsCupertino
          ..chevron = i != 1
          ..setProperty('notched', grouped)
          ..setProperty('additionalInfo', notes[i])
          ..setProperty('leadingColor', colors[i])
          ..onClick = i == 1 ? null : (_) => clicks.add(titles[i]));
      }
      const header = Text('Lembretes');
      final original = grouped
          ? CupertinoListSection.insetGrouped(header: header, children: originals)
          : CupertinoListSection(header: header, children: originals);
      Widget page(Widget child) => MaterialApp(home: Material(child: SingleChildScrollView(child: child)));
      for (final size in [const Size(400, 1000), const Size(1280, 900)]) {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        await tester.pumpWidget(page(original));
        final positions = [for (final title in titles) tester.getRect(find.text(title))];
        final inset = positions.first.left - tester.getTopLeft(find.text('Lembretes')).dx;
        expect(inset, closeTo(grouped ? 56 : 44, 1));
        expect(positions[1].center.dy - positions[0].center.dy, closeTo(grouped ? 55 : 45, 1));
        await tester.pumpWidget(page(Builder(builder: section.build)));
        await tester.pumpAndSettle();
        expect(find.text(notes[1]), findsOneWidget);
        expect(find.text(notes[2]), findsOneWidget);
        expect(find.byType(CupertinoListTileChevron), findsNWidgets(2));
        for (var i = 0; i < titles.length; i++) {
          final tile = tester.widget<CupertinoListTile>(find.byType(CupertinoListTile).at(i));
          expect((tile.leading as ColoredBox).color, colors[i]);
          expect(tester.getRect(find.text(titles[i])), positions[i]);
        }
        clicks.clear();
        for (final title in titles.reversed) {
          await tester.tap(find.text(title));
          await tester.pumpAndSettle();
        }
        expect(clicks, ['Consultar', 'Abrir']);
      }
      for (final prop in ['LeadingColor', 'AdditionalInfo', 'Notched']) {
        expect(metaOf('TListTile').prop(prop), isNotNull);
      }
    });
  }
}
