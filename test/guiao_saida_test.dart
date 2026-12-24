// 08/12 19:11: o guião base ficou pendurado. O --saida relativo chegava ao IDE tal como estava, e o
// IDE resolvia-o a partir da pasta do .exe: o registo não abria, a exceção não era tratada e o IDE
// ficava aberto sem guião nem registo. O guiao_ide.dart passa a dar o caminho absoluto, e o IDE,
// se não abrir o registo, sai com 2 em vez de ficar à espera.
import 'dart:io';

import 'package:dartrad_studio/ide/ide_drive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/main.dart' show LaunchOptions, startsWithStyleChoice;

import '../tool/guiao_ide.dart' show guiaoEnvironment, guiaoLock, guiaoOutDir, killTreeArgs;

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('guiao_saida_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('o --saida relativo vira absoluto, a partir da pasta atual de quem corre o guião', () {
    final out = guiaoOutDir(['--guiao', 'x.json', '--saida', '../../saidas/g'], tmp.path);
    expect(p.isAbsolute(out.path), isTrue);
    expect(out.path, p.normalize(p.join(Directory.current.path, '../../saidas/g')));
    expect(guiaoOutDir(['--guiao', 'x.json'], tmp.path).path, tmp.path);
  });

  test('o registo do guião abre ao lado do guião; se a pasta não existe, null (o IDE sai com 2)', () {
    final ok = driveLogFile(p.join(tmp.path, 'ide_base.json'));
    expect(ok?.path, p.join(tmp.path, 'ide_base.log'));
    expect(ok!.existsSync(), isTrue);
    expect(driveLogFile(p.join(tmp.path, 'nao', 'existe', 'ide_base.json')), isNull);
  });

  // A causa das duas corridas de 08/12: cortar a corrida só parou o bash, e a segunda arrancou por
  // cima com a mesma saída.
  test('uma corrida só por pasta de saída: a segunda é recusada enquanto a primeira está viva', () {
    final out = Directory(tmp.path);
    final first = guiaoLock(out, pid: pid);
    expect(first, isNotNull);
    expect(guiaoLock(out, pid: pid + 1), isNull, reason: 'o dono do trinco ainda corre');
    first!.release();
    expect(File(p.join(tmp.path, '.guiao.lock')).existsSync(), isFalse);
  });

  test('um trinco de uma corrida que já morreu não impede a seguinte', () {
    File(p.join(tmp.path, '.guiao.lock')).writeAsStringSync('999999999');
    expect(guiaoLock(Directory(tmp.path), pid: pid), isNotNull);
  });

  // Os dois LOW da Segurança ao 5fcd6a6.
  group('o trinco com a hora de arranque e criação exclusiva', () {
    // Processos falsos: pid → hora de arranque (sem entrada: morto).
    final procs = <int, String>{};
    String? startOf(int pid) => procs[pid];
    setUp(procs.clear);

    test('guarda o pid e a hora de arranque do dono', () {
      procs[10] = '638000000000000000';
      final l = guiaoLock(Directory(tmp.path), pid: 10, startOf: startOf);
      expect(l, isNotNull);
      expect(File(p.join(tmp.path, '.guiao.lock')).readAsStringSync(), '10 638000000000000000');
    });

    test('um pid reutilizado (o mesmo número, outra hora de arranque) não bloqueia', () {
      procs[10] = '1';
      procs[20] = '2';
      File(p.join(tmp.path, '.guiao.lock')).writeAsStringSync('10 999');
      expect(guiaoLock(Directory(tmp.path), pid: 20, startOf: startOf), isNotNull);
      expect(File(p.join(tmp.path, '.guiao.lock')).readAsStringSync(), '20 2');
    });

    test('o dono vivo, com a mesma hora de arranque, bloqueia', () {
      procs[10] = '1';
      procs[20] = '2';
      File(p.join(tmp.path, '.guiao.lock')).writeAsStringSync('10 1');
      expect(guiaoLock(Directory(tmp.path), pid: 20, startOf: startOf), isNull);
    });

    test('criação exclusiva: um trinco acabado de criar e ainda vazio não se retoma', () {
      procs[20] = '2';
      File(p.join(tmp.path, '.guiao.lock')).writeAsStringSync('');
      expect(guiaoLock(Directory(tmp.path), pid: 20, startOf: startOf), isNull);
    });
  });

  // Os guiões de 08/12 19:59: com a pasta de definições nova, o IDE abria na escolha do estilo, e as
  // ações de menu (doctor, paleta, confio) não existiam; o commit do Git falhava sem identidade.
  test('com um guião, o IDE não abre na escolha do estilo (a não ser com --first-run)', () {
    expect(startsWithStyleChoice(LaunchOptions()..drive = 'g.json', settingsFirstRun: true), isFalse);
    expect(startsWithStyleChoice(LaunchOptions(), settingsFirstRun: true), isTrue);
    expect(
      startsWithStyleChoice(
        LaunchOptions()
          ..firstRun = true
          ..drive = 'g.json',
        settingsFirstRun: false,
      ),
      isTrue,
    );
    expect(startsWithStyleChoice(LaunchOptions()..screenshot = 'x.png', settingsFirstRun: true), isFalse);
  });

  test('o guião só dá ao IDE a pasta de definições (as GIT_* o IDE tira-as, e bem)', () {
    expect(guiaoEnvironment('C:/defs'), {'DARTRAD_SETTINGS_DIR': 'C:/defs'});
  });

  test('a identidade do Git do guião vai só para o .git/config do projeto temporário', () async {
    final repo = Directory(p.join(tmp.path, 'proj'))..createSync();
    // Um git sem config global nem do sistema: como a máquina de 08/12, sem user.name.
    final empty = File(p.join(tmp.path, 'vazio.gitconfig'))..writeAsStringSync('');
    final env = {'GIT_CONFIG_GLOBAL': empty.path, 'GIT_CONFIG_NOSYSTEM': '1'};
    Future<ProcessResult> git(List<String> a) => Process.run('git', ['-C', repo.path, ...a], environment: env);
    expect((await git(['init', '-q'])).exitCode, 0);
    File(p.join(repo.path, 'a.txt')).writeAsStringSync('a');
    expect((await git(['add', 'a.txt'])).exitCode, 0);
    expect((await git(['commit', '-q', '-m', 'x'])).exitCode, isNot(0), reason: 'sem identidade, falha');
    final home = File(p.join(Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'] ?? '', '.gitconfig'));
    final before = home.existsSync() ? home.readAsStringSync() : null;
    expect(guiaoGitIdentity(repo.path), isTrue);
    expect((await git(['commit', '-q', '-m', 'x'])).exitCode, 0, reason: 'com a identidade local, passa');
    expect(empty.readAsStringSync(), isEmpty, reason: 'o config global não muda');
    expect(home.existsSync() ? home.readAsStringSync() : null, before, reason: 'o do utilizador também não');
    expect(File(p.join(repo.path, '.git', 'config')).readAsStringSync(), contains('guiao@dartrad.localhost'));
    // Fora de um repositório (sem .git), não escreve nada.
    expect(guiaoGitIdentity(p.join(tmp.path, 'nada')), isFalse);
  });

  test('a sentinela do motor de guiões vai no registo de cada guião', () {
    expect(ideDriveSentinel, 'DARTRAD_IDE_DRIVE_MOTOR');
    final log = driveLogFile(p.join(tmp.path, 'g.json'))!;
    expect(log.readAsStringSync(), startsWith('# $ideDriveSentinel'));
  });

  test('o guião do depurador para numa linha que o main.dart gerado tem', () {
    final script = File('tool/guioes/ide_depurador.json').readAsStringSync();
    final text = RegExp(r'"breakpoint":\s*\{[^}]*"text":\s*"([^"]+)"').firstMatch(script)![1]!;
    expect(generateMain(RadProject(dir: tmp.path, name: 'App', forms: ['Form1'], mainForm: 'Form1')), contains(text));
  });

  test('cortar o guião mata a árvore toda (o flutter run e o IDE que ele abriu)', () {
    expect(killTreeArgs(1234), ['/T', '/F', '/PID', '1234']);
  });
}
