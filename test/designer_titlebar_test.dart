// Designer: com TitleBar = False a barra de título do formulário fica esbatida e diz que a
// aplicação não a mostra; com True desenha-se como sempre.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('TitleBar = False: barra esbatida com a nota; True: barra normal', (tester) async {
    addTearDown(() => ideLanguage.value = 'pt');
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1', style: 'material');
    ctl.loadInMemory(proj, [(root: newFormModel('Form1', caption: 'Vendas'), code: initialUserUnit('Form1'))]);
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
    await tester.pumpAndSettle();

    const faded = ValueKey('designer-no-titlebar');
    expect(find.byKey(faded), findsNothing);
    expect(find.text('Vendas'), findsWidgets);

    final root = ctl.active!.root;
    ctl.setProp(root, root.meta.prop('TitleBar')!, false);
    await tester.pumpAndSettle();
    expect(find.byKey(faded), findsOneWidget);
    expect(tester.widget<Opacity>(find.byKey(faded)).opacity, lessThan(0.6));
    expect(find.text('Vendas (sem barra de título)'), findsOneWidget);

    // Clicar na barra esbatida continua a selecionar o formulário.
    ctl.select(null);
    await tester.tap(find.text('Vendas (sem barra de título)'));
    await tester.pumpAndSettle();
    expect(identical(ctl.selected, root), isTrue);

    ctl.setProp(root, root.meta.prop('TitleBar')!, true);
    await tester.pumpAndSettle();
    expect(find.byKey(faded), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
