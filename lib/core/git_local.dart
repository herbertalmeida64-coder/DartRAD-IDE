// O GIT INTEGRADO (m5-ide-1-2-4, fatia 1): estado, diff, commit local, histórico e iniciar, pelo
// git.exe que o setup instala (MinGit) ou pelo do sistema. Sem rede, nunca.
// Regras do Líder (todas aqui, num só sítio):
//  - um só lançador ([GitRepo._run]) e uma lista de comandos permitidos ([gitAllowedCommands]):
//    status, diff, add de caminhos explícitos, commit -F, log, init e rev-parse; o resto recusa-se
//    antes de correr (push, pull, fetch, remote, reset, clean, restore, checkout, branch, config…);
//  - sempre uma lista de argumentos, sem shell, com "--" antes dos caminhos;
//  - ambiente limpo: sem pedir palavras-passe, sem editor e sem paginador;
//  - num repositório acima do projeto, só se juntam caminhos dentro da pasta do projeto;
//  - a identidade (user.name, user.email) nunca se escreve: se faltar, mostra-se o erro do git.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'lsp_cliente.dart' show killProcessTree, realPath;
import 'windows_tools.dart';

/// A chave de um projeto na lista dos de confiança (o caminho canónico: no Windows, sem distinguir
/// maiúsculas).
String gitTrustKey(String dir) => p.canonicalize(dir);

/// A pasta cuja confiança conta para o Git de [dir]: a raiz do repositório que o git vai usar (a
/// primeira pasta, de [dir] para cima, com um `.git`, pasta ou ficheiro), ou [dir] se não houver.
/// Lê só o disco: não corre o git (que num projeto sem confiança nunca corre).
String gitTrustRoot(String dir) {
  // Pelo caminho real (uma junção para o projeto dá a mesma chave).
  final real = realPath(dir);
  var d = real;
  while (true) {
    if (FileSystemEntity.typeSync(p.join(d, '.git'), followLinks: false) != FileSystemEntityType.notFound) return d;
    final up = p.dirname(d);
    if (up == d) return real;
    d = up;
  }
}

/// Se um projeto acabado de criar em [dir] fica logo de confiança: só se o repositório que o git vai
/// usar for o dele (ou nenhum). Compara pelo caminho real: com os Documentos redirecionados para o
/// OneDrive (uma junção no caminho), o mesmo projeto tem dois caminhos.
bool createdProjectOwnsTrust(String dir) => p.equals(gitTrustRoot(dir), realPath(dir));

/// Os únicos comandos do git que o IDE corre.
const gitAllowedCommands = {'status', 'diff', 'add', 'commit', 'log', 'init', 'rev-parse'};

/// A forma de um hash do log (o Histórico só aceita isto: nunca texto escrito pelo utilizador).
final gitHashPattern = RegExp(r'^[0-9a-f]{7,40}$');

/// A árvore vazia do git (o "pai" do primeiro commit no diff do Histórico).
const gitEmptyTree = '4b825dc642cb6eb9a060e54bf8d69288fbee4904';

/// O .gitignore que o IDE propõe ao Iniciar o repositório (o utilizador aceita, muda ou recusa).
const proposedGitignore = '''# Proposto pelo DartRAD IDE ao iniciar o repositório.
build/
.dart_tool/
.idea/
*.iml
windows/flutter/ephemeral/
.dartrad/
''';

/// Quanto se espera por um comando do git (o estado de um repositório grande não pode prender o IDE).
const gitTimeout = Duration(seconds: 15);

/// A versão mínima do git que o IDE usa. A camada 2 anula a configuração do repositório pelo
/// GIT_CONFIG_COUNT (2.31) e recusa os repositórios bare implícitos (safe.bareRepository, 2.38): um git
/// mais antigo ignorava-os em silêncio e a proteção desaparecia sem aviso.
const gitMinVersion = (2, 38);

