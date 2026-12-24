// m5-ide-1-3-42 — TActionList
import 'dart:io';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';

import 'support/palette_icon.dart';

void main() {
  checkPaletteIcon('TActionList', 'System', 'keyboard_alt_outlined');

  test('TActionList respeita o contrato da paleta', () {
    final list = TActionList()..items.assign([' Abrir =Ctrl+O', 'Fechar']);
    expect(list.execute(0), isTrue);
    expect(list.actionName, 'Abrir');
    expect(list.execute(1), isTrue);
    expect(list.actionName, 'Fechar');
    expect(metaOf('TActionList').prop('Shortcuts'), isNull);
  });

  test('TActionList tem exemplos nos dois idiomas', () {
    for (final lang in ['pt', 'en']) {
      final page = referenceMarkdown('TActionList', lang: lang)!;
      expect(page, contains(lang == 'pt' ? '## Exemplo' : '## Example'));
    }
  });

  test('TActionList na paleta, no gerador e na Ajuda nos dois idiomas', () {
    final meta = metaOf('TActionList');
    expect(meta.hints, isNotEmpty);
    expect(radIcons[meta.type], isNotNull);
    expect(createRuntime(meta.type).className, meta.type);
    final form = decodeForm(File('Docs/exemplos/FormActionList.rform').readAsStringSync());
    final code = generateFormBase(form);
    expect(code, contains('TActionList()'));
    expect(code, contains('.onExecute'));
    expect(encodeForm(decodeForm(encodeForm(form))), encodeForm(form));
    for (final lang in ['pt', 'en']) {
      expect(referenceMarkdown(meta.type, lang: lang), contains('OnExecute'));
    }
  });

  testWidgets('atalhos e execute partilham a ação e acompanham Enabled', (tester) async {
    final form = TForm()..titleBar = false;
    final dynamic actions = form.add(createRuntime('TActionList'));
    actions.items.assign(['Abrir=F2', 'Gravar=F3', 'Sem tecla', '=F5']);
    expect(actions.execute(3), isFalse);
    final calls = <String>[];
    actions.onExecute = (TComponent sender) => calls.add(actions.actionName as String);
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.f3);
    expect(actions.itemIndex, 1);
    expect(actions.execute(0), isTrue);
    expect(actions.execute(-1), isFalse);
    actions.items[0] = 'Abrir=F4';
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await tester.sendKeyEvent(LogicalKeyboardKey.f4);
    actions.enabled = false;
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.f3);
    expect(actions.execute(1), isFalse);
    expect(calls, ['Gravar', 'Abrir', 'Abrir']);
    expect(tester.takeException(), isNull);
  });
}
