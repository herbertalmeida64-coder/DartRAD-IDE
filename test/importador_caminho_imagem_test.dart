import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/runtime/dartrad.dart' show TImage;
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _pagina(String body) => importFlutterSource('''
import 'package:flutter/material.dart';
class Pagina extends StatelessWidget {
  const Pagina({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(body: $body);
}
''').screens.single;

String _barra(String fundo) => 'CustomScrollView(slivers: [SliverAppBar(expandedHeight: 180, '
    'flexibleSpace: FlexibleSpaceBar(background: $fundo))])';

void main() {
  for (final path in [
    '../x.png', '/x.png', r'C:\x.png', 'C:x.png', 'file:///x.png', r'\\servidor\x.png',
    'assets/../x.png', r'assets\..\x.png', 'assets/%2e%2e/x.png', 'data:image/png,x', 'ftp://host/x.png',
  ]) {
    test('a imagem e o fundo recusam $path, com nota e host', () {
      final image = "Image.asset(r'$path', fit: BoxFit.cover)";
      for (final body in [
        image,
        _barra(image),
        _barra("DecoratedBox(decoration: BoxDecoration(image: DecorationImage(image: AssetImage(r'$path'))))"),
      ]) {
        final page = _pagina(body);
        final controls = page.form.descendants;
        expect(controls.any((c) => c.type == 'TWidgetHost'), isTrue, reason: body);
        expect(controls.any((c) => c.props.containsKey('Picture') || c.props.containsKey('BackgroundPicture')), isFalse);
        expect(page.todos.any((s) => s.contains('caminho da imagem')), isTrue);
      }
    });
  }

  test('não troca um caminho local por um endereço de rede nem o inverso', () {
    for (final image in [
      "Image.network('assets/x.png')", "Image.asset('https://example.org/x.png')",
      "Image.network('https:///x.png')", "Image.network('https://example.org/a/../x.png')",
    ]) {
      for (final body in [image, _barra(image)]) {
        expect(_pagina(body).form.descendants.any((c) => c.type == 'TWidgetHost'), isTrue, reason: body);
      }
    }
  });

  test('conserva os recursos relativos e os endereços http e https', () {
    for (final (ctor, path) in [
      ('asset', 'assets/images/cão azul.png'), ('asset', 'capa.png'), ('asset', 'assets/100%.png'),
      ('network', 'https://example.org/x.png?id=1'), ('network', 'http://example.org/x.png'),
    ]) {
      final image = "Image.$ctor('$path', fit: BoxFit.cover)";
      expect(_pagina(image).form.descendants.singleWhere((c) => c.type == 'TImage').props['Picture'], path);
      expect(_pagina(_barra(image)).form.descendants.singleWhere((c) => c.type == 'TScrollHeader').props['BackgroundPicture'], path);
    }
  });

  test('o espelho perde a imagem anterior e o modelo do item omite o caminho recusado', () {
    final root = newFormModel('Form1');
    final list = CompModel(type: 'TItemList', name: 'Lista1')..parent = root;
    root.children.add(list);
    final model = CompModel(type: 'TImage', name: 'Imagem1')..parent = list;
    list.children.add(model);
    final property = model.meta.prop('Picture')!;
    final mirror = TImage();
    FormDoc.applyToMirror(mirror, property, 'assets/images/capa.png');
    expect(mirror.picture, 'assets/images/capa.png');
    model.props['Picture'] = 'assets/../fora.png';
    FormDoc.applyToMirror(mirror, property, model.props['Picture']);
    expect(mirror.picture, isEmpty);
    final code = generateFormBase(root);
    expect(code, contains('TImage()'));
    expect(code, isNot(contains('fora.png')));
  });

  for (final (type, key) in [('TImage', 'Picture'), ('TFlowPanel', 'BackgroundPicture')]) {
    for (final path in ['assets/../x.png', 'file:///x.png', '/x.png', r'C:\x.png', 'assets/x.png ', r'assets\logo.png']) {
      test('o formulário antigo com $key conserva $path ao abrir e gravar', () async {
        final dir = Directory.systemTemp.createTempSync('imagem_antiga_');
        addTearDown(() => dir.deleteSync(recursive: true));
        final io = ProjectIO(FlutterTool('flutter'), '// runtime');
        final proj = RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1');
        final root = newFormModel('Form1');
        final child = CompModel(type: type, name: 'Imagem1')..parent = root;
        root.children.add(child);
        final pub = File('${dir.path}/pubspec.yaml')..writeAsStringSync('name: app\nflutter:\n  uses-material-design: true\n');
        await io.saveProject(proj, [(root: root, code: initialUserUnit('Form1'))]);
        child.props[key] = path;
        final form = File(proj.formFile('Form1'))..writeAsStringSync(encodeForm(root));
        final bytes = form.readAsBytesSync();
        final warnings = <String>[];
        void log(String line, bool warn) {
          if (warn) warnings.add(line);
        }
        final (opened, forms) = await io.openProject(proj.file, log: log);
        final model = forms.single.root.children.single;
        expect(model.props[key], path);
        final property = model.meta.prop(key)!;
        final windows = path == r'assets\logo.png';
        expect(jsonToRuntime(property, model.props[key]), windows ? path : '');
        expect(warnings, hasLength(windows ? 0 : 1));
        await io.saveProject(opened, forms, log: log);
        expect(form.readAsBytesSync(), bytes);
        expect(pub.readAsStringSync(), isNot(contains('assets/images/')));
        final generated = File(proj.genUnitFile('Form1')).readAsStringSync();
        if (windows) {
          expect(warnings, isEmpty);
          expect(generated, contains(r'assets\\logo.png'));
        } else {
          expect(generated, isNot(contains('..${property.dart} =')));
          expect(warnings, hasLength(2));
          expect(warnings.first, warnings.last);
          expect(warnings.first, contains('Imagem1.$key'));
          expect(warnings.first, isNot(contains(path)));
          final lang = ideLanguage.value;
          addTearDown(() => ideLanguage.value = lang);
          ideLanguage.value = 'en';
          expect(trLinha(warnings.first), contains('Imagem1.$key'));
          expect(trLinha(warnings.first), contains('invalid'));
        }
      });
    }
  }
}
