// Atrito 6 (1.2): o runtime. O main.dart gerado declara a lista fechada de ficheiros da app
// (TAssets.declare) e o TAssets.text/bytes só serve chaves declaradas: a chave confere-se ANTES de qualquer
// leitura, a recusa tem frase fixa e o texto é utf-8 com teto.
import 'dart:convert';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um pacote falso que regista o que lhe pedem (para provar que uma chave recusada nunca chega a ser lida).
class _Bundle extends CachingAssetBundle {
  _Bundle(this.files);
  final Map<String, List<int>> files;
  final asked = <String>[];

  @override
  Future<ByteData> load(String key) async {
    asked.add(key);
    final b = files[key];
    if (b == null) throw FlutterError('sem $key');
    return ByteData.view(Uint8List.fromList(b).buffer);
  }
}

void main() {
  tearDown(() => TAssets.declare(const []));

  group('o main.dart gerado', () {
    RadProject proj(List<String> assets) =>
        RadProject(dir: '.', name: 'X', forms: ['Form1'], mainForm: 'Form1', assets: assets);

    test('declara a lista fechada antes de arrancar a aplicação', () {
      final m = generateMain(proj(['assets/audio/hino.mp3', 'assets/data/a.json']));
      expect(m, contains("TAssets.declare(const ['assets/audio/hino.mp3', 'assets/data/a.json']);"));
      expect(m.indexOf('TAssets.declare'), lessThan(m.indexOf('Application.run(')));
    });

    test('sem ficheiros não há linha nenhuma (o main.dart fica como sempre)', () {
      expect(generateMain(proj(const [])), isNot(contains('TAssets')));
    });
  });

  group('TAssets', () {
    test('lê o texto de uma chave declarada', () async {
      TAssets.declare(['assets/data/a.json']);
      final b = _Bundle({'assets/data/a.json': utf8.encode('{"olá": 1}')});
      expect(await TAssets.text('assets/data/a.json', bundle: b), '{"olá": 1}');
    });

    test('lê os bytes de uma chave declarada', () async {
      TAssets.declare(['assets/audio/a.mp3']);
      final b = _Bundle({'assets/audio/a.mp3': [1, 2, 3]});
      expect(await TAssets.bytes('assets/audio/a.mp3', bundle: b), [1, 2, 3]);
    });

    test('chave que não foi declarada: frase fixa e nada é lido', () async {
      TAssets.declare(['assets/data/a.json']);
      final b = _Bundle({'assets/data/b.json': [1]});
      await expectLater(TAssets.text('assets/data/b.json', bundle: b), throwsA(isA<TAssetNotDeclared>()));
      await expectLater(TAssets.bytes('assets/data/b.json', bundle: b), throwsA(isA<TAssetNotDeclared>()));
      expect(b.asked, isEmpty);
    });

    test('sem declare, tudo é recusado', () async {
      final b = _Bundle({'assets/data/a.json': [1]});
      await expectLater(TAssets.text('assets/data/a.json', bundle: b), throwsA(isA<TAssetNotDeclared>()));
      expect(b.asked, isEmpty);
    });

    test('.., barra invertida, dois pontos, fora de assets/ e maiúsculas trocadas: recusa antes de tudo', () async {
      TAssets.declare(['assets/data/a.json']);
      final b = _Bundle({'assets/data/a.json': [1]});
      for (final k in [
        'assets/data/../data/a.json',
        r'assets\data\a.json',
        'assets/data/a.json:stream',
        'C:/assets/data/a.json',
        '/assets/data/a.json',
        'lib/main.dart',
        'pubspec.yaml',
        'assets/data/A.JSON',
        'assets/data/a.json ',
        '',
      ]) {
        await expectLater(TAssets.text(k, bundle: b), throwsA(isA<TAssetNotDeclared>()), reason: k);
      }
      expect(b.asked, isEmpty);
    });

    test('a frase é fixa e não repete a chave', () async {
      final e = await TAssets.text('assets/data/segredo.json', bundle: _Bundle({})).then<Object?>((_) => null,
          onError: (Object x) => x);
      expect(e, isA<TAssetNotDeclared>());
      expect((e! as TAssetNotDeclared).message, 'Ficheiro não declarado na app.');
      expect(e.toString(), isNot(contains('segredo')));
    });

    test('texto que não é utf-8 válido dá FormatException', () async {
      TAssets.declare(['assets/data/a.txt']);
      final b = _Bundle({'assets/data/a.txt': [0xff, 0xfe, 0xfd]});
      await expectLater(TAssets.text('assets/data/a.txt', bundle: b), throwsFormatException);
    });

    test('o teto: texto de dados acima de 5 MB é recusado, e o dos bytes é o do tipo', () async {
      TAssets.declare(['assets/data/g.txt', 'assets/audio/g.mp3']);
      final b = _Bundle({
        'assets/data/g.txt': List.filled(5 * 1024 * 1024 + 1, 65),
        'assets/audio/g.mp3': List.filled(5 * 1024 * 1024 + 1, 1),
      });
      await expectLater(TAssets.text('assets/data/g.txt', bundle: b), throwsA(isA<TAssetTooBig>()));
      expect((await TAssets.bytes('assets/audio/g.mp3', bundle: b)).length, 5 * 1024 * 1024 + 1);
    });

    test('a extensão em maiúsculas conta como a de áudio e fontes (25 MB)', () async {
      TAssets.declare(['assets/audio/G.MP3']);
      final b = _Bundle({'assets/audio/G.MP3': List.filled(5 * 1024 * 1024 + 1, 1)});
      expect((await TAssets.bytes('assets/audio/G.MP3', bundle: b)).length, 5 * 1024 * 1024 + 1);
    });

    test('declare outra vez troca a lista (não acumula)', () async {
      TAssets.declare(['assets/data/a.json']);
      TAssets.declare(['assets/data/b.json']);
      final b = _Bundle({'assets/data/a.json': [1], 'assets/data/b.json': [2]});
      await expectLater(TAssets.bytes('assets/data/a.json', bundle: b), throwsA(isA<TAssetNotDeclared>()));
      expect(await TAssets.bytes('assets/data/b.json', bundle: b), [2]);
    });

    test('declare ignora o que não é um caminho de assets válido', () async {
      TAssets.declare(['lib/main.dart', '../x.json', 'assets/data/a.json']);
      final b = _Bundle({'lib/main.dart': [1], 'assets/data/a.json': [1]});
      await expectLater(TAssets.bytes('lib/main.dart', bundle: b), throwsA(isA<TAssetNotDeclared>()));
      expect(await TAssets.bytes('assets/data/a.json', bundle: b), [1]);
    });
  });
}
