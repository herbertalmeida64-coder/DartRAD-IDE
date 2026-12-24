// O portão dos exemplos oficiais do flutter/packages (parecer da Segurança de 14/12/2026,
// quadro\seguranca-parecer-exemplos-oficiais.md, vaga 1): o `flutter test` dos 7 exemplos corre código
// de terceiros nesta máquina, por isso só corre nas condições do parecer:
//  1. só numa CÓPIA em pasta temporária (nunca na biblioteca\corpora), com APPDATA/LOCALAPPDATA/TEMP/TMP
//     próprios e o PUB_CACHE fixo antes; a cópia apaga-se no fim;
//  2. dependências fixas: UM pubspec.lock por exemplo em tool/banco/exemplos_locks/, com o SHA-256 em
//     locks.sha256; o portão recusa se o hash não bater e só faz `pub get --enforce-lockfile`;
//  3. depois do pub get e antes do primeiro teste, procura uma pasta hook/ (build hooks) nos pacotes
//     resolvidos; num pacote que não seja da equipa do Flutter, não corre;
//  4. os testes que tiram o bloqueio de rede (HttpOverrides.global = null) ficam de fora; não contam como
//     regressão;
//  5. só `flutter test` dos ficheiros de test/ do exemplo (nada de build_runner, mason, api nem tool/);
//  6. grep prévio: Process., dart:ffi e HttpClient( em lib/ e test/ do exemplo; com um, o exemplo fica de fora;
//  8. limite de tempo por processo (o runTool do banco mata a árvore) e os pids ficam no relatório.
// Só corre o que está na lista de confiança (tool/banco/confianca_execucao.txt, do Líder) E é um dos 7.
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import 'appdata_isolado.dart';

/// Os 7 exemplos de flutter/packages (commit 0726485): `packages/<nome>/example`.
const exemplosOficiais = [
  'animations',
  'cupertino_ui',
  'material_ui',
  'go_router',
  'two_dimensional_scrollables',
  'google_fonts',
  'vector_graphics',
];

/// Os pacotes do pub.dev da equipa do Flutter (flutter.dev) que podem ter hook/. Qualquer outro com hook/
/// faz o exemplo ficar de fora (a lista só cresce com o parecer da Segurança).
const equipaFlutterHospedados = {'vector_graphics', 'vector_graphics_codec', 'vector_graphics_compiler'};

/// Os pacotes com hook/ que a Segurança aceitou POR NOME+VERSÃO+HASH (parecer de 14/12): `nome-versão` → o sha256
/// do lock. O objective_c-9.6.4 (pacote da equipa do Dart): o hook/build.dart dele sai com `return` antes de
/// tocar em ficheiros ou Process quando o alvo não é iOS nem macOS; só em Apple chama o clang. Outra versão, outro
/// hash ou outro nome com hook/: recusado. Separado de [equipaFlutterHospedados], que não se alarga.
const hookAprovados = {'objective_c-9.6.4': 'c965d264fd4b0b4dd402dce9d049b70656bf98d3ca108b9bc55d2544ceadbe5e'};

/// Onde ficam os locks e o manifesto (relativo à raiz do repositório DartRAD).
const locksDirRel = 'tool/banco/exemplos_locks';
const locksManifestName = 'locks.sha256';

/// A pasta do exemplo [name] no repositório flutter/packages em [repoRoot].
String exampleDir(String repoRoot, String name) => p.normalize(p.join(repoRoot, 'packages', name, 'example'));

/// Se [src] é exatamente a pasta de um dos 7 exemplos (`…/packages/<nome>/example`).
bool isOfficialExampleDir(String src) {
  // (minúsculas: no Windows os nomes das pastas não distinguem maiúsculas, como no ramo dos corpora)
  final parts = [for (final x in p.split(p.normalize(p.absolute(src)))) x.toLowerCase()];
  return parts.length >= 3 &&
      parts.last == 'example' &&
      parts[parts.length - 3] == 'packages' &&
      exemplosOficiais.contains(parts[parts.length - 2]);
}

/// Se [src] é a pasta de um dos 7 exemplos ou está dentro dela.
bool insideOfficialExample(String src) {
  final parts = [for (final x in p.split(p.normalize(p.absolute(src)))) x.toLowerCase()];
  for (var i = 2; i < parts.length; i++) {
    if (parts[i] == 'example' && parts[i - 2] == 'packages' && exemplosOficiais.contains(parts[i - 1])) return true;
  }
  return false;
}

/// Se [src] é exatamente a pasta de um dos 7 exemplos e está na lista de confiança [trusted] (a lista do
/// Líder). Os corpora de terceiros continuam fechados em [trustedForExecution]: este é o único caminho.
bool exampleTrusted(String src, List<String> trusted) {
  final s = p.normalize(p.absolute(src));
  return isOfficialExampleDir(s) && trusted.any((t) => p.equals(s, t));
}

