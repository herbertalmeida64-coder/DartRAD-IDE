// O portão dos exemplos oficiais (tool/exemplos_oficiais.dart): as condições do parecer da Segurança de
// 14/12/2026, com um repositório falso em pasta temporária e um executor falso. Nenhum exemplo real corre.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/exemplos_oficiais.dart';

const _lockOk = '''
packages:
  flutter:
    dependency: "direct main"
    description: flutter
    source: sdk
    version: "0.0.0"
  foo:
    dependency: transitive
    description:
      name: foo
      sha256: abc
      url: "https://pub.dev"
    source: hosted
    version: "1.0.0"
  go_router:
    dependency: "direct main"
    description:
      path: ".."
      relative: true
    source: path
    version: "1.0.0"
''';

/// O git do repositório flutter/packages em ordem: HEAD no commit lido pela Segurança e árvore sem alterações.
({int code, String out}) _gitOk(String repo, List<String> args) =>
    args.first == 'rev-parse' ? (code: 0, out: '0726485abcdef0123456789\n') : (code: 0, out: '');

String _testEvents({required bool fail}) => [
  jsonEncode({'type': 'testStart', 'test': {'id': 1, 'name': 'a'}}),
  jsonEncode({'type': 'testDone', 'testID': 1, 'result': 'success', 'hidden': false, 'skipped': false}),
  jsonEncode({'type': 'testStart', 'test': {'id': 2, 'name': 'b'}}),
  jsonEncode({'type': 'testDone', 'testID': 2, 'result': fail ? 'failure' : 'success', 'hidden': false, 'skipped': false}),
  jsonEncode({'type': 'testStart', 'test': {'id': 3, 'name': 'loading x'}}),
  jsonEncode({'type': 'testDone', 'testID': 3, 'result': 'success', 'hidden': true, 'skipped': false}),
].join('\n');

typedef _Fake = Future<ProcessResult> Function(String, List<String>, String, Duration, {Map<String, String>? environmentFrom});

