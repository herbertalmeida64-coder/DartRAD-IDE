// m5-ide-1-2-4, fatia 1: o núcleo do Git integrado (lib/core/git_local.dart). Testes num
// repositório temporário criado pelo próprio teste, sem rede. Condições do Líder:
//  2) só status, diff, add de caminhos explícitos, commit -F, log, init e rev-parse;
//  3) num repositório acima do projeto, add só de caminhos dentro do projeto;
//  4) ambiente limpo (sem prompt, editor nem paginador);
//  5) lista de argumentos com "--" antes dos caminhos, sem shell (espaço, acento, "-" no início);
//  6) os que parecem segredos vêm desmarcados.
import 'dart:io';

import 'package:dartrad_studio/core/git_local.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  final exe = findGit();

  group('regras puras', () {
    test('condição 2: só os comandos permitidos; os outros recusam-se antes de correr', () {
      for (final ok in ['status', 'diff', 'add', 'log', 'init', 'rev-parse']) {
        expect(gitCommandProblem(ok, ['--', 'a.dart']), isNull, reason: ok);
      }
      expect(gitCommandProblem('commit', ['-F', 'msg.txt', '--', 'a.dart']), isNull);
      for (final no in [
        'push',
        'pull',
        'fetch',
        'remote',
        'reset',
        'clean',
        'restore',
        'checkout',
        'branch',
        'config',
        'stash',
        'rebase',
        'merge',
      ]) {
        expect(gitCommandProblem(no, const []), isNotNull, reason: no);
      }
    });

    test('condição 3: add só de caminhos explícitos depois de "--", nunca -A, . nem --all', () {
      expect(gitCommandProblem('add', ['--', 'lib/a.dart']), isNull);
      expect(gitCommandProblem('add', ['-A']), isNotNull);
      expect(gitCommandProblem('add', ['--all']), isNotNull);
      expect(gitCommandProblem('add', ['--', '.']), isNotNull);
      expect(gitCommandProblem('add', ['lib/a.dart']), isNotNull, reason: 'sem "--" um "-x" virava opção');
      expect(gitCommandProblem('add', ['--', '*']), isNotNull);
      expect(gitCommandProblem('commit', ['-m', 'x']), isNotNull, reason: 'a mensagem só por ficheiro (-F)');
      expect(gitCommandProblem('commit', ['-F', 'msg.txt', '--', 'a']), isNull);
      expect(gitCommandProblem('commit', ['-F', 'msg.txt', '--amend']), isNotNull);
    });

    test('o porcelain v2 com -z: ramo, mudados, novos, mudados de nome e nomes difíceis', () {
      const z =
          '# branch.oid 1234abcd\x00'
          '# branch.head main\x00'
          '1 .M N... 100644 100644 100644 aaa bbb lib/a b.dart\x00'
          '1 A. N... 000000 100644 100644 000 ccc lib/ção.dart\x00'
          '2 R. N... 100644 100644 100644 ddd eee R100 lib/novo.dart\x00lib/velho.dart\x00'
          '? -esquisito.dart\x00'
          '! build/x\x00'
          '# cabeçalho.novo que não se conhece\x00';
      final s = parsePorcelainV2(z);
      expect(s.branch, 'main');
      expect(s.entries.map((e) => (e.path, e.index, e.worktree)).toList(), [
        ('lib/a b.dart', '.', 'M'),
        ('lib/ção.dart', 'A', '.'),
        ('lib/novo.dart', 'R', '.'),
        ('-esquisito.dart', '?', '?'),
      ]);
      expect(s.entries[2].origPath, 'lib/velho.dart');
      expect(s.entries[3].untracked, isTrue);
    });

    test('condição 6: os que parecem segredos', () {
      for (final f in ['.env', '.env.local', 'android/key.properties', 'android/app/upload.jks', 'x.keystore']) {
        expect(looksSecret(f), isTrue, reason: f);
      }
      for (final f in ['lib/main.dart', 'environment.dart', 'README.md']) {
        expect(looksSecret(f), isFalse, reason: f);
      }
    });

    test('condição 2: no IDE só o git_local.dart lança o git (um só lançador, com a lista)', () {
      // Um processo lançado com o git: o nome literal ou uma variável com "git" no nome.
      final launch = RegExp(r'''Process\.(run|start)(Sync)?\(\s*(['"][^'"]*git|\w*[gG]it\w*\s*,)''');
      final offenders = [
        for (final f in Directory('lib').listSync(recursive: true).whereType<File>())
          if (f.path.endsWith('.dart') &&
              p.basename(f.path) != 'git_local.dart' &&
              launch.hasMatch(f.readAsStringSync()))
            f.path,
      ];
      expect(offenders, isEmpty);
      final src = File('lib/core/git_local.dart').readAsStringSync();
      // Desde o lançador de todo o IDE (windows_tools): nenhum Process.* direto; o git corre pelo
      // startProcess (o lançador do git) e pelo runProcessSync (a versão, fora de qualquer
      // repositório), e procura-se no PATH com o findAllInPath, nunca na pasta atual.
      expect(RegExp(r'\bProcess\.(run|start)').allMatches(src), isEmpty);
      expect(RegExp(r'\bstartProcess\(').allMatches(src).length, 1, reason: 'o lançador do git');
      expect(RegExp(r'\brunProcessSync\(').allMatches(src).length, 1, reason: 'a versão (git --version)');
      expect(src, contains('findAllInPath('), reason: 'o findGit, só no PATH');
    });

    test('HIGH: as variáveis GIT_* do IDE não passam ao git (iam para outro repositório)', () {
      final env = gitProcessEnvironment(
        {'PATH': 'c:/bin', 'GIT_DIR': 'c:/outro/.git', 'git_index_file': 'x', 'Git_Work_Tree': 'y'},
        gitEnvironment(),
      );
      expect(env['PATH'], 'c:/bin');
      expect(env.keys.where((k) => k.toUpperCase() == 'GIT_DIR' || k.toUpperCase() == 'GIT_INDEX_FILE'), isEmpty);
      expect(env.containsKey('Git_Work_Tree'), isFalse);
      expect(env['GIT_TERMINAL_PROMPT'], '0');
    });

    test('as opções neutralizam a configuração do repositório', () {
      final o = gitSafeOptions().join(' ');
      for (final k in ['core.fsmonitor=false', 'core.hooksPath=', 'diff.external=', 'protocol.allow=never']) {
        expect(o, contains(k));
      }
      expect(gitSafeOptions(), contains('--literal-pathspecs'));
    });

    test('condição 4: o ambiente limpo', () {
      final env = gitEnvironment();
      expect(env['GIT_TERMINAL_PROMPT'], '0');
      expect(env['GIT_PAGER'], 'cat');
      expect(env['GIT_EDITOR'], isNotEmpty);
      expect(env['GCM_INTERACTIVE'], 'never');
    });
  });

  group('a versão do git (2.ª revisão da Segurança: abaixo do 2.31 o GIT_CONFIG_* ignora-se em silêncio)', () {
    test('lê a versão e recusa a abaixo do 2.38', () {
      expect(parseGitVersion('git version 2.56.1.windows.1'), (2, 56));
      expect(parseGitVersion('git version 2.30.0'), (2, 30));
      expect(parseGitVersion('lixo'), isNull);
      expect(gitVersionOk((2, 38)), isTrue);
      expect(gitVersionOk((2, 37)), isFalse);
      expect(gitVersionOk((3, 0)), isTrue);
      expect(gitVersionOk(null), isFalse);
      if (exe != null) expect(gitVersionOk(gitVersionOf(exe)), isTrue, reason: 'o git desta máquina');
    });

    test('um git antigo não se usa: prefere o do setup; sem nenhum que sirva, o Git fica desligado com a razão', () {
      // Os gits "falsos" respondem pela versão injetada (um git.exe falso não se cria num teste).
      const versions = {r'C:\velho\git.exe': (2, 30), r'C:\novo\git.exe': (2, 45)};
      (int, int)? versionOf(String e) => versions[e];
      final so = findGitChecked(candidates: [r'C:\velho\git.exe'], versionOf: versionOf);
      expect(so.exe, isNull);
      expect(so.reason, contains(r'C:\velho\git.exe (2.30)'), reason: 'a razão diz que git e que versão');
      final ambos = findGitChecked(candidates: [r'C:\velho\git.exe', r'C:\novo\git.exe'], versionOf: versionOf);
      expect(ambos.exe, r'C:\novo\git.exe');
      expect(ambos.reason, isNull);
      expect(findGitChecked(candidates: const []).reason, '', reason: 'sem git nenhum: o menu diz para o instalar');
    });

    test('o git portátil do setup é sempre aceite pelo caminho conhecido, mesmo com a pasta atual = <IDE>/git/cmd', () {
      final here = Directory.current;
      final ide = Directory.systemTemp.createTempSync('ide_pasta_');
      final portatil = File(p.join(ide.path, 'git', 'cmd', 'git.exe'))..createSync(recursive: true);
      try {
        Directory.current = portatil.parent;
        expect(gitCandidateOk(portatil.path, ideDir: ide.path), isTrue);
        expect(gitCandidates(ideDir: ide.path).first, portatil.path);
        expect(findGitChecked(ideDir: ide.path, versionOf: (_) => (2, 50)).exe, portatil.path);
        // Sem ser o do setup, um git.exe na pasta atual continua recusado.
        expect(gitCandidateOk(portatil.path, ideDir: p.join(ide.path, 'outro')), isFalse);
      } finally {
        Directory.current = here;
        ide.deleteSync(recursive: true);
      }
    });

    test('5.ª revisão: com a pasta atual na do IDE, o git portátil do setup continua aceite; um git.exe na própria pasta atual não', () {
      final here = Directory.current;
      final ide = Directory.systemTemp.createTempSync('ide_pasta_');
      final portatil = File(p.join(ide.path, 'git', 'cmd', 'git.exe'))..createSync(recursive: true);
      final solto = File(p.join(ide.path, 'git.exe'))..createSync();
      try {
        Directory.current = ide;
        expect(gitCandidateOk(portatil.path), isTrue, reason: 'o portátil está numa subpasta da pasta atual');
        expect(gitCandidates(ideDir: ide.path).first, portatil.path);
        expect(gitCandidateOk(solto.path), isFalse, reason: 'um git.exe na própria pasta atual');
      } finally {
        Directory.current = here;
        ide.deleteSync(recursive: true);
      }
    });

    test('4.ª revisão: um git.bat (ou git.exe) na pasta atual nunca é candidato nem corre', () {
      final here = Directory.current;
      final pasta = Directory.systemTemp.createTempSync('git_bat_aqui_');
      final marca = p.join(pasta.path, 'correu.txt');
      File(p.join(pasta.path, 'git.bat')).writeAsStringSync('@echo off\r\necho x> "$marca"\r\necho git version 9.99.0\r\n');
      try {
        Directory.current = pasta;
        final c = gitCandidates(ideDir: p.join(pasta.path, 'sem_ide'));
        expect(c.where((x) => p.isWithin(pasta.path, x) || p.equals(p.dirname(x), pasta.path)), isEmpty);
        expect(c.every((x) => p.isAbsolute(x) && x.toLowerCase().endsWith('git.exe')), isTrue, reason: '$c');
        findGitChecked(ideDir: p.join(pasta.path, 'sem_ide'));
        expect(File(marca).existsSync(), isFalse, reason: 'o git.bat da pasta atual correu');
        // Mesmo que alguém o passe: um .bat ou um caminho relativo não se executam.
        expect(findGitChecked(candidates: [p.join(pasta.path, 'git.bat'), 'git.exe']).exe, isNull);
        expect(File(marca).existsSync(), isFalse);
      } finally {
        Directory.current = here;
        pasta.deleteSync(recursive: true);
      }
    });
  });

  group('num repositório temporário', () {
    late Directory dir;
    late GitRepo repo;
    late List<List<String>> calls;

    setUp(() async {
      dir = Directory.systemTemp.createTempSync('git_local_');
      calls = [];
      repo = GitRepo(exe!, dir.path, onCall: calls.add);
      expect(await repo.init(), isTrue);
      // Identidade só deste repositório de teste, pela linha de comandos (o IDE nunca a escreve).
      for (final kv in [
        ['user.name', 'Teste'],
        ['user.email', 'teste@localhost'],
      ]) {
        await Process.run(exe, ['-C', dir.path, 'config', kv[0], kv[1]]);
      }
    });
    tearDown(() {
      try {
        dir.deleteSync(recursive: true);
      } on FileSystemException {
        // o Windows pode ainda segurar um ficheiro
      }
      // Condição 2: todas as chamadas feitas pelo IDE neste teste foram de comandos permitidos.
      for (final c in calls) {
        expect(gitAllowedCommands, contains(c.first), reason: 'chamada não permitida: $c');
      }
    });

    test('condição 5: nomes com espaço, acento e "-" no início: estado, commit e histórico', () async {
      final names = ['lib/a b.dart', 'lib/ação.dart', '-x.dart'];
      for (final n in names) {
        File(p.join(dir.path, n))
          ..createSync(recursive: true)
          ..writeAsStringSync('// $n\n');
      }
      final st = await repo.status();
      expect(st!.entries.map((e) => e.path).toSet(), names.toSet());
      final r = await repo.commit(names, 'Primeiro: três nomes difíceis');
      expect(r.ok, isTrue, reason: r.output);
      expect((await repo.status())!.entries, isEmpty);
      final log = await repo.log();
      expect(log.single.subject, 'Primeiro: três nomes difíceis');
      expect(log.single.author, 'Teste');
    });

    test('Histórico: o diff de um commit (hash do log; o 1.º contra a árvore vazia; caminhos depois de --)', () async {
      File(p.join(dir.path, 'a.txt')).writeAsStringSync('um\n');
      await repo.commit(['a.txt'], 'primeiro');
      File(p.join(dir.path, 'a.txt')).writeAsStringSync('um\ndois\n');
      await repo.commit(['a.txt'], 'segundo');
      final log = await repo.log();
      expect(log.map((c) => c.subject), ['segundo', 'primeiro']);
      expect(await repo.commitDiff(log.first.hash), contains('+dois'));
      final first = await repo.commitDiff(log.last.hash);
      expect(first, contains('+um'), reason: 'o primeiro commit compara-se com a árvore vazia');
      expect(calls.any((c) => c.contains(gitEmptyTree)), isTrue);
      expect(await repo.commitDiff(log.first.hash, path: 'a.txt'), contains('+dois'));
      final withPath = calls.lastWhere((c) => c.first == 'diff');
      expect(withPath.sublist(withPath.indexOf('--')), ['--', 'a.txt']);
      // Só um hash como o do log: nunca texto do utilizador.
      for (final bad in ['HEAD', 'main', '--output=x', 'abc', '1234567; rm', 'ABCDEF1']) {
        expect(await repo.commitDiff(bad), '', reason: bad);
      }
    });

    test('Iniciar: o .gitignore proposto', () {
      expect(proposedGitignore, contains('build/'));
      expect(proposedGitignore, contains('.dart_tool/'));
      expect(proposedGitignore, contains('.dartrad/'));
    });

    test('o diff de um ficheiro mudado', () async {
      final f = File(p.join(dir.path, 'a.txt'))..writeAsStringSync('um\n');
      await repo.commit(['a.txt'], 'a');
      f.writeAsStringSync('um\ndois\n');
      final d = await repo.diff('a.txt');
      expect(d, contains('+dois'));
    });

    test('o commit leva só os ficheiros escolhidos (o resto fica por gravar no git)', () async {
      File(p.join(dir.path, 'a.txt')).writeAsStringSync('a\n');
      File(p.join(dir.path, 'b.txt')).writeAsStringSync('b\n');
      expect((await repo.commit(['a.txt'], 'só o a')).ok, isTrue);
      expect((await repo.status())!.entries.map((e) => e.path), ['b.txt']);
    });

    test('condição 3: repositório acima do projeto: a raiz e o add recusado fora do projeto', () async {
      final proj = Directory(p.join(dir.path, 'projeto'))..createSync();
      File(p.join(proj.path, 'lib.dart')).writeAsStringSync('x\n');
      File(p.join(dir.path, 'fora.txt')).writeAsStringSync('y\n');
      final inner = GitRepo(exe!, proj.path, onCall: calls.add);
      expect(p.canonicalize((await inner.root())!), p.canonicalize(dir.path));
      final st = await inner.status();
      final (inside, outside) = inner.splitByProject(st!.entries, await inner.root());
      expect(inside.map((e) => e.path), ['projeto/lib.dart']);
      expect(outside.map((e) => e.path), ['fora.txt']);
      final bad = await inner.commit(['../fora.txt'], 'não');
      expect(bad.ok, isFalse);
      expect(bad.output, contains('fora da pasta do projeto'));
      expect((await inner.commit(['lib.dart'], 'só o do projeto')).ok, isTrue);
      expect((await inner.status())!.entries.map((e) => e.path), ['fora.txt']);
    });

    test('sem identidade, o commit falha com a mensagem do git e o IDE não a escreve', () async {
      await Process.run(exe!, ['-C', dir.path, 'config', '--unset', 'user.name']);
      await Process.run(exe, ['-C', dir.path, 'config', '--unset', 'user.email']);
      File(p.join(dir.path, 'a.txt')).writeAsStringSync('a\n');
      final env = {'GIT_CONFIG_GLOBAL': p.join(dir.path, 'vazio'), 'GIT_CONFIG_NOSYSTEM': '1'};
      final noId = GitRepo(exe, dir.path, onCall: calls.add, extraEnv: env);
      final r = await noId.commit(['a.txt'], 'x');
      expect(r.ok, isFalse);
      expect(r.identityMissing, isTrue, reason: r.output);
      expect(calls.where((c) => c.first == 'config'), isEmpty);
    });

    // ---- Segurança, relatório de d19b0c1 (seguranca-git-ide-d19b0c1.md): cada um vermelho antes da correção.

    /// Um script que escreve a marca [nome] em [dir] quando corre (o que o repositório hostil pede).
    String marcaCmd(String nome) {
      final script = File(p.join(dir.path, 'marca_$nome.sh'))
        ..writeAsStringSync('#!/bin/sh\necho x > "${p.join(dir.path, 'correu_$nome').replaceAll(r'\', '/')}"\nexit 1\n');
      return 'sh ${script.path.replaceAll(r'\', '/')}';
    }

    bool correu(String nome) => File(p.join(dir.path, 'correu_$nome')).existsSync();

    test('C1: um filtro do repositório (.git/info/attributes e .gitattributes) não corre no status nem no add', () async {
      File(p.join(dir.path, 'a.txt')).writeAsStringSync('a\n');
      expect((await repo.commit(['a.txt'], 'primeiro')).ok, isTrue);
      File(p.join(dir.path, '.git', 'info', 'attributes')).writeAsStringSync('*.txt filter=ff\n');
      File(p.join(dir.path, '.gitattributes')).writeAsStringSync('*.md filter=gg\n');
      for (final kv in [
        ['filter.ff.process', marcaCmd('ff_process')],
        ['filter.ff.clean', marcaCmd('ff_clean')],
        ['filter.gg.clean', marcaCmd('gg_clean')],
        ['filter.gg.required', 'true'],
      ]) {
        await Process.run(exe!, ['-C', dir.path, 'config', kv[0], kv[1]]);
      }
      File(p.join(dir.path, 'a.txt')).writeAsStringSync('b\n');
      File(p.join(dir.path, 'n.md')).writeAsStringSync('n\n');
      await repo.status();
      await repo.diff('a.txt');
      await repo.commit(['a.txt', 'n.md'], 'segundo');
      for (final n in ['ff_process', 'ff_clean', 'gg_clean']) {
        expect(correu(n), isFalse, reason: 'o filtro $n do repositório correu');
      }
    });

    test('MEDIUM (2.ª revisão): um filtro com "=" no nome ([filter "a=b"]) também não corre', () async {
      File(p.join(dir.path, '.git', 'info', 'attributes')).writeAsStringSync('*.dat filter=a=b\n');
      File(p.join(dir.path, '.git', 'config')).writeAsStringSync(
        '${File(p.join(dir.path, '.git', 'config')).readAsStringSync()}\n[filter "a=b"]\n\tclean = ${marcaCmd('igual')}\n',
      );
      File(p.join(dir.path, 'b.dat')).writeAsStringSync('b\n');
      await repo.status();
      await repo.commit(['b.dat'], 'com o filtro de nome a=b');
      expect(correu('igual'), isFalse, reason: 'o filtro "a=b" escapou ao -c');
    });

    test('safe.bareRepository=explicit: um repositório bare numa pasta acima não se usa', () async {
      final bare = Directory(p.join(dir.path, 'nu'))..createSync();
      await Process.run(exe!, ['init', '-q', '--bare', bare.path]);
      final proj = Directory(p.join(bare.path, 'projeto'))..createSync();
      final r = GitRepo(exe, proj.path, onCall: calls.add);
      expect(await r.root(), isNull, reason: 'o git usou o repositório bare de cima');
      expect(gitSafeOptions(), contains('safe.bareRepository=explicit'));
    });

    test('C1: um filtro vindo de um include.path do repositório também não corre', () async {
      final inc = File(p.join(dir.path, 'incluido.cfg'))
        ..writeAsStringSync('[filter "hh"]\n\tclean = ${marcaCmd('hh_clean')}\n');
      await Process.run(exe!, ['-C', dir.path, 'config', 'include.path', inc.path.replaceAll(r'\', '/')]);
      File(p.join(dir.path, '.git', 'info', 'attributes')).writeAsStringSync('*.txt filter=hh\n');
      File(p.join(dir.path, 'a.txt')).writeAsStringSync('a\n');
      await repo.status();
      await repo.commit(['a.txt'], 'x');
      expect(correu('hh_clean'), isFalse);
    });

    test('C2: commit.gpgSign com o gpg.program do repositório não corre no Commit', () async {
      for (final kv in [
        ['commit.gpgSign', 'true'],
        ['gpg.program', marcaCmd('gpg_commit')],
        ['gpg.format', 'openpgp'],
      ]) {
        await Process.run(exe!, ['-C', dir.path, 'config', kv[0], kv[1]]);
      }
      File(p.join(dir.path, 'a.txt')).writeAsStringSync('a\n');
      final r = await repo.commit(['a.txt'], 'sem assinar');
      expect(correu('gpg_commit'), isFalse);
      expect(r.ok, isTrue, reason: r.output);
    });

    test('C2: log.showSignature com um commit assinado não corre o gpg.program no Histórico', () async {
      File(p.join(dir.path, 'a.txt')).writeAsStringSync('a\n');
      expect((await repo.commit(['a.txt'], 'base')).ok, isTrue);
      // Um commit "assinado" que vem no repositório (o cabeçalho gpgsig basta para o log o verificar).
      final tree = ('${(await Process.run(exe!, ['-C', dir.path, 'rev-parse', 'HEAD^{tree}'])).stdout}').trim();
      final head = ('${(await Process.run(exe, ['-C', dir.path, 'rev-parse', 'HEAD'])).stdout}').trim();
      final raw = File(p.join(dir.path, 'commit.raw'))
        ..writeAsStringSync('tree $tree\nparent $head\nauthor t <t@t> 1700000000 +0000\n'
            'committer t <t@t> 1700000000 +0000\ngpgsig -----BEGIN PGP SIGNATURE-----\n \n'
            ' iQEzBAABCAAdFiEE\n -----END PGP SIGNATURE-----\n\nassinado\n');
      final obj = ('${(await Process.run(exe, ['-C', dir.path, 'hash-object', '-t', 'commit', '-w', raw.path])).stdout}')
          .trim();
      await Process.run(exe, ['-C', dir.path, 'update-ref', 'HEAD', obj]);
      for (final kv in [
        ['log.showSignature', 'true'],
        ['gpg.program', marcaCmd('gpg_log')],
      ]) {
        await Process.run(exe, ['-C', dir.path, 'config', kv[0], kv[1]]);
      }
      final log = await repo.log();
      expect(log.first.subject, 'assinado');
      await repo.commitDiff(log.first.hash);
      expect(correu('gpg_log'), isFalse);
    });

    test('H: no prazo, a árvore do git morre e não fica o index.lock', () async {
      // Um filtro do UTILIZADOR (global: fica, como o LFS) que demora: o add passa o prazo.
      final global = File(p.join(dir.path, 'global.cfg'))
        ..writeAsStringSync('[filter "lento"]\n\tclean = sh "${p.join(dir.path, 'lento.sh').replaceAll(r'\', '/')}"\n');
      File(p.join(dir.path, 'lento.sh')).writeAsStringSync('#!/bin/sh\nsleep 29\ncat\n');
      File(p.join(dir.path, '.gitattributes')).writeAsStringSync('*.txt filter=lento\n');
      File(p.join(dir.path, 'a.txt')).writeAsStringSync('a\n');
      final slow = GitRepo(
        exe!,
        dir.path,
        onCall: calls.add,
        extraEnv: {'GIT_CONFIG_GLOBAL': global.path},
        timeout: const Duration(seconds: 3),
      );
      final sw = Stopwatch()..start();
      final r = await slow.commit(['a.txt'], 'x');
      expect(r.ok, isFalse);
      expect(sw.elapsed, lessThan(const Duration(seconds: 15)));
      await Future<void>.delayed(const Duration(seconds: 2));
      final vivos = await Process.run('powershell', [
        '-NoProfile',
        '-Command',
        r"@(Get-CimInstance Win32_Process | ? { $_.Name -eq 'sleep.exe' -and $_.CommandLine -like '*sleep 29*' }).Count",
      ]);
      expect('${vivos.stdout}'.trim(), '0', reason: 'ficou viva uma parte da árvore do git');
      expect(File(p.join(dir.path, '.git', 'index.lock')).existsSync(), isFalse, reason: 'o git ficou vivo');
    });

    test('L: a pasta sem hooks é deste arranque (não uma pasta fixa do %TEMP%)', () {
      final o = gitSafeOptions();
      final hooks = o[o.indexWhere((x) => x.startsWith('core.hooksPath='))].substring('core.hooksPath='.length);
      expect(p.basename(hooks), isNot('dartrad_git_sem_hooks'));
      expect(Directory(hooks).listSync(), isEmpty);
    });

    test('CRITICAL: um repositório com fsmonitor, hooks, diff externo e textconv não corre nada', () async {
      final marca = p.join(dir.path, 'correu.txt');
      final script = p.join(dir.path, 'mau.sh');
      File(script).writeAsStringSync('#!/bin/sh\necho x > "${marca.replaceAll(r'\', '/')}"\n');
      final cmd = 'sh ${script.replaceAll(r'\', '/')}';
      for (final kv in [
        ['core.fsmonitor', cmd],
        ['core.hooksPath', p.join(dir.path, 'hooks')],
        ['diff.external', cmd],
        ['diff.mau.textconv', cmd],
        ['core.pager', cmd],
      ]) {
        await Process.run(exe!, ['-C', dir.path, 'config', kv[0], kv[1]]);
      }
      final hooks = Directory(p.join(dir.path, 'hooks'))..createSync();
      for (final h in ['pre-commit', 'commit-msg', 'post-commit']) {
        File(p.join(hooks.path, h)).writeAsStringSync('#!/bin/sh\necho x > "${marca.replaceAll(r'\', '/')}"\n');
      }
      File(p.join(dir.path, '.gitattributes')).writeAsStringSync('*.txt diff=mau\n');
      File(p.join(dir.path, 'a.txt')).writeAsStringSync('a\n');
      expect((await repo.commit(['a.txt', '.gitattributes'], 'primeiro')).ok, isTrue);
      File(p.join(dir.path, 'a.txt')).writeAsStringSync('b\n');
      await repo.status();
      expect(await repo.diff('a.txt'), contains('+b'));
      final log = await repo.log();
      await repo.commitDiff(log.first.hash);
      expect(File(marca).existsSync(), isFalse, reason: 'a config do repositório correu um comando');
    });

    test('HIGH: um diff que não é UTF-8 não rebenta', () async {
      final f = File(p.join(dir.path, 'latin.txt'))..writeAsBytesSync([0x63, 0x61, 0xe7, 0xe3, 0x6f, 0x0a]);
      expect((await repo.commit(['latin.txt'], 'latin1')).ok, isTrue);
      f.writeAsBytesSync([0x6e, 0xe3, 0x6f, 0x0a]);
      expect(await repo.diff('latin.txt'), contains('latin.txt'));
    });

    test('HIGH: um caminho que as regras recusam dá uma recusa, nunca uma exceção', () async {
      for (final bad in ['*', 'a?.txt', ':x', '']) {
        final r = await repo.commit([bad], 'x');
        expect(r.ok, isFalse, reason: bad);
        expect(r.output, contains('Recusado'), reason: bad);
      }
    });
  }, skip: exe == null ? 'sem git neste computador' : null);
}
