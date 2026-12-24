// Atrito 6 (1.2): o Gravar e o Abrir com a lista `assets`. Sem lista, o pubspec e o .radproj ficam iguais byte a
// byte; com ela, uma só chave `assets:` e o texto à mão intacto; ficheiro em falta ao gravar recusa (antes de
// escrever o que quer que seja) e ao abrir só sai da lista.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart' show initialUserUnit;
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_assets.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

void main() {
  late Directory tmp;
  late ProjectIO io;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('dartrad_assets_save');
    io = ProjectIO(FlutterTool('flutter'), '// runtime');
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  RadProject project({List<String> assets = const []}) =>
      RadProject(dir: tmp.path, name: 'App', forms: ['Form1'], mainForm: 'Form1', assets: assets);
  Future<void> save(RadProject proj) =>
      io.saveProject(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
  void put(String rel, [String text = 'x']) => File(p.join(tmp.path, rel))
    ..createSync(recursive: true)
    ..writeAsStringSync(text);
  String pubspec() => File(p.join(tmp.path, 'pubspec.yaml')).readAsStringSync();
  List<Object?> assetsOf(String t) => ((loadYaml(t) as Map)['flutter'] as Map)['assets'] as List;

  test('sem lista: o pubspec fica igual byte a byte e o .radproj não tem a chave', () async {
    put('pubspec.yaml', 'name: app\ndependencies:\n  flutter:\n    sdk: flutter\nflutter:\n  uses-material-design: true\n');
    final antes = File(p.join(tmp.path, 'pubspec.yaml')).readAsBytesSync();
    await save(project());
    expect(File(p.join(tmp.path, 'pubspec.yaml')).readAsBytesSync(), antes);
    expect(jsonDecode(File(p.join(tmp.path, 'App.radproj')).readAsStringSync()), isNot(contains('assets')));
  });

  test('com lista: os ficheiros entram no pubspec numa só chave assets:, o que estava à mão fica', () async {
    put('pubspec.yaml', 'name: app\nflutter:\n  assets:\n    - assets/images/\n');
    put('assets/data/v.json');
    put('assets/audio/a.wav');
    await save(project(assets: ['assets/data/v.json', 'assets/audio/a.wav']));
    expect(RegExp(r'^\s+assets:', multiLine: true).allMatches(pubspec()).length, 1);
    expect(assetsOf(pubspec()), ['assets/images/', 'assets/data/v.json', 'assets/audio/a.wav']);
    expect(jsonDecode(File(p.join(tmp.path, 'App.radproj')).readAsStringSync())['assets'], ['assets/data/v.json', 'assets/audio/a.wav']);
    // gravar outra vez não duplica
    await save(project(assets: ['assets/data/v.json', 'assets/audio/a.wav']));
    expect(assetsOf(pubspec()), ['assets/images/', 'assets/data/v.json', 'assets/audio/a.wav']);
  });

  test('uma imagem num TImage e um ficheiro de dados: gravar duas vezes deixa um só assets: com os dois', () async {
    put('pubspec.yaml', 'name: app\nflutter:\n  uses-material-design: true\n');
    put('assets/data/a.json');
    put('assets/images/logo.png');
    CompModel form() {
      final f = newFormModel('Form1');
      final img = CompModel(type: 'TImage', name: 'Image1')..props['Picture'] = 'assets/images/logo.png';
      f.children.add(img);
      img.parent = f;
      return f;
    }

    for (var i = 0; i < 2; i++) {
      await io.saveProject(project(assets: ['assets/data/a.json']), [(root: form(), code: initialUserUnit('Form1'))]);
      expect(RegExp(r'^\s+assets:', multiLine: true).allMatches(pubspec()).length, 1, reason: pubspec());
      expect(assetsOf(pubspec()), unorderedEquals(['assets/images/', 'assets/data/a.json']), reason: 'gravação $i\n${pubspec()}');
    }
  });

  test('tirar a lista tira a secção e o pubspec volta ao original', () async {
    const original = 'name: app\nflutter:\n  uses-material-design: true\n';
    put('pubspec.yaml', original);
    put('assets/data/v.json');
    await save(project(assets: ['assets/data/v.json']));
    expect(pubspec(), isNot(original));
    await save(project());
    expect(pubspec(), original);
  });

  test('um ficheiro em falta ao gravar recusa com a frase fixa, antes de escrever o que quer que seja', () async {
    put('pubspec.yaml', 'name: app\nflutter:\n  uses-material-design: true\n');
    await expectLater(
      save(project(assets: ['assets/data/falta.json'])),
      throwsA(isA<RadError>().having((e) => e.message, 'message', kAssetListInvalidMessage)),
    );
    expect(File(p.join(tmp.path, 'App.radproj')).existsSync(), isFalse);
    expect(Directory(p.join(tmp.path, 'lib')).existsSync(), isFalse);
  });

  test('um caminho hostil posto à mão no modelo também recusa ao gravar', () async {
    put('pubspec.yaml', 'name: app\nflutter:\n  uses-material-design: true\n');
    await expectLater(save(project(assets: [r'C:\Windows\x.json'])), throwsA(isA<RadError>()));
    expect(File(p.join(tmp.path, 'App.radproj')).existsSync(), isFalse);
  });

  test('assets à mão em [ ]: recusa com a frase fixa (nunca uma segunda chave)', () async {
    put('pubspec.yaml', 'name: app\nflutter:\n  assets: [assets/a.png]\n');
    put('assets/data/v.json');
    await expectLater(save(project(assets: ['assets/data/v.json'])), throwsA(isA<RadError>()));
  });

  test('ao abrir, um ficheiro que falta sai da lista e conta-se; o projeto abre', () async {
    put('assets/data/a.json');
    File(p.join(tmp.path, 'App.radproj')).writeAsStringSync(
      jsonEncode({
        'format': 'dartrad-project/1',
        'name': 'App',
        'title': 'App',
        'mainForm': 'Form1',
        'style': 'material',
        'forms': ['Form1'],
        'assets': ['assets/data/a.json', 'assets/data/apagado.json'],
      }),
    );
    final (proj, _) = await io.openProject(p.join(tmp.path, 'App.radproj'));
    expect(proj.assets, ['assets/data/a.json']);
    expect(proj.assetsDropped, 1);
  });

  test('ao abrir, uma lista hostil recusa o projeto com a frase fixa, sem o caminho', () async {
    File(p.join(tmp.path, 'App.radproj')).writeAsStringSync(
      jsonEncode({
        'format': 'dartrad-project/1',
        'name': 'App',
        'mainForm': 'Form1',
        'forms': ['Form1'],
        'assets': [r'..\segredo.json'],
      }),
    );
    await expectLater(
      io.openProject(p.join(tmp.path, 'App.radproj')),
      throwsA(isA<RadError>().having((e) => e.message, 'message', allOf(contains(kAssetListInvalidMessage), isNot(contains('segredo'))))),
    );
  });
}
