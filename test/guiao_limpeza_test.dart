// O guião do IDE do portão completo apaga a sua pasta temporária (Temp\guiao_ide_*, 0,39 GB cada; 34
// ficaram para trás, 11 GB) no fim da corrida, mesmo quando falha, e o portão regista o tamanho apagado
// (ORDEM do Líder de 10/12). Sem máquina: a limpeza, o try/finally e a linha do portão.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/guiao_ide.dart' show cleanGuiaoTemp, guiaoCleanupFile, runWithGuiaoCleanup;
import '../tool/portao.dart' show ideTempCleanupLine;

/// Uma pasta temporária como a do guião: projetos e definições, com [bytes] em cada ficheiro.
Directory _tmpTree(Directory root, {int bytes = 1000}) {
  final tmp = Directory(p.join(root.path, 'guiao_ide_x'))..createSync();
  File(p.join(tmp.path, 'projetos', 'app', 'build', 'a.bin'))
    ..createSync(recursive: true)
    ..writeAsBytesSync(List.filled(bytes, 1));
  File(p.join(tmp.path, 'definicoes', 'settings.json'))
    ..createSync(recursive: true)
    ..writeAsBytesSync(List.filled(bytes, 2));
  return tmp;
}

void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('guiao_limpeza_'));
  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  test('com a saída fora dela, a pasta temporária sai inteira e conta-se o que se apagou', () {
    final tmp = _tmpTree(root);
    final out = Directory(p.join(root.path, 'saida'))..createSync();
    expect(cleanGuiaoTemp(tmp, out), 2000);
    expect(tmp.existsSync(), isFalse);
    expect(out.existsSync(), isTrue);
  });

  test('sem --saida (a saída é a própria temporária) ficam o registo e as capturas; o resto sai', () {
    final tmp = _tmpTree(root);
    final log = File(p.join(tmp.path, 'ide_base.log'))..writeAsStringSync('FIM ok\n');
    expect(cleanGuiaoTemp(tmp, tmp), 2000);
    expect(log.existsSync(), isTrue);
    expect(Directory(p.join(tmp.path, 'projetos')).existsSync(), isFalse);
    expect(Directory(p.join(tmp.path, 'definicoes')).existsSync(), isFalse);
  });

  test('a corrida que falha também limpa (try/finally) e deixa o tamanho na saída', () async {
    final tmp = _tmpTree(root);
    final out = Directory(p.join(root.path, 'saida'))..createSync();
    await expectLater(
      runWithGuiaoCleanup(tmp, out, () async => throw StateError('o IDE rebentou')),
      throwsStateError,
    );
    expect(tmp.existsSync(), isFalse);
    expect(guiaoCleanupFile(out).readAsStringSync().trim(), startsWith('2000 '));
  });

  test('a corrida que passa devolve o código do guião e também limpa', () async {
    final tmp = _tmpTree(root);
    final out = Directory(p.join(root.path, 'saida'))..createSync();
    expect(await runWithGuiaoCleanup(tmp, out, () async => 1), 1);
    expect(tmp.existsSync(), isFalse);
  });

  test('o portão regista o tamanho apagado; sem o ficheiro diz que não sabe', () {
    final out = Directory(p.join(root.path, 'corrida'))..createSync();
    final saida = Directory(p.join(out.path, 'guiao-ide-base'))..createSync();
    expect(ideTempCleanupLine(out.path), contains('sem registo da limpeza'));
    guiaoCleanupFile(saida).writeAsStringSync('412000000 C:/Temp/guiao_ide_1\n');
    expect(ideTempCleanupLine(out.path), 'guião do IDE: pasta temporária apagada (392,9 MB: C:/Temp/guiao_ide_1)');
  });
}
