// m5-ide-1-4-2. A altura natural e as notas de abertura têm de funcionar
// juntas, incluindo quando o mesmo formulário conserva alturas explícitas.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/meta.dart' show metaOf;
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

String _form(String direction) {
  final json = jsonDecode('''{
    "format": "dartrad-form/1",
    "form": {
      "type": "TForm", "name": "FormAvisos",
      "props": {"Caption": "Avisos", "TitleBar": null},
      "children": [{
        "type": "TFlowPanel", "name": "Opcoes",
        "props": {"Align": "alClient", "Direction": "$direction", "AlignItems": "faStart", "Padding": null},
        "children": [
          {"type": "TSwitch", "name": "Som", "props": {"Width": 60, "Enabled": null, "Checked": null}},
          {"type": "TSwitch", "name": "Luz", "props": {"Width": 60, "Height": null, "AutoSize": null}},
          {"type": "TSwitch", "name": "Email", "props": {"Width": 60, "Height": 25}},
          {"type": "TSwitch", "name": "Alarme", "props": {"Width": 60, "Height": 40}}
        ]
      }]
    }
  }''');
  return const JsonEncoder.withIndent('  ').convert(json);
}

void _checkNotes(StudioController ctl) {
  final notes = [for (final msg in ctl.messages) if (msg.kind == MsgKind.warning) msg.text];
  expect(notes, unorderedMatches([
    for (final path in ['TitleBar', 'Opcoes.Padding', 'Som.Enabled', 'Som.Checked', 'Luz.Height', 'Luz.AutoSize'])
      contains('FormAvisos.$path '),
  ]));
}

// O FittedBox pode alterar o tamanho desenhado sem mudar o tamanho local do Switch.
double _paintedHeight(WidgetTester tester, Finder control) {
  final toggle = find.descendant(of: control, matching: find.byType(Switch));
  final box = tester.renderObject<RenderBox>(toggle);
  return box.localToGlobal(box.size.bottomCenter(Offset.zero)).dy - box.localToGlobal(Offset.zero).dy;
}

void main() {
  for (final direction in ['fdRow', 'fdColumn']) {
    testWidgets('TSwitch em $direction abre do disco com a altura certa e uma nota por nulo', (tester) async {
      final dir = Directory.systemTemp.createTempSync('dartrad_switch_nulos_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final project = RadProject(dir: dir.path, name: 'Teste', forms: ['FormAvisos'], mainForm: 'FormAvisos');
      File(project.file).writeAsStringSync(jsonEncode(project.toJson()));
      final file = File(project.formFile('FormAvisos'));
      file.parent.createSync(recursive: true);
      final input = _form(direction);
      file.writeAsStringSync(input);
      final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: FlutterTool('flutter'));
      addTearDown(ctl.dispose);
      // Ler o projeto pelo ProjectIO e abrir os documentos no IDE sem lançar serviços de fundo.
      final (loaded, forms) = (await tester.runAsync(() => ctl.io.openProject(project.file)))!;
      ctl.loadInMemory(loaded, forms);
      final doc = ctl.active!;
      final form = doc.mirrorForm;
      TSwitch control(String name) => doc.mirror[doc.root.find(name)!]! as TSwitch;
      await tester.pumpWidget(MaterialApp(
        theme: radTheme().copyWith(materialTapTargetSize: MaterialTapTargetSize.padded),
        home: TFormView(form: form),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Avisos'), findsOneWidget);
      expect(form.titleBar, isTrue);
      expect((form.findComponent('Opcoes') as TFlowPanel).padding, 8);
      expect(control('Som').enabled, isTrue);
      expect(control('Som').checked, isFalse);
      expect(control('Luz').autoSize, isTrue);
      final sound = tester.getRect(find.byKey(ObjectKey(control('Som'))));
      final light = tester.getRect(find.byKey(ObjectKey(control('Luz'))));
      expect(sound.height, 48);
      expect(light.size, sound.size);
      final next = direction == 'fdRow'
          ? sound.topRight + const Offset(8, 0)
          : sound.bottomLeft + const Offset(0, 8);
      expect(light.topLeft, next);
      // O modelo lê o valor por omissão de Height. Com AutoSize, a altura
      // visível de Luz é a mesma de Som, que não tem a chave Height.
      expect(doc.root.find('Luz')!.numProp('Height'), sound.height);
      expect(doc.root.find('Email')!.numProp('Height'), 25);
      _checkNotes(ctl);

      // Com AutoSize, a caixa tem no mínimo 32. A altura explícita de 25
      // continua a controlar a escala do interruptor dentro dessa caixa.
      for (final (name, area, painted) in [('Som', 48, 48), ('Luz', 48, 48), ('Email', 32, 25), ('Alarme', 40, 40)]) {
        final sw = control(name);
        final finder = find.byKey(ObjectKey(sw));
        final bounds = tester.getRect(finder);
        expect(bounds.height, area, reason: name);
        expect(_paintedHeight(tester, finder), closeTo(painted, 0.01), reason: name);
        expect(sw.checked, isFalse, reason: name);
        await tester.tapAt(bounds.bottomCenter - const Offset(0, 2));
        await tester.pumpAndSettle();
        expect(sw.checked, isTrue, reason: name);
      }
      form.caption = 'Notificações';
      await tester.pumpAndSettle();
      expect(find.text('Notificações'), findsOneWidget);
      _checkNotes(ctl);
      expect(doc.formDirty, isFalse);
      expect(encodeForm(doc.root), input);
      expect(file.readAsBytesSync(), utf8.encode(input));
    });
  }

  test('o gerador só atribui Height aos dois interruptores com altura explícita', () {
    final form = decodeForm(_form('fdColumn'));
    final code = generateFormBase(form, m3Metrics: true);
    final heights = RegExp(r'\.\.height = (\d+)').allMatches(code).map((m) => m[1]);
    expect(heights, ['25', '40']);
    final omitted = form.clone();
    for (final c in [omitted, ...omitted.descendants]) {
      c.props.removeWhere((key, value) => value == null);
    }
    expect(generateFormBase(omitted, m3Metrics: true), code);
  });

  test('sem a opção o código não distingue Height 25 da omissão e o interruptor fica com a medida de sempre', () {
    final form = decodeForm(_form('fdColumn'));
    final heights = RegExp(r'\.\.height = (\d+)').allMatches(generateFormBase(form)).map((m) => m[1]);
    expect(heights, ['40']);
    final plain = TForm();
    final sw = plain.add(TSwitch());
    FormDoc.applyToMirror(sw, metaOf('TSwitch').prop('Height')!, null);
    expect(sw.height, 25);
  });
}
