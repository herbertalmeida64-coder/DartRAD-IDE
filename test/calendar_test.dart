// m5-ide-1-3-44 — TCalendar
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
  checkPaletteIcon('TCalendar', 'Additional', 'calendar_month');

  test('TCalendar tem exemplos nos dois idiomas', () {
    for (final lang in ['pt', 'en']) {
      final page = referenceMarkdown('TCalendar', lang: lang)!;
      expect(page, contains(lang == 'pt' ? '## Exemplo' : '## Example'));
    }
  });

  test('TCalendar na paleta, no gerador e na Ajuda nos dois idiomas', () {
    final meta = metaOf('TCalendar');
    expect(meta.hints, isNotEmpty);
    expect(radIcons[meta.type], isNotNull);
    expect(createRuntime(meta.type).className, meta.type);
    final form = decodeForm(File('Docs/exemplos/FormCalendar.rform').readAsStringSync());
    final code = generateFormBase(form);
    expect(code, contains('TCalendar()'));
    expect(code, contains('.onChange'));
    expect(encodeForm(decodeForm(encodeForm(form))), encodeForm(form));
    for (final lang in ['pt', 'en']) {
      expect(referenceMarkdown(meta.type, lang: lang), contains('OnChange'));
    }
  });

  testWidgets('o mês fica no formulário, permite escolher e respeita os limites', (tester) async {
    final form = TForm()..titleBar = false;
    final dynamic cal = form.add(createRuntime('TCalendar') as TControl);
    cal.setBounds(0, 0, 360, 380);
    cal.firstDate = '2026-04-04';
    cal.lastDate = '2026-04-20';
    cal.dateText = '2026-04-09';
    var changes = 0;
    cal.onChange = (TComponent sender) => changes++;
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarDatePicker), findsOneWidget);
    await tester.tap(find.text('16').hitTestable().first);
    await tester.pumpAndSettle();
    expect(cal.dateText, '2026-04-16');
    expect(changes, 1);
    cal.date = DateTime(2026, 6, 1);
    await tester.pumpAndSettle();
    expect(cal.date, DateTime(2026, 4, 20));
    cal.lastDate = '2024-01-03';
    cal.width = 180;
    cal.height = 160;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
