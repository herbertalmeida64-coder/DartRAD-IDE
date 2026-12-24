// m5-ide-1-3-45 — THeaderControl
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
  checkPaletteIcon('THeaderControl', 'Layout', 'view_column');

  test('THeaderControl tem exemplos nos dois idiomas', () {
    for (final lang in ['pt', 'en']) {
      final page = referenceMarkdown('THeaderControl', lang: lang)!;
      expect(page, contains(lang == 'pt' ? '## Exemplo' : '## Example'));
    }
  });

  test('THeaderControl na paleta, no gerador e na Ajuda nos dois idiomas', () {
    final meta = metaOf('THeaderControl');
    expect(meta.hints, isNotEmpty);
    expect(radIcons[meta.type], isNotNull);
    expect(createRuntime(meta.type).className, meta.type);
    final form = decodeForm(File('Docs/exemplos/FormHeaderControl.rform').readAsStringSync());
    final code = generateFormBase(form);
    expect(code, contains('THeaderControl()'));
    expect(code, contains('.onSectionClick'));
    expect(encodeForm(decodeForm(encodeForm(form))), encodeForm(form));
    for (final lang in ['pt', 'en']) {
      expect(referenceMarkdown(meta.type, lang: lang), contains('OnSectionClick'));
    }
  });

  testWidgets('o cabeçalho distingue a escolha do arrasto de uma divisão', (tester) async {
    final form = TForm()..titleBar = false;
    final dynamic header = form.add(createRuntime('THeaderControl') as TControl);
    header.setBounds(0, 0, 320, 44);
    header.sections.assign(['Nome', 'Cidade']);
    header.sectionWidth = 120;
    final events = <String>[];
    header.onSectionClick = (TComponent sender) => events.add('click ${header.itemIndex}');
    header.onSectionResize = (TComponent sender) => events.add('resize ${header.itemIndex}');
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    await tester.tap(find.text('Cidade'));
    expect(events, ['click 1']);
    await tester.dragFrom(const Offset(116, 20), const Offset(65, 0));
    await tester.pumpAndSettle();
    expect(header.widthOf(0), greaterThan(120));
    expect(header.widthOf(1), 120);
    expect(events.last, 'resize 0');
    header.sections.clear();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
