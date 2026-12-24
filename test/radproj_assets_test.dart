// Atrito 6 (1.2): a lista opcional `assets` do .radproj. Ao ABRIR valida-se só a sintaxe (frase fixa,
// sem eco do caminho); um projeto sem a lista fica igual byte a byte.
import 'dart:convert';

import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_assets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, Object?> base([Object? assets = #nenhuma]) => {
    'format': 'dartrad-project/1',
    'name': 'App',
    'title': 'App',
    'mainForm': 'Form1',
    'style': 'material',
    'forms': ['Form1'],
    if (assets != #nenhuma) 'assets': assets,
  };

  test('sem a lista, o .radproj gravado é igual byte a byte ao de antes', () {
    final sem = RadProject.fromJson('x', base());
    expect(sem.assets, isEmpty);
    expect(sem.toJson().containsKey('assets'), isFalse);
    expect(jsonEncode(sem.toJson()), jsonEncode(base()));
    // lista vazia no ficheiro também não volta a aparecer
    expect(RadProject.fromJson('x', base(<Object?>[])).toJson().containsKey('assets'), isFalse);
  });

  test('com a lista, lê-se e volta a gravar-se igual', () {
    final j = base(['assets/audio/devocional.wav', 'assets/data/versiculos.json']);
    final proj = RadProject.fromJson('x', j);
    expect(proj.assets, ['assets/audio/devocional.wav', 'assets/data/versiculos.json']);
    expect(proj.toJson()['assets'], ['assets/audio/devocional.wav', 'assets/data/versiculos.json']);
  });

  test('uma lista com um só caminho hostil recusa o .radproj inteiro, com a frase fixa', () {
    for (final hostil in [r'C:\x.json', '../x.json', 'assets/data/a.exe', 'assets/data/CON.json', 'lib/main.dart']) {
      expect(
        () => RadProject.fromJson('x', base(['assets/data/bom.json', hostil])),
        throwsA(isA<FormatException>().having((e) => e.message, 'message', kAssetListInvalidMessage)),
        reason: hostil,
      );
    }
    expect(() => RadProject.fromJson('x', base('assets/data/a.json')), throwsA(isA<FormatException>()));
  });

  test('a lista guardada no modelo não se muda por fora', () {
    final proj = RadProject.fromJson('x', base(['assets/data/a.json']));
    expect(() => proj.assets.add('assets/data/b.json'), throwsUnsupportedError);
  });
}
