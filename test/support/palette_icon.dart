// Prova visual reutilizável de um pictograma contra a paleta inteira.
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/ide/component_icons.dart';
import 'package:dartrad_studio/ide/material_icons.g.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void checkPaletteIcon(String type, String page, String icon) {
  test('$type tem desenho próprio e reserva Material em $page', () {
    expect(radComponents.singleWhere((c) => c.type == type).page, page);
    expect(hasRadGlyph(type), isTrue);
    expect(radMaterialIcons[icon], isNotNull);
    expect(radIcons[type], radMaterialIcons[icon]);
    expect(radIcons[type], isNot(Icons.widgets_outlined));
  });

  testWidgets('$type tem traço, realce e desenho distinto de toda a paleta', (tester) async {
    final types = {type, ...radGlyphTypes}.toList();
    const columns = 12;
    const side = 24;
    final key = GlobalKey();
    await tester.pumpWidget(MaterialApp(home: Center(child: RepaintBoundary(
      key: key,
      child: SizedBox(
        width: (columns * side).toDouble(),
        child: Wrap(children: [
          for (final type in types)
            RadComponentIcon(type, size: 24, color: Colors.black, accent: Colors.blue),
        ]),
      ),
    ))));
    expect(find.descendant(of: find.byKey(key), matching: find.byType(Icon)), findsNothing);
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
    final data = await tester.runAsync(() async {
      final image = await boundary.toImage();
      try {
        return await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      } finally {
        image.dispose();
      }
    });
    final pixels = data!.buffer.asUint8List();
    final rendered = <String, List<String>>{};
    final problems = <String>[];
    for (var i = 0; i < types.length; i++) {
      final current = types[i];
      final bytes = <int>[];
      var ink = 0, accent = 0;
      for (var y = 0; y < side; y++) {
        final row = (i ~/ columns * side + y) * columns * side;
        for (var x = 0; x < side; x++) {
          final p = (row + i % columns * side + x) * 4;
          bytes.addAll(pixels.getRange(p, p + 4));
          if (pixels[p + 3] < 100) continue;
          if (pixels[p + 2] > 80) {
            accent++;
          } else {
            ink++;
          }
        }
      }
      if (current == type && (ink == 0 || accent == 0)) {
        problems.add('$type sem traço ou realce ($ink, $accent)');
      }
      (rendered[base64Encode(bytes)] ??= []).add(current);
    }
    for (final group in rendered.values) {
      if (group.length > 1 && group.contains(type)) problems.add(group.join(' = '));
    }
    expect(problems, isEmpty);
  });
}
