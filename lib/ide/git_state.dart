// O GIT NO IDE (m5-ide-1-2-4, fatia 1, 2.ª parte): o estado do repositório do projeto aberto, as
// marcas da árvore, a lista do Commit, o histórico e o iniciar. O git corre sempre pelo núcleo
// (lib/core/git_local.dart), com a lista de comandos permitidos.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../core/git_local.dart';

/// Um ficheiro na lista do Commit (caminho relativo à pasta do projeto, com /).
class CommitItem {
  const CommitItem(this.path, this.mark, {required this.checked, this.secret = false, this.generated = false});
  final String path;
  final String mark;

  /// Se vem marcado (os gerados e os que parecem segredos vêm desmarcados).
  final bool checked;
  final bool secret;
  final bool generated;
}

/// O repositório do projeto aberto, visto pelo IDE.
class GitState extends ChangeNotifier {
  GitState({required this.exe, required this.projectDir, this.onCall, this.trusted = false});

  /// Se o utilizador confia neste projeto. Sem confiança o IDE não corre o git para nada (nem ao abrir):
  /// a configuração de um repositório que vem de fora pode pedir para correr programas.
  bool trusted;

  /// Há git, mas o projeto não é de confiança: o Git fica desligado, com o botão "Confio neste projeto".
  bool get blocked => exe != null && !trusted;

  /// A pasta em que o utilizador confia ao carregar no botão: a raiz do repositório que o git vai usar
  /// (pode estar acima do projeto), ou a pasta do projeto.
  String get trustRoot => gitTrustRoot(projectDir);

  /// O git.exe (null: o menu Git fica desligado).
  final String? exe;
  final String projectDir;
  final void Function(List<String> call)? onCall;

  GitRepo? get _repo => exe == null || !trusted ? null : GitRepo(exe!, projectDir, onCall: onCall);

  bool get available => exe != null;

  /// A raiz do repositório (null sem repositório).
  String? root;
  String? branch;

  /// Os ficheiros mudados dentro do projeto e quantos mudaram fora dele (repositório acima).
  List<GitEntry> inside = const [];
  int outsideCount = 0;

  /// Se o estado não chegou a tempo (repositório grande ou lento).
  bool unknown = false;

  bool get hasRepo => root != null;

  /// Se o repositório está numa pasta acima do projeto.
  bool get repoAbove => root != null && !p.equals(p.canonicalize(root!), p.canonicalize(projectDir));

