// O assets/images/ que o projeto importado precisa entra no pubspec sem duplicar a chave `assets:`
// do flutter (o pub get do thunder falhava com "Duplicate mapping key" na linha 112).
import 'package:dartrad_studio/core/project_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  List<Object?> assetsOf(String pubspec) => ((loadYaml(pubspec) as Map)['flutter'] as Map)['assets'] as List;

  test('com uma lista assets: no flutter, junta-se a ela (o thunder)', () {
    const pubspec = '''
name: app
flutter:
  uses-material-design: true
  generate: true

  assets:
    - assets/logo.png
    - assets/logo_monochrome.png
''';
    final out = pubspecWithImages(pubspec)!;
    expect(assetsOf(out), ['assets/images/', 'assets/logo.png', 'assets/logo_monochrome.png']);
  });

  test('com a lista em [ ], junta-se a ela', () {
    const pubspec = 'name: app\nflutter:\n  assets: [assets/a.png]\n';
    expect(assetsOf(pubspecWithImages(pubspec)!), ['assets/images/', 'assets/a.png']);
  });

  test('sem assets: debaixo do uses-material-design, sem flutter: no fim, e já com a pasta: nada a mais', () {
    expect(assetsOf(pubspecWithImages('name: app\nflutter:\n  uses-material-design: true\n')!), ['assets/images/']);
    expect(assetsOf(pubspecWithImages('name: app\nflutter:\n  generate: true\n')!), ['assets/images/']);
    expect(assetsOf(pubspecWithImages('name: app\n')!), ['assets/images/']);
    expect(pubspecWithImages('name: app\nflutter:\n  assets:\n    - assets/images/\n'), isNull);
  });

  test('um assets: de outro sítio (um pacote nas dependências) não conta', () {
    const pubspec = 'name: app\ndependencies:\n  x:\n    assets: y\nflutter:\n  uses-material-design: true\n';
    final out = pubspecWithImages(pubspec)!;
    expect(assetsOf(out), ['assets/images/']);
    expect(((loadYaml(out) as Map)['dependencies'] as Map)['x'], {'assets': 'y'});
  });

  test('um flutter: escrito em { } não se mexe (não fica um segundo flutter:)', () {
    expect(pubspecWithImages('name: app\nflutter: {uses-material-design: true}\n'), isNull);
  });

  test('com fins de linha do Windows também', () {
    const pubspec = 'name: app\r\nflutter:\r\n  assets:\r\n    - assets/a.png\r\n';
    final out = pubspecWithImages(pubspec)!;
    expect(assetsOf(out), ['assets/images/', 'assets/a.png']);
    expect(out, isNot(contains(RegExp(r'[^\r]\n'))), reason: 'os fins de linha ficam os do ficheiro');
  });
}
