// m5-ide-1-3-5. A altura de uma linha Material depende do subtítulo, não dos ícones.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TListTile _tile(int lines, bool icons) => TListTile()
  ..caption = 'Dia'
  ..subtitle = lines == 1 ? '' : 'Hoje'
  ..threeLine = lines == 3
  ..icon = icons ? Icons.today : null
  ..trailingIcon = icons ? Icons.chevron_right : null
  ..width = 360;

void main() {
  for (final (lines, normal, dense) in [(1, 56, 48), (2, 72, 64), (3, 88, 76)]) {
    for (final icons in [false, true]) {
      testWidgets('ListTile de $lines linha(s), ícones=$icons, com e sem AutoSize', (tester) async {
        final tile = _tile(lines, icons);
        final panel = TFlowPanel()
          ..alignItems = TFlowAlign.faStart
          ..padding = 0
          ..gap = 0;
        panel.add(tile);
        const native = ValueKey('nativa');
        for (final compact in [false, true]) {
          tile.dense = compact;
          await tester.pumpWidget(MaterialApp(
            theme: ThemeData(
              useMaterial3: true,
              platform: TargetPlatform.android,
              visualDensity: VisualDensity.standard,
            ),
            home: Material(child: Column(children: [
              SizedBox(
                width: 360,
                child: ListTile(
                  key: native,
                  title: const Text('Dia'),
                  subtitle: lines == 1 ? null : const Text('Hoje'),
                  isThreeLine: lines == 3,
                  dense: compact,
                  leading: icons ? const Icon(Icons.today) : null,
                  trailing: icons ? const Icon(Icons.chevron_right) : null,
                ),
              ),
              Builder(builder: panel.build),
            ])),
          ));
          await tester.pumpAndSettle();
          final reference = tester.getSize(find.byKey(native));
          expect(reference.height, compact ? dense : normal);
          for (final auto in [true, false]) {
            tile.autoSize = auto;
            await tester.pumpAndSettle();
            expect(tester.getSize(find.byKey(ObjectKey(tile))), reference);
          }
        }
      });
    }
  }

  testWidgets('em posição fixa, a linha acompanha o subtítulo até receber Height', (tester) async {
    final form = TForm()..titleBar = false;
    final tile = form.add(_tile(1, true));
    await tester.pumpWidget(MaterialApp(home: Material(child: RadLayout(container: form))));
    final slot = find.byWidgetPredicate((w) => w is LayoutId && w.id == tile);
    Future<void> check(int expected) async {
      await tester.pumpAndSettle();
      expect(tester.getSize(slot).height, expected);
    }

    await check(56);
    tile.subtitle = 'Hoje';
    await check(72);
    tile.threeLine = true;
    await check(88);
    tile.dense = true;
    await check(76);
    final height = metaOf('TListTile').prop('Height')!;
    FormDoc.applyToMirror(tile, height, 96);
    await check(96);
    tile.dense = false;
    await check(96);
    FormDoc.applyToMirror(tile, height, null);
    await check(88);
    // O inspetor permite apagar o subtítulo antes de desligar ThreeLine.
    tile.subtitle = '';
    await check(88);
    expect(tester.takeException(), isNull);
    tile.threeLine = false;
    await check(56);
  });

  test('o estilo Cupertino e as alturas explícitas mantêm as medidas anteriores', () {
    final tile = _tile(1, false)..style = TListTileStyle.lsCupertino;
    expect(tile.height, 25);
    tile.height = 25;
    tile.style = TListTileStyle.lsMaterial;
    tile.subtitle = 'Hoje';
    expect(tile.height, 25);
  });

  test('o .rform conserva os bytes e o código preserva o Height dado', () {
    final form = newFormModel('Form1');
    final child = CompModel(type: 'TListTile', name: 'C1')
      ..parent = form
      ..props.addAll({'AutoSize': false, 'Caption': 'Dia'});
    form.children.add(child);
    for (final height in [25, 64, null]) {
      if (height == null) {
        child.props.remove('Height');
      } else {
        child.props['Height'] = height;
      }
      final bytes = encodeForm(form);
      final model = decodeForm(bytes);
      final code = generateFormBase(model);
      expect(encodeForm(model), bytes);
      if (height == null) {
        expect(code, isNot(contains('..height = ')));
      } else {
        expect(code, contains('..height = $height'));
      }
    }
  });
}
