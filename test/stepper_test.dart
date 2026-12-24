// m5-ide-1-3-38 — TStepper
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
  checkPaletteIcon('TStepper', 'Layout', 'format_list_numbered');

  test('TStepper tem exemplos nos dois idiomas', () {
    for (final lang in ['pt', 'en']) {
      final page = referenceMarkdown('TStepper', lang: lang)!;
      expect(page, contains(lang == 'pt' ? '## Exemplo' : '## Example'));
    }
  });

  test('TStepper na paleta, no gerador e na Ajuda nos dois idiomas', () {
    final meta = metaOf('TStepper');
    expect(meta.hints, isNotEmpty);
    expect(radIcons[meta.type], isNotNull);
    expect(createRuntime(meta.type).className, meta.type);
    final form = decodeForm(File('Docs/exemplos/FormStepper.rform').readAsStringSync());
    final code = generateFormBase(form);
    expect(code, contains('TStepper()'));
    expect(code, contains('.onFinish'));
    expect(encodeForm(decodeForm(encodeForm(form))), encodeForm(form));
    for (final lang in ['pt', 'en']) {
      expect(referenceMarkdown(meta.type, lang: lang), contains('OnFinish'));
    }
  });

  testWidgets('avançar, voltar, concluir e substituir a lista de passos', (tester) async {
    final form = TForm()..titleBar = false;
    final dynamic wizard = form.add(createRuntime('TStepper') as TControl);
    wizard.setBounds(0, 0, 360, 420);
    wizard.items.assign(['Conta', 'Resumo']);
    wizard.descriptions.assign(['O seu nome', 'Confirme os dados']);
    final changes = <int>[];
    wizard.onChange = (TComponent sender) => changes.add(wizard.itemIndex as int);
    var done = 0;
    wizard.onFinish = (TComponent sender) => done++;
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    Future<void> tap(IconData icon) async {
      await tester.tap(find.byIcon(icon).hitTestable().first);
      await tester.pumpAndSettle();
    }
    await tap(Icons.arrow_forward);
    expect(wizard.itemIndex, 1);
    await tap(Icons.arrow_back);
    await tap(Icons.arrow_forward);
    await tap(Icons.done);
    expect(changes, [1, 0, 1]);
    expect(done, 1);
    wizard.items.assign(['Novo']);
    await tester.pumpAndSettle();
    expect(wizard.itemIndex, 0);
    wizard.items.clear();
    await tester.pumpAndSettle();
    expect(find.byType(Stepper), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
