// m5-ide-1-3-39 — TSplitter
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
  checkPaletteIcon('TSplitter', 'Layout', 'vertical_split');

  test('ao largar, os nomes e os alinhamentos são os da paleta', () {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    addTearDown(ctl.dispose);
    final root = newFormModel('Form1');
    ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'),
        [(root: root, code: initialUserUnit('Form1'))]);
    CompModel add(String type) => ctl.addComponent(type, ctl.active!.root, Offset.zero)!;
    expect(add('TSplitter').prop('Align'), 'alLeft');
    expect(metaOf('TSplitter').events, ['OnMoved']);
    for (final k in ['MinSize', 'MaxSize']) {
      expect(metaOf('TSplitter').prop(k)!.type, PType.integer);
    }
  });

  test('TSplitter tem exemplos nos dois idiomas', () {
    for (final lang in ['pt', 'en']) {
      final page = referenceMarkdown('TSplitter', lang: lang)!;
      expect(page, contains(lang == 'pt' ? '## Exemplo' : '## Example'));
    }
  });

  test('TSplitter na paleta, no gerador e na Ajuda nos dois idiomas', () {
    final meta = metaOf('TSplitter');
    expect(meta.hints, isNotEmpty);
    expect(radIcons[meta.type], isNotNull);
    expect(createRuntime(meta.type).className, meta.type);
    final form = decodeForm(File('Docs/exemplos/FormSplitter.rform').readAsStringSync());
    final code = generateFormBase(form);
    expect(code, contains('TSplitter()'));
    expect(code, contains('.onMoved'));
    expect(encodeForm(decodeForm(encodeForm(form))), encodeForm(form));
    for (final lang in ['pt', 'en']) {
      expect(referenceMarkdown(meta.type, lang: lang), contains('OnMoved'));
    }
  });

  testWidgets('a divisória redimensiona o vizinho alinhado e respeita os limites', (tester) async {
    final form = TForm()..titleBar = false;
    final panel = form.add(TPanel()..align = TAlign.alLeft..width = 120);
    final dynamic split = form.add(createRuntime('TSplitter') as TControl);
    split.setBounds(120, 0, 10, 200);
    split.align = TAlign.alLeft;
    split.minSize = 80;
    split.maxSize = 160;
    var moves = 0;
    split.onMoved = (TComponent sender) => moves++;
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    await tester.dragFrom(const Offset(125, 100), const Offset(120, 0));
    await tester.pumpAndSettle();
    expect(panel.width, 160);
    await tester.dragFrom(const Offset(165, 100), const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(panel.width, 80);
    expect(moves, greaterThan(0));
    panel.align = TAlign.alTop;
    panel.height = 100;
    split.align = TAlign.alTop;
    split.setBounds(0, 100, 200, 10);
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(100, 105), const Offset(0, 130));
    await tester.pumpAndSettle();
    expect(panel.height, 160);
    expect(tester.takeException(), isNull);
  });
}
