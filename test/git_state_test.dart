// m5-ide-1-2-4, fatia 1, 2.ª parte: o Git ligado ao IDE (lib/ide/git_state.dart), num repositório
// temporário (sem rede). Condições do Líder: 3) repositório acima: só dentro do projeto, e os de fora
// só indicados; 6) gerados e segredos desmarcados; 7) iniciar só a pedido, sem commit inicial, com o
// .gitignore aceite ou não. Todas as chamadas ao git passam pela lista (onCall).
import 'dart:io';

import 'package:dartrad_studio/core/git_local.dart';
import 'package:dartrad_studio/core/lsp_cliente.dart' show realPath;
import 'package:dartrad_studio/ide/git_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  final exe = findGit();
  late Directory dir;
  late List<List<String>> calls;

  Future<void> identity(String path) async {
    await Process.run(exe!, ['-C', path, 'config', 'user.name', 'Teste']);
    await Process.run(exe, ['-C', path, 'config', 'user.email', 'teste@localhost']);
  }

  setUp(() {
    dir = Directory.systemTemp.createTempSync('git_state_');
    calls = [];
  });
  tearDown(() {
    for (final c in calls) {
      expect(gitAllowedCommands, contains(c.first), reason: 'chamada não permitida: $c');
    }
    try {
      dir.deleteSync(recursive: true);
    } on FileSystemException {
      // o Windows pode ainda segurar um ficheiro
    }
  });

  test('sem git (exe nulo): indisponível, sem chamadas', () async {
    final g = GitState(exe: null, projectDir: dir.path, trusted: true);
    await g.refresh();
    expect(g.available, isFalse);
    expect(g.hasRepo, isFalse);
  });

  test('condição 7: iniciar só a pedido, sem commit, com ou sem o .gitignore proposto', () async {
    final g = GitState(exe: exe, projectDir: dir.path, onCall: calls.add, trusted: true);
    await g.refresh();
    expect(g.hasRepo, isFalse);
    expect(await g.init(withGitignore: true), isTrue);
    expect(File(p.join(dir.path, '.gitignore')).readAsStringSync(), proposedGitignore);
    expect(await g.history(), isEmpty, reason: 'nenhum commit inicial');
    final other = Directory(p.join(dir.path, 'outro'))..createSync();
    final g2 = GitState(exe: exe, projectDir: other.path, onCall: calls.add, trusted: true);
    expect(await g2.init(withGitignore: false), isTrue);
    expect(File(p.join(other.path, '.gitignore')).existsSync(), isFalse);
  });

  test('marcas por ficheiro e a lista do Commit: gerados e segredos desmarcados', () async {
    final g = GitState(exe: exe, projectDir: dir.path, onCall: calls.add, trusted: true);
    await g.init(withGitignore: false);
    await identity(dir.path);
    for (final f in ['lib/forms/form1.dart', 'lib/forms/form1.g.dart', '.env', 'android/key.properties']) {
      File(p.join(dir.path, f))
        ..createSync(recursive: true)
        ..writeAsStringSync('x\n');
    }
    await g.refresh();
    expect(g.markOf(p.join(dir.path, 'lib', 'forms', 'form1.dart')), '?');
    final items = g.commitItems(isGenerated: (rel) => rel.endsWith('.g.dart'));
    final checked = {for (final i in items) i.path: i.checked};
    expect(checked['lib/forms/form1.dart'], isTrue);
    expect(checked['lib/forms/form1.g.dart'], isFalse);
    expect(checked['.env'], isFalse);
    expect(checked['android/key.properties'], isFalse);
    expect(items.firstWhere((i) => i.path == '.env').secret, isTrue);
    final r = await g.commit(['lib/forms/form1.dart'], 'só a unidade');
    expect(r.ok, isTrue, reason: r.output);
    expect(g.markOf(p.join(dir.path, 'lib', 'forms', 'form1.dart')), isNull);
    expect((await g.history()).single.subject, 'só a unidade');
  });

  test('condição 3: repositório acima do projeto: a raiz, e os de fora só indicados', () async {
    final top = GitState(exe: exe, projectDir: dir.path, onCall: calls.add, trusted: true);
    await top.init(withGitignore: false);
    await identity(dir.path);
    final proj = Directory(p.join(dir.path, 'projeto'))..createSync();
    File(p.join(proj.path, 'a.dart')).writeAsStringSync('x\n');
    File(p.join(dir.path, 'fora.txt')).writeAsStringSync('y\n');
    final g = GitState(exe: exe, projectDir: proj.path, onCall: calls.add, trusted: true);
    await g.refresh();
    expect(g.repoAbove, isTrue);
    expect(p.canonicalize(g.root!), p.canonicalize(dir.path));
    expect(g.commitItems().map((i) => i.path), ['a.dart'], reason: 'caminhos relativos ao projeto');
    expect(g.outsideCount, 1);
  });

  test('o diff de um ficheiro e o de um commit do histórico', () async {
    final g = GitState(exe: exe, projectDir: dir.path, onCall: calls.add, trusted: true);
    await g.init(withGitignore: false);
    await identity(dir.path);
    File(p.join(dir.path, 'a.txt')).writeAsStringSync('um\n');
    await g.commit(['a.txt'], 'um');
    File(p.join(dir.path, 'a.txt')).writeAsStringSync('um\ndois\n');
    expect(await g.fileDiff(p.join(dir.path, 'a.txt')), contains('+dois'));
    final h = (await g.history()).single;
    expect(await g.commitDiff(h.hash), contains('+um'));
  });

  // ---- MEDIUM da revisão do Git (flutter-reviewer, 08/12)

  test('MEDIUM 6: o commit de um ficheiro com o nome mudado leva também o nome antigo (não fica a meio)', () async {
    final g = GitState(exe: exe, projectDir: dir.path, onCall: calls.add, trusted: true);
    await g.init(withGitignore: false);
    await identity(dir.path);
    File(p.join(dir.path, 'a.txt')).writeAsStringSync('um\n');
    await g.commit(['a.txt'], 'um');
    // Mudar o nome fora do IDE, já preparado (o estado mostra-o como R b.txt <- a.txt).
    await Process.run(exe!, ['-C', dir.path, 'mv', 'a.txt', 'b.txt']);
    await g.refresh();
    final r = g.inside.singleWhere((e) => e.path.endsWith('b.txt'));
    expect(r.origPath, isNotNull);
    expect((await g.commit(['b.txt'], 'mudou o nome')).ok, isTrue);
    expect(g.inside, isEmpty, reason: 'o a.txt apagado também entrou no commit');
  });

  test('2.ª revisão: o nome antigo com "?" entra no commit (não passa pelas regras do add)', () async {
    if (Platform.isWindows) return; // o Windows não deixa "?" num nome de ficheiro
    final g = GitState(exe: exe, projectDir: dir.path, onCall: calls.add, trusted: true);
    await g.init(withGitignore: false);
    await identity(dir.path);
    File(p.join(dir.path, 'a?.txt')).writeAsStringSync('um\n');
    await Process.run(exe!, ['-C', dir.path, 'add', '--', 'a?.txt']);
    await Process.run(exe, ['-C', dir.path, 'commit', '-m', 'um']);
    await Process.run(exe, ['-C', dir.path, 'mv', 'a?.txt', 'b.txt']);
    await g.refresh();
    expect((await g.commit(['b.txt'], 'mudou o nome')).ok, isTrue);
  });

  test('2.ª revisão: um nome antigo fora do projeto (repositório acima) não recusa o commit todo', () async {
    final g0 = GitState(exe: exe, projectDir: dir.path, onCall: calls.add, trusted: true);
    await g0.init(withGitignore: false);
    await identity(dir.path);
    File(p.join(dir.path, 'fora.txt')).writeAsStringSync('um\n');
    await g0.commit(['fora.txt'], 'um');
    final proj = Directory(p.join(dir.path, 'projeto'))..createSync();
    await Process.run(exe!, ['-C', dir.path, 'mv', 'fora.txt', 'projeto/dentro.txt']);
    final g = GitState(exe: exe, projectDir: proj.path, onCall: calls.add, trusted: true);
    await g.refresh();
    final r = await g.commit(['dentro.txt'], 'veio de fora');
    expect(r.ok, isTrue, reason: r.output);
  });

  test('2.ª revisão: a pasta de onde saiu um ficheiro com o nome mudado também fica marcada', () async {
    final g = GitState(exe: exe, projectDir: dir.path, onCall: calls.add, trusted: true);
    await g.init(withGitignore: false);
    await identity(dir.path);
    File(p.join(dir.path, 'velha', 'a.txt'))
      ..createSync(recursive: true)
      ..writeAsStringSync('um\n');
    await g.commit(['velha/a.txt'], 'um');
    Directory(p.join(dir.path, 'nova')).createSync();
    await Process.run(exe!, ['-C', dir.path, 'mv', 'velha/a.txt', 'nova/a.txt']);
    await g.refresh();
    expect(g.hasChangesIn(p.join(dir.path, 'nova')), isTrue);
    expect(g.hasChangesIn(p.join(dir.path, 'velha')), isTrue);
  });

  test('MEDIUM 10: dois refresh ao mesmo tempo: fica o mais recente; sem repositório, unknown volta a falso', () async {
    final g = GitState(exe: exe, projectDir: dir.path, onCall: calls.add, trusted: true);
    await g.init(withGitignore: false);
    await identity(dir.path);
    File(p.join(dir.path, 'a.txt')).writeAsStringSync('um\n');
    final first = g.refresh();
    File(p.join(dir.path, 'b.txt')).writeAsStringSync('dois\n');
    final second = g.refresh();
    await Future.wait([first, second]);
    expect(g.inside.map((e) => e.path), containsAll(['a.txt', 'b.txt']));
    g.unknown = true;
    final semRepo = Directory(p.join(Directory.systemTemp.path, 'sem_repo_${DateTime.now().microsecondsSinceEpoch}'))
      ..createSync();
    addTearDown(() => semRepo.deleteSync(recursive: true));
    if (gitTrustRoot(semRepo.path) != realPath(semRepo.path)) return; // a pasta temporária está num repositório
    final g2 = GitState(exe: exe, projectDir: semRepo.path, onCall: calls.add, trusted: true)..unknown = true;
    await g2.refresh();
    expect(g2.hasRepo, isFalse);
    expect(g2.unknown, isFalse);
  });

  test('MEDIUM 11: as marcas da árvore vêm de um mapa feito no refresh (o mesmo resultado, numa pasta e num ficheiro)', () async {
    final g = GitState(exe: exe, projectDir: dir.path, onCall: calls.add, trusted: true);
    await g.init(withGitignore: false);
    File(p.join(dir.path, 'lib', 'a.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync('x\n');
    await g.refresh();
    expect(g.markOf(p.join(dir.path, 'lib', 'a.dart')), '?');
    expect(g.markOf(p.join(dir.path, 'lib', 'b.dart')), isNull);
    expect(g.hasChangesIn(p.join(dir.path, 'lib')), isTrue);
    expect(g.hasChangesIn(p.join(dir.path, 'test')), isFalse);
  });

  test('MEDIUM 12: o diff de um ficheiro só preparado (git add) mostra-se, não diz "sem alterações"', () async {
    final g = GitState(exe: exe, projectDir: dir.path, onCall: calls.add, trusted: true);
    await g.init(withGitignore: false);
    await identity(dir.path);
    File(p.join(dir.path, 'a.txt')).writeAsStringSync('um\n');
    await g.commit(['a.txt'], 'um');
    File(p.join(dir.path, 'a.txt')).writeAsStringSync('um\npreparado\n');
    await Process.run(exe!, ['-C', dir.path, 'add', 'a.txt']);
    expect(await g.fileDiff(p.join(dir.path, 'a.txt')), contains('+preparado'));
  });
}
