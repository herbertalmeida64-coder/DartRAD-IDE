// A Estrutura mostra cada componente uma vez só (o Setup viu-a no 1.0.4 com cada nó duplicado lado a lado:
// a junção 2c616695 deixou o ícone e o texto da linha duas vezes no mesmo Row).
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/component_icons.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/panels.dart' show StructureView;
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('cada nó da Estrutura aparece uma vez, com um ícone', (t) async {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    ctl.loadInMemory(RadProject(dir: '.', name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    ctl.addComponent('TButton', ctl.active!.root, const Offset(8, 8));
    await t.pumpWidget(MaterialApp(theme: ideTheme(), home: Scaffold(body: StructureView(ctl: ctl))));

    expect(find.textContaining('Form1: TForm', findRichText: true), findsOneWidget);
    expect(find.textContaining('Button1: TButton', findRichText: true), findsOneWidget);
    expect(find.byType(RadComponentIcon), findsNWidgets(2), reason: 'um ícone por linha');
  });
}