/// A versão de `git --version` ("git version 2.56.1.windows.1" → (2, 56)); null se não se perceber.
(int, int)? parseGitVersion(String text) {
  final m = RegExp(r'git version (\d+)\.(\d+)').firstMatch(text);
  return m == null ? null : (int.parse(m[1]!), int.parse(m[2]!));
}

/// Se [v] chega ao [gitMinVersion].
bool gitVersionOk((int, int)? v) =>
    v != null && (v.$1 > gitMinVersion.$1 || (v.$1 == gitMinVersion.$1 && v.$2 >= gitMinVersion.$2));

/// A versão do git [exe] (corre `git --version` fora de qualquer repositório, com o ambiente limpo).
(int, int)? gitVersionOf(String exe) {
  try {
    if (!gitCandidateOk(exe)) return null;
    final r = runProcessSync(
      exe,
      const ['--version'],
      workingDirectory: Directory.systemTemp.path,
      environment: gitProcessEnvironment(Platform.environment, gitEnvironment()),
      includeParentEnvironment: false,
    );
    return r.exitCode == 0 ? parseGitVersion('${r.stdout}') : null;
  } on Object {
    return null;
  }
}

/// Se [exe] pode ser um git a executar: um caminho absoluto para um `git.exe` (nunca um .bat ou .cmd,
/// que corriam pela shell), que não esteja na própria pasta atual (o `where` procura primeiro lá: um git.bat num projeto
/// de fora corria ao arrancar o IDE, fora da confiança).
/// O git portátil do setup é sempre aceite pelo caminho conhecido ([gitBundledPath] de [ideDir]).
bool gitCandidateOk(String exe, {String? ideDir}) {
  if (!p.isAbsolute(exe)) return false;
  final name = p.basename(exe).toLowerCase();
  if (name != (Platform.isWindows ? 'git.exe' : 'git')) return false;
  if (p.equals(p.canonicalize(exe), p.canonicalize(gitBundledPath(ideDir: ideDir)))) return true;
  final here = p.canonicalize(Directory.current.path);
  final at = p.canonicalize(exe);
  // Só a própria pasta atual (o where não desce a subpastas): o git portátil do setup, em
  // <pasta do IDE>\git\cmd, fica aceite quando a pasta atual é a do IDE.
  return !p.equals(p.dirname(at), here);
}

/// Onde o setup põe o git portátil: `<pasta do IDE>\git\cmd\git.exe`.
String gitBundledPath({String? ideDir}) =>
    p.join(ideDir ?? p.dirname(Platform.resolvedExecutable), 'git', 'cmd', Platform.isWindows ? 'git.exe' : 'git');

/// Os git a experimentar, por ordem: o portátil que o setup instala ao lado do IDE
/// (`<pasta>\git\cmd\git.exe`) e depois os do PATH.
List<String> gitCandidates({String? ideDir}) {
  final bundled = gitBundledPath(ideDir: ideDir);
  final out = <String>[if (File(bundled).existsSync()) bundled];
  // Só nas pastas absolutas do PATH, nunca na pasta atual (sem o where, que começava por ela).
  for (final f in findAllInPath(Platform.isWindows ? 'git.exe' : 'git')) {
    if (gitCandidateOk(f, ideDir: ideDir) && !out.contains(f)) out.add(f);
  }
  return out;
}

/// O git que o IDE usa: o primeiro de [candidates] com a versão mínima. Sem nenhum que sirva, `exe`
/// é null e `reason` diz porquê: vazio se não há git nenhum; senão, os encontrados e as versões
/// (o menu Git mostra-o, traduzido).
({String? exe, String? reason}) findGitChecked({
  List<String>? candidates,
  String? ideDir,
  (int, int)? Function(String exe) versionOf = gitVersionOf,
}) {
  final list = candidates ?? gitCandidates(ideDir: ideDir);
  if (list.isEmpty) return (exe: null, reason: '');
  final old = <String>[];
  for (final c in list) {
    if (!gitCandidateOk(c, ideDir: ideDir)) continue;
    final v = versionOf(c);
    if (gitVersionOk(v)) return (exe: c, reason: null);
    old.add(v == null ? '$c (versão desconhecida)' : '$c (${v.$1}.${v.$2})');
  }
  return (exe: null, reason: old.join(', '));
}

