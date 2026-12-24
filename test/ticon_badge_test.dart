import 'dart:ui' as ui;

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

final _shot = GlobalKey();

Future<void> _show(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(MaterialApp(
    home: Material(child: Center(child: RepaintBoundary(
      key: _shot,
      child: SizedBox(width: 128, height: 64, child: widget),
    ))),
  ));
  await tester.pumpAndSettle();
}

Future<List<int>> _pixels(WidgetTester tester) async {
  final surface = _shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await surface.toImage(pixelRatio: 1);
    try {
      final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } finally {
      image.dispose();
    }
  });
  return bytes!;
}

void main() {
  testWidgets('a omissão e o texto vazio conservam os píxeis do ícone original', (tester) async {
    const glyph = Icon(Icons.mail, size: 28, color: Colors.blue);
    await _show(tester, const ColoredBox(color: Colors.white, child: Center(child: glyph)));
    final original = await _pixels(tester);
    final icon = TIcon()
      ..icon = Icons.mail
      ..iconSize = 28
      ..iconColor = Colors.blue
      ..color = Colors.white;
    await _show(tester, Builder(builder: icon.build));
    expect(await _pixels(tester), orderedEquals(original));
    icon.setProperty('badge', '');
    await tester.pump();
    expect(find.byType(Badge), findsNothing);
    expect(await _pixels(tester), orderedEquals(original));

    icon.setProperty('badge', '3');
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);
    final withBadge = await _pixels(tester);
    expect(withBadge, isNot(orderedEquals(original)));
    // A referência usa o mesmo Badge Material que os destinos da barra.
    await _show(tester, const ColoredBox(color: Colors.white, child: Center(
      child: Badge(label: Text('3'), child: glyph),
    )));
    expect(withBadge, orderedEquals(await _pixels(tester)));
  });

  testWidgets('um número grande mantém o tamanho, a posição e o clique do ícone', (tester) async {
    final icon = TIcon()..icon = Icons.notifications;
    var clicks = 0;
    icon.onClick = (_) => clicks++;
    await _show(tester, Builder(builder: icon.build));
    final glyph = find.byIcon(Icons.notifications);
    final before = tester.getRect(glyph);
    icon.setProperty('badge', '123456789');
    await tester.pumpAndSettle();
    expect(find.text('123456789'), findsOneWidget);
    expect(tester.getRect(glyph), before);
    expect(tester.takeException(), isNull);
    await tester.tap(glyph);
    await tester.pump();
    expect(clicks, 1);
    icon.setProperty('badge', '');
    await tester.pump();
    expect(find.byType(Badge), findsNothing);
  });

  test('o inspetor e o gerador conservam o formulário antigo e escrevem o distintivo', () {
    final prop = metaOf('TIcon').prop('Badge');
    expect(prop?.type, PType.string);
    expect(prop?.def, '');
    final form = CompModel(type: 'TForm', name: 'Form1');
    final icon = CompModel(type: 'TIcon', name: 'Icon1');
    form.children.add(icon);
    final original = generateFormBase(form);
    icon.props['Badge'] = '';
    expect(generateFormBase(form), original);
    icon.props['Badge'] = '12';
    final saved = decodeForm(encodeForm(form));
    expect(saved.children.single.prop('Badge'), '12');
    expect(generateFormBase(saved), contains("..badge = '12'"));
  });
}
