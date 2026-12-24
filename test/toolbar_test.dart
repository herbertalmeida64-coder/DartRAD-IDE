// m5-ide-1-3-40 — TToolBar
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
  checkPaletteIcon('TToolBar', 'Layout', 'view_week_outlined');

  test('ao largar, os nomes e os alinhamentos são os da paleta', () {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    addTearDown(ctl.dispose);
    final root = newFormModel('Form1');
    ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'),
        [(root: root, code: initialUserUnit('Form1'))]);
    CompModel add(String type) => ctl.addComponent(type, ctl.active!.root, Offset.zero)!;
    expect(add('TToolBar').prop('Align'), 'alTop');
  });

  test('TToolBar tem exemplos nos dois idiomas', () {
    for (final lang in ['pt', 'en']) {
      final page = referenceMarkdown('TToolBar', lang: lang)!;
      expect(page, contains(lang == 'pt' ? '## Exemplo' : '## Example'));
    }
  });

  test('TToolBar na paleta, no gerador e na Ajuda nos dois idiomas', () {
    final meta = metaOf('TToolBar');
    expect(meta.hints, isNotEmpty);
    expect(radIcons[meta.type], isNotNull);
    expect(createRuntime(meta.type).className, meta.type);
    final form = decodeForm(File('Docs/exemplos/FormToolBar.rform').readAsStringSync());
    final code = generateFormBase(form);
    expect(code, contains('TToolBar()'));
    expect(form.children.firstWhere((c) => c.type == meta.type).type, meta.type);
    expect(encodeForm(decodeForm(encodeForm(form))), encodeForm(form));
    for (final lang in ['pt', 'en']) {
      expect(referenceMarkdown(meta.type, lang: lang), contains('TToolBar'));
    }
  });

  testWidgets('a barra alinha os botões e permite chegar ao último numa janela estreita', (tester) async {
    final form = TForm()..titleBar = false;
    final dynamic bar = form.add(createRuntime('TToolBar') as TControl);
    bar.setBounds(0, 0, 250, 70);
    var calls = 0;
    for (final name in ['Abrir', 'Gravar', 'Imprimir', 'Sair']) {
      bar.add(TButton()..caption = name..width = 95..height = 40..onClick = (_) => calls++);
    }
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    expect(tester.getCenter(find.text('Abrir')).dy, tester.getCenter(find.text('Gravar')).dy);
    await tester.tap(find.text('Abrir'));
    await tester.dragFrom(const Offset(215, 30), const Offset(-300, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(tester.takeException(), isNull);
  });
}