/// O git que o IDE usa (ver [findGitChecked]); null sem nenhum que sirva.
String? findGit({String? ideDir}) => findGitChecked(ideDir: ideDir).exe;

/// O ambiente de cada chamada: nada fica à espera de uma palavra-passe, de um editor ou de um
/// paginador, e as mensagens vêm em inglês (é o que se mostra e o que se reconhece).
Map<String, String> gitEnvironment() => const {
  'GIT_TERMINAL_PROMPT': '0',
  'GCM_INTERACTIVE': 'never',
  'GIT_ASKPASS': '',
  'SSH_ASKPASS': '',
  'GIT_PAGER': 'cat',
  'PAGER': 'cat',
  'GIT_EDITOR': 'true',
  'GIT_OPTIONAL_LOCKS': '0',
  'LC_ALL': 'C',
  'LANG': 'C',
};

/// O texto do git: UTF-8, mas um diff de um ficheiro noutra codificação não rebenta.
const gitText = Utf8Codec(allowMalformed: true);

/// Uma pasta vazia para os hooks, criada neste arranque (nunca uma pasta fixa do %TEMP%, onde outro
/// programa podia pôr hooks): os do repositório, que pode vir de fora, nunca correm.
final String _noHooks = () {
  try {
    return Directory.systemTemp.createTempSync('dartrad_git_sem_hooks_').path;
  } on FileSystemException {
    // sem pasta temporária: um caminho que não existe (o git não encontra hooks nenhuns)
    return p.join(Directory.systemTemp.path, 'dartrad_sem_hooks_${pid}_${DateTime.now().microsecondsSinceEpoch}');
  }
}();

/// As opções de cada chamada: a configuração do repositório não corre comandos (o fsmonitor, os
/// hooks, o diff externo, o paginador e o editor), nada vai à rede e os caminhos são literais.
List<String> gitSafeOptions() => [
  '--no-pager',
  '--literal-pathspecs',
  for (final kv in [
    'core.quotepath=false',
    'core.fsmonitor=false',
    'core.hooksPath=$_noHooks',
    'core.pager=cat',
    'core.editor=true',
    'core.sshCommand=',
    'diff.external=',
    'protocol.allow=never',
    // Um repositório bare numa pasta acima (sem .git que o IDE veja) não se usa.
    'safe.bareRepository=explicit',
    'credential.helper=',
    // O IDE não assina nem verifica nada: o gpg (ou ssh, x509) do repositório nunca corre.
    'commit.gpgSign=false',
    'tag.gpgSign=false',
    'log.showSignature=false',
    'gpg.program=',
    'gpg.openpgp.program=',
    'gpg.ssh.program=',
    'gpg.x509.program=',
  ]) ...['-c', kv],
];

/// Os nomes dos filtros (`filter.<nome>.clean/smudge/process`) definidos pela configuração do
/// repositório ou da linha de comandos, a partir da saída de `git config --show-scope --get-regexp`.
/// Os do utilizador (global e system, como o do LFS) ficam: esses são dele.
Set<String> repositoryFilterNames(String configOutput) {
  final names = <String>{};
  final key = RegExp(r'^filter\.(.+)\.(clean|smudge|process|required)$');
  for (final line in configOutput.split(RegExp(r'\r?\n'))) {
    final parts = line.split(RegExp(r'\s+'));
    if (parts.length < 2) continue;
    final scope = parts[0].toLowerCase();
    if (scope == 'global' || scope == 'system') continue;
    final m = key.firstMatch(parts[1]);
    if (m != null) names.add(m[1]!);
  }
  return names;
}

