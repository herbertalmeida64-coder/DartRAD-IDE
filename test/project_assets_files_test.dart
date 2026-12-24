// Atrito 6 (1.2): depois da sintaxe, o que está no DISCO. Ao gravar, cada item tem de ser um ficheiro
// regular (nem ligação nem junção, nem nas pastas pelo caminho), dentro da pasta REAL do projeto, e caber
// nos limites; ao abrir, um ficheiro que falta só sai da lista (aviso fixo) e não impede abrir.
import 'dart:io';

import 'package:dartrad_studio/core/project_assets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tmp;
  late String proj, fora;

  void write(String rel, {int bytes = 3, String? base}) {
    final f = File(p.join(base ?? proj, rel))..createSync(recursive: true);
    f.writeAsBytesSync(List.filled(bytes, 65));
  }

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('dartrad_assets_disco');
    proj = p.join(tmp.path, 'projeto');
    fora = p.join(tmp.path, 'fora');
    Directory(proj).createSync();
    Directory(fora).createSync();
  });
  tearDown(() {
    try {
      tmp.deleteSync(recursive: true);
    } on FileSystemException {
      // uma junção ou um ficheiro preso: fica o aviso do sistema, não é falha do teste
    }
  });

  group('checkAssetFiles', () {
    test('ficheiros regulares dentro do projeto passam', () {
      write('assets/data/a.json');
      write('assets/audio/b.wav');
      final r = checkAssetFiles(proj, ['assets/data/a.json', 'assets/audio/b.wav']);
      expect(r.problem, isNull);
      expect(r.missing, isEmpty);
    });

    test('um ficheiro em falta vem em missing (e não é um problema por si)', () {
      write('assets/data/a.json');
      final r = checkAssetFiles(proj, ['assets/data/a.json', 'assets/data/falta.json']);
      expect(r.missing, ['assets/data/falta.json']);
      expect(r.problem, isNull);
    });

    test('uma pasta no lugar do ficheiro recusa', () {
      Directory(p.join(proj, 'assets', 'data', 'pasta.json')).createSync(recursive: true);
      expect(checkAssetFiles(proj, ['assets/data/pasta.json']).problem, kAssetListInvalidMessage);
    });

    test('uma ligação simbólica para fora recusa (e para dentro também)', () {
      write('segredo.txt', base: fora);
      write('assets/data/real.json');
      Directory(p.join(proj, 'assets', 'data')).createSync(recursive: true);
      try {
        Link(p.join(proj, 'assets', 'data', 'ligacao.txt')).createSync(p.join(fora, 'segredo.txt'));
        Link(p.join(proj, 'assets', 'data', 'interna.json')).createSync(p.join(proj, 'assets', 'data', 'real.json'));
      } on FileSystemException {
        markTestSkipped('sem permissão para criar ligações simbólicas nesta máquina');
        return;
      }
      expect(checkAssetFiles(proj, ['assets/data/ligacao.txt']).problem, kAssetListInvalidMessage);
      expect(checkAssetFiles(proj, ['assets/data/interna.json']).problem, kAssetListInvalidMessage);
    });

    test('uma pasta do caminho que é ligação para fora recusa', () {
      write('x.json', base: fora);
      Directory(p.join(proj, 'assets')).createSync();
      try {
        Link(p.join(proj, 'assets', 'data')).createSync(fora);
      } on FileSystemException {
        markTestSkipped('sem permissão para criar ligações simbólicas nesta máquina');
        return;
      }
      expect(checkAssetFiles(proj, ['assets/data/x.json']).problem, kAssetListInvalidMessage);
    });

    test('uma junção do Windows (mklink /J) para fora recusa', () {
      if (!Platform.isWindows) {
        markTestSkipped('as junções só existem no Windows');
        return;
      }
      write('x.json', base: fora);
      Directory(p.join(proj, 'assets')).createSync();
      final r = Process.runSync('cmd', ['/c', 'mklink', '/J', p.join(proj, 'assets', 'data'), fora]);
      expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
      expect(checkAssetFiles(proj, ['assets/data/x.json']).problem, kAssetListInvalidMessage);
    });

    test('limites: dados, áudio/fontes e o total (valores pequenos por parâmetro)', () {
      write('assets/data/grande.json', bytes: 11);
      write('assets/audio/medio.wav', bytes: 11);
      expect(checkAssetFiles(proj, ['assets/data/grande.json'], maxData: 10).problem, kAssetListInvalidMessage);
      expect(checkAssetFiles(proj, ['assets/data/grande.json'], maxData: 11).problem, isNull);
      expect(checkAssetFiles(proj, ['assets/audio/medio.wav'], maxBinary: 10).problem, kAssetListInvalidMessage);
      expect(checkAssetFiles(proj, ['assets/audio/medio.wav'], maxBinary: 11).problem, isNull);
      expect(
        checkAssetFiles(proj, ['assets/data/grande.json', 'assets/audio/medio.wav'], maxData: 20, maxBinary: 20, maxTotal: 21).problem,
        kAssetListInvalidMessage,
      );
    });

    test('os limites por omissão são os do desenho (5 MB, 25 MB, 100 MB)', () {
      expect(kMaxAssetDataBytes, 5 * 1024 * 1024);
      expect(kMaxAssetBinaryBytes, 25 * 1024 * 1024);
      expect(kMaxAssetTotalBytes, 100 * 1024 * 1024);
    });
  });

  group('assetsStillThere (ao abrir)', () {
    test('o que falta sai da lista e conta-se; o que está fica pela mesma ordem', () {
      write('assets/data/a.json');
      write('assets/audio/b.wav');
      final r = assetsStillThere(proj, ['assets/data/a.json', 'assets/data/falta.json', 'assets/audio/b.wav']);
      expect(r.kept, ['assets/data/a.json', 'assets/audio/b.wav']);
      expect(r.dropped, 1);
      expect(kAssetDroppedNotice, 'Um ficheiro da app já não está na pasta do projeto e saiu da lista.');
    });
  });
}
