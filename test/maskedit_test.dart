// m5-ide-1-3-43 — TMaskEdit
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
  checkPaletteIcon('TMaskEdit', 'Standard', 'password');

  test('ao largar, os nomes e os alinhamentos são os da paleta', () {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    addTearDown(ctl.dispose);
    final root = newFormModel('Form1');
    ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'),
        [(root: root, code: initialUserUnit('Form1'))]);
    CompModel add(String type) => ctl.addComponent(type, ctl.active!.root, Offset.zero)!;
    expect(add('TMaskEdit').prop('Text'), 'MaskEdit1');
  });

  testWidgets('máscara de algarismos, letras e alfanuméricos, limite e ícones', (tester) async {
    final meta = metaOf('TMaskEdit');
    for (final k in ['MaxLength', 'ErrorText', 'HelperText', 'PrefixIcon', 'SuffixIcon', 'FlutterMetrics', 'Filled', 'Outlined']) {
      expect(meta.prop(k), isNotNull, reason: k);
    }
    final form = TForm()..titleBar = false;
    final edit = form.add(TMaskEdit()
      ..width = 320
      ..height = 80
      ..prefixIcon = Icons.key
      ..maxLength = 6
      ..editMask = 'L#-A00');
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    expect(find.byIcon(Icons.key), findsOneWidget);
    await tester.enterText(find.byType(TextField), '1D7!z3x49');
    expect(edit.text, 'D7-z34');
  });

  test('TMaskEdit tem exemplos nos dois idiomas', () {
    for (final lang in ['pt', 'en']) {
      final page = referenceMarkdown('TMaskEdit', lang: lang)!;
      expect(page, contains(lang == 'pt' ? '## Exemplo' : '## Example'));
      expect(page, contains('Delphi'));
    }
  });

  test('TMaskEdit na paleta, no gerador e na Ajuda nos dois idiomas', () {
    final meta = metaOf('TMaskEdit');
    expect(meta.hints, isNotEmpty);
    expect(radIcons[meta.type], isNotNull);
    expect(createRuntime(meta.type).className, meta.type);
    final form = decodeForm(File('Docs/exemplos/FormMaskEdit.rform').readAsStringSync());
    final code = generateFormBase(form);
    expect(code, contains('TMaskEdit()'));
    expect(code, contains('.onChange'));
    expect(encodeForm(decodeForm(encodeForm(form))), encodeForm(form));
    for (final lang in ['pt', 'en']) {
      expect(referenceMarkdown(meta.type, lang: lang), contains('OnChange'));
    }
  });

  testWidgets('a máscara filtra, insere o separador e conserva a posição do cursor', (tester) async {
    final form = TForm()..titleBar = false;
    final dynamic edit = form.add(createRuntime('TMaskEdit') as TControl);
    edit.setBounds(0, 0, 270, 50);
    edit.editMask = '0000-000';
    final seen = <String>[];
    edit.onChange = (TComponent sender) => seen.add(edit.text as String);
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    await tester.enterText(find.byType(TextField), '12a34-56x78');
    expect(edit.text, '1234-567');
    expect(seen.last, '1234-567');
    tester.testTextInput.updateEditingValue(const TextEditingValue(
      text: '1294-567', selection: TextSelection.collapsed(offset: 3),
    ));
    await tester.pump();
    expect(edit.controller.selection.baseOffset, 3);
    edit.editMask = 'LL-00';
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'AB1x23');
    expect(edit.text, 'AB-12');
    edit.editMask = '';
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'sem máscara');
    expect(edit.text, 'sem máscara');
    expect(tester.takeException(), isNull);
  });
}
