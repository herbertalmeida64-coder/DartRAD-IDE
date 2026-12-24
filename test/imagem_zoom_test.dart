// m5-ide-1-3-52. Avatar e ampliação da imagem, com dados locais.
import 'dart:convert';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// O mesmo PNG de 2 × 1 px de image_auto_size_test.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAIAAAABCAYAAAD0In+KAAAADklEQVR4nGNQSFjwH4QBEEMEP50vWE4AAAAASUVORK5CYII=',
);

void main() {
  Widget page(TImage image) => MaterialApp(home: Material(child: Center(child: SizedBox(
    width: 160,
    height: 100,
    child: Builder(builder: image.build),
  ))));

  testWidgets('o avatar é redondo numa caixa retangular e usa a imagem em memória', (tester) async {
    final image = TImage()
      ..bytes = _png
      ..color = Colors.blue
      ..borderRadius = 8
      ..setProperty('circular', true);
    await tester.pumpWidget(page(image));
    final clip = find.byType(ClipOval);
    expect(clip, findsOneWidget);
    expect(tester.getSize(clip), const Size.square(100));
    expect(tester.getCenter(clip), tester.getCenter(find.byType(Material).last));
    final photo = tester.widget<Image>(find.byType(Image));
    expect(photo.image, isA<MemoryImage>());
    expect(photo.fit, BoxFit.cover);
    expect(find.byType(InteractiveViewer), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ampliar mantém o toque e o recorte circular', (tester) async {
    var taps = 0;
    final image = TImage()
      ..bytes = _png
      ..setProperty('zoomEnabled', true)
      ..setProperty('circular', true)
      ..onClick = (_) => taps++;
    await tester.pumpWidget(page(image));
    final zoom = find.byType(InteractiveViewer);
    expect(find.descendant(of: find.byType(ClipOval), matching: zoom), findsOneWidget);
    await tester.tap(zoom);
    await tester.pumpAndSettle();
    expect(taps, 1);
    final center = tester.getCenter(zoom);
    final a = await tester.startGesture(center - const Offset(10, 0), pointer: 1);
    final b = await tester.startGesture(center + const Offset(10, 0), pointer: 2);
    for (var i = 0; i < 6; i++) {
      await a.moveBy(const Offset(-6, 0));
      await b.moveBy(const Offset(6, 0));
      await tester.pump();
    }
    final transform = find.descendant(of: zoom, matching: find.byType(Transform));
    expect(tester.widgetList<Transform>(transform).any((w) => w.transform.getMaxScaleOnAxis() > 1), isTrue);
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a altura automática usa a largura do avatar e oculta a imagem vazia', (tester) async {
    final panel = TFlowPanel()..padding = 0;
    final img = panel.add(TImage()
      ..autoSize = true
      ..hideWhenEmpty = true
      ..setProperty('circular', true)
      ..setProperty('zoomEnabled', true));
    await tester.pumpWidget(MaterialApp(home: Material(child: Center(child: SizedBox(
      width: 120,
      child: SingleChildScrollView(child: Builder(builder: panel.build)),
    )))));
    expect(find.byType(ClipOval), findsNothing);
    img.bytes = _png;
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(ClipOval)), const Size.square(120));
    img.bytes = null;
    await tester.pumpAndSettle();
    expect(find.byType(ClipOval), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('nenhum modo fica ligado nos formulários antigos', () {
    final form = newFormModel('Form1');
    final img = CompModel(type: 'TImage', name: 'Image1')..parent = form;
    form.children.add(img);
    final bytes = encodeForm(form);
    final old = decodeForm(bytes);
    expect(encodeForm(old), bytes);
    final code = generateFormBase(old);
    for (final name in ['Circular', 'ZoomEnabled']) {
      final prop = metaOf('TImage').prop(name);
      expect(prop?.def, false, reason: name);
      expect(code, isNot(contains('..${prop!.dart}')));
      img.props[name] = true;
      expect(generateFormBase(decodeForm(encodeForm(form))), contains('..${prop.dart} = true'));
    }
  });
}
