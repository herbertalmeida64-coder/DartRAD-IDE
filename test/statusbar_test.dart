// m5-ide-1-3-41 — TStatusBar
import 'dart:io';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'support/palette_icon.dart';

void main() {
  checkPaletteIcon('TStatusBar', 'Layout', 'view_column_outlined');

  test('ao largar, os nomes e os alinhamentos são os da paleta', () {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    addTearDown(ctl.dispose);
    final root = newFormModel('Form1');
    ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'),
        [(root: root, code: initialUserUnit('Form1'))]);
    CompModel add(String type) => ctl.addComponent(type, ctl.active!.root, Offset.zero)!;
    expect(add('TStatusBar').prop('Align'), 'alBottom');
  });

  test('TStatusBar tem exemplos nos dois idiomas', () {
    for (final lang in ['pt', 'en']) {
      final page = referenceMarkdown('TStatusBar', lang: lang)!;
      expect(page, contains(lang == 'pt' ? '## Exemplo' : '## Example'));
    }
  });

  test('TStatusBar na paleta, no gerador e na Ajuda nos dois idiomas', () {
    final meta = metaOf('TStatusBar');
    expect(meta.hints, isNotEmpty);
    expect(radIcons[meta.type], isNotNull);
    expect(createRuntime(meta.type).className, meta.type);
    final form = decodeForm(File('Docs/exemplos/FormStatusBar.rform').readAsStringSync());
    final code = generateFormBase(form);
    expect(code, contains('TStatusBar()'));
    expect(code, contains('.onPanelClick'));
    expect(encodeForm(decodeForm(encodeForm(form))), encodeForm(form));
    for (final lang in ['pt', 'en']) {
      expect(referenceMarkdown(meta.type, lang: lang), contains('OnPanelClick'));
    }
  });

  testWidgets('a barra passa de texto simples a painéis e identifica o toque', (tester) async {
    final form = TForm()..titleBar = false;
    final dynamic bar = form.add(createRuntime('TStatusBar') as TControl);
    bar.setBounds(0, 0, 360, 32);
    bar.caption = 'Pronto';
    var clicked = -1;
    bar.onPanelClick = (TComponent sender) => clicked = bar.itemIndex as int;
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    expect(find.text('Pronto'), findsOneWidget);
    bar.panels.assign(['Linha 3', 'Coluna 10', 'Inserir']);
    await tester.pumpAndSettle();
    expect(find.text('Pronto'), findsNothing);
    await tester.tap(find.text('Coluna 10'));
    expect(clicked, 1);
    bar.panels[1] = 'Coluna 11';
    bar.width = 120;
    await tester.pumpAndSettle();
    expect(find.text('Coluna 11'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
