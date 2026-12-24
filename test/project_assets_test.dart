// Atrito 6 (1.2): a lista `assets` do .radproj é entrada NÃO CONFIÁVEL. A sintaxe valida-se aqui
// (lista branca da Segurança) e a secção marcada do pubspec nunca cria uma segunda chave `assets:`.
import 'package:dartrad_studio/core/project_assets.dart';
import 'package:dartrad_studio/core/project_io.dart' show pubspecWithImages;
import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  group('validateAssetList: caminhos hostis recusam a lista inteira, com frase fixa', () {
    const hostis = <String>[
      r'..\x', '../x', 'assets/../x.json', 'assets/data/../../x.json', r'C:\x.json', '/x.json',
      r'\\srv\x.json', 'a:b', 'assets/data/a:b.json', 'assets/audio/CON.wav', 'assets/data/nul.txt',
      'assets/data/COM1.json', 'assets/data/lpt9.txt', '%2e%2e/x', 'assets/data/%2e.json',
      'assets/data/a\nb.json', 'assets/data/a"b.json', "assets/data/a'b.json", 'assets/data/a*b.json',
      'assets/data/a?b.json', 'assets/data/a<b.json', 'assets/data/a|b.json', ' assets/data/a.json',
      'assets/data/a.json ', r'assets\data\a.json', 'assets/data/a.json.', 'assets/data/a .json',
      'assets/data//a.json', 'assets/data/.oculto.json', 'assets/data/a.exe', 'assets/data/a.bat',
      'assets/data/a.ps1', 'assets/data/a.dll', 'assets/data/a', 'assets/data/a.JSON',
      'assets/data/áéí.json', 'assets/data/a b.json', 'assets/x/a.json', 'lib/main.dart',
      'pubspec.yaml', 'assets/images/a.png', 'assets', 'assets/data', 'assets/a.json',
      'assets/data/a/b/c/d.json', '', '   ',
    ];
    for (final h in hostis) {
      test('recusa ${h.replaceAll('\n', r'\n')}', () {
        expect(
          () => validateAssetList(['assets/data/bom.json', h]),
          throwsA(isA<AssetListInvalid>().having((e) => e.message, 'frase', kAssetListInvalidMessage)),
        );
      });
    }

    test('a frase fixa não repete o caminho recusado', () {
      try {
        validateAssetList([r'C:\segredo\x.json']);
        fail('devia recusar');
      } on AssetListInvalid catch (e) {
        expect(e.message, 'A lista de ficheiros da app não é válida.');
        expect(e.toString(), isNot(contains('segredo')));
      }
    });

    test('componente com mais de 64 caracteres, caminho com mais de 100 e 201 itens', () {
      expect(() => validateAssetList(['assets/data/${'a' * 60}.json']), throwsA(isA<AssetListInvalid>()));
      expect(() => validateAssetList(['assets/data/${'a' * 59}.json']), returnsNormally);
      expect(() => validateAssetList(['assets/data/${'a' * 50}/${'b' * 40}.json']), throwsA(isA<AssetListInvalid>()));
      final muitos = [for (var i = 0; i < 201; i++) 'assets/data/f$i.json'];
      expect(() => validateAssetList(muitos), throwsA(isA<AssetListInvalid>()));
      expect(() => validateAssetList(muitos.take(200).toList()), returnsNormally);
    });

    test('duplicado só por maiúsculas recusa', () {
      expect(() => validateAssetList(['assets/data/A.json', 'assets/data/a.json']), throwsA(isA<AssetListInvalid>()));
      expect(() => validateAssetList(['assets/data/a.json', 'assets/data/a.json']), throwsA(isA<AssetListInvalid>()));
    });

    test('só aceita uma lista de strings', () {
      expect(() => validateAssetList('assets/data/a.json'), throwsA(isA<AssetListInvalid>()));
      expect(() => validateAssetList([1]), throwsA(isA<AssetListInvalid>()));
      expect(() => validateAssetList([null]), throwsA(isA<AssetListInvalid>()));
      expect(() => validateAssetList([{'a': 'b'}]), throwsA(isA<AssetListInvalid>()));
    });
  });

  group('validateAssetList: o que passa', () {
    test('sem lista, lista vazia e itens válidos', () {
      expect(validateAssetList(null), isEmpty);
      expect(validateAssetList(<Object?>[]), isEmpty);
      expect(
        validateAssetList([
          'assets/audio/devocional.wav',
          'assets/data/versiculos.json',
          'assets/fonts/Geist-Regular.ttf',
          'assets/docs/leia-me.md',
          'assets/audio/hinos/a_1.mp3',
        ]),
        ['assets/audio/devocional.wav', 'assets/data/versiculos.json', 'assets/fonts/Geist-Regular.ttf',
          'assets/docs/leia-me.md', 'assets/audio/hinos/a_1.mp3'],
      );
    });

    test('todas as extensões da lista fechada passam', () {
      for (final e in 'png jpg jpeg webp gif svg json txt md csv ttf otf mp3 wav ogg m4a'.split(' ')) {
        expect(() => validateAssetList(['assets/data/x.$e']), returnsNormally, reason: e);
      }
    });
  });

  group('pubspecWithProjectAssets: uma só chave assets:, texto à mão intacto', () {
    List<Object?> assetsOf(String pubspec) => ((loadYaml(pubspec) as Map)['flutter'] as Map)['assets'] as List;
    int count(String t, Pattern p) => p.allMatches(t).length;

    test('sem assets à mão cria a chave com a secção marcada', () {
      const base = 'name: app\nflutter:\n  uses-material-design: true\n';
      final out = pubspecWithProjectAssets(base, ['assets/audio/a.wav']);
      expect(assetsOf(out), ['assets/audio/a.wav']);
      expect(out, contains('# --- DartRAD: ficheiros'));
      expect(out, contains('"assets/audio/a.wav"'));
      expect(out, contains('# --- fim dos ficheiros ---'));
    });

    test('com assets à mão: um só assets:, o texto à mão intacto', () {
      const base = 'name: app\nflutter:\n  uses-material-design: true\n  assets:\n    - assets/images/\n    - assets/audio/\n';
      final out = pubspecWithProjectAssets(base, ['assets/data/v.json']);
      expect(count(out, RegExp(r'^\s+assets:', multiLine: true)), 1);
      expect(assetsOf(out), ['assets/images/', 'assets/audio/', 'assets/data/v.json']);
      expect(out, contains('    - assets/images/\n    - assets/audio/\n'));
    });

    test('refazer não duplica: a secção marcada é substituída', () {
      const base = 'name: app\nflutter:\n  assets:\n    - assets/images/\n';
      final um = pubspecWithProjectAssets(base, ['assets/data/a.json']);
      final dois = pubspecWithProjectAssets(um, ['assets/data/b.json']);
      expect(assetsOf(dois), ['assets/images/', 'assets/data/b.json']);
      expect(count(dois, '# --- DartRAD: ficheiros'), 1);
      expect(pubspecWithProjectAssets(dois, ['assets/data/b.json']), dois);
    });

    test('lista vazia retira a secção e deixa o resto igual ao original', () {
      const base = 'name: app\nflutter:\n  assets:\n    - assets/images/\n';
      final um = pubspecWithProjectAssets(base, ['assets/data/a.json']);
      expect(pubspecWithProjectAssets(um, const []), base);
      expect(pubspecWithProjectAssets(base, const []), base);
    });

    test('secção criada por nós: com lista e sem lista volta ao original (sem assets: vazio)', () {
      for (final base in [
        'name: app\nflutter:\n  uses-material-design: true\n',
        'name: app\nflutter:\n',
        'name: app\n',
      ]) {
        final com = pubspecWithProjectAssets(base, ['assets/data/a.json']);
        expect(assetsOf(com), ['assets/data/a.json'], reason: base);
        final sem = pubspecWithProjectAssets(com, const []);
        expect(sem, base, reason: base);
        expect(() => loadYaml(sem), returnsNormally);
        expect(sem, isNot(contains('assets:')));
      }
    });

    test('um assets: à mão sem itens não se apaga ao retirar a secção', () {
      const base = 'name: app\nflutter:\n  assets:\n';
      final com = pubspecWithProjectAssets(base, ['assets/data/a.json']);
      expect(assetsOf(com), ['assets/data/a.json']);
      expect(pubspecWithProjectAssets(com, const []), base);
    });

    test('um item que já está à mão não se repete', () {
      const base = 'name: app\nflutter:\n  assets:\n    - assets/audio/a.wav\n';
      final out = pubspecWithProjectAssets(base, ['assets/audio/a.wav', 'assets/data/b.json']);
      expect(assetsOf(out), ['assets/audio/a.wav', 'assets/data/b.json']);
    });

    test('assets à mão em [ ] ou noutra forma: recusa com frase fixa (nunca uma segunda chave)', () {
      for (final base in [
        'name: app\nflutter:\n  assets: [assets/a.png]\n',
        'name: app\nflutter:\n  assets: assets/a.png\n',
        'name: app\nflutter: {uses-material-design: true}\n',
      ]) {
        expect(() => pubspecWithProjectAssets(base, ['assets/data/a.json']),
            throwsA(isA<AssetListInvalid>()), reason: base);
      }
    });

    test('fins de linha do Windows ficam', () {
      const base = 'name: app\r\nflutter:\r\n  assets:\r\n    - assets/images/\r\n';
      final out = pubspecWithProjectAssets(base, ['assets/data/a.json']);
      expect(assetsOf(out), ['assets/images/', 'assets/data/a.json']);
      expect(out, isNot(contains(RegExp(r'[^\r]\n'))));
    });

    test('as imagens do TImage e a nossa secção convivem: nenhum Gravar perde `assets/images/` (a chave criada por nós)', () {
      // projeto sem assets à mão: 1.º ficheiro de dados, depois uma imagem (o pubspecWithImages insere logo a seguir
      // à linha `assets:`, que está dentro da nossa secção), e Gravar outra vez
      const base = 'name: app\nflutter:\n  uses-material-design: true\n';
      var t = pubspecWithProjectAssets(base, ['assets/data/a.json']);
      t = pubspecWithImages(t)!;
      for (var i = 0; i < 3; i++) {
        t = pubspecWithProjectAssets(t, ['assets/data/a.json']);
        t = pubspecWithImages(t) ?? t;
        expect(count(t, RegExp(r'^\s+assets:', multiLine: true)), 1, reason: 'volta $i\n$t');
        expect(assetsOf(t), unorderedEquals(['assets/images/', 'assets/data/a.json']), reason: 'volta $i\n$t');
        expect(count(t, '# --- DartRAD: ficheiros'), 1);
      }
    });

    test('retirar a lista deixa as imagens declaradas, e o resto do pubspec como estava', () {
      const base = 'name: app\nflutter:\n  uses-material-design: true\n';
      var t = pubspecWithProjectAssets(base, ['assets/data/a.json']);
      t = pubspecWithImages(t)!;
      t = pubspecWithProjectAssets(t, const []);
      expect(assetsOf(t), ['assets/images/']);
      expect(t, contains('uses-material-design: true'));
      expect(t, isNot(contains('DartRAD: ficheiros')));
    });

    test('a mesma coisa com a chave flutter: criada por nós (pubspec sem flutter:)', () {
      var t = pubspecWithProjectAssets('name: app\n', ['assets/data/a.json']);
      t = pubspecWithImages(t) ?? t;
      t = pubspecWithProjectAssets(t, ['assets/data/a.json']);
      expect(count(t, RegExp(r'^flutter:', multiLine: true)), 1);
      expect(assetsOf(t), unorderedEquals(['assets/images/', 'assets/data/a.json']));
    });

    test('só a lista validada entra: um caminho hostil nunca chega ao pubspec', () {
      expect(() => pubspecWithProjectAssets('name: app\n', ['assets/data/a"\n  - x.json']),
          throwsA(isA<AssetListInvalid>()));
    });
  });

  group('declaração para o arranque (TAssets.declare)', () {
    test('gera a lista const com os caminhos validados, entre aspas', () {
      expect(assetsDeclareSource(const []), isNull);
      expect(assetsDeclareSource(['assets/data/a.json', 'assets/audio/b.wav']),
          "TAssets.declare(const ['assets/data/a.json', 'assets/audio/b.wav']);");
    });

    test('recusa o que não é válido (a lista branca protege o código gerado)', () {
      expect(() => assetsDeclareSource(["assets/data/a'.json"]), throwsA(isA<AssetListInvalid>()));
    });
  });
}