/// As variáveis que anulam os filtros [names] (nenhum comando, e o ficheiro passa como está), pelo
/// GIT_CONFIG_COUNT/KEY/VALUE e não por `-c`: um nome com "=" (`[filter "a=b"]`) partia o `-c` no
/// primeiro "=" e o filtro escapava; no ambiente a chave e o valor vão separados.
Map<String, String> filterNeutralizers(Iterable<String> names) {
  final pairs = <(String, String)>[
    for (final n in names) ...[
      ('filter.$n.clean', ''),
      ('filter.$n.smudge', ''),
      ('filter.$n.process', ''),
      ('filter.$n.required', 'false'),
    ],
  ];
  if (pairs.isEmpty) return const {};
  return {
    'GIT_CONFIG_COUNT': '${pairs.length}',
    for (var i = 0; i < pairs.length; i++) ...{
      'GIT_CONFIG_KEY_$i': pairs[i].$1,
      'GIT_CONFIG_VALUE_$i': pairs[i].$2,
    },
  };
}

/// O ambiente do processo: o do IDE sem as variáveis do git (um GIT_DIR ou GIT_INDEX_FILE que venha
/// de um terminal mandava o commit para outro repositório), mais as nossas.
Map<String, String> gitProcessEnvironment(Map<String, String> parent, Map<String, String> ours) => {
  for (final e in parent.entries)
    if (!e.key.toUpperCase().startsWith('GIT_')) e.key: e.value,
  ...ours,
};

/// Porque é que `git <command> <args>` não se corre, ou null se pode correr.
String? gitCommandProblem(String command, List<String> args) {
  if (!gitAllowedCommands.contains(command)) return 'comando do git não permitido: $command';
  final sep = args.indexOf('--');
  final paths = sep < 0 ? const <String>[] : args.sublist(sep + 1);
  final options = sep < 0 ? args : args.sublist(0, sep);
  switch (command) {
    case 'add':
      if (sep < 0 || options.isNotEmpty) return 'o add só leva caminhos explícitos depois de "--"';
      if (paths.isEmpty) return 'o add sem caminhos';
      for (final x in paths) {
        if (x == '.' || x.isEmpty || x.contains('*') || x.contains('?') || x.startsWith(':')) {
          return 'o add não leva "$x": só caminhos de ficheiros';
        }
      }
    case 'commit':
      if (!options.contains('-F')) return 'o commit só com a mensagem num ficheiro (-F)';
      const bad = {'-m', '--message', '--amend', '-a', '--all', '--allow-empty', '-C', '-c', '--fixup', '--squash'};
      for (final o in options) {
        if (bad.contains(o)) return 'o commit não leva $o';
      }
  }
  return null;
}

