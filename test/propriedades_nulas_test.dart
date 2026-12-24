// m5-ide-1-4-1. O modelo conserva o JSON original. No desenho e no código
// uma propriedade nula tem o mesmo efeito que uma propriedade ausente.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

StudioController _controller() => StudioController(
  settings: StudioSettings(),
  runtimeSource: '',
  tool: FlutterTool('flutter'),
);

RadProject _project(String dir) => RadProject(dir: dir, name: 'Teste', forms: ['FormAbout'], mainForm: 'FormAbout');

List<String> _warnings(StudioController ctl) =>
    [for (final msg in ctl.messages) if (msg.kind == MsgKind.warning) msg.text];

void main() {
  // Inclui os componentes sem desenho próprio, as unidades opcionais e as
  // propriedades cujo valor por omissão já é nulo (ligações entre componentes).
  for (final meta in [formMeta, ...radComponents]) {
    test('${meta.type} abre com uma nota por propriedade nula e gera o código da omissão', () {
      final root = CompModel(type: 'TForm', name: 'FormAbout');
      final isForm = meta.type == 'TForm';
      final component = isForm ? root : CompModel(type: meta.type, name: 'Exemplo');
      if (!isForm) root.children.add(component..parent = root);
      final project = _project('.');
      root.material3Layout = project.m3Metrics && !radClassic;
      final normal = generateFormBase(root, m3Metrics: project.m3Metrics);
      final defaults = {for (final p in meta.props) p.key: component.prop(p.key)};
      for (final prop in meta.props) {
        component.props[prop.key] = null;
      }
      final input = encodeForm(root);
      final form = decodeForm(input);
      final ctl = _controller();
      addTearDown(ctl.dispose);
      ctl.loadInMemory(project, [(root: form, code: '')]);
      final doc = ctl.active!;
      doc.rebuildMirror();
      final target = isForm ? form : form.children.single;
      final prefix = isForm ? 'FormAbout.' : 'FormAbout.Exemplo.';
      final notes = _warnings(ctl);
      expect(notes, hasLength(component.props.length));
      for (final key in component.props.keys) {
        expect(notes.where((s) => s.contains('$prefix$key ')), hasLength(1), reason: key);
        expect(target.prop(key), defaults[key], reason: key);
      }
      expect(doc.mirror[target], isNotNull);
      expect(generateFormBase(form, m3Metrics: project.m3Metrics), normal);
      expect(encodeForm(form), input);
      expect(doc.formDirty, isFalse);
    });
  }

  testWidgets('FormAbout abre no TFormView e redesenhar não repete as notas', (tester) async {
    // Mínimo inspirado nos ecrãs de uma app real. A falha do lote 60 era da path-dest.
    final form = decodeForm('''{
      "format": "dartrad-form/1",
      "form": {
        "type": "TForm", "name": "FormAbout",
        "props": {"Caption": "Acerca", "Width": null, "Height": null, "TitleBar": null},
        "children": [{
          "type": "TFlowPanel", "name": "Corpo",
          "props": {"Align": "alClient", "Padding": null, "BorderColor": null, "BorderRadius": null},
          "children": [
            {"type": "TLabel", "name": "Titulo", "props": {"Caption": "Tenda", "Font.Size": null}},
            {"type": "TIconButton", "name": "Opcoes", "props": {"Icon": null, "Enabled": null}}
          ]
        }]
      }
    }''');
    final ctl = _controller();
    addTearDown(ctl.dispose);
    ctl.loadInMemory(_project('.'), [(root: form, code: '')]);
    final view = ctl.active!.mirrorForm;
    await tester.pumpWidget(MaterialApp(home: TFormView(form: view)));
    await tester.pumpAndSettle();
    expect((view.width, view.height), (480, 360));
    expect((view.findComponent('Corpo') as TFlowPanel).padding, 8);
    expect(find.text('Acerca'), findsOneWidget);
    expect(find.text('Tenda'), findsOneWidget);
    expect(find.byIcon(Icons.settings), findsOneWidget);
    expect(_warnings(ctl), hasLength(9));
    view.caption = 'Sobre';
    await tester.pumpAndSettle();
    expect(find.text('Sobre'), findsOneWidget);
    expect(_warnings(ctl), hasLength(9));
    expect(tester.takeException(), isNull);
  });

  test('abrir do disco conserva o ficheiro, o texto traduzido e os valores explícitos', () async {
    final dir = Directory.systemTemp.createTempSync('dartrad_nulos_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final project = _project(dir.path);
    File(project.file).writeAsStringSync(jsonEncode(project.toJson()));
    final file = File(project.formFile('FormAbout'));
    file.parent.createSync(recursive: true);
    const input = '''{
      "format": "dartrad-form/1",
      "form": {
        "type": "TForm", "name": "FormAbout",
        "props": {"TitleBar": false, "Caption": "", "Caption@en": "About", "Caption@pt": null},
        "children": [
          {"type": "TPanel", "name": "A", "props": {"Left": 0, "Color": "clDefault", "Height": null}},
          {"type": "TPanel", "name": "B", "props": {"Height": null, "Width": 130}}
        ]
      }
    }''';
    file.writeAsStringSync(input);
    final ctl = _controller();
    expect(await ctl.openProject(project.file), isTrue);
    final doc = ctl.active!;
    final notes = _warnings(ctl).where((s) => s.contains('FormAbout.')).toList();
    expect(notes, unorderedMatches([
      contains('FormAbout.Caption@pt '),
      contains('FormAbout.A.Height '),
      contains('FormAbout.B.Height '),
    ]));
    expect(doc.mirrorForm.titleBar, isFalse);
    expect(doc.root.find('A')!.numProp('Height'), 25);
    expect(doc.root.find('B')!.numProp('Width'), 130);
    expect(generateFormBase(doc.root), contains("translate('caption', 'en', 'About')"));
    expect(doc.formDirty, isFalse);
    await ctl.closeProject();
    expect(file.readAsStringSync(), input);
  });

  test('LabelType nulo conserva os rótulos de uma faixa antiga', () {
    final root = newFormModel('FormAbout');
    final rail = CompModel(type: 'TNavigationRail', name: 'Faixa', props: {'RailLabels': true});
    root.children.add(rail..parent = root);
    final original = generateFormBase(root);
    expect(original, contains('..railLabels = true'));
    rail.props['LabelType'] = null;
    final input = encodeForm(root);
    final ctl = _controller();
    addTearDown(ctl.dispose);
    ctl.loadInMemory(_project('.'), [(root: decodeForm(input), code: '')]);
    final doc = ctl.active!;
    final model = doc.root.children.single;
    expect(model.prop('LabelType'), 'rlAll');
    expect((doc.mirror[model] as TNavigationRail).railLabels, isTrue);
    expect(_warnings(ctl), [contains('FormAbout.Faixa.LabelType ')]);
    expect(generateFormBase(doc.root), original);
    expect(encodeForm(doc.root), input);
  });

  test('sem nulos não há notas nem alterações no .rform ou no código gerado', () {
    final form = newFormModel('FormAbout');
    form.children.add(CompModel(type: 'TIconButton', name: 'Botao', props: {
      'Enabled': false, 'Icon': '', 'Left': 0, 'Width': 88, 'Color': 'clDefault',
    })..parent = form);
    final input = encodeForm(form);
    final code = generateFormBase(form);
    final ctl = _controller();
    addTearDown(ctl.dispose);
    ctl.loadInMemory(_project('.'), [(root: decodeForm(input), code: '')]);
    expect(_warnings(ctl), isEmpty);
    expect(encodeForm(ctl.active!.root), input);
    expect(generateFormBase(ctl.active!.root), code);
    expect(code, contains('..icon = null'));
    expect(code, contains('..enabled = false'));
  });
}
