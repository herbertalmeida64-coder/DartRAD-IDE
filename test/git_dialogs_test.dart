// m5-ide-1-2-4: os diálogos do Git no IDE (lib/ui/git_dialogs.dart), num repositório temporário.
// Condição 6: gerados e segredos desmarcados, e marcar um segredo pede confirmação; condição 7:
// iniciar só a pedido, sem commit, com o .gitignore aceite ou recusado.
import 'dart:io';

import 'package:dartrad_studio/core/git_local.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ide/git_state.dart';
import 'package:dartrad_studio/ui/git_dialogs.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  final exe = findGit();

  Future<(StudioController, Directory)> setup(WidgetTester t, {bool repo = true}) async {
    final dir = Directory.systemTemp.createTempSync('git_dialogs_');
    addTearDown(() {
      try {
        dir.deleteSync(recursive: true);
      } on FileSystemException {
        // o Windows pode ainda segurar um ficheiro
      }
    });
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', gitExe: exe);
    ctl.git = GitState(exe: exe, projectDir: dir.path, trusted: true);
    await t.runAsync(() async {
      if (repo) {
        await ctl.git!.init(withGitignore: false);
        await Process.run(exe!, ['-C', dir.path, 'config', 'user.name', 'Teste']);
        await Process.run(exe, ['-C', dir.path, 'config', 'user.email', 'teste@localhost']);
      }
    });
    return (ctl, dir);
  }

  Future<void> open(WidgetTester t, void Function(BuildContext c) action) async {
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: ideTheme(),
        home: Builder(
          builder: (c) => TextButton(onPressed: () => action(c), child: const Text('abrir')),
        ),
      ),
    );
    await t.tap(find.text('abrir'));
  }

  testWidgets('Commit…: gerados e segredos desmarcados; marcar um segredo pede confirmação', (t) async {
    final (ctl, dir) = await setup(t);
    for (final f in ['lib/a.dart', 'lib/forms/form1.g.dart', '.env']) {
      File(p.join(dir.path, f))
        ..createSync(recursive: true)
        ..writeAsStringSync('x\n');
    }
    await t.runAsync(() async {
      await open(t, (c) => showCommitDialog(c, ctl));
      for (var i = 0; i < 50 && find.byKey(const ValueKey('git-commit')).evaluate().isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await t.pump();
      }
    });
    bool checked(String path) => t.widget<CheckboxListTile>(find.byKey(ValueKey('git-item-$path'))).value ?? false;
    expect(checked('lib/a.dart'), isTrue);
    expect(checked('lib/forms/form1.g.dart'), isFalse);
    expect(checked('.env'), isFalse);
    await t.tap(find.byKey(const ValueKey('git-item-.env')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('git-secret-confirm')), findsOneWidget);
    await t.tap(find.text('Cancelar').last);
    await t.pumpAndSettle();
    expect(checked('.env'), isFalse, reason: 'cancelado, continua fora');
  }, skip: exe == null);

  testWidgets('Iniciar repositório: só a pedido, com o .gitignore recusado e sem commit', (t) async {
    final (ctl, dir) = await setup(t, repo: false);
    await t.runAsync(() async {
      await ctl.git!.refresh();
      await open(t, (c) => initRepository(c, ctl));
      for (var i = 0; i < 30 && find.byKey(const ValueKey('git-init')).evaluate().isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await t.pump();
      }
      expect(find.byKey(const ValueKey('git-init')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('git-init-ignore')));
      await t.pump();
      await t.tap(find.text('Iniciar'));
      for (var i = 0; i < 80 && !(ctl.git?.hasRepo ?? false); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await t.pump();
      }
    });
    expect(ctl.git!.hasRepo, isTrue);
    expect(File(p.join(dir.path, '.gitignore')).existsSync(), isFalse);
    expect(await t.runAsync(() => ctl.git!.history()), isEmpty);
  }, skip: exe == null);

  // ---- MEDIUM da revisão do Git

  Future<void> openCommit(WidgetTester t, StudioController ctl) async {
    await t.runAsync(() async {
      await open(t, (c) => showCommitDialog(c, ctl));
      for (var i = 0; i < 50 && find.byKey(const ValueKey('git-commit')).evaluate().isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await t.pump();
      }
    });
  }

  testWidgets('LOW: se a releitura do estado lançar depois de um commit falhado, o botão volta a ficar ligado', (t) async {
    final (ctl, dir) = await setup(t);
    File(p.join(dir.path, 'a.txt')).writeAsStringSync('x\n');
    ctl.git = _FailThenThrowGit(exe: exe, projectDir: dir.path);
    await t.runAsync(() => ctl.git!.refresh());
    await openCommit(t, ctl);
    await t.enterText(find.byKey(const ValueKey('git-message')), 'um');
    await t.runAsync(() async {
      await t.tap(find.byKey(const ValueKey('git-do-commit')));
      for (var i = 0; i < 20; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await t.pump();
      }
    });
    final button = t.widget<FilledButton>(find.byKey(const ValueKey('git-do-commit')));
    expect(button.onPressed, isNotNull);
  }, skip: exe == null);

  testWidgets('2.ª revisão HIGH: se o commit lançar, o botão volta a ficar ligado e diz o erro', (t) async {
    final (ctl, dir) = await setup(t);
    File(p.join(dir.path, 'a.txt')).writeAsStringSync('x\n');
    ctl.git = _ThrowingGit(exe: exe, projectDir: dir.path);
    await t.runAsync(() => ctl.git!.refresh());
    await openCommit(t, ctl);
    await t.enterText(find.byKey(const ValueKey('git-message')), 'um');
    await t.runAsync(() async {
      await t.tap(find.byKey(const ValueKey('git-do-commit')));
      for (var i = 0; i < 20; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await t.pump();
      }
    });
    final button = t.widget<FilledButton>(find.byKey(const ValueKey('git-do-commit')));
    expect(button.onPressed, isNotNull, reason: 'o botão ficou desligado depois da exceção');
    expect(ctl.messages.last.text, contains('não lançou'));
  }, skip: exe == null);

  testWidgets('MEDIUM 9: sem mensagem, o Commit diz porquê e não faz nada', (t) async {
    final (ctl, dir) = await setup(t);
    File(p.join(dir.path, 'a.txt')).writeAsStringSync('x\n');
    await openCommit(t, ctl);
    await t.tap(find.byKey(const ValueKey('git-do-commit')));
    await t.pump();
    expect(find.text('Escreve a mensagem do commit.'), findsOneWidget);
    expect(await t.runAsync(() => ctl.git!.history()), isEmpty);
  }, skip: exe == null);

  testWidgets('MEDIUM 9: dois cliques seguidos no Commit fazem um só commit (sem erro "nothing to commit")', (t) async {
    final (ctl, dir) = await setup(t);
    File(p.join(dir.path, 'a.txt')).writeAsStringSync('x\n');
    await openCommit(t, ctl);
    await t.enterText(find.byKey(const ValueKey('git-message')), 'um');
    await t.runAsync(() async {
      await t.tap(find.byKey(const ValueKey('git-do-commit')));
      await t.tap(find.byKey(const ValueKey('git-do-commit')), warnIfMissed: false);
      for (var i = 0; i < 80 && find.byKey(const ValueKey('git-commit')).evaluate().isNotEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await t.pump();
      }
    });
    expect(await t.runAsync(() => ctl.git!.history()), hasLength(1));
    expect(ctl.messages.where((m) => m.kind == MsgKind.error).map((m) => m.text), isEmpty);
  }, skip: exe == null);

  testWidgets('MEDIUM 12: um diff muito grande mostra-se cortado, com quantas linhas ficaram de fora', (t) async {
    final big = List.generate(diffTextMaxLines + 500, (i) => '+linha $i').join('\n');
    await t.pumpWidget(MaterialApp(theme: ideTheme(), home: Scaffold(body: SingleChildScrollView(child: DiffText(big)))));
    expect(find.textContaining('500 linha(s) a mais'), findsOneWidget);
  });
}

/// Um GitState cujo commit lança (o git que não arranca).
class _ThrowingGit extends GitState {
  _ThrowingGit({required super.exe, required super.projectDir}) : super(trusted: true);

  @override
  Future<GitResult> commit(List<String> relPaths, String message) async =>
      throw const ProcessException('git', [], 'o git não lançou');
}

/// Um GitState cujo commit falha (sem lançar) e cuja releitura do estado lança.
class _FailThenThrowGit extends GitState {
  _FailThenThrowGit({required super.exe, required super.projectDir}) : super(trusted: true);

  var _committed = false;

  @override
  Future<GitResult> commit(List<String> relPaths, String message) async {
    _committed = true;
    return const GitResult(false, 'falhou');
  }

  @override
  Future<void> refresh() async {
    if (_committed) throw const ProcessException('git', [], 'a releitura falhou');
    await super.refresh();
  }
}