/// Onde se pode pôr a cópia a correr: o TEMP/TMP próprio de [env] e, quando o processo se relançou isolado
/// (o TEMP dele é `<TEMP de quem o lançou>/dartrad_appdata_X/Temp`, appdata_isolado.dart), o TEMP de quem o lançou,
/// onde o fidelidade põe a pasta de saída; mas só se esse também for um TEMP isolado e não o partilhado do perfil.
List<String> ownTempRoots(Map<String, String> env) {
  final roots = <String>[];
  for (final k in ['TEMP', 'TMP']) {
    final v = env[k];
    if (v == null || v.isEmpty) continue;
    roots.add(v);
    final folder = p.dirname(p.normalize(v));
    // (só num processo mesmo relançado por relaunchIsolated: tem o marcador; o TEMP de fora sobe só nesse caso)
    if (env[isolatedMarker] == '1' &&
        p.basename(p.normalize(v)).toLowerCase() == 'temp' && p.basename(folder).startsWith('dartrad_appdata_')) {
      final outer = p.dirname(folder);
      if (tempViolation({...env, 'TEMP': outer, 'TMP': outer}) == null) roots.add(outer);
    }
  }
  return roots;
}

/// A execução de um exemplo oficial no portão (a segunda porta, decisão do Líder): a razão de recusar, ou null
/// só quando as QUATRO condições são verdade: 1) a flag explícita --execucao-oficial ([flag]); 2) [exampleTrusted]
/// (a mesma lista, um dos 7); 3) o prelúdio acabou bem ([preludeOk]: lock com SHA, git e hooks conferidos);
/// 4) a cópia onde se corre ([dest]) está dentro do TEMP/TMP próprio desta corrida ([env]).
String? officialExecRefusal({
  required bool flag,
  required String src,
  required List<String> trusted,
  required bool preludeOk,
  required String dest,
  required Map<String, String> env,
}) {
  if (!flag) return 'sem --execucao-oficial';
  if (!exampleTrusted(src, trusted)) return 'fora da lista de confiança (confianca_execucao.txt)';
  if (!preludeOk) return 'o prelúdio não acabou bem';
  final own = ownTempRoots(env);
  if (own.isEmpty || !own.any((t) => p.isWithin(p.normalize(p.absolute(t)), p.normalize(p.absolute(dest))))) {
    return 'a cópia a correr não está dentro do TEMP próprio';
  }
  return null;
}

// ---- 2. os locks ----

