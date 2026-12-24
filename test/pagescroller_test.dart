// m5-ide-1-3-46 — TPageScroller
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
  checkPaletteIcon('TPageScroller', 'Layout', 'swap_horiz');

  test('TPageScroller respeita o contrato da paleta', () {
    final page = metaOf('TPageScroller');
    expect(page.prop('Vertical'), isNull);
    expect(page.prop('Direction')?.enumType, 'TFlowDirection');
    expect(page.prop('Direction')?.def, 'fdRow');
  });

  test('TPageScroller tem exemplos nos dois idiomas', () {
    for (final lang in ['pt', 'en']) {
      final page = referenceMarkdown('TPageScroller', lang: lang)!;
      expect(page, contains(lang == 'pt' ? '## Exemplo' : '## Example'));
    }
  });

  test('TPageScroller na paleta, no gerador e na Ajuda nos dois idiomas', () {
    final meta = metaOf('TPageScroller');
    expect(meta.hints, isNotEmpty);
    expect(radIcons[meta.type], isNotNull);
    expect(createRuntime(meta.type).className, meta.type);
    final form = decodeForm(File('Docs/exemplos/FormPageScroller.rform').readAsStringSync());
    final code = generateFormBase(form);
    expect(code, contains('TPageScroller()'));
    expect(form.children.firstWhere((c) => c.type == meta.type).type, meta.type);
    expect(encodeForm(decodeForm(encodeForm(form))), encodeForm(form));
    for (final lang in ['pt', 'en']) {
      expect(referenceMarkdown(meta.type, lang: lang), contains('TPageScroller'));
    }
  });

  testWidgets('as setas deslocam o conteúdo até aos limites e de volta', (tester) async {
    final form = TForm()..titleBar = false;
    final dynamic pager = form.add(createRuntime('TPageScroller') as TControl);
    pager.setBounds(0, 0, 260, 74);
    pager.step = 500;
    for (final name in ['Abrir', 'Gravar', 'Imprimir', 'Sair']) {
      pager.add(TButton()..caption = name..width = 95..height = 40);
    }
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    await tester.pumpAndSettle();
    expect(find.text('Abrir').hitTestable(), findsOneWidget);
    expect(find.text('Sair').hitTestable(), findsNothing);
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(find.text('Sair').hitTestable(), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(find.text('Abrir').hitTestable(), findsOneWidget);
    pager.direction = TFlowDirection.fdColumn;
    pager.height = 230;
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.expand_more));
    await tester.pumpAndSettle();
    expect(find.text('Sair').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