/// Se o caminho parece guardar segredos (vem desmarcado no Commit, com aviso ao marcar).
bool looksSecret(String path) {
  final n = p.basename(path.replaceAll(r'\', '/')).toLowerCase();
  if (n == '.env.example' || n == '.env.sample') return false;
  return n == '.env' ||
      n.startsWith('.env.') ||
      n == 'key.properties' ||
      n == 'credentials.json' ||
      n.startsWith('id_rsa') ||
      n.startsWith('id_ed25519') ||
      const ['.jks', '.keystore', '.pem', '.p12', '.pfx', '.key'].any(n.endsWith);
}

/// Um ficheiro no estado do git (caminho relativo à raiz do repositório, com /).
class GitEntry {
  const GitEntry(this.path, this.index, this.worktree, {this.origPath, this.conflict = false});
  final String path;

  /// O estado no que está preparado (X) e na pasta (Y): `.` sem mudança, M, A, D, R, C, `?`.
  final String index, worktree;

  /// O nome antigo, nos mudados de nome.
  final String? origPath;
  final bool conflict;

  bool get untracked => index == '?';

  /// A letra a mostrar na árvore: a da pasta, ou a do preparado.
  String get mark => untracked ? '?' : (worktree != '.' ? worktree : index);
}

/// O estado do repositório: o ramo e os ficheiros mudados.
class GitStatus {
  const GitStatus(this.branch, this.entries);

  /// O ramo (null se estiver destacado).
  final String? branch;
  final List<GitEntry> entries;
}

/// Lê a saída de `git status --porcelain=v2 -z --branch`. Os cabeçalhos que não se conhecem
/// ignoram-se, como pede o manual do git; os ignorados (`!`) não entram.
GitStatus parsePorcelainV2(String z) {
  final parts = z.split('\x00');
  String? branch;
  final out = <GitEntry>[];
  for (var i = 0; i < parts.length; i++) {
    final line = parts[i];
    if (line.isEmpty) continue;
    if (line.startsWith('# ')) {
      if (line.startsWith('# branch.head ')) {
        final h = line.substring('# branch.head '.length);
        branch = h == '(detached)' ? null : h;
      }
      continue;
    }
    String rest(int fields) {
      // O caminho é o que vem depois de [fields] campos separados por espaço (pode ter espaços).
      var at = 0;
      for (var f = 0; f < fields; f++) {
        at = line.indexOf(' ', at) + 1;
        if (at == 0) return '';
      }
      return line.substring(at);
    }

    switch (line[0]) {
      case '1':
        out.add(GitEntry(rest(8), line[2], line[3]));
      case '2':
        final orig = i + 1 < parts.length ? parts[++i] : null;
        out.add(GitEntry(rest(9), line[2], line[3], origPath: orig));
      case 'u':
        out.add(GitEntry(rest(10), line[2], line[3], conflict: true));
      case '?':
        out.add(GitEntry(line.substring(2), '?', '?'));
    }
  }
  return GitStatus(branch, out);
}

/// O resultado de um commit (ou de outro comando que se mostra ao utilizador).
class GitResult {
  const GitResult(this.ok, this.output, [this.args = const []]);
  final bool ok;

  /// A saída do git, tal como veio (para as Mensagens). Numa recusa do IDE é o texto em português
  /// com marcas {0}…, e os valores vêm em [args]: o ecrã passa-o por trf.
  final String output;

  /// Os valores das marcas de [output] (vazio na saída do git).
  final List<Object?> args;

  /// O git recusou por faltar o nome ou o email (o IDE explica como os pôr; não os escreve).
  bool get identityMissing =>
      output.contains('Please tell me who you are') ||
      output.contains('Author identity unknown') ||
      output.contains('empty ident') ||
      output.contains('unable to auto-detect email address');
}

/// Um commit do histórico.
class GitCommit {
  const GitCommit(this.hash, this.author, this.date, this.subject);
  final String hash, author, date, subject;
}

/// O repositório do projeto em [dir] (a pasta do projeto, que pode estar abaixo da raiz do git).
class GitRepo {
  GitRepo(
    this.exe,
    this.dir, {
    this.onCall,
    this.extraEnv = const {},
    this.timeout = gitTimeout,
    this.killTree = killProcessTree,
  });

  /// Mata um processo e os filhos (no prazo).
  final Future<void> Function(int pid) killTree;

  /// O prazo de cada chamada (os testes encurtam-no).
  final Duration timeout;

  final String exe;
  final String dir;

  /// Cada chamada que o IDE faz (comando e argumentos), para o teste que as verifica todas.
  final void Function(List<String> call)? onCall;

  /// Variáveis a juntar ao ambiente (só para os testes).
  final Map<String, String> extraEnv;

  /// O ÚNICO sítio que lança o git. Uma chamada recusada pelas regras devolve null (nunca lança).
  /// Antes de cada uma lê os filtros do repositório (ler a configuração não corre nada) e anula-os.
  Future<ProcessResult?> _run(String command, List<String> args) async {
    if (gitCommandProblem(command, args) != null) return null;
    onCall?.call([command, ...args]);
    final filters = await _launch(const [
      'config',
      '--show-scope',
      '--get-regexp',
      r'^filter\..*\.(clean|smudge|process|required)$',
    ]);
    if (filters == null) return null;
    return _launch([command, ...args], env: filterNeutralizers(repositoryFilterNames('${filters.stdout}')));
  }

  Future<ProcessResult?> _launch(List<String> tail, {Map<String, String> env = const {}}) async {
    final started = DateTime.now();
    final Process proc;
    try {
      proc = await startProcess(
        exe,
        ['-C', dir, ...gitSafeOptions(), ...tail],
        environment: gitProcessEnvironment(Platform.environment, {...gitEnvironment(), ...extraEnv, ...env}),
        includeParentEnvironment: false,
      );
    } on ProcessException {
      return null;
    }
    final out = proc.stdout.transform(gitText.decoder).join();
    final err = proc.stderr.transform(gitText.decoder).join();
    unawaited(proc.stdin.close().catchError((Object _) {}));
    try {
      final code = await proc.exitCode.timeout(timeout);
      return ProcessResult(proc.pid, code, await out, await err);
    } on TimeoutException {
      // Passou o prazo: mata-se a árvore toda (no Windows o git.exe do cmd é só um lançador; o
      // verdadeiro, filho dele, é o que segura o index.lock).
      await killTree(proc.pid);
      proc.kill(ProcessSignal.sigkill);
      _dropOwnLock(started);
      unawaited(out.then((_) {}, onError: (Object _) {}));
      unawaited(err.then((_) {}, onError: (Object _) {}));
      return null;
    }
  }

  /// Um git morto à força não apaga o `index.lock` que criou: apaga-se aqui, mas só se for desta
  /// chamada (criado depois de ela arrancar); um lock mais velho é de outro programa e fica.
  void _dropOwnLock(DateTime started) {
    // O primeiro .git de baixo para cima é o deste repositório. Se for um ficheiro (worktree ou
    // submódulo), o lock está noutro sítio: não se toca em nada (nunca no de um repositório acima).
    final root = gitTrustRoot(dir);
    final git = p.join(root, '.git');
    if (!FileSystemEntity.isDirectorySync(git)) return;
    final lock = File(p.join(git, 'index.lock'));
    try {
      // Só um lock que apareceu depois de esta chamada arrancar (sem margem: um de outro git que
      // arrancou antes fica).
      if (lock.existsSync() && lock.lastModifiedSync().isAfter(started)) lock.deleteSync();
    } on FileSystemException {
      // fica; o git dirá que está preso
    }
  }

  /// Cria um repositório na pasta do projeto (só a pedido; sem commit nenhum).
  Future<bool> init() async => (await _run('init', const []))?.exitCode == 0;

  /// A raiz do repositório (que pode estar acima da pasta do projeto), ou null se não houver git.
  Future<String?> root() async {
    final r = await _run('rev-parse', const ['--show-toplevel']);
    if (r == null || r.exitCode != 0) return null;
    final s = '${r.stdout}'.trim();
    return s.isEmpty ? null : p.normalize(s);
  }

  /// O estado (null se não houver repositório ou se passar o prazo).
  Future<GitStatus?> status() async {
    final r = await _run('status', const ['--porcelain=v2', '-z', '--branch', '--untracked-files=all']);
    if (r == null || r.exitCode != 0) return null;
    return parsePorcelainV2('${r.stdout}');
  }

  /// Separa [entries] (caminhos relativos à raiz [root]) nas de dentro da pasta do projeto e nas de
  /// fora (só se mostram, nunca entram no commit).
  (List<GitEntry>, List<GitEntry>) splitByProject(List<GitEntry> entries, String? root) {
    if (root == null) return (entries, const []);
    final rel = p.relative(p.canonicalize(dir), from: p.canonicalize(root)).replaceAll(r'\', '/');
    if (rel == '.') return (entries, const []);
    final inside = <GitEntry>[], outside = <GitEntry>[];
    for (final e in entries) {
      (e.path.startsWith('$rel/') ? inside : outside).add(e);
    }
    return (inside, outside);
  }

  /// O diff de [path] (relativo à pasta do projeto), sem cores; [staged]: o que está preparado.
  Future<String> diff(String path, {bool staged = false}) async {
    final r = await _run('diff', ['--no-color', '--no-ext-diff', '--no-textconv', if (staged) '--cached', '--', path]);
    return r == null ? '' : '${r.stdout}';
  }

  /// Faz commit só de [paths] (relativos à pasta do projeto) com [message]. Recusa caminhos fora
  /// da pasta do projeto. A mensagem vai por ficheiro (-F), nunca pela linha de comandos.
  /// [renamedFrom]: os nomes antigos dos ficheiros com o nome mudado (já preparados pelo git): entram no
  /// commit, mas não no add (já não existem), para o commit não ficar a meio.
  Future<GitResult> commit(List<String> paths, String message, {List<String> renamedFrom = const []}) async {
    if (paths.isEmpty) return const GitResult(false, 'Nada escolhido para o commit.');
    final base = p.canonicalize(dir);
    for (final x in [...paths, ...renamedFrom]) {
      if (x.isEmpty) return const GitResult(false, 'Recusado: um caminho vazio.');
      final full = p.canonicalize(p.join(dir, x));
      if (!p.isWithin(base, full)) return GitResult(false, 'Recusado: "{0}" está fora da pasta do projeto.', [x]);
    }
    // As regras do add só para o que vai ao add (os nomes antigos não vão; o --literal-pathspecs tira-lhes
    // a magia no commit).
    final problem = gitCommandProblem('add', ['--', ...paths]);
    if (problem != null) return GitResult(false, 'Recusado: {0}.', [problem]);
    final tmp = Directory.systemTemp.createTempSync('dartrad_commit_');
    try {
      final msg = File(p.join(tmp.path, 'mensagem.txt'))..writeAsStringSync(message);
      final add = await _run('add', ['--', ...paths]);
      if (add == null || add.exitCode != 0) return GitResult(false, '${add?.stderr ?? ''}${add?.stdout ?? ''}');
      final c = await _run('commit', ['-F', msg.path, '--', ...paths, ...renamedFrom]);
      if (c == null) return const GitResult(false, 'O git não respondeu a tempo.');
      return GitResult(c.exitCode == 0, '${c.stdout}${c.stderr}'.trim());
    } finally {
      try {
        tmp.deleteSync(recursive: true);
      } on FileSystemException {
        // fica na pasta temporária do sistema
      }
    }
  }

  /// O diff de um commit do Histórico (decisão do Coordenador, 08/12: `git diff <hash>~1 <hash>`).
  /// [hash] só passa se tiver a forma de um hash do log (nunca texto do utilizador); o primeiro
  /// commit, sem pai, compara-se com a árvore vazia; [path], se houver, vai depois de "--".
  Future<String> commitDiff(String hash, {String? path}) async {
    if (!gitHashPattern.hasMatch(hash)) return ''; // não é um hash do log: nada a mostrar, sem exceção
    final parent = await _run('rev-parse', ['--verify', '--quiet', '$hash~1']);
    final base = parent != null && parent.exitCode == 0 ? '$hash~1' : gitEmptyTree;
    final r = await _run('diff', [
      '--no-color',
      '--no-ext-diff',
      '--no-textconv',
      base,
      hash,
      if (path != null) ...['--', path],
    ]);
    return r == null ? '' : '${r.stdout}';
  }

  /// Os últimos [count] commits (vazio num repositório sem commits).
  Future<List<GitCommit>> log({int count = 50}) async {
    final r = await _run('log', ['-n', '$count', '--date=short', '--format=%h%x1f%an%x1f%ad%x1f%s%x1e']);
    if (r == null || r.exitCode != 0) return const [];
    return [
      for (final rec in '${r.stdout}'.split('\x1e'))
        if (rec.trim().isNotEmpty)
          switch (rec.trim().split('\x1f')) {
            [final h, final a, final d, final s] => GitCommit(h, a, d, s),
            _ => GitCommit(rec.trim(), '', '', ''),
          },
    ];
  }
}