  /// O caminho de [e] relativo à pasta do projeto.
  String _rel(GitEntry e) {
    final r = root;
    if (r == null) return e.path;
    final abs = p.join(r, e.path);
    return p.relative(abs, from: projectDir).replaceAll(r'\', '/');
  }

  /// Muda a cada refresh: uma resposta que chegue depois de outra mais nova não escreve por cima.
  var _generation = 0;

  /// As marcas da árvore (caminho relativo ao projeto → letra) e as pastas com mudanças, feitas uma vez
  /// por refresh (a árvore pergunta por cada nó, a cada desenho).
  Map<String, String> _marks = const {};
  Set<String> _dirs = const {};

  /// Lê outra vez a raiz e o estado. Com dois ao mesmo tempo, fica o mais recente.
  Future<void> refresh() async {
    final repo = _repo;
    if (repo == null) return;
    final gen = ++_generation;
    final r = await repo.root();
    if (gen != _generation) return;
    root = r;
    if (r == null) {
      inside = const [];
      outsideCount = 0;
      branch = null;
      unknown = false;
      _index();
      notifyListeners();
      return;
    }
    final st = await repo.status();
    if (gen != _generation) return;
    unknown = st == null;
    if (st != null) {
      final (ins, out) = repo.splitByProject(st.entries, r);
      inside = ins;
      outsideCount = out.length;
      branch = st.branch;
    }
    _index();
    notifyListeners();
  }

  void _index() {
    final marks = <String, String>{};
    final dirs = <String>{};
    void addDirs(String rel) {
      var d = p.posix.dirname(rel);
      while (d != '.' && d.isNotEmpty && !d.startsWith('..') && dirs.add(d)) {
        d = p.posix.dirname(d);
      }
    }

    final r = root;
    for (final e in inside) {
      final rel = _rel(e);
      marks[rel] = e.mark;
      addDirs(rel);
      // A pasta de onde saiu um ficheiro com o nome mudado também mudou.
      if (e.origPath != null && r != null) {
        addDirs(p.relative(p.join(r, e.origPath!), from: projectDir).replaceAll(r'\', '/'));
      }
    }
    _marks = marks;
    _dirs = dirs;
  }

  String _relOf(String absPath) => p.relative(absPath, from: projectDir).replaceAll(r'\', '/');

  /// A letra a mostrar na árvore para [absPath] (null sem mudanças).
  String? markOf(String absPath) => _marks[_relOf(absPath)];

  /// Se há mudanças dentro de [absDir] (uma pasta da árvore fica com um ponto).
  bool hasChangesIn(String absDir) => _dirs.contains(_relOf(absDir));

  /// A lista do Commit: os do projeto marcados, os gerados ([isGenerated], pelo caminho relativo) e
  /// os que parecem segredos desmarcados.
  List<CommitItem> commitItems({bool Function(String rel)? isGenerated}) => [
    for (final e in inside)
      () {
        final rel = _rel(e);
        final secret = looksSecret(rel);
        final gen = isGenerated?.call(rel) ?? false;
        return CommitItem(rel, e.mark, checked: !secret && !gen, secret: secret, generated: gen);
      }(),
  ];

  /// Faz commit de [relPaths] (relativos ao projeto) e lê o estado outra vez.
  Future<GitResult> commit(List<String> relPaths, String message) async {
    final repo = _repo;
    if (repo == null) return const GitResult(false, 'Sem git.');
    // Os ficheiros com o nome mudado levam também o nome antigo (senão o commit ficava a meio).
    final rootDir = root;
    // Só os nomes antigos dentro do projeto: um que veio de fora (repositório acima) fica fora do
    // commit, como os outros ficheiros de fora, e não recusa o commit todo.
    final from = <String>[
      for (final e in inside)
        if (e.origPath != null && rootDir != null && relPaths.contains(_rel(e)))
          // Dentro do projeto pelo isWithin (um p.relative para outra unidade do Windows dava um caminho
          // absoluto, que passava no teste do '..').
          if (p.join(rootDir, e.origPath!) case final abs when p.isWithin(projectDir, abs))
            p.relative(abs, from: projectDir).replaceAll(r'\', '/'),
    ];
    final r = await repo.commit(relPaths, message, renamedFrom: from);
    await refresh();
    return r;
  }

  /// Os últimos 50 commits.
  Future<List<GitCommit>> history() async => await _repo?.log() ?? const [];

  /// O diff de [absPath]: o que não está preparado e, se for só isso o que há, o preparado (git add).
  Future<String> fileDiff(String absPath) async {
    final repo = _repo;
    if (repo == null) return '';
    final rel = _relOf(absPath);
    final work = await repo.diff(rel);
    return work.isNotEmpty ? work : await repo.diff(rel, staged: true);
  }

  /// O diff de um commit do histórico ([hash] do log).
  Future<String> commitDiff(String hash) async => await _repo?.commitDiff(hash) ?? '';

  /// Iniciar um repositório na pasta do projeto (só a pedido; sem commit). Com [withGitignore],
  /// escreve o .gitignore proposto (se ainda não houver um).
  Future<bool> init({required bool withGitignore}) async {
    final repo = _repo;
    if (repo == null) return false;
    if (!await repo.init()) return false;
    if (withGitignore) {
      final f = File(p.join(projectDir, '.gitignore'));
      if (!f.existsSync()) f.writeAsStringSync(proposedGitignore);
    }
    await refresh();
    return true;
  }
}
