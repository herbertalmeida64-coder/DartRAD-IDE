// m5-ide-1-3-35 — TPaintBox
import 'dart:io';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/palette_icon.dart';

void main() {
  checkPaletteIcon('TPaintBox', 'Additional', 'brush_outlined');

  test('TPaintBox tem exemplos nos dois idiomas', () {
    for (final lang in ['pt', 'en']) {
      final page = referenceMarkdown('TPaintBox', lang: lang)!;
      expect(page, contains(lang == 'pt' ? '## Exemplo' : '## Example'));
    }
  });

  test('TPaintBox na paleta, no gerador e na Ajuda nos dois idiomas', () {
    final meta = metaOf('TPaintBox');
    expect(meta.hints, isNotEmpty);
    expect(radIcons[meta.type], isNotNull);
    expect(createRuntime(meta.type).className, meta.type);
    final form = decodeForm(File('Docs/exemplos/FormPaintBox.rform').readAsStringSync());
    final code = generateFormBase(form);
    expect(code, contains('TPaintBox()'));
    expect(code, contains('.onPaint'));
    expect(encodeForm(decodeForm(encodeForm(form))), encodeForm(form));
    for (final lang in ['pt', 'en']) {
      expect(referenceMarkdown(meta.type, lang: lang), contains('OnPaint'));
    }
  });

  testWidgets('a tela só está acessível no OnPaint e repaint volta a pintar', (tester) async {
    final form = TForm()..titleBar = false;
    final dynamic box = form.add(createRuntime('TPaintBox') as TControl);
    box.setBounds(10, 10, 160, 90);
    final sizes = <Size>[];
    box.onPaint = (TComponent sender) {
      expect(sender, same(box));
      sizes.add(box.paintSize as Size);
      (box.canvas as Canvas).drawCircle(const Offset(15, 20), 8, Paint());
    };
    var clicks = 0;
    box.onClick = (TComponent sender) => clicks++;
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    await tester.pumpAndSettle();
    expect(sizes.last, const Size(160, 90));
    expect(box.canvas, isNull);
    final before = sizes.length;
    box.repaint();
    await tester.pump();
    expect(sizes.length, greaterThan(before));
    box.width = 180;
    await tester.pumpAndSettle();
    expect(sizes.last.width, 180);
    await tester.tapAt(const Offset(20, 20));
    expect(clicks, 1);
    expect(tester.takeException(), isNull);
  });
}
