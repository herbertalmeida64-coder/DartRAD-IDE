// TImage num contentor que flui: com AutoSize a altura é proporcional à largura (a da imagem),
// e com HideWhenEmpty não ocupa espaço enquanto não há imagem ou quando ela falha.
import 'dart:convert';
import 'dart:typed_data';

import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um PNG de 2 × 1 píxeis (largura dupla da altura).
final Uint8List _png2x1 = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAIAAAABCAYAAAD0In+KAAAADklEQVR4nGNQSFjwH4QBEEMEP50vWE4AAAAASUVORK5CYII=',
);

({TForm form, TImage image}) _form() {
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 600;
  final col = f.add(
    TFlowPanel()
      ..padding = 0
      ..gap = 10
      ..autoSize = false
      ..setBounds(0, 0, 400, 600),
  );
  col.add(
    TLabel()
      ..caption = 'antes'
      ..setBounds(0, 0, 100, 20),
  );
  final img = col.add(TImage()..setBounds(0, 0, 160, 160));
  col.add(
    TLabel()
      ..caption = 'depois'
      ..setBounds(0, 0, 100, 20),
  );
  return (form: f, image: img);
}

Future<void> _show(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(400, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'App', form: f));
  await tester.pumpAndSettle();
}

double _top(WidgetTester tester, String text) => tester.getTopLeft(find.text(text)).dy;

void main() {
  testWidgets('como era: sem imagem, a TImage ocupa o Height dela', (tester) async {
    final x = _form();
    await _show(tester, x.form);
    final a = tester.getRect(find.text('antes'));
    expect(_top(tester, 'depois'), a.bottom + 10 + 160 + 10);
  });

  testWidgets('HideWhenEmpty: sem imagem não ocupa espaço, nem o intervalo', (tester) async {
    final x = _form();
    x.image.hideWhenEmpty = true;
    await _show(tester, x.form);
    final a = tester.getRect(find.text('antes'));
    expect(_top(tester, 'depois'), a.bottom + 10);
  });

  testWidgets('AutoSize: com imagem, a largura toda e a altura proporcional (2:1 → 400 × 200)', (tester) async {
    final x = _form();
    x.image
      ..hideWhenEmpty = true
      ..autoSize = true;
    await _show(tester, x.form);
    await tester.runAsync(() async {
      x.image.bytes = _png2x1;
      await tester.pump();
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final a = tester.getRect(find.text('antes'));
    final img = tester.getRect(find.byType(Image));
    expect(img.width, 400);
    expect(img.height, 200);
    expect(_top(tester, 'depois'), a.bottom + 10 + 200 + 10);

    // Tirar a imagem volta a encolher.
    x.image.bytes = null;
    await tester.pumpAndSettle();
    expect(_top(tester, 'depois'), a.bottom + 10);
  });

  testWidgets('HideWhenEmpty: uma imagem que falha deixa de ocupar espaço, e o OnError corre', (tester) async {
    final x = _form();
    var errors = 0;
    x.image
      ..hideWhenEmpty = true
      ..onError = (_) => errors++;
    await _show(tester, x.form);
    await tester.runAsync(() async {
      x.image.picture = 'http://127.0.0.1:9/capa.png'; // não responde
      for (var i = 0; i < 5; i++) {
        await tester.pump();
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    await tester.pumpAndSettle();
    tester.takeException();
    final a = tester.getRect(find.text('antes'));
    expect(_top(tester, 'depois'), a.bottom + 10);
    expect(errors, 1);
  });

  test('metadados e ajuda', () {
    final props = radMeta['TImage']!.props;
    expect(props.firstWhere((p) => p.key == 'AutoSize').def, false);
    expect(props.firstWhere((p) => p.key == 'HideWhenEmpty').def, false);
    for (final k in ['AutoSize', 'HideWhenEmpty']) {
      expect(propHelp('TImage', k, lang: 'pt'), contains('imagem'));
      expect(propHelp('TImage', k, lang: 'en'), contains('image'));
    }
  });
}
