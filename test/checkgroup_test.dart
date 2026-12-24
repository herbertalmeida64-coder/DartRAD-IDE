// m5-ide-1-3-37 — TCheckGroup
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
import 'package:dartrad_studio/ui/modern/property_groups.dart';
import 'support/palette_icon.dart';

void main() {
  checkPaletteIcon('TCheckGroup', 'Standard', 'checklist');

  test('ao largar, os nomes e os alinhamentos são os da paleta', () {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    addTearDown(ctl.dispose);
    final root = newFormModel('Form1');
    ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'),
        [(root: root, code: initialUserUnit('Form1'))]);
    CompModel add(String type) => ctl.addComponent(type, ctl.active!.root, Offset.zero)!;
    expect(add('TCheckGroup').prop('Caption'), 'CheckGroup1');
  });

  testWidgets('a moldura do grupo, letra, colunas e seleção acompanham o inspetor', (tester) async {
    final meta = metaOf('TCheckGroup');
    expect(meta.events, ['OnClick']);
    expect(meta.prop('CaptionKey'), isNotNull);
    expect(meta.prop('Columns')?.def, 1);
    expect(meta.prop('AutoSize')?.def, true);
    expect(meta.prop('Font.Size'), isNotNull);
    final names = sortForInspector(meta.props.map((p) => p.key));
    expect(names[names.indexOf('Items') + 1], 'CheckedIndices');
    final form = TForm()..titleBar = false;
    final group = form.add(TCheckGroup()
      ..width = 320
      ..height = 200
      ..fontSize = 17
      ..setProperty('caption', 'Canais')
      ..setProperty('columns', 2)
      ..checkedIndices = '0,xx,2,2,-1,88');
    group.items.assign(['Email', 'SMS', 'Chat', 'Telefone']);
    expect(group.checkedIndices, '0,2');
    var changed = -1;
    group.onClick = (_) => changed = group.itemIndex;
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    expect(tester.getCenter(find.text('Email')).dy, tester.getCenter(find.text('Chat')).dy);
    expect(tester.getCenter(find.text('Email')).dy, lessThan(tester.getCenter(find.text('SMS')).dy));
    expect(tester.widget<Text>(find.text('Chat')).style?.fontSize, 17);
    await tester.tap(find.text('SMS'));
    await tester.pumpAndSettle();
    expect(changed, 1);
    expect(group.checkedIndices, '0,1,2');
    group.setProperty('columns', 100000);
    group.width = 100;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('TCheckGroup tem exemplos nos dois idiomas', () {
    for (final lang in ['pt', 'en']) {
      final page = referenceMarkdown('TCheckGroup', lang: lang)!;
      expect(page, contains(lang == 'pt' ? '## Exemplo' : '## Example'));
    }
  });

  test('TCheckGroup na paleta, no gerador e na Ajuda nos dois idiomas', () {
    final meta = metaOf('TCheckGroup');
    expect(meta.hints, isNotEmpty);
    expect(radIcons[meta.type], isNotNull);
    expect(createRuntime(meta.type).className, meta.type);
    final form = decodeForm(File('Docs/exemplos/FormCheckGroup.rform').readAsStringSync());
    final code = generateFormBase(form);
    expect(code, contains('TCheckGroup()'));
    expect(code, contains('.onClick'));
    expect(encodeForm(decodeForm(encodeForm(form))), encodeForm(form));
    for (final lang in ['pt', 'en']) {
      expect(referenceMarkdown(meta.type, lang: lang), contains('OnClick'));
    }
  });

  testWidgets('a seleção é múltipla e o evento identifica a linha', (tester) async {
    final form = TForm()..titleBar = false;
    final dynamic group = form.add(createRuntime('TCheckGroup') as TControl);
    group.setBounds(0, 0, 270, 200);
    group.items.assign(['Um', 'Dois', 'Três']);
    group.checkedIndices = '0, 2, 99';
    final seen = <int>[];
    group.onClick = (TComponent sender) => seen.add(group.itemIndex as int);
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    expect(group.isChecked(0), isTrue);
    expect(group.isChecked(99), isFalse);
    await tester.tap(find.text('Dois'));
    await tester.pumpAndSettle();
    expect(group.checkedIndices, '0,1,2');
    await tester.tap(find.text('Um'));
    await tester.pumpAndSettle();
    expect(group.checkedIndices, '1,2');
    expect(seen, [1, 0]);
    group.items.clear();
    await tester.pump();
    expect(group.checkedIndices, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
