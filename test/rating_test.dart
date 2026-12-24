// m5-ide-1-3-36 — TRating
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
  checkPaletteIcon('TRating', 'Additional', 'star_half');

  test('TRating tem exemplos nos dois idiomas', () {
    for (final lang in ['pt', 'en']) {
      final page = referenceMarkdown('TRating', lang: lang)!;
      expect(page, contains(lang == 'pt' ? '## Exemplo' : '## Example'));
    }
  });

  test('TRating na paleta, no gerador e na Ajuda nos dois idiomas', () {
    final meta = metaOf('TRating');
    expect(meta.hints, isNotEmpty);
    expect(radIcons[meta.type], isNotNull);
    expect(createRuntime(meta.type).className, meta.type);
    final form = decodeForm(File('Docs/exemplos/FormRating.rform').readAsStringSync());
    final code = generateFormBase(form);
    expect(code, contains('TRating()'));
    expect(code, contains('.onChange'));
    expect(encodeForm(decodeForm(encodeForm(form))), encodeForm(form));
    for (final lang in ['pt', 'en']) {
      expect(referenceMarkdown(meta.type, lang: lang), contains('OnChange'));
    }
  });

  testWidgets('a escolha marca estrelas, respeita o limite e o modo de leitura', (tester) async {
    final form = TForm()..titleBar = false;
    final dynamic rating = form.add(createRuntime('TRating') as TControl);
    rating.setBounds(0, 0, 240, 48);
    var changes = 0;
    rating.onChange = (TComponent sender) => changes++;
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    expect(find.byIcon(Icons.star_border), findsNWidgets(5));
    await tester.tap(find.byType(IconButton).at(2));
    await tester.pumpAndSettle();
    expect(rating.value, 3);
    expect(find.byIcon(Icons.star), findsNWidgets(3));
    rating.readOnly = true;
    await tester.pump();
    await tester.tap(find.byType(IconButton).first);
    expect(changes, 1);
    rating.starCount = 2;
    expect(rating.value, 2);
    rating.starCount = 100000;
    rating.width = 100;
    await tester.pumpAndSettle();
    expect(find.byType(IconButton), findsNWidgets(10));
    expect(tester.takeException(), isNull);
  });
}
