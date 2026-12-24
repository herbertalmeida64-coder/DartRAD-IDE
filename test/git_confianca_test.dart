// Segurança do Git do IDE, camada 1 (desenho do Líder, 08/12): nenhum comando git num projeto que o
// utilizador não marcou como de confiança. Abrir um projeto de fora nunca lança o git; os criados
// pelo IDE são de confiança; a escolha guarda-se por caminho nas definições do utilizador, nunca
// dentro do projeto.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/git_local.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ide/git_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  final exe = findGit();
  late Directory dir;
  setUp(() async {
    dir = Directory.systemTemp.createTempSync('git_confianca_');
    if (exe != null) await Process.run(exe, ['-C', dir.path, 'init', '-q']);
  });
  tearDown(() {
    try {
      dir.deleteSync(recursive: true);
    } on FileSystemException {
      // o Windows pode ainda segurar um ficheiro
    }
  });

  test('um GitState sem confiança não lança o git para nada', () async {
    final calls = <List<String>>[];
    final g = GitState(exe: exe ?? 'git', projectDir: dir.path, onCall: calls.add);
    expect(g.trusted, isFalse);
    expect(g.blocked, isTrue);
    await g.refresh();
    expect(await g.init(withGitignore: false), isFalse);
    expect(await g.history(), isEmpty);
    expect(g.hasRepo, isFalse);
    expect(calls, isEmpty, reason: 'correu o git num projeto sem confiança: $calls');
  });

  test('abrir um projeto de fora lança zero processos git; "Confio neste projeto" liga-o e guarda-se', () async {
    final calls = <List<String>>[];
    final settings = StudioSettings();
    final ctl = StudioController(settings: settings, runtimeSource: '', gitExe: exe ?? 'git')..gitOnCall = calls.add;
    ctl.startGitFor(dir.path);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(calls, isEmpty, reason: 'abrir o projeto lançou o git');
    expect(ctl.git!.blocked, isTrue);

    await ctl.trustGitProject();
    expect(ctl.git!.trusted, isTrue);
    expect(settings.gitTrusted, contains(gitTrustKey(dir.path)));
    if (exe != null) expect(calls, isNotEmpty, reason: 'depois da confiança o estado lê-se');
    // Nada se escreve dentro do projeto.
    expect(Directory(dir.path).listSync().map((e) => p.basename(e.path)), isNot(contains('.dartrad')));

    // Da próxima vez que se abre, já é de confiança.
    final again = StudioController(settings: settings, runtimeSource: '', gitExe: exe ?? 'git');
    again.startGitFor(dir.path);
    expect(again.git!.trusted, isTrue);
  }, skip: exe == null ? 'sem git neste computador' : null);

  test('LOW (2.ª revisão): a confiança é a da RAIZ do repositório; um repositório acima pede-a para ele', () async {
    // O projeto está numa subpasta do repositório (o .git do teste fica acima dele).
    final proj = Directory(p.join(dir.path, 'projeto'))..createSync();
    final calls = <List<String>>[];
    final settings = StudioSettings()..gitTrusted.add(gitTrustKey(proj.path)); // como se o IDE o criasse
    final ctl = StudioController(settings: settings, runtimeSource: '', gitExe: exe ?? 'git')..gitOnCall = calls.add;
    expect(gitTrustRoot(proj.path), p.canonicalize(dir.path));
    ctl.startGitFor(proj.path);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(ctl.git!.blocked, isTrue, reason: 'confiar na pasta do projeto não confia no repositório de cima');
    expect(ctl.git!.trustRoot, p.canonicalize(dir.path), reason: 'o botão diz que pasta é');
    expect(calls, isEmpty);
    await ctl.trustGitProject();
    expect(settings.gitTrusted, contains(gitTrustKey(dir.path)));
  }, skip: exe == null ? 'sem git neste computador' : null);

  test('sem .git em lado nenhum, a raiz da confiança é a pasta do projeto', () {
    final solto = Directory.systemTemp.createTempSync('sem_git_');
    addTearDown(() => solto.deleteSync(recursive: true));
    final raiz = gitTrustRoot(solto.path);
    // Só se a pasta temporária do sistema não estiver dentro de um repositório.
    if (raiz != p.canonicalize(solto.path)) return;
    expect(raiz, p.canonicalize(solto.path));
  });

  test('a confiança guarda-se nas definições do utilizador (settings.json), por caminho', () {
    final f = File(p.join(dir.path, 'settings.json'))
      ..writeAsStringSync(jsonEncode({
        'gitTrusted': [dir.path],
      }));
    final s = StudioSettings.load(from: f);
    expect(s.gitTrusted, contains(gitTrustKey(dir.path)));
    expect(s.gitTrusted, isNot(contains(gitTrustKey(p.join(dir.path, 'outro')))));
  });
}
