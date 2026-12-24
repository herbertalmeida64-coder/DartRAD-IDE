// m6-plataformas-1-3-3 (decisão do Coordenador): a paleta, a estrutura e o shell moderno desenham
// os ícones dos componentes com o RadComponentIcon do Produto (lib/ide/component_icons.dart), e o
// botão da paleta aceita um widget (não só um IconData).
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/component_icons.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('já não há Icon(radIcons[…]) na interface: os quatro sítios usam o RadComponentIcon', () {
    final offenders = [
      for (final f in Directory('lib/ui').listSync(recursive: true).whereType<File>())
        if (f.path.endsWith('.dart') && f.readAsStringSync().contains('Icon(radIcons[')) f.path,
    ];
    expect(offenders, isEmpty);
  });

  testWidgets('a paleta e a estrutura desenham os ícones com o RadComponentIcon', (t) async {
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    ctl.loadInMemory(RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    await t.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
    await t.pumpAndSettle();
    expect(find.byType(RadComponentIcon), findsWidgets);
    // O botão da paleta de um componente leva o RadComponentIcon desse tipo.
    final button = find.byKey(const ValueKey('palette-TButton'));
    if (button.evaluate().isNotEmpty) {
      expect(find.descendant(of: button, matching: find.byType(RadComponentIcon)), findsOneWidget);
    }
  });
}
