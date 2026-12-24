// m5-ide-1-3-13 a -15. As medidas são uma opção do projeto, não do .rform.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/dialogs.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _old = <String, Object?>{
  'format': 'dartrad-project/1',
  'name': 'Loja',
  'title': 'Loja',
  'mainForm': 'Form1',
  'style': 'material',
  'forms': ['Form1'],
};

CompModel _form() {
  final root = newFormModel('Form1');
  for (final (type, name) in [('TPageControl', 'Pages'), ('TComboBox', 'Combo'), ('TButton', 'Fab')]) {
    root.children.add(CompModel(type: type, name: name, props: {
      if (name == 'Fab') 'Style': 'bsFab',
    })..parent = root);
  }
  return root;
}

void main() {
  // m5-ide-1-4-40. A largura e a posição continuam a vir da paleta.
  for (final (type, natural) in [
    ('TComboBox', 56), ('TCheckBox', 48), ('TRadioButton', 48), ('TEdit', 56),
    ('TNavigationBar', 80), ('TTrackBar', 48), ('TSwitch', 48),
  ]) {
    for (final (metrics, classic) in [(true, false), (false, false), (true, true)]) {
      test('paleta de $type com medidas=$metrics e clássico=$classic', () {
        final previous = radStyle;
        addTearDown(() => radStyle = previous);
        final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
        addTearDown(ctl.dispose);
        final project = RadProject.fromJson('.', {
          ..._old, 'm3Metrics': metrics, 'style': classic ? 'classic' : 'material',
        });
        final root = newFormModel('Form1');
        ctl.loadInMemory(project, [(root: root, code: initialUserUnit('Form1'))]);
        ctl.addAtDefault(type);
        final c = root.children.single;
        final useFlutter = metrics && !classic && type != 'TNavigationBar';
        expect(c.props.containsKey('Height'), !useFlutter);
        expect(c.props['Height'], useFlutter ? null : c.meta.height);
        expect(c.props['Width'], c.meta.width);
        expect(c.props['FlutterMetrics'], type == 'TEdit' && useFlutter ? true : null);
        final mirror = ctl.active!.mirror[c]! as TControl;
        final expected = useFlutter ? natural : c.meta.height;
        expect(ctl.boundsOf(c).height, expected);
        expect(mirror.height, expected);
        if (mirror is TEdit && useFlutter) {
          expect(mirror.flutterMetrics, isTrue);
          mirror.autoSize = false;
          expect(radFlowHeight(mirror), isNull);
        }
        final before = ctl.boundsOf(c);
        ctl.setBounds(c, before.shift(const Offset(8, 8)));
        expect(c.props.containsKey('Height'), !useFlutter);
        ctl.setBounds(c, Rect.fromLTWH(8, 8, before.width, 41));
        expect(c.props['Height'], 41);
        expect(mirror.height, 41);
        if (mirror is TEdit && useFlutter) expect(radFlowHeight(mirror), 41);
        expect(ctl.boundsOf(c).height, 41);
        expect(decodeForm(encodeForm(root)).find(c.name)!.props['Height'], 41);
      });
    }
  }

  test('a barra da paleta mantém os 80 ao desligar as medidas', () {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    addTearDown(ctl.dispose);
    final root = newFormModel('Form1');
    final project = RadProject.fromJson('.', {..._old, 'm3Metrics': true});
    ctl.loadInMemory(project, [(root: root, code: initialUserUnit('Form1'))]);
    ctl.addAtDefault('TNavigationBar');
    final bar = root.children.single;
    expect(bar.props['Height'], 80);
    ctl.setProjectM3Metrics(false);
    expect(ctl.boundsOf(bar).height, 80);
    expect((ctl.active!.mirror[bar] as TNavigationBar).height, 80);
  });

  test('TEdit da paleta com duas âncoras parte da altura natural', () {
    final form = TForm()..m3Metrics = true;
    final edit = form.add(TEdit()
      ..flutterMetrics = true
      ..anchors = {TAnchorKind.akTop, TAnchorKind.akBottom, TAnchorKind.akLeft});
    expect(radComputeLayout([edit], const Size(300, 240), const Size(300, 200))[edit]!.height, 96);
  });

  test('o TSwitch Cupertino e a barra lateral conservam a altura anterior', () {
    final root = newFormModel('Form1')..material3Layout = true;
    for (final (type, style) in [('TSwitch', 'swCupertino'), ('TNavigationBar', 'nbRail')]) {
      final child = CompModel(type: type, name: 'C1', props: {'Style': style})..parent = root;
      expect(child.numProp('Height'), 25);
    }
    final form = TForm()..m3Metrics = true;
    final toggle = form.add(TSwitch()..style = TSwitchStyle.swCupertino);
    expect(toggle.height, 25);
    toggle.style = TSwitchStyle.swMaterial;
    expect(toggle.height, 48);
  });

  test('abrir e copiar controlos da 1.3.0 conserva a altura e as opções originais', () {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    addTearDown(ctl.dispose);
    final project = RadProject.fromJson('.', {..._old, 'm3Metrics': true});
    final form = newFormModel('Form1');
    for (final (type, height) in [('TSwitch', 30), ('TEdit', 32), ('TCheckBox', 24)]) {
      form.children.add(CompModel(type: type, name: '${type}1', props: {'Height': height})..parent = form);
    }
    final bytes = encodeForm(form);
    final root = decodeForm(bytes);
    ctl.loadInMemory(project, [(root: root, code: initialUserUnit('Form1'))]);
    expect(encodeForm(root), bytes);
    for (final c in root.children.toList()) {
      expect((ctl.active!.mirror[c]! as TControl).height, c.props['Height']);
      ctl.select(c);
      ctl.copySelected();
      ctl.paste();
      final copy = root.children.last;
      expect(copy.name, isNot(c.name));
      expect(copy.props['Height'], c.props['Height']);
      expect(copy.props.containsKey('FlutterMetrics'), isFalse);
    }
  });

  test('abrir e gravar o projeto anterior não muda um byte nem acrescenta a opção', () async {
    final dir = Directory.systemTemp.createTempSync('dartrad_medidas_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    await File('${dir.path}/pubspec.yaml').writeAsString('name: loja\nflutter:\n  uses-material-design: true\n');
    final old = RadProject.fromJson(dir.path, _old);
    final root = _form();
    root.find('Pages')!.props['TabBarHeight'] = 28;
    root.find('Combo')!.props['Height'] = 25;
    root.find('Fab')!.props.addAll({'Width': 75, 'Height': 25});
    final source = initialUserUnit('Form1');
    final files = <String, String>{
      old.file: const JsonEncoder.withIndent('  ').convert(_old),
      old.formFile('Form1'): encodeForm(root),
      old.userUnitFile('Form1'): source,
      old.genUnitFile('Form1'): generateFormBase(root),
    };
    for (final entry in files.entries) {
      await File(entry.key).parent.create(recursive: true);
      await File(entry.key).writeAsString(entry.value);
    }
    final (proj, forms) = await io.openProject(old.file);
    expect(proj.m3Metrics, isFalse);
    expect(proj.toJson(), _old);
    await io.saveProject(proj, forms);
    for (final entry in files.entries) {
      expect(File(entry.key).readAsBytesSync(), utf8.encode(entry.value), reason: entry.key);
    }
    final main = File('${dir.path}/lib/main.dart');
    expect(await main.readAsString(), generateMain(old));
    final base = File(proj.genUnitFile('Form1')).readAsStringSync();
    for (final text in ['m3Metrics', '..height = 25', '..width = 75', '..tabBarHeight = 28']) {
      expect(base, isNot(contains(text)));
    }
    proj.m3Metrics = true;
    await io.saveProject(proj, forms);
    final updated = File(proj.genUnitFile('Form1')).readAsStringSync();
    for (final text in ['m3Metrics = true', '..height = 25', '..width = 75', '..tabBarHeight = 28']) {
      expect(updated, contains(text));
    }
    expect((await io.openProject(proj.file)).$1.m3Metrics, isTrue);
    expect(await main.readAsString(), generateMain(old));
    proj.m3Metrics = false;
    await io.saveProject(proj, forms);
    for (final entry in files.entries) {
      expect(File(entry.key).readAsBytesSync(), utf8.encode(entry.value), reason: entry.key);
    }
  });

  test('a lista pendente colocada pela paleta respeita o projeto e a altura explícita', () {
    for (final active in [false, true]) {
      final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
      addTearDown(ctl.dispose);
      final project = RadProject.fromJson('.', {..._old, if (active) 'm3Metrics': true});
      final root = newFormModel('Form1');
      ctl.loadInMemory(project, [(root: root, code: initialUserUnit('Form1'))]);
      final combo = ctl.addComponent('TComboBox', root, Offset.zero)!;
      expect(ctl.boundsOf(combo).height, active ? 56 : 32);
      ctl.setProp(combo, combo.meta.prop('Height')!, 41);
      ctl.setProjectM3Metrics(!active);
      expect(ctl.boundsOf(combo).height, 41);
      expect((ctl.active!.mirror[combo] as TComboBox).height, 41);
    }
  });

  test('projeto novo e projeto convertido com a opção usam as medidas Material 3', () {
    final created = RadProject(dir: '.', name: 'Loja', forms: ['Form1'], mainForm: 'Form1');
    expect(created.toJson()['m3Metrics'], isTrue);
    final converted = RadProject.fromJson('.', {..._old, 'adopted': true, 'm3Metrics': true});
    for (final project in [created, converted]) {
      final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
      addTearDown(ctl.dispose);
      final root = _form();
      final bytes = encodeForm(root);
      ctl.loadInMemory(project, [(root: root, code: initialUserUnit('Form1'))]);
      final doc = ctl.active!;
      final pages = root.find('Pages')!;
      final combo = root.find('Combo')!;
      final fab = root.find('Fab')!;
      ctl.select(combo);
      for (final enabled in [true, false, true]) {
        ctl.setProjectM3Metrics(enabled);
        expect(doc.selected, same(combo));
        expect((doc.mirror[pages] as TPageControl).tabBarHeight, enabled ? 48 : 28);
        expect(StudioController.tabStripOf(pages), enabled ? 48 : 28);
        expect((doc.mirror[combo] as TComboBox).height, enabled ? 56 : 25);
        expect((doc.mirror[fab] as TButton).width, enabled ? 56 : 75);
        expect((doc.mirror[fab] as TButton).height, enabled ? 56 : 25);
        expect(ctl.boundsOf(combo).height, enabled ? 56 : 25);
        expect(encodeForm(root), bytes);
        expect(generateFormBase(root, m3Metrics: project.m3Metrics).contains('m3Metrics = true'), enabled);
      }
      expect(doc.formDirty, isTrue);
      ctl.setProjectStyle('classic');
      expect((doc.mirror[pages] as TPageControl).tabBarHeight, 28);
      expect((doc.mirror[combo] as TComboBox).height, 25);
      ctl.setProjectStyle('material');
    }
  });

  test('dois formulários de projetos diferentes não partilham a opção', () {
    final old = TForm();
    final modern = TForm()..m3Metrics = true;
    final tabs = old.add(TPageControl());
    final combo = old.add(TComboBox());
    final small = old.add(TIconButton()..style = TButtonStyle.bsFabSmall);
    final panel = modern.add(TFlowPanel());
    expect(panel.add(TComboBox()).height, 56);
    expect(panel.add(TPageControl()).tabBarHeight, 48);
    expect(panel.add(TIconButton()..style = TButtonStyle.bsFabSmall).height, 40);
    expect(tabs.tabBarHeight, 28);
    expect(combo.height, 25);
    expect(small.height, 25);
  });

  testWidgets('Opções do projeto mostra o aviso e devolve a escolha', (tester) async {
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: const Scaffold()));
    final result = showProjectOptions(tester.element(find.byType(Scaffold)),
        title: 'Loja', style: 'material', mainForm: 'Form1', forms: const ['Form1'], m3Metrics: false);
    await tester.pumpAndSettle();
    expect(find.textContaining('aspeto'), findsWidgets);
    await tester.tap(find.text('Medidas fiéis ao Flutter (Material 3 e iOS)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect((await result)!.m3Metrics, isTrue);
  });
}
