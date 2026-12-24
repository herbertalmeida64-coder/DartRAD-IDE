// TListTile no designer e na paleta: põe-se no formulário como os outros, desenha o mesmo
// ListTile da execução e as propriedades do inspetor mudam-no.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<StudioController> _studio(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1');
  ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
  await tester.pumpWidget(
    MaterialApp(
      theme: ideTheme(),
      home: StudioPage(ctl: ctl),
    ),
  );
  await tester.pumpAndSettle();
  return ctl;
}

void main() {
  test('metadados: na página Standard, com as propriedades e os eventos do desenho', () {
    final m = radMeta['TListTile']!;
    expect(m.page, 'Standard');
    for (final (k, def) in [
      ('Caption', ''),
      ('Subtitle', ''),
      ('Icon', ''),
      ('TrailingIcon', ''),
      ('TrailingText', ''),
      ('Control', 'tcNone'),
      ('Checked', false),
      ('GroupName', ''),
      ('ControlSide', 'csAuto'),
      ('ThreeLine', false),
      ('Dense', false),
      ('AutoSize', true),
    ]) {
      expect(m.prop(k)?.def, def, reason: k);
    }
    expect(m.prop('Font.Size'), isNull);
    expect(m.events, containsAll(['OnClick', 'OnChange']));
    expect(radEnumNames['TTileControl'], ['tcNone', 'tcCheckBox', 'tcSwitch', 'tcRadio']);
    expect(radEnumNames['TTileControlSide'], ['csAuto', 'csLeading', 'csTrailing']);
    expect(createRuntime('TListTile'), isA<TListTile>());
  });

  testWidgets('designer: põe-se no formulário e desenha o ListTile; o inspetor muda-o', (tester) async {
    final ctl = await _studio(tester);
    final d = ctl.active!;
    final m = ctl.addComponent('TListTile', d.root, const Offset(20, 20))!;
    expect(m.name, 'ListTile1');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text('ListTile1'), findsWidgets); // o Caption começa com o nome

    ctl.setProp(m, m.meta.prop('Subtitle')!, 'Avisos dos estudos');
    ctl.setProp(m, m.meta.prop('Control')!, 'tcSwitch');
    ctl.setProp(m, m.meta.prop('Checked')!, true);
    await tester.pumpAndSettle();
    expect(find.text('Avisos dos estudos'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isTrue);
    expect((d.mirror[m]! as TListTile).control, TTileControl.tcSwitch);
  });
}
