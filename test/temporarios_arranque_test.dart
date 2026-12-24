// Os temporários esquecidos na pasta das definições (%APPDATA%\DartRAD): o settings.json e o assistente.json
// gravam-se por temporário e rename; se a gravação falhar a meio (antivírus, falta de espaço), o temporário
// fica. No arranque, apagam-se os de processos que já não existem; nunca o de outra instância viva (pode estar
// a meio de gravar), e o arranque nunca falha por isto. Os testes usam pastas temporárias (e o APPDATA
// temporário, regra do Líder).
import 'dart:io';

import 'package:dartrad_studio/core/atomic_write.dart';
import 'package:dartrad_studio/core/windows_tools.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;
  // A pasta das definições chama-se DartRAD (fora dela a limpeza não corre).
  setUp(() => dir = Directory(p.join(Directory.systemTemp.createTempSync('definicoes_').path, 'DartRAD'))..createSync());
  tearDown(() => dir.parent.deleteSync(recursive: true));

  File cria(String nome) => File(p.join(dir.path, nome))..writeAsStringSync('{}');
  Set<String> ficam() => {for (final e in dir.listSync()) p.basename(e.path)};

  test('apaga os temporários de processos mortos; ficam os de processos vivos, o deste e os outros ficheiros',
      () async {
    cria('settings.json');
    cria('assistente.json');
    cria('.settings.json.111_5.tmp'); // processo morto
    cria('.assistente.json.222_9.tmp'); // processo morto
    cria('.settings.json.333_1.tmp'); // outra instância viva, a meio de gravar
    cria('.assistente.json.${pid}_7.tmp'); // esta instância
    cria('notas.tmp'); // não é nosso
    Directory(p.join(dir.path, 'sub')).createSync();
    File(p.join(dir.path, 'sub', '.x.json.111_1.tmp')).writeAsStringSync('{}'); // não se entra em pastas
    final n = await removeStaleAtomicTemps(dir.path, alive: () async => {333});
    expect(n, 2);
    expect(ficam(), {
      'settings.json',
      'assistente.json',
      '.settings.json.333_1.tmp',
      '.assistente.json.${pid}_7.tmp',
      'notas.tmp',
      'sub',
    });
    expect(File(p.join(dir.path, 'sub', '.x.json.111_1.tmp')).existsSync(), isTrue);
  });

  test('sem saber que processos estão vivos, não apaga nada', () async {
    cria('.settings.json.111_5.tmp');
    expect(await removeStaleAtomicTemps(dir.path, alive: () async => null), 0);
    expect(await removeStaleAtomicTemps(dir.path, alive: () async => throw const ProcessException('tasklist', [])), 0);
    expect(ficam(), {'.settings.json.111_5.tmp'});
  });

  test('casos de borda: um pid enorme não estraga a limpeza; nenhum vivo apaga todos menos o deste; uma pasta '
      'com nome de temporário fica', () async {
    cria('.a.json.99999999999999999999_1.tmp'); // pid que não cabe num int: salta-se
    cria('.settings.json.111_5.tmp');
    cria('.settings.json.${pid}_2.tmp');
    Directory(p.join(dir.path, '.x.json.222_3.tmp')).createSync();
    expect(await removeStaleAtomicTemps(dir.path, alive: () async => {}), 1);
    expect(ficam(), {'.a.json.99999999999999999999_1.tmp', '.settings.json.${pid}_2.tmp', '.x.json.222_3.tmp'});
  });

  test('fora de uma pasta DartRAD (sem APPDATA, a pasta temporária do sistema) não apaga nada', () async {
    final outra = Directory.systemTemp.createTempSync('outra_');
    addTearDown(() => outra.deleteSync(recursive: true));
    File(p.join(outra.path, '.x.json.111_1.tmp')).writeAsStringSync('');
    expect(await removeStaleAtomicTemps(outra.path, alive: () async => {}), 0);
    expect(File(p.join(outra.path, '.x.json.111_1.tmp')).existsSync(), isTrue);
  });

  // (Só prova que não lança: no Windows o dart:io abre com partilha de remoção, por isso o apagar pode passar.)
  test('uma pasta que não existe, ou um temporário aberto por outro: não lança', () async {
    expect(await removeStaleAtomicTemps(p.join(dir.path, 'nao_existe'), alive: () async => {}), 0);
    final preso = cria('.settings.json.111_5.tmp');
    final aberto = preso.openSync(mode: FileMode.append); // aberto por outro enquanto se limpa
    try {
      await expectLater(removeStaleAtomicTemps(dir.path, alive: () async => {}), completes);
    } finally {
      aberto.closeSync();
    }
  });

  test('a lista dos processos vivos lê-se da saída do tasklist (CSV)', () {
    const saida = '"System Idle Process","0","Services","0","8 K"\r\n'
        '"dartrad_studio.exe","4321","Console","1","210.512 K"\r\n'
        '"explorer.exe","88","Console","1","90.000 K"\r\n';
    expect(parseTasklistPids(saida), {0, 4321, 88});
    expect(parseTasklistPids('INFO: No tasks are running which match the specified criteria.'), isEmpty);
  });

  test('no Windows, os processos vivos incluem este', () async {
    final vivos = await livePids();
    expect(vivos, isNotNull);
    expect(vivos, contains(pid));
  }, skip: !Platform.isWindows);
}