void main() {
  late Directory tmp;
  late String repo, dartrad, example, pubCache, runTemp;

  void write(String path, String text) => File(path)
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('exemplos_oficiais_t_');
    repo = p.join(tmp.path, 'flutter_packages');
    dartrad = p.join(tmp.path, 'dartrad');
    pubCache = p.join(tmp.path, 'cache');
    runTemp = p.join(tmp.path, 'tempdarun');
    Directory(runTemp).createSync(recursive: true);
    example = p.join(repo, 'packages', 'go_router', 'example');
    write(p.join(repo, 'packages', 'go_router', 'pubspec.yaml'), 'name: go_router\n');
    write(p.join(repo, 'packages', 'go_router', 'lib', 'go_router.dart'), 'void f() {}\n');
    write(p.join(repo, 'packages', 'go_router', '.dart_tool', 'lixo'), 'x');
    write(
      p.join(example, 'pubspec.yaml'),
      'name: go_router_examples\ndependencies:\n  go_router:\n    path: ..\n  flutter:\n    sdk: flutter\n',
    );
    write(p.join(example, 'pubspec.lock'), 'packages: {}\n');
    write(p.join(example, 'pubspec_overrides.yaml'), 'dependency_overrides: {}\n');
    write(p.join(example, 'build', 'x.o'), 'x');
    write(p.join(example, 'lib', 'main.dart'), "// Process.run('x') num comentário\nvoid main() {}\nclass ProcessResultado {}\n");
    write(p.join(example, 'test', 'a_test.dart'), 'void main() {}\n');
    write(p.join(example, 'test', 'rede_test.dart'), 'void main() { HttpOverrides.global = null; }\n');
    Directory(p.join(dartrad, 'tool', 'banco', 'exemplos_locks')).createSync(recursive: true);
  });

  tearDown(() => tmp.deleteSync(recursive: true));

  Future<void> putLock(String name, String text, {String? hash}) async {
    final dir = p.join(dartrad, locksDirRel);
    write(p.join(dir, lockFileName(name)), text);
    write(
      p.join(dir, locksManifestName),
      formatLockManifest({lockFileName(name): hash ?? await lockHash(text)}),
    );
  }

  Map<String, String> env() => {'TEMP': runTemp, 'TMP': runTemp, 'PUB_CACHE': pubCache};

  group('lista de confiança', () {
    test('só a pasta exata de um dos 7, na lista', () {
      expect(exampleTrusted(example, [example]), isTrue);
      expect(exampleTrusted(example, []), isFalse);
      expect(exampleTrusted(p.join(example, 'lib'), [example]), isFalse);
      final outro = p.join(repo, 'packages', 'desconhecido', 'example');
      expect(exampleTrusted(outro, [outro]), isFalse);
      expect(exampleTrusted(p.join(repo, 'packages', 'go_router'), [p.join(repo, 'packages', 'go_router')]), isFalse);
    });
  });

  group('locks', () {
    test('o manifesto vai e volta', () {
      final h = {'a.pubspec.lock': 'a' * 64, 'b.pubspec.lock': 'b' * 64};
      expect(parseLockManifest(formatLockManifest(h)), h);
      expect(parseLockManifest('lixo\n${'c' * 63}  curto\n'), isEmpty);
    });

    test('recusa sem manifesto, sem lock, fora do manifesto e com hash errado; aceita o certo', () async {
      final dir = p.join(dartrad, locksDirRel);
      expect(await lockProblem(dir, 'go_router'), contains('sem $locksManifestName'));
      write(p.join(dir, locksManifestName), formatLockManifest({'outro.pubspec.lock': 'a' * 64}));
      expect(await lockProblem(dir, 'go_router'), contains('sem o lock'));
      write(p.join(dir, lockFileName('go_router')), _lockOk);
      expect(await lockProblem(dir, 'go_router'), contains('não está no'));
      await putLock('go_router', _lockOk, hash: 'f' * 64);
      expect(await lockProblem(dir, 'go_router'), contains('não bate'));
      await putLock('go_router', _lockOk);
      expect(await lockProblem(dir, 'go_router'), isNull);
    });

    test('o hash não depende do fim de linha (autocrlf do git no Windows)', () async {
      final dir = p.join(dartrad, locksDirRel);
      await putLock('go_router', _lockOk);
      write(p.join(dir, lockFileName('go_router')), _lockOk.replaceAll('\n', '\r\n'));
      expect(await lockProblem(dir, 'go_router'), isNull);
      write(p.join(dir, lockFileName('go_router')), '$_lockOk# a mais\n');
      expect(await lockProblem(dir, 'go_router'), contains('não bate'));
    });

    test('um lock com git ou com servidor fora do pub.dev não se aceita', () {
      expect(lockSourceProblems(_lockOk), isEmpty);
      final git = _lockOk.replaceFirst('source: hosted', 'source: git');
      expect(lockSourceProblems(git).single, contains('git'));
      final fora = _lockOk.replaceFirst('https://pub.dev', 'https://exemplo.org');
      expect(lockSourceProblems(fora).single, contains('fora do pub.dev'));
    });
  });

  group('hooks', () {
    test('hook/ num pacote hosted fora da equipa do Flutter aparece; na equipa e de path, não', () {
      expect(hookPackages(pubCache, _lockOk), isEmpty);
      Directory(p.join(pubCache, 'hosted', 'pub.dev', 'foo-1.0.0', 'hook')).createSync(recursive: true);
      expect(hookPackages(pubCache, _lockOk), ['foo-1.0.0']);
      final equipa = _lockOk.replaceAll('foo', 'vector_graphics');
      Directory(p.join(pubCache, 'hosted', 'pub.dev', 'vector_graphics-1.0.0', 'hook')).createSync(recursive: true);
      expect(hookPackages(pubCache, equipa), isEmpty);
      Directory(p.join(repo, 'packages', 'go_router', 'hook')).createSync(recursive: true);
      expect(hookPackages(pubCache, _lockOk), ['foo-1.0.0']);
    });
  });

  group('hooks aprovados por nome, versão e hash', () {
    const hash = 'c965d264fd4b0b4dd402dce9d049b70656bf98d3ca108b9bc55d2544ceadbe5e';
    String lockWith(String name, String version, String sha) => '''
packages:
  $name:
    dependency: transitive
    description:
      name: $name
      sha256: "$sha"
      url: "https://pub.dev"
    source: hosted
    version: "$version"
''';
    void hookIn(String dir) => Directory(p.join(pubCache, 'hosted', 'pub.dev', dir, 'hook')).createSync(recursive: true);

    test('o objective_c-9.6.4 com o hash certo é aceite, e só ele', () {
      hookIn('objective_c-9.6.4');
      expect(hookPackages(pubCache, lockWith('objective_c', '9.6.4', hash)), isEmpty);
      expect(hookAprovados, {'objective_c-9.6.4': hash});
      expect(equipaFlutterHospedados, isNot(contains('objective_c')), reason: 'a entrada fixa não alarga a lista da equipa');
    });

    test('outra versão, outro hash ou outro nome com hook/ ficam recusados', () {
      hookIn('objective_c-9.6.5');
      hookIn('objective_c-9.6.4');
      hookIn('outro_pacote-9.6.4');
      expect(hookPackages(pubCache, lockWith('objective_c', '9.6.5', hash)), ['objective_c-9.6.5']);
      expect(hookPackages(pubCache, lockWith('objective_c', '9.6.4', 'a' * 64)), ['objective_c-9.6.4']);
      expect(hookPackages(pubCache, lockWith('outro_pacote', '9.6.4', hash)), ['outro_pacote-9.6.4']);
    });

    test('sem hook/ no objective_c nada se diz', () {
      expect(hookPackages(pubCache, lockWith('objective_c', '9.7.0', 'b' * 64)), isEmpty);
    });
  });

  group('o que o exemplo faz', () {
    test('Process., dart:ffi e HttpClient( aparecem; comentários e ProcessResultado não', () {
      expect(riskyCode(example), isEmpty);
      write(p.join(example, 'lib', 'x.dart'), "import 'dart:ffi';\nvoid f() { Process.run('a', []); HttpClient(); }\n");
      write(p.join(example, 'test', 'y_test.dart'), 'void main() { final c = HttpClient (); }\n');
      final risk = riskyCode(example);
      expect(risk, containsAll(['lib/x.dart:1: dart:ffi', 'lib/x.dart:2: Process.', 'lib/x.dart:2: HttpClient(']));
      expect(risk, contains('test/y_test.dart:1: HttpClient('));
    });

    test('HttpOverrides.global num auxiliar (fora de um _test.dart) recusa; num _test.dart é da exclusão', () {
      write(p.join(example, 'test', 'ajuda.dart'), 'void f() { HttpOverrides.global = null; }\n');
      write(p.join(example, 'lib', 'util.dart'), 'void g() { HttpOverrides.global = MeuOverride(); }\n');
      final risk = riskyCode(example);
      expect(risk, contains('test/ajuda.dart:1: HttpOverrides.global fora de um _test.dart'));
      expect(risk, contains('lib/util.dart:1: HttpOverrides.global fora de um _test.dart'));
      expect(risk.where((r) => r.contains('rede_test')), isEmpty, reason: 'o _test.dart já sai por selectTests');
    });

    test('rede fora do mock: package:http/, Socket, RawSocket, ServerSocket e WebSocket recusam', () {
      write(
        p.join(example, 'lib', 'rede.dart'),
        "import 'package:http/http.dart';\nvoid f() { Socket.connect('a', 1); RawSocket.connect('a', 1); ServerSocket.bind('a', 1); WebSocket.connect('a'); }\n",
      );
      final risk = riskyCode(example).where((r) => r.startsWith('lib/rede.dart')).toList();
      expect(risk, [
        'lib/rede.dart:1: package:http/',
        'lib/rede.dart:2: Socket',
        'lib/rede.dart:2: RawSocket',
        'lib/rede.dart:2: ServerSocket',
        'lib/rede.dart:2: WebSocket',
      ]);
      write(p.join(example, 'lib', 'rede.dart'), 'class Sockets {}\nclass MeuWebSocketBonito {}\n');
      expect(riskyCode(example), isEmpty, reason: 'só a palavra inteira conta');
    });

    test('os irmãos de flutter/packages só dão aviso (lib/), nunca recusam', () {
      expect(siblingWarnings(repo, example), isEmpty);
      write(p.join(repo, 'packages', 'go_router', 'lib', 'x.dart'), "void f() { Process.run('a', []); }\n");
      expect(siblingWarnings(repo, example), ['packages/go_router/lib/x.dart:1: Process.']);
      expect(riskyCode(example), isEmpty, reason: 'o exemplo em si está limpo');
    });

    test('os testes que desligam o bloqueio de rede ficam de fora', () {
      final t = selectTests(example);
      expect(t.run, ['test/a_test.dart']);
      expect(t.excluded, ['test/rede_test.dart']);
    });

    test('lê o resultado do flutter test: passam, falham, e os escondidos não contam', () {
      final ok = summarizeTestJson(_testEvents(fail: false));
      expect((ok.passed, ok.failed, ok.skipped), (2, 0, 0));
      final bad = summarizeTestJson(_testEvents(fail: true));
      expect((bad.passed, bad.failed), (1, 1));
      expect(bad.failures, ['b']);
    });
  });

  group('batchTestFiles', () {
    test('lista vazia, uma lista curta e a ordem mantida', () {
      expect(batchTestFiles(const []), isEmpty);
      expect(batchTestFiles(['test/a_test.dart', 'test/b_test.dart']), [
        ['test/a_test.dart', 'test/b_test.dart'],
      ]);
    });

    test('nenhum lote passa o limite e nada se perde nem se repete', () {
      final files = [for (var i = 0; i < 400; i++) 'test/${'x' * (i % 90)}_${i}_test.dart'];
      final lotes = batchTestFiles(files, maxChars: 1000);
      expect(lotes.expand((l) => l).toList(), files);
      for (final l in lotes) {
        expect(l.fold<int>(0, (n, f) => n + f.length + 1), lessThanOrEqualTo(1000 - commandBaseChars));
      }
    });

    test('um ficheiro só maior que o limite vai sozinho (não se parte)', () {
      final grande = 'test/${'y' * 300}_test.dart';
      final lotes = batchTestFiles(['test/a_test.dart', grande, 'test/b_test.dart'], maxChars: 200);
      expect(lotes, [
        ['test/a_test.dart'],
        [grande],
        ['test/b_test.dart'],
      ]);
    });
  });

  group('o que antecede a corrida (examplePrelude), também para a fidelidade', () {
    Future<({String? lock, String? why})> pre({List<String>? trusted, Map<String, String>? environment}) => examplePrelude(
      name: 'go_router',
      src: example,
      trusted: trusted ?? [example],
      env: environment ?? env(),
      dartradRoot: dartrad,
      git: _gitOk,
    );

    test('com tudo em ordem devolve o lock fixo, sem razão para recusar', () async {
      await putLock('go_router', _lockOk);
      final r = await pre();
      expect(r.why, isNull);
      expect(r.lock, _lockOk);
    });

    test('recusa fora da lista, sem PUB_CACHE, com o TEMP partilhado, com lock errado e com código arriscado', () async {
      await putLock('go_router', _lockOk);
      expect((await pre(trusted: [])).why, contains('lista de confiança'));
      expect((await pre(environment: {'TEMP': runTemp, 'TMP': runTemp})).why, contains('PUB_CACHE'));
      final shared = p.join(tmp.path, 'AppData', 'Local', 'Temp');
      expect((await pre(environment: {'USERPROFILE': tmp.path, 'TEMP': shared, 'TMP': shared, 'PUB_CACHE': pubCache})).why, contains('TEMP'));
      write(p.join(example, 'lib', 'x.dart'), "void f() { Process.run('a', []); }\n");
      expect((await pre()).why, contains('Process.'));
      File(p.join(example, 'lib', 'x.dart')).deleteSync();
      await putLock('go_router', _lockOk, hash: 'e' * 64);
      expect((await pre()).why, contains('não bate'));
    });

    test('LOW 1: o repositório flutter/packages tem de estar no commit lido e sem alterações', () async {
      await putLock('go_router', _lockOk);
      Future<({String? lock, String? why})> com(({int code, String out}) Function(String, List<String>) git) =>
          examplePrelude(name: 'go_router', src: example, trusted: [example], env: env(), dartradRoot: dartrad, git: git);
      expect((await com(_gitOk)).why, isNull);
      expect((await com((r, a) => a.first == 'rev-parse' ? (code: 0, out: 'deadbeef00\n') : (code: 0, out: ''))).why, allOf(contains('0726485'), contains('deadbeef')));
      expect((await com((r, a) => a.first == 'rev-parse' ? (code: 0, out: '0726485ff\n') : (code: 0, out: ' M packages/go_router/lib/a.dart\n'))).why, contains('alterações'));
      expect((await com((r, a) => (code: 128, out: 'fatal: not a git repository'))).why, contains('git'));
    });

    test('LOW 1: o git corre na raiz do repositório (três níveis acima do exemplo)', () async {
      await putLock('go_router', _lockOk);
      final vistos = <String>[];
      await examplePrelude(
        name: 'go_router',
        src: example,
        trusted: [example],
        env: env(),
        dartradRoot: dartrad,
        git: (r, a) {
          vistos.add(r);
          return _gitOk(r, a);
        },
      );
      expect(vistos, isNotEmpty);
      expect(vistos.toSet(), {repo});
    });

    test('um corpus de terceiros nunca passa, mesmo na lista', () async {
      await putLock('go_router', _lockOk);
      final outro = p.join(tmp.path, 'corpora', 'flutter_news_example');
      Directory(outro).createSync(recursive: true);
      final r = await examplePrelude(name: 'go_router', src: outro, trusted: [outro, example], env: env(), dartradRoot: dartrad, git: _gitOk);
      expect(r.why, contains('lista de confiança'));
    });
  });

  group('lockExtendsPinned: o pub get do projeto convertido só pode acrescentar', () {
    String lock(Map<String, (String, String)> pkgs) {
      final b = StringBuffer('packages:\n');
      pkgs.forEach((n, v) {
        b.write('  $n:\n    dependency: transitive\n    description:\n      name: $n\n      sha256: ${v.$2}\n      url: "https://pub.dev"\n    source: hosted\n    version: "${v.$1}"\n');
      });
      return b.toString();
    }

    final pinned = lock({'a': ('1.0.0', 'aa'), 'b': ('2.0.0', 'bb')});

    test('igual, ou com pacotes a mais, passa', () {
      expect(lockExtendsPinned(pinned, pinned), isEmpty);
      expect(lockExtendsPinned(pinned, lock({'a': ('1.0.0', 'aa'), 'b': ('2.0.0', 'bb'), 'c': ('3.0.0', 'cc')})), isEmpty);
    });

    test('um pacote em falta, com outra versão ou com outro sha256 não passa (e diz qual)', () {
      expect(lockExtendsPinned(pinned, lock({'a': ('1.0.0', 'aa')})), ['b: falta no lock depois do pub get']);
      expect(lockExtendsPinned(pinned, lock({'a': ('1.0.1', 'aa'), 'b': ('2.0.0', 'bb')})), ['a: a versão mudou (1.0.0 → 1.0.1)']);
      expect(lockExtendsPinned(pinned, lock({'a': ('1.0.0', 'xx'), 'b': ('2.0.0', 'bb')})), ['a: o sha256 mudou']);
    });

    test('um lock ilegível não passa', () {
      expect(lockExtendsPinned(pinned, 'isto não é um lock: [').isNotEmpty, isTrue);
    });
  });

  group('pinnedLockViolation: o lock depois do pub get do convertido e os build hooks', () {
    test('o lock fixo igual não dá razão; uma versão trocada ou um hook dão', () {
      expect(pinnedLockViolation(pubCache, _lockOk, _lockOk), isNull);
      final trocado = _lockOk.replaceAll('version: "1.0.0"\n  go_router', 'version: "1.0.1"\n  go_router');
      expect(trocado, isNot(_lockOk));
      expect(pinnedLockViolation(pubCache, _lockOk, trocado), contains('foo'));
      Directory(p.join(pubCache, 'hosted', 'pub.dev', 'foo-1.0.0', 'hook')).createSync(recursive: true);
      expect(pinnedLockViolation(pubCache, _lockOk, _lockOk), allOf(contains('build hook'), contains('foo-1.0.0')));
    });

    test('um pacote acrescentado com hook também recusa (o pub get da conversão traz mais dependências)', () {
      final mais = '$_lockOk  bar:\n    dependency: transitive\n    description:\n      name: bar\n      sha256: bb\n      url: "https://pub.dev"\n    source: hosted\n    version: "2.0.0"\n';
      expect(pinnedLockViolation(pubCache, _lockOk, mais), isNull);
      Directory(p.join(pubCache, 'hosted', 'pub.dev', 'bar-2.0.0', 'hook')).createSync(recursive: true);
      expect(pinnedLockViolation(pubCache, _lockOk, mais), contains('bar-2.0.0'));
    });
  });

  group('pinnedLockViolation com o lock do DartRAD: os pacotes acrescentados têm a mesma versão e o mesmo sha256', () {
    String extra(String version, String sha) =>
        'packages:\n  bar:\n    dependency: transitive\n    description:\n      name: bar\n      sha256: $sha\n      url: "https://pub.dev"\n    source: hosted\n    version: "$version"\n';
    final actual = '$_lockOk  bar:\n    dependency: transitive\n    description:\n      name: bar\n      sha256: bb\n      url: "https://pub.dev"\n    source: hosted\n    version: "2.0.0"\n';

    test('o extra igual ao do DartRAD passa', () {
      expect(pinnedLockViolation(pubCache, _lockOk, actual, dartradLock: extra('2.0.0', 'bb')), isNull);
    });

    test('outra versão, outro sha256 ou um pacote que o DartRAD não tem, recusam', () {
      expect(pinnedLockViolation(pubCache, _lockOk, actual, dartradLock: extra('2.0.1', 'bb')), allOf(contains('bar'), contains('versão')));
      expect(pinnedLockViolation(pubCache, _lockOk, actual, dartradLock: extra('2.0.0', 'xx')), allOf(contains('bar'), contains('sha256')));
      expect(pinnedLockViolation(pubCache, _lockOk, actual, dartradLock: 'packages: {}\n'), allOf(contains('bar'), contains('DartRAD')));
    });

    test('sem o lock do DartRAD a conferência não se faz (o caminho antigo)', () {
      expect(pinnedLockViolation(pubCache, _lockOk, actual), isNull);
    });
  });

  group('runExampleFidelity: o fidelidade.dart sobre um exemplo oficial, só dentro das proteções', () {
    final calls = <(String, List<String>, String, Duration)>[];
    var code = 0;
    String? keepTo;

    Future<ProcessResult> fake(String exe, List<String> args, String cwd, Duration limit, {Map<String, String>? environmentFrom}) async {
      calls.add((exe, args, cwd, limit));
      write(p.join(runTemp, 'saida', 'fidelidade.md'), '# relatório\n');
      write(p.join(runTemp, 'saida', 'portao', 'projetos', 'x', 'lib', 'a.dart'), 'void f() {}\n');
      return ProcessResult(303, code, 'Fasquia da 1.0: 3 de 4 ecrãs medidos passam', '');
    }

    setUp(() {
      calls.clear();
      code = 0;
      keepTo = null;
    });

    Future<ExampleResult> go({List<String>? trusted, String name = 'go_router'}) => runExampleFidelity(
      name: name,
      repoRoot: repo,
      dartradRoot: dartrad,
      trusted: trusted ?? [example],
      env: env(),
      dartExe: 'dart',
      out: p.join(runTemp, 'saida'),
      git: _gitOk,
      keepReportTo: keepTo,
      run: fake,
    );

    test('chama só o fidelidade.dart, para esse exemplo, com --execucao-oficial, a partir da raiz do DartRAD', () async {
      await putLock('go_router', _lockOk);
      final r = await go();
      expect(r.status, 'correu', reason: r.detail);
      expect(calls.length, 1);
      expect(calls[0].$1, 'dart');
      expect(calls[0].$2, fidelidadeArgs('go_router', p.join(runTemp, 'saida')));
      expect(calls[0].$2, containsAllInOrder(['run', 'tool/fidelidade.dart', '--projeto', 'go_router_example', '--execucao-oficial']));
      expect(calls[0].$3, dartrad);
      expect(r.pids, [303]);
    });

    test('LOW 2: o relatório e as cópias em TEMP apagam-se no fim (a pasta de saída desaparece)', () async {
      await putLock('go_router', _lockOk);
      final r = await go();
      expect(r.status, 'correu', reason: r.detail);
      expect(Directory(p.join(runTemp, 'saida')).existsSync(), isFalse);
    });

    test('LOW 2: com keepReportTo guarda só o fidelidade.md/.json antes de apagar; também quando o processo falha', () async {
      await putLock('go_router', _lockOk);
      keepTo = p.join(tmp.path, 'guardado');
      code = 1;
      final r = await go();
      expect(r.status, 'falhou');
      expect(File(p.join(keepTo!, 'fidelidade.md')).existsSync(), isTrue);
      expect(Directory(p.join(runTemp, 'saida')).existsSync(), isFalse);
      expect(File(p.join(keepTo!, 'lib', 'a.dart')).existsSync(), isFalse, reason: 'só o relatório, não as cópias');
    });

    test('LOW 2: uma saída fora do TEMP desta corrida nunca se apaga', () async {
      await putLock('go_router', _lockOk);
      final fora = p.join(tmp.path, 'minha_pasta');
      write(p.join(fora, 'importante.txt'), 'x');
      final r = await runExampleFidelity(
        name: 'go_router',
        repoRoot: repo,
        dartradRoot: dartrad,
        trusted: [example],
        env: env(),
        dartExe: 'dart',
        out: fora,
        git: _gitOk,
        run: fake,
      );
      expect(r.status, 'recusado');
      expect(r.detail, contains('TEMP'));
      expect(calls, isEmpty);
      expect(File(p.join(fora, 'importante.txt')).existsSync(), isTrue);
    });

    test('o relatório do fidelidade não é aceite se o processo falha (código ≠ 0)', () async {
      await putLock('go_router', _lockOk);
      code = 1;
      final r = await go();
      expect(r.status, 'falhou');
      expect(r.pids, [303]);
    });

    test('fora da lista, sem lock, ou um nome que não é dos 7: recusa e não corre nada', () async {
      await putLock('go_router', _lockOk);
      expect((await go(trusted: [])).status, 'recusado');
      expect((await go(name: 'flutter_news_example')).status, 'recusado');
      File(p.join(dartrad, locksDirRel, lockFileName('go_router'))).deleteSync();
      expect((await go()).status, 'recusado');
      expect(calls, isEmpty);
    });

    test('a linha de comandos nunca tem mais do que um projeto nem corre o banco todo', () {
      final a = fidelidadeArgs('material_ui', 'x');
      expect(a.where((e) => e == '--projeto').length, 1);
      expect(a[a.indexOf('--projeto') + 1], 'material_ui_example');
      expect(a, isNot(contains('--banco')));
      expect(a.join(' '), isNot(contains(',')));
    });
  });

  group('a cópia', () {
    test('leva o exemplo e a pasta de que depende, sem .dart_tool, build, lock nem overrides', () {
      expect(pathDependencyDirs(repo, example), {example, p.join(repo, 'packages', 'go_router')});
      final dest = p.join(tmp.path, 'copia');
      final copy = copyExample(repo, example, dest);
      expect(copy, p.join(dest, 'packages', 'go_router', 'example'));
      expect(File(p.join(copy, 'lib', 'main.dart')).existsSync(), isTrue);
      expect(File(p.join(dest, 'packages', 'go_router', 'lib', 'go_router.dart')).existsSync(), isTrue);
      expect(Directory(p.join(dest, 'packages', 'go_router', '.dart_tool')).existsSync(), isFalse);
      expect(Directory(p.join(copy, 'build')).existsSync(), isFalse);
      expect(File(p.join(copy, 'pubspec.lock')).existsSync(), isFalse);
      expect(File(p.join(copy, 'pubspec_overrides.yaml')).existsSync(), isFalse);
    });

    test('um path: que saia do repositório é um erro', () {
      write(p.join(example, 'pubspec.yaml'), 'name: x\ndependencies:\n  fora:\n    path: ../../../../fora\n');
      expect(() => pathDependencyDirs(repo, example), throwsStateError);
    });
  });

  group('a corrida', () {
    final calls = <(List<String>, String)>[];
    late _Fake fake;
    var pubGetCode = 0;
    var testCode = 0;
    var failTest = false;
    var touchLock = false;
    late List<String> copiesSeen;

    setUp(() {
      calls.clear();
      pubGetCode = 0;
      testCode = 0;
      failTest = false;
      touchLock = false;
      copiesSeen = [];
      fake = (exe, args, cwd, limit, {environmentFrom}) async {
        calls.add((args, cwd));
        copiesSeen.add(cwd);
        if (args.contains('pub')) {
          if (touchLock) File(p.join(cwd, 'pubspec.lock')).writeAsStringSync('mudou\n');
          return ProcessResult(101, pubGetCode, '', pubGetCode == 0 ? '' : 'Because x depends on y\nfailed');
        }
        return ProcessResult(202, testCode, _testEvents(fail: failTest), '');
      };
    });

    Future<ExampleResult> go({List<String>? trusted, Map<String, String>? environment}) => runExample(
      name: 'go_router',
      repoRoot: repo,
      dartradRoot: dartrad,
      trusted: trusted ?? [example],
      env: environment ?? env(),
      flutterExe: 'flutter',
      git: _gitOk,
      run: fake,
    );

    test('corre com o lock fixo, sem os testes de rede, apaga a cópia e guarda os pids', () async {
      await putLock('go_router', _lockOk);
      final r = await go();
      expect(r.status, 'correu', reason: r.detail);
      expect((r.passed, r.failed), (2, 0));
      expect(r.excluded, ['test/rede_test.dart']);
      expect(r.pids, [101, 202]);
      expect(calls[0].$1, ['pub', 'get', '--enforce-lockfile']);
      expect(calls[1].$1, ['test', '--no-pub', '--reporter', 'json', '--timeout', '90s', 'test/a_test.dart']);
      expect(calls[1].$2, startsWith(runTemp), reason: 'a cópia vive no TEMP desta corrida');
      expect(Directory(copiesSeen.first).existsSync(), isFalse, reason: 'a cópia apaga-se no fim');
    });

    test('muitos ficheiros de teste: vários flutter test em lotes, nenhuma linha acima do limite (material_ui)', () async {
      await putLock('go_router', _lockOk);
      final nomes = [for (var i = 0; i < 150; i++) 'teste_com_um_nome_bastante_comprido_para_o_windows_cortar_${i.toString().padLeft(3, '0')}_test.dart'];
      for (final n in nomes) {
        write(p.join(example, 'test', n), 'void main() {}\n');
      }
      final r = await go();
      expect(r.status, 'correu', reason: r.detail);
      final testes = calls.where((c) => c.$1.first == 'test').toList();
      expect(testes.length, greaterThan(1), reason: 'a lista não cabe numa linha só');
      for (final c in testes) {
        expect(c.$1.join(' ').length, lessThanOrEqualTo(maxCommandChars), reason: 'o Windows corta a linha a ~8191');
        expect(c.$1.sublist(0, 6), ['test', '--no-pub', '--reporter', 'json', '--timeout', '90s']);
      }
      final corridos = testes.expand((c) => c.$1.skip(6)).toList();
      expect(corridos.length, nomes.length + 1, reason: 'a_test.dart mais os 150, cada um uma vez');
      expect(corridos.toSet().length, corridos.length);
      expect(corridos, isNot(contains('test/rede_test.dart')));
      expect(r.pids.length, 1 + testes.length, reason: 'o pub get e cada lote ficam nos pids');
      expect(r.passed, 2 * testes.length);
      expect(r.detail, contains('${nomes.length + 1} ficheiros'));
    });

    test('um lote que falha faz o exemplo falhar e pára: os seguintes não correm (limita o tempo)', () async {
      await putLock('go_router', _lockOk);
      for (var i = 0; i < 150; i++) {
        write(p.join(example, 'test', 'teste_com_um_nome_bastante_comprido_para_o_windows_cortar_${i}_test.dart'), 'void main() {}\n');
      }
      failTest = true;
      testCode = 1;
      final r = await go();
      expect(r.status, 'falhou');
      expect(calls.where((c) => c.$1.first == 'test').length, 1, reason: 'pára no primeiro lote com código ≠ 0');
      expect(r.failed, 1);
      expect(r.pids, [101, 202]);
    });

    test('recusa fora da lista de confiança, sem PUB_CACHE, com código arriscado e com lock errado', () async {
      await putLock('go_router', _lockOk);
      expect((await go(trusted: [])).detail, contains('lista de confiança'));
      expect((await go(environment: {'TEMP': runTemp, 'TMP': runTemp})).detail, contains('PUB_CACHE'));
      write(p.join(example, 'lib', 'x.dart'), "void f() { Process.run('a', []); }\n");
      expect((await go()).detail, contains('Process.'));
      File(p.join(example, 'lib', 'x.dart')).deleteSync();
      await putLock('go_router', _lockOk, hash: 'e' * 64);
      expect((await go()).detail, contains('não bate'));
      expect(calls, isEmpty, reason: 'nada correu');
    });

    test('recusa com o TEMP partilhado', () async {
      await putLock('go_router', _lockOk);
      final shared = p.join(tmp.path, 'AppData', 'Local', 'Temp');
      final r = await go(environment: {'USERPROFILE': tmp.path, 'TEMP': shared, 'TMP': shared, 'PUB_CACHE': pubCache});
      expect(r.status, 'recusado');
      expect(r.detail, contains('TEMP'));
      expect(calls, isEmpty);
    });

    test('um build hook fora da equipa do Flutter para antes dos testes', () async {
      await putLock('go_router', _lockOk);
      Directory(p.join(pubCache, 'hosted', 'pub.dev', 'foo-1.0.0', 'hook')).createSync(recursive: true);
      final r = await go();
      expect(r.status, 'recusado');
      expect(r.detail, contains('foo-1.0.0'));
      expect(calls.length, 1, reason: 'só o pub get correu, nenhum teste');
    });

    test('um pub get que falha, ou que mexe no lock, não deixa correr testes', () async {
      await putLock('go_router', _lockOk);
      pubGetCode = 1;
      expect((await go()).status, 'falhou');
      pubGetCode = 0;
      touchLock = true;
      final r = await go();
      expect(r.status, 'recusado');
      expect(r.detail, contains('mexeu no lock'));
      expect(calls.every((c) => c.$1.first == 'pub'), isTrue);
    });

    test('um teste que falha dá "falhou" com o nome', () async {
      await putLock('go_router', _lockOk);
      failTest = true;
      testCode = 1;
      final r = await go();
      expect(r.status, 'falhou');
      expect(r.failures, ['b']);
    });

    test('sem testes a correr: semTestes e nada se copia nem corre', () async {
      await putLock('go_router', _lockOk);
      File(p.join(example, 'test', 'a_test.dart')).deleteSync();
      final r = await go();
      expect(r.status, 'semTestes');
      expect(calls, isEmpty);
    });
  });

  group('gerar os locks', () {
    Future<ProcessResult> fakePubGet(String lock, String cwd) async {
      File(p.join(cwd, 'pubspec.lock')).writeAsStringSync(lock);
      return ProcessResult(1, 0, '', '');
    }

    test('grava um lock por exemplo com o hash, sem substituir um que já existe', () async {
      final locks = p.join(dartrad, locksDirRel);
      Future<List<String>> gen() => generateLocks(
        repoRoot: repo,
        locksDir: locks,
        env: env(),
        flutterExe: 'flutter',
        run: (exe, args, cwd, l, {environmentFrom}) => fakePubGet(_lockOk, cwd),
        names: ['go_router'],
      );
      expect((await gen()).single, contains('lock gravado'));
      expect(await lockProblem(locks, 'go_router'), isNull);
      expect((await gen()).single, contains('já tem lock'));
    });

    test('recusa sem PUB_CACHE e com o TEMP partilhado, sem chamar o pub get', () async {
      var called = false;
      Future<ProcessResult> fake(String exe, List<String> args, String cwd, Duration l, {Map<String, String>? environmentFrom}) async {
        called = true;
        return ProcessResult(1, 0, '', '');
      }

      final locks = p.join(dartrad, locksDirRel);
      final shared = p.join(tmp.path, 'AppData', 'Local', 'Temp');
      for (final e in [
        {'TEMP': runTemp, 'TMP': runTemp},
        {'USERPROFILE': tmp.path, 'TEMP': shared, 'TMP': shared, 'PUB_CACHE': pubCache},
      ]) {
        final notes = await generateLocks(repoRoot: repo, locksDir: locks, env: e, flutterExe: 'flutter', run: fake, names: ['go_router']);
        expect(notes.single, startsWith('recusado'));
      }
      expect(called, isFalse);
      expect(Directory(locks).listSync(), isEmpty);
    });

    test('recusa um lock com dependência git', () async {
      final locks = p.join(dartrad, locksDirRel);
      final notes = await generateLocks(
        repoRoot: repo,
        locksDir: locks,
        env: env(),
        flutterExe: 'flutter',
        run: (exe, args, cwd, l, {environmentFrom}) => fakePubGet(_lockOk.replaceFirst('source: hosted', 'source: git'), cwd),
        names: ['go_router'],
      );
      expect(notes.single, contains('recusado'));
      expect(File(p.join(locks, lockFileName('go_router'))).existsSync(), isFalse);
    });
  });
}