Future<String> sha256Hex(List<int> bytes) async {
  final hash = await Sha256().hash(bytes);
  return hash.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

/// O SHA-256 de um lock com os fins de linha normalizados para LF: o git do Windows (autocrlf) pode gravá-lo com
/// CRLF e o hash do manifesto não pode depender disso.
Future<String> lockHash(String text) => sha256Hex(utf8.encode(text.replaceAll('\r\n', '\n')));

/// O manifesto `<sha256>  <ficheiro>` por linha, como o sha256sum.
Map<String, String> parseLockManifest(String text) {
  final out = <String, String>{};
  for (final line in const LineSplitter().convert(text)) {
    final m = RegExp(r'^([0-9a-f]{64})  (\S+)$').firstMatch(line.trim());
    if (m != null) out[m[2]!] = m[1]!;
  }
  return out;
}

String formatLockManifest(Map<String, String> hashes) =>
    '${(hashes.entries.toList()..sort((a, b) => a.key.compareTo(b.key))).map((e) => '${e.value}  ${e.key}').join('\n')}\n';

String lockFileName(String name) => '$name.pubspec.lock';

/// null quando o lock de [name] em [locksDir] existe, está no manifesto e o hash bate; senão a razão.
Future<String?> lockProblem(String locksDir, String name) async {
  final file = File(p.join(locksDir, lockFileName(name)));
  final manifest = File(p.join(locksDir, locksManifestName));
  if (!manifest.existsSync()) return 'sem $locksManifestName em $locksDir';
  if (!file.existsSync()) return 'sem o lock ${lockFileName(name)}';
  final want = parseLockManifest(manifest.readAsStringSync())[lockFileName(name)];
  if (want == null) return '${lockFileName(name)} não está no $locksManifestName';
  final got = await lockHash(file.readAsStringSync());
  return got == want ? null : 'o hash de ${lockFileName(name)} não bate (manifesto $want, ficheiro $got)';
}

/// Os pacotes de um pubspec.lock: nome, versão, origem e o servidor (hosted).
List<({String name, String version, String source, String? url, String? sha256})> lockPackages(String lockText) {
  final doc = loadYaml(lockText);
  final pkgs = doc is Map ? doc['packages'] : null;
  if (pkgs is! Map) return const [];
  return [
    for (final e in pkgs.entries)
      if (e.value is Map)
        (
          name: '${e.key}',
          version: '${(e.value as Map)['version']}',
          source: '${(e.value as Map)['source']}',
          url: (e.value as Map)['description'] is Map ? '${((e.value as Map)['description'] as Map)['url']}' : null,
          sha256: (e.value as Map)['description'] is Map ? '${((e.value as Map)['description'] as Map)['sha256']}' : null,
        ),
  ];
}

/// O que no lock não se aceita: dependências git, ou hosted fora do pub.dev.
List<String> lockSourceProblems(String lockText) => [
  for (final pk in lockPackages(lockText))
    if (pk.source == 'git')
      '${pk.name}: dependência git'
    else if (pk.source == 'hosted' && Uri.tryParse(pk.url ?? '')?.host != 'pub.dev')
      '${pk.name}: servidor fora do pub.dev (${pk.url})',
];

// ---- 3. os build hooks ----

bool _hookApproved(String name, String version, String? sha256) {
  final want = hookAprovados['$name-$version'];
  return want != null && want == sha256;
}

/// Os pacotes hosted do [lockText] que têm uma pasta hook/ na cache do pub ([pubCache]) e não são da
/// equipa do Flutter. Os de path/sdk (o repositório flutter/packages e o SDK) são da equipa.
List<String> hookPackages(String pubCache, String lockText) => [
  for (final pk in lockPackages(lockText))
    if (pk.source == 'hosted' &&
        !equipaFlutterHospedados.contains(pk.name) &&
        !_hookApproved(pk.name, pk.version, pk.sha256) &&
        Directory(p.join(pubCache, 'hosted', 'pub.dev', '${pk.name}-${pk.version}', 'hook')).existsSync())
      '${pk.name}-${pk.version}',
];

// ---- 4 e 6. o que o exemplo faz ----

final _networkUnblock = RegExp(r'HttpOverrides\.global\s*=\s*null');
final _risky = <(String, RegExp)>[
  ('Process.', RegExp(r'\bProcess\s*\.')),
  ('dart:ffi', RegExp('dart:ffi')),
  ('HttpClient(', RegExp(r'\bHttpClient\s*\(')),
  // (rede fora do mock de um test() simples: o flutter test só bloqueia o HttpClient do dart:io)
  ('package:http/', RegExp('package:http/')),
  ('Socket', RegExp(r'\bSocket\b')),
  ('RawSocket', RegExp(r'\bRawSocket\b')),
  ('ServerSocket', RegExp(r'\bServerSocket\b')),
  ('WebSocket', RegExp(r'\bWebSocket\b')),
];

/// Mexer no HttpOverrides.global fora de um `_test.dart` (um auxiliar de test/ ou de lib/) podia desligar o
/// bloqueio de rede sem o [selectTests] o ver: recusa-se o exemplo.
final _httpOverridesGlobal = RegExp(r'\bHttpOverrides\.global\b');

/// O resíduo, dito: só se vigia o código do exemplo (e, em aviso, o dos irmãos de flutter/packages). O código dos
/// pacotes de terceiros do pub.dev, que o lock fixa mas ninguém lê, não se vigia.

Iterable<File> _dartFiles(String dir) => Directory(dir).existsSync()
    ? Directory(dir).listSync(recursive: true, followLinks: false).whereType<File>().where((f) => f.path.endsWith('.dart'))
    : const [];

/// As linhas `ficheiro:linha: o que` de [subs] (por omissão lib/ e test/) de [exampleDirectory] com Process.,
/// dart:ffi, HttpClient(, package:http/, Socket e parentes (as linhas de comentário não contam), e com
/// `HttpOverrides.global` em ficheiros que não sejam `_test.dart`. Vazio quando o exemplo pode correr.
List<String> riskyCode(String exampleDirectory, {List<String> subs = const ['lib', 'test']}) => [
  for (final sub in subs)
    for (final f in _dartFiles(p.join(exampleDirectory, sub)))
      for (final (i, line) in f.readAsLinesSync().indexed)
        if (!line.trimLeft().startsWith('//')) ...[
          for (final (label, re) in _risky)
            if (re.hasMatch(line)) '${p.relative(f.path, from: exampleDirectory).replaceAll(r'\', '/')}:${i + 1}: $label',
          if (!f.path.endsWith('_test.dart') && _httpOverridesGlobal.hasMatch(line))
            '${p.relative(f.path, from: exampleDirectory).replaceAll(r'\', '/')}:${i + 1}: HttpOverrides.global fora de um _test.dart',
        ],
];

/// Só aviso (não recusa): o mesmo grep ao lib/ das pastas irmãs de que o exemplo depende por `path:`
/// (flutter/packages, da equipa do Flutter), sem o próprio exemplo.
List<String> siblingWarnings(String repoRoot, String exampleDirectory) {
  final own = p.normalize(p.absolute(exampleDirectory));
  return [
    for (final d in pathDependencyDirs(repoRoot, exampleDirectory))
      if (d != own)
        for (final w in riskyCode(d, subs: const ['lib'])) '${p.relative(d, from: repoRoot).replaceAll(r'\', '/')}/$w',
  ];
}

/// Os ficheiros `_test.dart` de test/ (relativos, com `/`), sem os que desligam o bloqueio de rede
/// ([excluded] devolve-os) e por ordem.
({List<String> run, List<String> excluded}) selectTests(String exampleDirectory) {
  final run = <String>[], excluded = <String>[];
  for (final f in _dartFiles(p.join(exampleDirectory, 'test')).where((f) => f.path.endsWith('_test.dart'))) {
    final rel = p.relative(f.path, from: exampleDirectory).replaceAll(r'\', '/');
    (_networkUnblock.hasMatch(f.readAsStringSync()) ? excluded : run).add(rel);
  }
  return (run: run..sort(), excluded: excluded..sort());
}

// ---- a cópia em TEMP ----

/// As pastas de que o exemplo depende por `path:` (o fecho transitivo, com o próprio exemplo), todas
/// dentro de [repoRoot]; uma que saia de lá é um erro.
Set<String> pathDependencyDirs(String repoRoot, String exampleDirectory) {
  final root = p.normalize(p.absolute(repoRoot));
  final seen = <String>{};
  void visit(String dir) {
    final d = p.normalize(p.absolute(dir));
    if (!p.isWithin(root, d)) throw StateError('dependência path: fora do repositório: $d');
    if (!seen.add(d)) return;
    final pubspec = File(p.join(d, 'pubspec.yaml'));
    if (!pubspec.existsSync()) return;
    final doc = loadYaml(pubspec.readAsStringSync());
    if (doc is! Map) return;
    for (final key in const ['dependencies', 'dev_dependencies', 'dependency_overrides']) {
      final deps = doc[key];
      if (deps is! Map) continue;
      for (final dep in deps.values) {
        if (dep is Map && dep['path'] is String) visit(p.join(d, dep['path'] as String));
      }
    }
  }

  visit(exampleDirectory);
  return seen;
}

const _skipNames = {'.dart_tool', 'build', '.git', '.idea', 'pubspec_overrides.yaml'};

void _copyDir(Directory from, Directory to) {
  to.createSync(recursive: true);
  for (final e in from.listSync(followLinks: false)) {
    final name = p.basename(e.path);
    if (_skipNames.contains(name) || name == 'pubspec.lock') continue;
    if (e is Link) continue; // (nada de ligações: apontam para fora da cópia)
    if (e is Directory) {
      _copyDir(e, Directory(p.join(to.path, name)));
    } else if (e is File) {
      e.copySync(p.join(to.path, name));
    }
  }
}

/// Copia o exemplo e as pastas de que depende para [dest], com a mesma disposição relativa à raiz do
/// repositório (os `path:` relativos continuam a valer), sem .dart_tool, build, .git, pubspec.lock
/// nem pubspec_overrides.yaml. Devolve a pasta do exemplo na cópia.
String copyExample(String repoRoot, String exampleDirectory, String dest) {
  final root = p.normalize(p.absolute(repoRoot));
  final dirs = pathDependencyDirs(root, exampleDirectory).toList()..sort((a, b) => a.length.compareTo(b.length));
  for (final d in dirs) {
    _copyDir(Directory(d), Directory(p.join(dest, p.relative(d, from: root))));
  }
  return p.join(dest, p.relative(p.normalize(p.absolute(exampleDirectory)), from: root));
}

// ---- 8. a corrida ----

/// O que o portão faz correr: o runTool do banco (com limite de tempo e morte da árvore).
typedef RunTool =
    Future<ProcessResult> Function(
      String exe,
      List<String> args,
      String cwd,
      Duration limit, {
      Map<String, String>? environmentFrom,
    });

/// O que saiu de `flutter test --reporter json`: testes que passaram, falharam e foram saltados.
({int passed, int failed, int skipped, List<String> failures}) summarizeTestJson(String stdoutText) {
  final names = <int, String>{};
  var passed = 0, failed = 0, skipped = 0;
  final failures = <String>[];
  for (final line in const LineSplitter().convert(stdoutText)) {
    if (!line.startsWith('{')) continue;
    Object? ev;
    try {
      ev = jsonDecode(line);
    } on FormatException {
      continue;
    }
    if (ev is! Map) continue;
    if (ev['type'] == 'testStart') {
      final t = ev['test'] as Map;
      names[t['id'] as int] = '${t['name']}';
    } else if (ev['type'] == 'testDone' && ev['hidden'] != true) {
      final id = ev['testID'] as int;
      if (ev['skipped'] == true) {
        skipped++;
      } else if (ev['result'] == 'success') {
        passed++;
      } else {
        failed++;
        failures.add(names[id] ?? 'teste $id');
      }
    }
  }
  return (passed: passed, failed: failed, skipped: skipped, failures: failures);
}

/// O resultado de um exemplo: [status] é `correu`, `semTestes`, `recusado` ou `falhou` (a razão em [detail]).
class ExampleResult {
  ExampleResult(
    this.name,
    this.status,
    this.detail, {
    this.passed = 0,
    this.failed = 0,
    this.skipped = 0,
    this.excluded = const [],
    this.failures = const [],
    this.pids = const [],
    this.warnings = const [],
  });

  final String name, status, detail;
  final int passed, failed, skipped;
  final List<String> excluded, failures;
  final List<int> pids;

  /// Só avisos (o grep nos irmãos de flutter/packages): não recusam.
  final List<String> warnings;

  Map<String, Object?> toJson() => {
    'exemplo': name,
    'estado': status,
    'detalhe': detail,
    'passaram': passed,
    'falharam': failed,
    'saltados': skipped,
    'excluidosPorRede': excluded,
    'falhas': failures,
    'pids': pids,
    'avisos': warnings,
  };
}

/// O tamanho máximo de uma linha de comandos de um `flutter test` (o Windows corta a ~8191), e o que
/// o executável e as opções fixas já ocupam dela.
const maxCommandChars = 6000;
const commandBaseChars = 200;

/// Os ficheiros de teste [files] em lotes por ordem, cada um com os caminhos a caber no que sobra de
/// [maxChars] depois de [commandBaseChars]. Um ficheiro que sozinho não cabe vai num lote só (não se parte).
List<List<String>> batchTestFiles(List<String> files, {int maxChars = maxCommandChars}) {
  final budget = maxChars - commandBaseChars;
  final out = <List<String>>[];
  var used = 0;
  for (final f in files) {
    final size = f.length + 1;
    if (out.isEmpty || used + size > budget) {
      out.add([f]);
      used = size;
    } else {
      out.last.add(f);
      used += size;
    }
  }
  return out;
}

/// Quanto tempo se dá a um pub get e a uns testes.
const pubGetLimit = Duration(minutes: 6);
Duration testsLimit(int files) => Duration(minutes: 4, seconds: 30 * files);

String _tail(ProcessResult r) => '${r.stdout}\n${r.stderr}'
    .split('\n')
    .map((l) => l.trim())
    .where((l) => l.isNotEmpty)
    .toList()
    .reversed
    .take(4)
    .toList()
    .reversed
    .join(' | ');

/// Uma pasta nova no TEMP desta corrida ([env]['TEMP']), nunca no partilhado.
Directory _tempIn(Map<String, String> env, String prefix) {
  final base = env['TEMP'] ?? Directory.systemTemp.path;
  Directory(base).createSync(recursive: true);
  return Directory(base).createTempSync(prefix);
}

void _deleteTemp(Directory d) {
  try {
    d.deleteSync(recursive: true);
  } on FileSystemException {
    // (um processo ainda preso à pasta: não se esconde; fica para apagar à mão por este nome)
    stderr.writeln('AVISO: não apaguei ${d.path} (um processo ainda a usa); apaga-a à mão, por este nome exato.');
  }
}

/// O commit do repositório flutter/packages que a Segurança leu (o prefixo chega): o código dos exemplos e dos
/// pacotes irmãos (por `path:`) que o lock não protege.
const flutterPackagesCommit = '0726485';

/// Corre `git -C <repo> <args>` e devolve o código e a saída; é trocado nos testes.
typedef GitProbe = ({int code, String out}) Function(String repo, List<String> args);

({int code, String out}) realGit(String repo, List<String> args) {
  final r = Process.runSync('git', ['-C', repo, ...args], stdoutEncoding: utf8, stderrEncoding: utf8);
  return (code: r.exitCode, out: '${r.stdout}${r.stderr}');
}

/// A razão de o repositório [repo] (flutter/packages) não servir, ou null: tem de estar no commit
/// [flutterPackagesCommit] e sem alterações nem ficheiros novos (`git status --porcelain` vazio).
String? repoProblem(String repo, GitProbe git) {
  final head = git(repo, ['rev-parse', 'HEAD']);
  if (head.code != 0) return 'o git não leu o HEAD de $repo: ${head.out.trim()}';
  if (!head.out.trim().startsWith(flutterPackagesCommit)) {
    return 'o repositório flutter/packages está em ${head.out.trim()} e não no commit $flutterPackagesCommit';
  }
  final status = git(repo, ['status', '--porcelain']);
  if (status.code != 0) return 'o git não leu o estado de $repo: ${status.out.trim()}';
  if (status.out.trim().isNotEmpty) return 'o repositório flutter/packages tem alterações (git status não está vazio)';
  return null;
}

/// Tudo o que tem de ser verdade ANTES de o código de um exemplo correr (o parecer da Segurança): na lista de
/// confiança, pasta que existe, PUB_CACHE fixo, TEMP próprio, lock fixo com o hash do manifesto, sem dependências
/// git nem servidores fora do pub.dev, e sem código arriscado. Devolve o lock fixo ou a razão de recusar. É o
/// que o [runExample] e o modo fidelidade partilham.
Future<({String? lock, String? why})> examplePrelude({
  required String name,
  required String src,
  required List<String> trusted,
  required Map<String, String> env,
  required String dartradRoot,
  GitProbe git = realGit,
}) async {
  ({String? lock, String? why}) refuse(String why) => (lock: null, why: why);
  if (!exampleTrusted(src, trusted)) return refuse('fora da lista de confiança (confianca_execucao.txt)');
  if (!Directory(src).existsSync()) return refuse('a pasta $src não existe');
  final pubCache = env['PUB_CACHE'];
  if (pubCache == null || pubCache.isEmpty) return refuse('sem PUB_CACHE fixo no ambiente');
  if (tempViolation(env) != null) return refuse('o TEMP é o partilhado: corre com o TEMP/TMP próprios');
  // (o exemplo corre com `path:` para a árvore flutter/packages: código que o lock não protege)
  if (repoProblem(p.dirname(p.dirname(p.dirname(p.normalize(p.absolute(src))))), git) case final String why) {
    return refuse(why);
  }
  final locksDir = p.join(dartradRoot, locksDirRel);
  if (await lockProblem(locksDir, name) case final String why) return refuse(why);
  final lockText = File(p.join(locksDir, lockFileName(name))).readAsStringSync().replaceAll('\r\n', '\n');
  final lockBad = lockSourceProblems(lockText);
  if (lockBad.isNotEmpty) return refuse(lockBad.join('; '));
  final risk = riskyCode(src);
  if (risk.isNotEmpty) {
    return refuse('código com ${risk.take(5).join(', ')}${risk.length > 5 ? ' (+${risk.length - 5})' : ''}');
  }
  return (lock: lockText, why: null);
}

/// O que o pub get de um projeto CONVERTIDO (que acrescenta dependências) fez ao lock fixo [pinned]: o [actual]
/// tem de conter todos os pacotes do fixo com a mesma versão e o mesmo sha256 (podem vir mais). Vazio = bem.
List<String> lockExtendsPinned(String pinned, String actual) {
  try {
    final have = {for (final pk in lockPackages(actual)) pk.name: pk};
    final out = <String>[];
    for (final pk in lockPackages(pinned)) {
      final now = have[pk.name];
      if (now == null) {
        out.add('${pk.name}: falta no lock depois do pub get');
      } else if (now.version != pk.version) {
        out.add('${pk.name}: a versão mudou (${pk.version} → ${now.version})');
      } else if (now.sha256 != pk.sha256) {
        out.add('${pk.name}: o sha256 mudou');
      }
    }
    return out;
  } on YamlException {
    return const ['o lock depois do pub get não se lê'];
  }
}

/// Os pacotes que o [actual] acrescenta ao [pinned] (os da conversão) e que não têm no [dartradLock] (o
/// pubspec.lock do DartRAD) a mesma versão e o mesmo sha256, ou que ele nem tem. Os do SDK não se conferem.
List<String> lockExtrasProblems(String pinned, String actual, String dartradLock) {
  try {
    final fixed = {for (final pk in lockPackages(pinned)) pk.name};
    final ours = {for (final pk in lockPackages(dartradLock)) pk.name: pk};
    final out = <String>[];
    for (final pk in lockPackages(actual)) {
      if (fixed.contains(pk.name) || pk.source == 'sdk') continue;
      final mine = ours[pk.name];
      if (mine == null) {
        out.add('${pk.name}: o lock do DartRAD não o tem');
      } else if (mine.version != pk.version) {
        out.add('${pk.name}: a versão ${pk.version} não é a do DartRAD (${mine.version})');
      } else if (mine.sha256 != pk.sha256) {
        out.add('${pk.name}: o sha256 não é o do DartRAD');
      }
    }
    return out;
  } on YamlException {
    return const ['o lock do DartRAD não se lê'];
  }
}

/// A razão de recusar a execução depois do pub get de um projeto convertido, ou null: o lock [actual] não
/// guarda os pacotes de [pinned] como estavam ([lockExtendsPinned]) ou algum pacote do [actual] (os fixos e os
/// que a conversão acrescentou) tem um build hook que não é da equipa do Flutter nem aprovado ([hookPackages]).
String? pinnedLockViolation(String pubCache, String pinned, String actual, {String? dartradLock}) {
  final moved = lockExtendsPinned(pinned, actual);
  if (moved.isNotEmpty) return 'o pub get mexeu no lock fixo: ${moved.join('; ')}';
  if (dartradLock != null) {
    final extra = lockExtrasProblems(pinned, actual, dartradLock);
    if (extra.isNotEmpty) return 'pacotes acrescentados que o DartRAD não fixa: ${extra.join('; ')}';
  }
  final bad = lockSourceProblems(actual);
  if (bad.isNotEmpty) return 'o lock tem origens que não se aceitam: ${bad.join('; ')}';
  final hooks = hookPackages(pubCache, actual);
  return hooks.isEmpty ? null : 'build hook (hook/) em ${hooks.join(', ')}: não corre';
}

/// Corre o exemplo [name] do repositório [repoRoot] segundo o parecer; [dartradRoot] é a raiz do DartRAD
/// (onde estão os locks), [trusted] a lista de confiança, [env] o ambiente (já isolado: com o TEMP próprio e
/// o PUB_CACHE fixo) e [run] o executor. A cópia em TEMP apaga-se sempre no fim.
Future<ExampleResult> runExample({
  required String name,
  required String repoRoot,
  required String dartradRoot,
  required List<String> trusted,
  required Map<String, String> env,
  required String flutterExe,
  required RunTool run,
  GitProbe git = realGit,
}) async {
  final src = exampleDir(repoRoot, name);
  final pre = await examplePrelude(name: name, src: src, trusted: trusted, env: env, dartradRoot: dartradRoot, git: git);
  if (pre.why case final String why) return ExampleResult(name, 'recusado', why);
  final pubCache = env['PUB_CACHE']!;
  final lockText = pre.lock!;
  final warnings = siblingWarnings(repoRoot, src);
  final tests = selectTests(src);
  if (tests.run.isEmpty) {
    return ExampleResult(name, 'semTestes', 'sem ficheiros de teste a correr', excluded: tests.excluded, warnings: warnings);
  }

  final pids = <int>[];
  final tmp = _tempIn(env, 'dartrad_exemplo_${name}_');
  try {
    final copy = copyExample(repoRoot, src, tmp.path);
    File(p.join(copy, 'pubspec.lock')).writeAsStringSync(lockText);
    ExampleResult stop(String status, String why) =>
        ExampleResult(name, status, why, excluded: tests.excluded, pids: pids, warnings: warnings);
    final pg = await run(flutterExe, ['pub', 'get', '--enforce-lockfile'], copy, pubGetLimit, environmentFrom: env);
    pids.add(pg.pid);
    if (pg.exitCode != 0) return stop('falhou', 'pub get --enforce-lockfile falhou (código ${pg.exitCode}): ${_tail(pg)}');
    final after = await lockHash(File(p.join(copy, 'pubspec.lock')).readAsStringSync());
    if (after != await lockHash(lockText)) return stop('recusado', 'o pub get mexeu no lock');
    final hooks = hookPackages(pubCache, lockText);
    if (hooks.isNotEmpty) return stop('recusado', 'build hook (hook/) em ${hooks.join(', ')}: não corre');
    // (o Windows corta a linha de comandos a ~8191 caracteres: os ficheiros vão em lotes, um flutter test
    // por lote, com o limite de tempo de cada um e os pids de todos)
    var passed = 0, failed = 0, skipped = 0, badExit = 0;
    final failures = <String>[];
    var exitCode = 0;
    for (final batch in batchTestFiles(tests.run)) {
      final t = await run(
        flutterExe,
        ['test', '--no-pub', '--reporter', 'json', '--timeout', '90s', ...batch],
        copy,
        testsLimit(batch.length),
        environmentFrom: env,
      );
      pids.add(t.pid);
      final s = summarizeTestJson('${t.stdout}');
      passed += s.passed;
      failed += s.failed;
      skipped += s.skipped;
      failures.addAll(s.failures);
      if (t.exitCode != 0) {
        badExit++;
        exitCode = t.exitCode;
        if (s.passed + s.failed == 0) failures.add('nada correu: ${_tail(t)}');
        break; // o resultado já é «falhou»: os outros lotes só gastavam tempo
      }
    }
    final ok = badExit == 0 && failed == 0;
    return ExampleResult(
      name,
      ok ? 'correu' : 'falhou',
      ok
          ? '${tests.run.length} ficheiros'
          : 'código $exitCode: $failed falham${passed + failed == 0 ? ' (nada correu: ${failures.isEmpty ? '' : failures.last})' : ''}',
      passed: passed,
      failed: failed,
      skipped: skipped,
      excluded: tests.excluded,
      failures: failures,
      pids: pids,
      warnings: warnings,
    );
  } finally {
    _deleteTemp(tmp);
  }
}

/// O nome com que o portão conhece um exemplo oficial (a pasta `example` leva o nome do pai à frente).
String fidelidadeSlug(String name) => '${name}_example';

/// A linha de comandos do fidelidade para UM exemplo oficial: nunca o banco nem mais de um projeto.
List<String> fidelidadeArgs(String name, String out) =>
    ['run', 'tool/fidelidade.dart', '--projeto', fidelidadeSlug(name), '--execucao-oficial', '--saida', out];

/// Quanto tempo se dá ao fidelidade inteiro (importar, abrir os formulários e medir os dois tamanhos).
const fidelidadeLimit = Duration(minutes: 60);

/// Mede a fidelidade dos ecrãs convertidos de um exemplo oficial: as MESMAS exigências do [runExample]
/// ([examplePrelude]) e depois só `dart run tool/fidelidade.dart` para esse exemplo, com --execucao-oficial.
/// O fidelidade chama o portão, que volta a recusar sem o [examplePrelude], copia o exemplo para o TEMP desta
/// corrida, mete-lhe o lock fixo e confere-o a cada pub get (versões, sha256 e build hooks). O ambiente [env]
/// (TEMP/APPDATA isolados, PUB_CACHE fixo) passa-se ao filho. O relatório fica em [out].
Future<ExampleResult> runExampleFidelity({
  required String name,
  required String repoRoot,
  required String dartradRoot,
  required List<String> trusted,
  required Map<String, String> env,
  required String dartExe,
  required String out,
  required RunTool run,
  GitProbe git = realGit,
  String? keepReportTo,
}) async {
  if (!exemplosOficiais.contains(name)) return ExampleResult(name, 'recusado', 'não é um dos 7 exemplos oficiais');
  // (o relatório e as cópias do portão ficam em [out] e apagam-se no fim: só se apaga o que está no TEMP
  // próprio desta corrida)
  final temp = env['TEMP'];
  if (temp == null || temp.isEmpty || !p.isWithin(p.normalize(p.absolute(temp)), p.normalize(p.absolute(out)))) {
    return ExampleResult(name, 'recusado', 'a pasta de saída tem de ficar dentro do TEMP desta corrida');
  }
  final pre = await examplePrelude(
    name: name,
    src: exampleDir(repoRoot, name),
    trusted: trusted,
    env: env,
    dartradRoot: dartradRoot,
    git: git,
  );
  if (pre.why case final String why) return ExampleResult(name, 'recusado', why);
  try {
    final r = await run(dartExe, fidelidadeArgs(name, out), dartradRoot, fidelidadeLimit, environmentFrom: env);
    final last = '${r.stdout}'.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    final summary = last.where((l) => l.startsWith('Fasquia')).isNotEmpty
        ? last.lastWhere((l) => l.startsWith('Fasquia'))
        : _tail(r);
    if (keepReportTo != null) {
      Directory(keepReportTo).createSync(recursive: true);
      for (final f in const ['fidelidade.md', 'fidelidade.json']) {
        final from = File(p.join(out, f));
        if (from.existsSync()) from.copySync(p.join(keepReportTo, f));
      }
    }
    return ExampleResult(
      name,
      r.exitCode == 0 ? 'correu' : 'falhou',
      r.exitCode == 0
          ? 'fidelidade: $summary${keepReportTo == null ? '' : ' (relatório em $keepReportTo)'}'
          : 'código ${r.exitCode}: $summary',
      pids: [r.pid],
    );
  } finally {
    final saida = Directory(out);
    if (saida.existsSync()) _deleteTemp(saida);
  }
}

/// Gera UMA vez o lock de cada exemplo (a única corrida de pub get sem lock, com rede só ao pub.dev) e
/// grava-o em [locksDir] com o manifesto. Não substitui um lock que já exista, salvo com [replace].
Future<List<String>> generateLocks({
  required String repoRoot,
  required String locksDir,
  required Map<String, String> env,
  required String flutterExe,
  required RunTool run,
  Iterable<String> names = exemplosOficiais,
  bool replace = false,
}) async {
  // (as mesmas exigências do runExample: o pub get corre código do pub, só com o TEMP próprio e o PUB_CACHE fixo)
  final pubCache = env['PUB_CACHE'];
  if (pubCache == null || pubCache.isEmpty) return const ['recusado: sem PUB_CACHE fixo no ambiente'];
  if (tempViolation(env) != null) return const ['recusado: o TEMP é o partilhado: corre com o TEMP/TMP próprios'];
  final notes = <String>[];
  Directory(locksDir).createSync(recursive: true);
  final manifestFile = File(p.join(locksDir, locksManifestName));
  final hashes = manifestFile.existsSync() ? parseLockManifest(manifestFile.readAsStringSync()) : <String, String>{};
  for (final name in names) {
    final target = File(p.join(locksDir, lockFileName(name)));
    if (target.existsSync() && !replace) {
      notes.add('$name: já tem lock (não substituído)');
      continue;
    }
    final tmp = _tempIn(env, 'dartrad_lock_${name}_');
    try {
      final copy = copyExample(repoRoot, exampleDir(repoRoot, name), tmp.path);
      final pg = await run(flutterExe, ['pub', 'get'], copy, pubGetLimit, environmentFrom: env);
      final lock = File(p.join(copy, 'pubspec.lock'));
      if (pg.exitCode != 0 || !lock.existsSync()) {
        notes.add('$name: pub get falhou (${pg.exitCode}): ${_tail(pg)}');
        continue;
      }
      final text = lock.readAsStringSync();
      final bad = lockSourceProblems(text);
      if (bad.isNotEmpty) {
        notes.add('$name: lock recusado (${bad.join('; ')})');
        continue;
      }
      target.writeAsStringSync(text);
      hashes[lockFileName(name)] = await lockHash(text);
      notes.add('$name: lock gravado (${hashes[lockFileName(name)]})');
    } finally {
      _deleteTemp(tmp);
    }
  }
  manifestFile.writeAsStringSync(formatLockManifest(hashes));
  return notes;
}

/// O ambiente de uma corrida: o que o portão já tem, ou um isolado (APPDATA/LOCALAPPDATA/TEMP/TMP numa
/// pasta própria e o PUB_CACHE fixo) em [folder].
Map<String, String> runEnvironment(Map<String, String> env, String folder) {
  final iso = isolatedEnvironment(env, folder);
  if (iso == null) return env;
  for (final key in ['APPDATA', 'LOCALAPPDATA', 'TEMP']) {
    Directory(iso[key]!).createSync(recursive: true);
  }
  return iso;
}
