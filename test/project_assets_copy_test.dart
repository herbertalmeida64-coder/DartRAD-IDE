// Atrito 6 (1.2): «Adicionar ficheiro à app». O destino é só assets/<pasta>/<nome limpo>; nunca se
// sobrepõe nada (também sem distinguir maiúsculas), nunca se segue uma ligação e o teto de bytes conta
// o que foi LIDO, não o que o disco diz.
import 'dart:io';

import 'package:dartrad_studio/core/project_assets.dart';
import 'package:dartrad_studio/core/project_assets_copy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;
  late String proj;
  late String src;

  setUp(() {
    root = Directory.systemTemp.createTempSync('dartrad_copy_');
    proj = p.join(root.path, 'proj');
    src = p.join(root.path, 'fora');
    Directory(proj).createSync();
    Directory(src).createSync();
  });
  tearDown(() => root.deleteSync(recursive: true));

  String write(String name, List<int> bytes) {
    final f = File(p.join(src, name))..writeAsBytesSync(bytes);
    return f.path;
  }

  List<String> leftovers() => Directory(proj)
      .listSync(recursive: true, followLinks: false)
      .whereType<File>()
      .map((f) => p.relative(f.path, from: proj).replaceAll('\\', '/'))
      .toList()
    ..sort();

  group('cleanAssetName', () {
    test('troca o que não é da lista branca por _ e põe a extensão em minúsculas', () {
      expect(cleanAssetName('Minha Música (1).MP3', 'audio'), 'Minha_M_sica__1_.mp3');
    });
    test('um ponto no início deixa de ser ponto', () {
      expect(cleanAssetName('.hidden.json', 'data'), '_hidden.json');
    });
    test('um nome reservado do Windows ganha _ à frente', () {
      expect(cleanAssetName('CON.txt', 'data'), '_CON.txt');
      expect(cleanAssetName('nul.json', 'data'), '_nul.json');
    });
    test('só entra o nome base: separadores e .. não passam', () {
      expect(cleanAssetName('../../lib/x.json', 'data'), 'x.json');
      expect(cleanAssetName(r'..\..\lib\x.json', 'data'), 'x.json');
    });
    test('extensões perigosas ou fora da pasta são recusadas', () {
      for (final n in ['a.exe', 'a.bat', 'a.ps1', 'a.dll', 'a.json.exe', 'a', 'a.', '.json', 'a.mp3']) {
        expect(cleanAssetName(n, 'data'), isNull, reason: n);
      }
      expect(cleanAssetName('a.json', 'audio'), isNull);
      expect(cleanAssetName('a.ttf', 'fonts'), 'a.ttf');
      expect(cleanAssetName('a.ttf', 'data'), isNull);
    });
    test('pasta que não é da lista branca é recusada', () {
      for (final f in ['lib', '../lib', 'assets', 'images', '', 'android']) {
        expect(cleanAssetName('a.json', f), isNull, reason: f);
      }
    });
    test('o nome fica com no máximo 64 caracteres e mantém a extensão', () {
      final n = cleanAssetName('${'a' * 100}.json', 'data')!;
      expect(n.length, 64);
      expect(n.endsWith('.json'), isTrue);
    });
    test('o resultado é sempre um caminho válido da lista', () {
      final n = cleanAssetName('Ação 1.CSV', 'data')!;
      expect(validateAssetList(['assets/data/$n']), ['assets/data/$n']);
    });
  });

  group('copyAssetIntoProject', () {
    test('copia os bytes para assets/<pasta>/<nome limpo> e devolve o caminho da lista', () {
      final s = write('Dados 1.JSON', [1, 2, 3]);
      final r = copyAssetIntoProject(projectDir: proj, source: s, folder: 'data');
      expect(r, 'assets/data/Dados_1.json');
      expect(File(p.join(proj, 'assets', 'data', 'Dados_1.json')).readAsBytesSync(), [1, 2, 3]);
      expect(validateAssetList([r]), [r]);
      expect(leftovers(), ['assets/data/Dados_1.json']);
    });

    test('nunca sobrepõe: o mesmo nome, nem com outras maiúsculas', () {
      final s = write('x.json', [1]);
      copyAssetIntoProject(projectDir: proj, source: s, folder: 'data');
      final outro = write('X.JSON', [9, 9]);
      expect(() => copyAssetIntoProject(projectDir: proj, source: s, folder: 'data'), throwsA(isA<AssetCopyRefused>()));
      expect(() => copyAssetIntoProject(projectDir: proj, source: outro, folder: 'data'),
          throwsA(isA<AssetCopyRefused>()));
      expect(File(p.join(proj, 'assets', 'data', 'x.json')).readAsBytesSync(), [1]);
      expect(leftovers(), ['assets/data/x.json']);
    });

    test('o teto de bytes conta o que foi lido, e não deixa nada para trás', () {
      final s = write('g.json', List.filled(11, 7));
      expect(() => copyAssetIntoProject(projectDir: proj, source: s, folder: 'data', maxBytes: 10),
          throwsA(isA<AssetCopyRefused>()));
      expect(leftovers(), isEmpty);
      final ok = write('h.json', List.filled(10, 7));
      expect(copyAssetIntoProject(projectDir: proj, source: ok, folder: 'data', maxBytes: 10), 'assets/data/h.json');
    });

    test('o teto por tipo: dados 5 MB, áudio e fontes 25 MB', () {
      final s = write('a.json', List.filled(kMaxAssetDataBytes + 1, 1));
      expect(() => copyAssetIntoProject(projectDir: proj, source: s, folder: 'data'),
          throwsA(isA<AssetCopyRefused>()));
      expect(leftovers(), isEmpty);
    });

    test('o total do projeto conta: o que já lá está mais o novo', () {
      final s = write('b.json', List.filled(10, 1));
      expect(
          () => copyAssetIntoProject(
              projectDir: proj, source: s, folder: 'data', usedBytes: kMaxAssetTotalBytes - 5),
          throwsA(isA<AssetCopyRefused>()));
      expect(leftovers(), isEmpty);
    });

    test('pasta de destino fora da lista branca: nada é escrito', () {
      final s = write('c.json', [1]);
      for (final f in ['lib', '../lib', 'assets', 'android', '']) {
        expect(() => copyAssetIntoProject(projectDir: proj, source: s, folder: f), throwsA(isA<AssetCopyRefused>()),
            reason: f);
      }
      expect(leftovers(), isEmpty);
    });

    test('origem inexistente, pasta ou extensão perigosa: recusa e nada fica', () {
      expect(() => copyAssetIntoProject(projectDir: proj, source: p.join(src, 'nao.json'), folder: 'data'),
          throwsA(isA<AssetCopyRefused>()));
      expect(() => copyAssetIntoProject(projectDir: proj, source: src, folder: 'data'),
          throwsA(isA<AssetCopyRefused>()));
      final e = write('run.exe', [1]);
      expect(() => copyAssetIntoProject(projectDir: proj, source: e, folder: 'data'), throwsA(isA<AssetCopyRefused>()));
      expect(leftovers(), isEmpty);
    });

    test('a mensagem é fixa e não repete caminhos', () {
      final e = write('run.exe', [1]);
      try {
        copyAssetIntoProject(projectDir: proj, source: e, folder: 'data');
        fail('devia recusar');
      } on AssetCopyRefused catch (x) {
        expect(x.message, kAssetCopyRefusedMessage);
        expect(x.toString(), isNot(contains('run.exe')));
        expect(x.toString(), isNot(contains(root.path)));
      }
    });

    test('uma ligação como origem é recusada', () {
      final real = write('r.json', [1]);
      final link = p.join(src, 'l.json');
      try {
        Link(link).createSync(real);
      } on FileSystemException {
        markTestSkipped('sem permissão para criar ligações');
        return;
      }
      expect(() => copyAssetIntoProject(projectDir: proj, source: link, folder: 'data'),
          throwsA(isA<AssetCopyRefused>()));
      expect(leftovers(), isEmpty);
    });

    test('a pasta assets do projeto ser uma ligação: recusa e nada sai do projeto', () {
      final s = write('d.json', [1]);
      final fora = Directory(p.join(root.path, 'alvo'))..createSync();
      try {
        Link(p.join(proj, 'assets')).createSync(fora.path);
      } on FileSystemException {
        markTestSkipped('sem permissão para criar ligações');
        return;
      }
      expect(() => copyAssetIntoProject(projectDir: proj, source: s, folder: 'data'),
          throwsA(isA<AssetCopyRefused>()));
      expect(fora.listSync(recursive: true), isEmpty);
    });

    test('assets/data como ligação para fora: recusa', () {
      final s = write('e.json', [1]);
      final fora = Directory(p.join(root.path, 'alvo2'))..createSync();
      Directory(p.join(proj, 'assets')).createSync();
      try {
        Link(p.join(proj, 'assets', 'data')).createSync(fora.path);
      } on FileSystemException {
        markTestSkipped('sem permissão para criar ligações');
        return;
      }
      expect(() => copyAssetIntoProject(projectDir: proj, source: s, folder: 'data'),
          throwsA(isA<AssetCopyRefused>()));
      expect(fora.listSync(recursive: true), isEmpty);
    });

    test('uma junção do Windows em assets/data também é recusada', () {
      if (!Platform.isWindows) {
        markTestSkipped('só no Windows');
        return;
      }
      final s = write('f.json', [1]);
      final fora = Directory(p.join(root.path, 'alvo3'))..createSync();
      Directory(p.join(proj, 'assets')).createSync();
      final r = Process.runSync('cmd', ['/c', 'mklink', '/J', p.join(proj, 'assets', 'data'), fora.path]);
      if (r.exitCode != 0) {
        markTestSkipped('sem mklink /J');
        return;
      }
      expect(() => copyAssetIntoProject(projectDir: proj, source: s, folder: 'data'),
          throwsA(isA<AssetCopyRefused>()));
      expect(fora.listSync(recursive: true), isEmpty);
    });

    test('limpa à entrada um .dartrad-*.tmp deixado por um crash, e só esse', () {
      final dir = Directory(p.join(proj, 'assets', 'data'))..createSync(recursive: true);
      File(p.join(dir.path, '.dartrad-1a2b3c.tmp')).writeAsBytesSync([1]);
      File(p.join(dir.path, '.dartrad-guardar.txt')).writeAsBytesSync([2]);
      File(p.join(dir.path, 'ok.json')).writeAsBytesSync([3]);
      copyAssetIntoProject(projectDir: proj, source: write('x.json', [4]), folder: 'data');
      expect(leftovers(), ['assets/data/.dartrad-guardar.txt', 'assets/data/ok.json', 'assets/data/x.json']);
    });

    test('nunca toca em lib/, pubspec.yaml, android/, windows/ nem .rform', () {
      Directory(p.join(proj, 'lib')).createSync();
      File(p.join(proj, 'pubspec.yaml')).writeAsStringSync('name: x\n');
      File(p.join(proj, 'lib', 'main.dart')).writeAsStringSync('// x\n');
      final s = write('pubspec.json', [1]);
      copyAssetIntoProject(projectDir: proj, source: s, folder: 'docs');
      expect(File(p.join(proj, 'pubspec.yaml')).readAsStringSync(), 'name: x\n');
      expect(File(p.join(proj, 'lib', 'main.dart')).readAsStringSync(), '// x\n');
      expect(leftovers(), ['assets/docs/pubspec.json', 'lib/main.dart', 'pubspec.yaml']);
    });
  });
}
