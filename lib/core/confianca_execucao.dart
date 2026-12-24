// A confiança para executar um projeto que não foi criado neste PC (desenho em
// reports/desenho-aviso-confianca.md, com as decisões finais do Líder de 10/12/2026).
//
// Executar, Compilar e Testes correm código que veio dentro do projeto. A marca diz «o utilizador viu e
// aceitou isto»: um hash do que corre sem estar em lib/ e test/ (os formulários, o .radproj, o
// dartrad_design/, os pubspec, a pasta hook/, os ficheiros de compilação de windows/ e android/ e o
// pubspec das dependências por path:). Fica no perfil do utilizador, fora de qualquer projeto, como a
// confiança dos dados de desenho. lib/ e test/ ficam de fora (o VS Code é o fluxo prometido), mas o aviso
// diz sempre quantos .dart (e quantos ficheiros nativos) não foram verificados.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:cryptography/dart.dart' show DartSha256;
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import 'dados_desenho.dart' show designTrustStorePath, pubspecTrustFiles;
import 'flow.dart';

/// O ficheiro da marca: ao lado do da confiança dos dados de desenho, no perfil do utilizador.
String executionTrustStorePath() => p.join(p.dirname(designTrustStorePath()), 'confianca_execucao.json');

/// O maior total de bytes que a marca cobre (e o maior .rform que o aviso lê).
const _maxRform = 8 * 1024 * 1024;

/// O maior total de bytes que a marca cobre (os binários nativos de windows/ e android/ também contam).
const _maxTotal = 32 * 1024 * 1024;

/// As pastas geradas, que só se saltam dentro de windows/ e android/ (onde de facto nascem); dentro de
/// hook/ e dartrad_design/ nada se salta (um hook/build/ também corre).
const _generatedPaths = <String>[
  'windows/build',
  'windows/flutter/ephemeral',
  'android/build',
  'android/.gradle',
  'android/.kotlin',
  'android/.idea',
  'android/app/build',
  'android/app/.cxx',
  'android/buildSrc/build',
  'android/buildSrc/.gradle',
];
final _generatedDirs = {for (final g in _generatedPaths) g.toLowerCase()};

/// Tudo o que a marca salta (o .dart_tool e o build da raiz e as pastas de compilação de windows/ e android/)
/// e que existe em [dir] (uma pasta ou uma ligação): são artefactos que podem vir de fora, e o botão de
/// confirmar apaga-os. Os caminhos são relativos, com `/`.
List<String> executionTrustForeignPaths(String dir) {
  final projectDir = _real(dir);
  return [
    for (final rel in ['.dart_tool', 'build', ..._generatedPaths])
      if (FileSystemEntity.typeSync(p.join(projectDir, rel), followLinks: false) != FileSystemEntityType.notFound) rel,
  ];
}

/// A pasta de verdade de [dir] (com as junções e ligações do caminho resolvidas): a marca e o hash usam-na,
/// para a mesma pasta por dois caminhos ter a mesma marca e uma junção no caminho não enganar a chave.
String _real(String dir) {
  try {
    return Directory(dir).resolveSymbolicLinksSync();
  } on FileSystemException {
    return p.canonicalize(dir);
  }
}

/// O máximo de ficheiros que a marca cobre (com os das dependências por path:): acima disto não há marca.
const _maxFiles = 5000;

/// A profundidade máxima das dependências por path: (a dependência de uma dependência…).
const _maxPathDepth = 4;

/// Os ficheiros que o Flutter escreve sozinho na raiz do projeto (mudam a cada pub get ou run): só estes
/// caminhos relativos exatos ficam fora do hash (em minúsculas, com `/`). O mesmo nome noutra pasta, ou
/// numa dependência por path:, conta.
const _generatedFiles = {
  'windows/flutter/generated_plugin_registrant.cc',
  'windows/flutter/generated_plugin_registrant.h',
  'windows/flutter/generated_plugins.cmake',
  'android/local.properties',
  'android/app/src/main/java/io/flutter/plugins/generatedpluginregistrant.java',
};

bool _isGeneratedFile(String root, String path) =>
    _generatedFiles.contains(p.relative(path, from: root).replaceAll(r'\', '/').toLowerCase());

/// O que se leu do pubspec.yaml e do pubspec_overrides.yaml de uma pasta (com package:yaml).
class _Deps {
  final listed = <String>[];
  final pathDirs = <String>[];
  final gitNames = <String>[];
  var ok = true;
}

final _hex40 = RegExp(r'^[0-9a-f]{40}$');

/// As dependências (dependencies, dev_dependencies, dependency_overrides) de [root]; [ok] false se um
/// pubspec existe e não se lê como YAML (falha fechada: sem marca).
_Deps _readDeps(String root) {
  final d = _Deps();
  for (final name in ['pubspec.yaml', 'pubspec_overrides.yaml']) {
    final f = File(p.join(root, name));
    if (!f.existsSync()) continue;
    // Um pubspec enorme não se lê (um YAML gigante ou muito aninhado esgotava a memória): sem marca.
    if (f.lengthSync() > 1024 * 1024) {
      d.ok = false;
      continue;
    }
    final Object? doc;
    try {
      doc = loadYaml(f.readAsStringSync());
    } on YamlException {
      d.ok = false;
      continue;
    } on FileSystemException {
      d.ok = false;
      continue;
    } on FormatException {
      d.ok = false;
      continue;
    }
    if (doc is! Map) {
      if (name == 'pubspec.yaml') d.ok = false;
      continue;
    }
    for (final section in ['dependencies', 'dev_dependencies', 'dependency_overrides']) {
      final deps = doc[section];
      if (deps is! Map) continue;
      for (final e in deps.entries) {
        final v = e.value;
        if (v is! Map) continue;
        final path = v['path'];
        if (path is String && path.trim().isNotEmpty) {
          d.listed.add('path: $path');
          d.pathDirs.add(p.normalize(p.isAbsolute(path) ? path : p.join(root, path)));
        }
        final git = v['git'];
        if (git is String) {
          d.listed.add('git: $git');
          d.gitNames.add('${e.key}');
        } else if (git is Map) {
          final ref = git['ref'];
          d.listed.add('git: ${git['url']}${ref == null ? '' : ' (ref $ref)'}');
          d.gitNames.add('${e.key}');
        }
        final hosted = v['hosted'];
        if (hosted is Map && hosted['url'] != null) d.listed.add('url: ${hosted['url']}');
        if (hosted is String && hosted.contains('://')) d.listed.add('url: $hosted'); // a forma curta
      }
    }
  }
  return d;
}

/// As dependências git: sem commit fixo no pubspec.lock de [projectDir] (sem resolved-ref de 40 hex, ou sem
/// lock): um ref solto (um ramo) muda sem que nada no projeto mude, por isso não há marca para elas.
List<String> _unpinnedGit(String projectDir, Iterable<String> gitNames) {
  final names = gitNames.toSet();
  if (names.isEmpty) return const [];
  Map? packages;
  try {
    final f = File(p.join(projectDir, 'pubspec.lock'));
    final doc = f.existsSync() && f.lengthSync() <= 4 * 1024 * 1024 ? loadYaml(f.readAsStringSync()) : null;
    final pk = doc is Map ? doc['packages'] : null;
    if (pk is Map) packages = pk;
  } on YamlException {
    packages = null;
  } on FileSystemException {
    packages = null;
  } on FormatException {
    packages = null; // um pubspec.lock que não é UTF-8: nenhuma dependência git: está fixa
  }
  return [
    for (final n in names)
      if (!_pinned(packages?[n])) n,
  ]..sort();
}

bool _pinned(Object? entry) {
  if (entry is! Map) return false;
  final desc = entry['description'];
  final ref = desc is Map ? desc['resolved-ref'] : null;
  return entry['source'] == 'git' && ref is String && _hex40.hasMatch(ref);
}

/// O que se juntou para a marca: os ficheiros, as dependências listadas e as que são git:.
typedef _Collected = ({List<String> files, List<String> listed, Set<String> gitNames, List<String> pathRoots});

/// Se [path] é uma das pastas geradas (caminho exato a partir de [root]: android/app/build, windows/build…).
/// Um pacote Kotlin chamado build, ou uma pasta node_modules dentro de src/, não são gerados e contam.
bool _isGeneratedDir(String root, String path) =>
    _generatedDirs.contains(p.relative(path, from: root).replaceAll(r'\', '/').toLowerCase());

/// Os ficheiros que a marca cobre em [projectDir] e, para cada dependência por path:, na pasta dela, a
/// mesma lista (até [_maxPathDepth] níveis e [_maxFiles] ficheiros); null se houver um link, se um pubspec
/// não se ler, ou se passar dos tetos (sem marca possível).
_Collected? _collect(String projectDir) {
  final files = <String>{};
  final listed = <String>[];
  final gitNames = <String>{};
  final seen = <String>{};
  final pathRoots = <String>[];
  var curRoot = projectDir; // a pasta (do projeto ou de uma dependência path:) que se está a percorrer

  // Percorre [dir] à procura de ficheiros para os quais [take] diz sim (o nome em minúsculas: no Windows o
  // CMake e o Gradle também leem Build.Gradle); false se houver um link. [skipGenerated]: salta as pastas
  // geradas (build, .gradle…), só onde de facto o são (windows/ e android/).
  bool walk(String dir, bool Function(String lowerName, String path) take, {bool recursive = true, bool skipGenerated = false}) {
    final type = FileSystemEntity.typeSync(dir, followLinks: false);
    if (type == FileSystemEntityType.link) return false;
    if (type != FileSystemEntityType.directory) return true;
    final List<FileSystemEntity> items;
    try {
      items = Directory(dir).listSync(followLinks: false);
    } on FileSystemException {
      return false;
    }
    for (final e in items) {
      final name = p.basename(e.path);
      final t = FileSystemEntity.typeSync(e.path, followLinks: false);
      if (t == FileSystemEntityType.link) return false;
      if (t == FileSystemEntityType.directory) {
        if (!recursive || (skipGenerated && _isGeneratedDir(curRoot, e.path))) continue;
        if (!walk(e.path, take, skipGenerated: skipGenerated)) return false;
      } else if (t == FileSystemEntityType.file && take(name.toLowerCase(), e.path)) {
        files.add(e.path);
        if (files.length > _maxFiles) return false;
      }
    }
    return true;
  }

  bool every(String name, String path) => true;
  // Tudo o que há em windows/ e android/, sem exceção por extensão (os scripts, o gradlew e o wrapper, os
  // .gradle e .kts, os .properties, o CMake, o código nativo, as imagens), menos as pastas geradas (que se
  // apagam, ver [executionTrustForeignPaths]) e os cinco nomes exatos que o Flutter escreve sozinho.
  bool runs(String name, String path) => !_isGeneratedFile(curRoot, path);

  bool root(String dir, int depth) {
    final real = _real(dir);
    if (!seen.add(real)) return true;
    if (depth > _maxPathDepth) return false;
    curRoot = real;
    final ok =
        walk(real, (n, _) => n.endsWith('.radproj'), recursive: false) &&
        walk(p.join(real, 'lib'), (n, _) => n.endsWith('.rform')) &&
        walk(p.join(real, 'dartrad_design'), every) &&
        walk(p.join(real, 'hook'), every) &&
        // Só a raiz do projeto salta pastas e ficheiros gerados: numa dependência path: tudo conta.
        walk(p.join(real, 'windows'), depth == 0 ? runs : every, skipGenerated: depth == 0) &&
        walk(p.join(real, 'android'), depth == 0 ? runs : every, skipGenerated: depth == 0);
    if (!ok) return false;
    final pubspecs = pubspecTrustFiles(real);
    if (pubspecs == null) return false;
    files.addAll(pubspecs);
    final deps = _readDeps(real);
    if (!deps.ok) return false;
    listed.addAll(deps.listed);
    gitNames.addAll(deps.gitNames);
    // A dependência por path: (por exemplo a app de origem de um projeto importado) corre código na
    // compilação e fica fora da pasta do projeto: leva a mesma lista.
    for (final d in deps.pathDirs) {
      final t = FileSystemEntity.typeSync(d, followLinks: false);
      if (t == FileSystemEntityType.link) return false;
      if (t != FileSystemEntityType.directory) continue; // não existe (ainda): nada a cobrir
      if (!root(d, depth + 1)) return false;
      pathRoots.add(_real(d));
    }
    return files.length <= _maxFiles;
  }

  if (!root(projectDir, 0)) return null;
  return (files: files.toList()..sort(), listed: listed, gitNames: gitNames, pathRoots: pathRoots);
}

/// Os ficheiros que a marca cobre em [dir] (caminhos absolutos); null se não houver marca possível.
List<String>? executionTrustFiles(String dir) => _collect(_real(dir))?.files;

String _hex(List<int> bytes) => bytes.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

/// O nome com que um ficheiro entra na marca: relativo ao projeto, ou o caminho todo se ficar fora (path:).
String _nameOf(String projectDir, String f) =>
    (p.isWithin(projectDir, f) ? p.relative(f, from: projectDir) : f).replaceAll(r'\', '/');

/// O SHA-256 de cada ficheiro que a marca cobre (o nome → o hash do conteúdo); null se não houver marca
/// possível: nada para cobrir, um link, mais de [_maxFiles] ficheiros ou 8 MB, um pubspec que não se lê, ou
/// uma dependência git: sem commit fixo no pubspec.lock. Serve para o hash e para saber QUE ficheiros mudaram
/// numa gravação ([executionTrustChanged]).
Map<String, String>? executionTrustSnapshot(String dir) {
  try {
    return _snapshot(dir);
  } on Exception {
    return null; // o que não se consegue ler não tem marca (falha fechada)
  }
}

Map<String, String>? _snapshot(String dir) {
  final projectDir = _real(dir);
  final c = _collect(projectDir);
  if (c == null || c.files.isEmpty) return null;
  if (_unpinnedGit(projectDir, c.gitNames).isNotEmpty) return null;
  final out = <String, String>{};
  var total = 0;
  try {
    for (final f in c.files) {
      // O tamanho vê-se antes de ler: um ficheiro enorme não se lê.
      total += File(f).lengthSync();
      if (total > _maxTotal) return null;
      out[_nameOf(projectDir, f)] = _hex(const DartSha256().hashSync(File(f).readAsBytesSync()).bytes);
    }
  } on FileSystemException {
    return null;
  }
  return out;
}

/// O hash de um instantâneo: o comprimento e o nome de cada ficheiro e o hash do conteúdo, por ordem de nome
/// (um \0 dentro de um ficheiro não simula a fronteira de outro).
String executionTrustHashOf(Map<String, String> snapshot) {
  final b = BytesBuilder(copy: false);
  for (final name in snapshot.keys.toList()..sort()) {
    final nameBytes = utf8.encode(name);
    final sizes = ByteData(8)..setUint64(0, nameBytes.length);
    b
      ..add(sizes.buffer.asUint8List())
      ..add(nameBytes)
      ..add(utf8.encode(snapshot[name]!));
  }
  return _hex(const DartSha256().hashSync(b.takeBytes()).bytes);
}

/// O SHA-256 do que a marca cobre em [dir]; null se não houver marca possível (ver [executionTrustSnapshot]).
String? executionTrustHash(String dir) {
  final s = executionTrustSnapshot(dir);
  return s == null ? null : executionTrustHashOf(s);
}

/// Os ficheiros que mudaram, apareceram ou desapareceram entre dois instantâneos.
List<String> executionTrustChanged(Map<String, String> before, Map<String, String> after) => [
  for (final k in {...before.keys, ...after.keys})
    if (before[k] != after[k]) k,
]..sort();

Map<String, String> _readMarks(String store) {
  try {
    final f = File(store);
    if (!f.existsSync()) return {};
    final v = jsonDecode(f.readAsStringSync());
    if (v is! Map) return {};
    return {
      for (final e in v.entries)
        if (e.key is String && e.value is String) e.key as String: e.value as String,
    };
  } on FileSystemException {
    return {};
  } on FormatException {
    return {};
  }
}

/// A chave do projeto na marca: o caminho de verdade, sem maiúsculas a mais.
String _key(String projectDir) => p.canonicalize(_real(projectDir));

/// A marca só pode viver fora do projeto (senão o próprio projeto podia dar-se confiança).
bool _storeOutside(String projectDir, String store) {
  final r = _key(projectDir);
  final s = p.canonicalize(File(store).parent.existsSync() ? p.join(_real(File(store).parent.path), p.basename(store)) : store);
  return !p.equals(r, s) && !p.isWithin(r, s);
}

void _writeMarks(String store, Map<String, String> marks) {
  File(store).parent.createSync(recursive: true);
  final tmp = File('$store.tmp');
  if (FileSystemEntity.typeSync(tmp.path, followLinks: false) != FileSystemEntityType.notFound) {
    (FileSystemEntity.isLinkSync(tmp.path) ? Link(tmp.path) : tmp).deleteSync();
  }
  tmp.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(marks), flush: true);
  tmp.renameSync(store);
}

/// Se o utilizador já aceitou este projeto tal como está agora: a marca é por projeto (o caminho de verdade)
/// e pelo hash; qualquer ficheiro coberto que mude, apareça ou desapareça volta a pedir. Sem hash (nada
/// para cobrir, um link, grande demais) ou com a marca dentro do projeto: false.
bool executionTrusted(String projectDir, {String? store}) {
  final s = store ?? executionTrustStorePath();
  if (!_storeOutside(projectDir, s)) return false;
  // Sem marca para este projeto nem se calcula o hash (a gravação do IDE pergunta isto muitas vezes).
  final mark = _readMarks(s)[_key(projectDir)];
  if (mark == null) return false;
  return executionTrustHash(projectDir) == mark;
}

/// Marca o projeto tal como está agora. Com [expectedHash] (o [executionTrustHash] de quando se mostrou
/// o aviso), só marca se ainda for o mesmo: confia-se no que o utilizador viu. Devolve se marcou.
bool trustExecution(String projectDir, {String? store, String? expectedHash}) {
  final s = store ?? executionTrustStorePath();
  if (!_storeOutside(projectDir, s)) return false;
  final h = executionTrustHash(projectDir);
  if (h == null || (expectedHash != null && h != expectedHash)) return false;
  _writeMarks(s, _readMarks(s)..[_key(projectDir)] = h);
  return true;
}

// ---- As versões que correm fora do fio da interface (o hash lê ficheiros: com android/ e windows/ inteiros
// ---- e as dependências por path: pode demorar) ----

/// O [executionTrustSnapshot] num isolate.
Future<Map<String, String>?> executionTrustSnapshotAsync(String dir) => Isolate.run(() => executionTrustSnapshot(dir));

/// O [executionTrustHash] num isolate.
Future<String?> executionTrustHashAsync(String dir) async {
  final s = await executionTrustSnapshotAsync(dir);
  return s == null ? null : executionTrustHashOf(s);
}

/// O [executionTrustReport] num isolate.
Future<ExecutionTrustReport> executionTrustReportAsync(String dir) => Isolate.run(() => executionTrustReport(dir));

/// O [executionTrusted] com o hash num isolate.
Future<bool> executionTrustedAsync(String projectDir, {String? store}) async {
  final s = store ?? executionTrustStorePath();
  if (!_storeOutside(projectDir, s)) return false;
  final mark = _readMarks(s)[_key(projectDir)];
  if (mark == null) return false;
  return await executionTrustHashAsync(projectDir) == mark;
}

/// O hash que a marca de [projectDir] guarda (null se não há marca nem a marca pode viver aqui).
String? executionTrustMarkOf(String projectDir, {String? store}) {
  final s = store ?? executionTrustStorePath();
  if (!_storeOutside(projectDir, s)) return null;
  return _readMarks(s)[_key(projectDir)];
}

/// O [trustExecution] com o instantâneo e o hash num isolate; devolve o instantâneo que ficou marcado (null
/// se não marcou: sem hash possível, ou o projeto já não é o que o utilizador viu, [expectedHash]).
Future<Map<String, String>?> trustExecutionSnapshotAsync(
  String projectDir, {
  String? store,
  String? expectedHash,
}) async {
  final s = store ?? executionTrustStorePath();
  if (!_storeOutside(projectDir, s)) return null;
  final snap = await executionTrustSnapshotAsync(projectDir);
  if (snap == null) return null;
  final h = executionTrustHashOf(snap);
  if (expectedHash != null && h != expectedHash) return null;
  _writeMarks(s, _readMarks(s)..[_key(projectDir)] = h);
  return snap;
}

/// O [trustExecution] com o hash num isolate.
Future<bool> trustExecutionAsync(String projectDir, {String? store, String? expectedHash}) async =>
    await trustExecutionSnapshotAsync(projectDir, store: store, expectedHash: expectedHash) != null;

/// O [followExecutionTrust] com o instantâneo de depois num isolate; marca com o hash desse instantâneo (o
/// que se comparou é o que se marca) e devolve-o (null se não marcou).
Future<Map<String, String>?> followExecutionTrustAsync(
  String projectDir, {
  required Map<String, String>? before,
  required bool Function(String name) allowed,
  String? store,
}) async {
  if (before == null) return null;
  final s = store ?? executionTrustStorePath();
  if (!_storeOutside(projectDir, s)) return null;
  final after = await executionTrustSnapshotAsync(projectDir);
  if (after == null) return null;
  if (!executionTrustChanged(before, after).every(allowed)) return null;
  _writeMarks(s, _readMarks(s)..[_key(projectDir)] = executionTrustHashOf(after));
  return after;
}

/// Esquece a marca de [projectDir]. Devolve se havia.
bool forgetExecutionTrust(String projectDir, {String? store}) {
  final s = store ?? executionTrustStorePath();
  final marks = _readMarks(s);
  if (marks.remove(_key(projectDir)) == null) return false;
  _writeMarks(s, marks);
  return true;
}

/// Uma coisa que o aviso mostra: onde está e o texto (inteiro, até 4000 caracteres).
class ExecutionTrustItem {
  const ExecutionTrustItem({
    required this.kind,
    required this.where,
    required this.text,
    this.lines = 1,
    this.truncated = false,
  });

  /// 'code', 'expr', 'interpolation' ou 'widget'.
  final String kind;

  /// Formulário › componente › evento (ou propriedade).
  final String where;
  final String text;

  /// Quantas linhas tem o texto (o aviso diz-o: um comentário na primeira linha não esconde o resto).
  final int lines;

  /// Se o texto foi cortado aos 4000 caracteres.
  final bool truncated;
}

/// O que o aviso diz do projeto: o Dart livre dos formulários, o que a marca não cobre e as dependências.
class ExecutionTrustReport {
  const ExecutionTrustReport({
    required this.items,
    required this.dartFiles,
    required this.hidden,
    this.unreadable = false,
    this.unpinnedGit = const [],
    this.pathDartFiles = 0,
    this.coveredBuild = const {},
    this.dependencies = const [],
    this.projectDir = '',
    this.foreignArtifacts = false,
  });
  final List<ExecutionTrustItem> items;

  /// Os ficheiros .dart de lib/ e test/ (a marca não os cobre).
  final int dartFiles;

  /// Os ficheiros .dart do lib/ das dependências por path: (correm na compilação e a marca não os cobre).
  final int pathDartFiles;

  /// Quantos ficheiros a marca cobre em hook/, windows/ e android/ (o que corre na compilação).
  final Map<String, int> coveredBuild;

  /// As dependências git: sem commit fixo no pubspec.lock (um ref solto muda sem o projeto mudar): para
  /// elas não há marca, pergunta-se de cada vez.
  final List<String> unpinnedGit;

  /// As dependências de fora do pubspec (git:, path:, url:), para o utilizador as ver.
  final List<String> dependencies;

  /// A pasta do projeto.
  final String projectDir;

  /// Se o projeto traz um .dart_tool/ ou um build/ (artefactos que um zip pode trazer já feitos, como um
  /// package_config.json que redireciona pacotes): o aviso diz-o e o IDE faz um pub get antes de executar.
  final bool foreignArtifacts;

  /// Se algum texto tem caracteres invisíveis ou de direção (Trojan Source): não se pede confiança.
  final bool hidden;

  /// Se um formulário não se pôde ler (grande demais, estragado, estranho): o aviso não sabe o que ele
  /// traz, por isso não se pede confiança.
  final bool unreadable;

  /// Se há mais coisas do que as que o aviso lista ([executionTrustListLimit]): não se vê tudo.
  bool get tooMany => items.length > executionTrustListLimit;

  /// Se algum texto foi cortado (passou do tamanho que o aviso mostra): não se vê tudo.
  bool get cut => items.any((i) => i.truncated);

  /// Se o aviso não pode pedir confiança (falha fechada): o que o utilizador não vê, não se confia.
  bool get blocked => hidden || unreadable || tooMany || cut;

  int count(String kind) => items.where((i) => i.kind == kind).length;
}

/// Os caracteres invisíveis, de direção e de enganos do Unicode (com os pares de substitutos).
final _hidden = () {
  const ranges = [
    [0x85, 0x85], [0xA0, 0xA0], [0xAD, 0xAD], [0x34F, 0x34F], [0x61C, 0x61C], [0x115F, 0x1160], [0x17B4, 0x17B5],
    [0x2000, 0x200A], [0x2800, 0x2800],
    [0x180B, 0x180F], [0x200B, 0x200F], [0x2028, 0x202E], [0x2060, 0x206F], [0x3164, 0x3164],
    [0xFE00, 0xFE0F], [0xFEFF, 0xFEFF], [0xFFA0, 0xFFA0], [0xE0000, 0xE007F], [0xE0100, 0xE01EF],
  ];
  String c(int n) => String.fromCharCode(n);
  return RegExp('[${[for (final r in ranges) '${c(r[0])}-${c(r[1])}'].join()}]', unicode: true);
}();
final _interpolation = RegExp(r'\{([^{}]+)\}');
final _plainPath = RegExp(r'^[A-Za-z_]\w*(\.\w+)*$');
final _controlChars = RegExp(r'[\x00-\x08\x0B-\x1F\x7F]');
final _controlOrNewline = RegExp(r'[\x00-\x1F\x7F]');

/// O que mexe no sistema (processos, ficheiros, rede): vai para o princípio da lista.
final _suspicious = RegExp(
  r'dart:io|dart:ffi|\bProcess\b|\bFile\s*\(|\bDirectory\s*\(|\bLink\s*\(|\bPlatform\b|\bSocket\b|'
  r'HttpClient|\bhttp\.|\bffi\b|Isolate\.spawnUri|\bexit\s*\(',
);

/// Os parâmetros das ações que são sempre nomes ou números, nunca texto com Dart lá dentro.
const _plainParams = {'comp', 'prop', 'form', 'op', 'rule', 'mode', 'name', 'items', 'ms', 'a'};

/// Quantas coisas o aviso lista (com rolagem); acima disto a confiança fica bloqueada.
const executionTrustListLimit = 500;

const _maxText = 4000;
const _maxWhere = 240;

/// O sítio mostrado: sem quebras de linha nem caracteres de controlo e com um comprimento limitado.
String _whereText(String s) {
  final t = s.replaceAll(_controlOrNewline, ' ');
  return t.length > _maxWhere ? '${t.substring(0, _maxWhere)}…' : t;
}

/// O que se foi encontrando: as coisas a mostrar, se algum texto tem caracteres invisíveis e se algo não
/// se leu.
class _Scan {
  final items = <ExecutionTrustItem>[];
  var hidden = false;
  var unreadable = false;

  void add(String kind, String where, String text) {
    if (_hidden.hasMatch(text) || _hidden.hasMatch(where)) hidden = true;
    var t = text.replaceAll('\r\n', '\n').replaceAll(_controlChars, ' ').trim();
    final lines = '\n'.allMatches(t).length + 1;
    final cut = t.length > _maxText;
    if (cut) t = t.substring(0, _maxText);
    items.add(ExecutionTrustItem(kind: kind, where: _whereText(where), text: t, lines: lines, truncated: cut));
  }
}

/// O Dart livre de uma ação (e dos ramos dela): o que o gerador escreve no código sem aspas.
void _scanFlow(List<FlowStep> steps, String where, _Scan out, int depth) {
  if (depth > 100) {
    out.unreadable = true;
    return;
  }
  for (final s in steps) {
    final p = s.p;
    if (s.action == 'code' && '${p['code'] ?? ''}'.trim().isNotEmpty) out.add('code', where, '${p['code']}');
    if (s.action == 'if') {
      final expr = '${p['expr'] ?? ''}'.trim();
      if (expr.isNotEmpty) out.add('expr', where, expr);
      final left = '${p['left'] ?? ''}'.trim();
      if (expr.isEmpty && left.isNotEmpty && !_plainPath.hasMatch(left)) out.add('expr', where, left);
    }
    for (final e in p.entries) {
      if (_plainParams.contains(e.key) || e.key == 'code') continue;
      final v = flowValue(e.value);
      if (v.expr) {
        if (v.v.trim().isNotEmpty) out.add('expr', where, v.v);
      } else {
        for (final m in _interpolation.allMatches(v.v)) {
          out.add('interpolation', where, m[1]!);
        }
      }
    }
    _scanFlow(s.yes, where, out, depth + 1);
    _scanFlow(s.no, where, out, depth + 1);
  }
}

void _scanComp(Map c, String form, _Scan out, int depth) {
  if (depth > 200) {
    out.unreadable = true;
    return;
  }
  final name = '${c['name'] ?? c['type'] ?? '?'}';
  final props = c['props'];
  if (props is Map) {
    if ('${props['WidgetCode'] ?? ''}'.trim().isNotEmpty) {
      out.add('widget', '$form › $name › WidgetCode', '${props['WidgetCode']}');
    }
    // As linhas Imports de um TWidgetHost entram tal e qual no ficheiro gerado: são Dart livre.
    final imports = props['Imports'];
    for (final l in imports is List ? imports : (imports == null ? const [] : ['$imports'])) {
      if ('$l'.trim().isNotEmpty) out.add('code', '$form › $name › Imports', '$l');
    }
  }
  final flows = c['flows'];
  if (flows is Map) {
    for (final e in flows.entries) {
      _scanFlow(EventFlow.fromJson(e.value).steps, '$form › $name › ${e.key}', out, 0);
    }
  }
  final kids = c['children'];
  if (kids is List) {
    for (final k in kids) {
      if (k is Map) _scanComp(k, form, out, depth + 1);
    }
  }
}

/// O componente raiz de um .rform: o `form` do invólucro, ou o próprio objeto se for um componente; null se
/// não for nenhuma das duas formas.
Map? _formRoot(Object? j) {
  if (j is! Map) return null;
  if (j.containsKey('form')) return j['form'] is Map ? j['form'] as Map : null;
  return j.containsKey('type') ? j : null;
}

/// Lê os formulários de [dir] (lib/**/*.rform, só leitura, nunca corre nada) e conta o Dart livre deles, o
/// que a marca não cobre (os .dart de lib/ e test/, o código nativo) e as dependências de fora.
ExecutionTrustReport executionTrustReport(String dir) {
  final projectDir = _real(dir);
  final scan = _Scan();
  // As dependências de fora (do projeto e das suas dependências por path:), para o utilizador as ver.
  final collected = _collect(projectDir);
  final rootDeps = collected == null ? _readDeps(projectDir) : null;
  final deps = <String>[];
  for (final d in collected?.listed ?? rootDeps!.listed) {
    if (deps.length < 30 && !deps.contains(d)) deps.add(_whereText(d));
  }
  final unpinned = _unpinnedGit(projectDir, collected?.gitNames ?? rootDeps!.gitNames);
  // O que corre na compilação e a marca cobre (hook, windows, android), e os .dart das dependências path:.
  final covered = <String, int>{};
  for (final f in collected?.files ?? const <String>[]) {
    if (!p.isWithin(projectDir, f)) continue;
    final top = p.split(p.relative(f, from: projectDir)).first;
    if (top == 'hook' || top == 'windows' || top == 'android') covered[top] = (covered[top] ?? 0) + 1;
  }
  var pathDart = 0;
  for (final r in collected?.pathRoots ?? const <String>[]) {
    final lib = Directory(p.join(r, 'lib'));
    if (!lib.existsSync()) continue;
    try {
      pathDart += lib.listSync(recursive: true, followLinks: false).where((e) => e is File && e.path.endsWith('.dart')).length;
    } on FileSystemException {
      // uma pasta que não se lê não conta
    }
  }
  var dart = 0;
  for (final sub in ['lib', 'test']) {
    final d = Directory(p.join(projectDir, sub));
    if (!d.existsSync()) continue;
    try {
      for (final e in d.listSync(recursive: true, followLinks: false)) {
        if (e is! File) continue;
        if (e.path.endsWith('.dart')) dart++;
        if (sub == 'lib' && e.path.toLowerCase().endsWith('.rform')) {
          try {
            if (e.lengthSync() > _maxRform) {
              scan.unreadable = true; // grande demais para se ler: o aviso não sabe o que traz
              continue;
            }
            // O .rform do IDE é {"format", "form": {…}}; um componente sem invólucro (formato antigo)
            // também se lê. Sem nenhuma das duas formas, o aviso não sabe o que ele traz.
            final root = _formRoot(jsonDecode(e.readAsStringSync()));
            if (root != null) {
              _scanComp(root, p.basenameWithoutExtension(e.path), scan, 0);
            } else {
              scan.unreadable = true;
            }
          } on FormatException {
            scan.unreadable = true;
          } on FileSystemException {
            scan.unreadable = true;
          } catch (_) {
            // um formulário de forma estranha (JSON fundo demais, tipos trocados): falha fechada
            scan.unreadable = true;
          }
        }
      }
    } on FileSystemException {
      scan.unreadable = true;
    }
  }
  // As coisas que mexem no sistema primeiro (a ordem do ficheiro mantém-se entre as iguais).
  final ordered = [
    ...scan.items.where((i) => _suspicious.hasMatch(i.text)),
    ...scan.items.where((i) => !_suspicious.hasMatch(i.text)),
  ];
  // Caracteres invisíveis também nas dependências (um caminho ou um url que se disfarça): bloqueia.
  final depsHidden = (collected?.listed ?? rootDeps!.listed).any(_hidden.hasMatch);
  return ExecutionTrustReport(
    items: ordered,
    dartFiles: dart,
    hidden: scan.hidden || depsHidden,
    unreadable: scan.unreadable,
    dependencies: deps,
    unpinnedGit: unpinned,
    pathDartFiles: pathDart,
    coveredBuild: covered,
    projectDir: projectDir,
    foreignArtifacts: executionTrustForeignPaths(projectDir).isNotEmpty,
  );
}

// ---- Os artefactos de compilação que a marca não cobre (o .dart_tool, o build, as pastas geradas) ----

/// Os pacotes do `.dart_tool/package_config.json` de [dir] cujo `rootUri` não está na cache do pub
/// ([pubCacheDir]), no SDK do Flutter ([flutterSdkDir]), no projeto ou numa dependência por path: da lista da
/// marca: cada um é «nome → caminho». Vazio se o ficheiro não existe (nada a validar) ou se tudo está dentro.
/// Um ficheiro que não é JSON, ou sem a lista de pacotes, é um problema. Sem o SDK conhecido, os pacotes do SDK
/// não servem (falha fechada).
List<String> executionPackageConfigProblems(String dir, {String? pubCacheDir, String? flutterSdkDir}) {
  final projectDir = _real(dir);
  final file = File(p.join(projectDir, '.dart_tool', 'package_config.json'));
  if (!file.existsSync()) return const [];
  try {
    if (file.lengthSync() > 8 * 1024 * 1024) return const ['package_config.json grande demais'];
    final j = jsonDecode(file.readAsStringSync());
    final packages = j is Map ? j['packages'] : null;
    if (packages is! List) return const ['package_config.json sem lista de pacotes'];
    // O projeto e cada dependência path: valem por igualdade com a pasta (uma subpasta, como lib/ ou
    // .dart_tool/, não serve); a cache do pub e o SDK, por «dentro de».
    final exact = <String>[projectDir, for (final r in _collect(projectDir)?.pathRoots ?? const <String>[]) r]
        .map(_canon)
        .toList();
    // O SDK vale pelo caminho tal como está e pelo caminho real (o flutter.bat escreve o do PATH, que pode ser
    // uma junção, como o `current` do scoop).
    final inside = <String>[?pubCacheDir, ?flutterSdkDir, if (flutterSdkDir != null) _real(flutterSdkDir)]
        .map(_canon)
        .toList();
    final base = Uri.file(file.path);
    final bad = <String>[];
    for (final e in packages) {
      if (e is! Map) {
        bad.add('entrada que não é um pacote');
        continue;
      }
      final name = '${e['name']}';
      final raw = '${e['rootUri']}';
      final packageUri = '${e['packageUri']}';
      String? path;
      try {
        final u = base.resolve(raw);
        path = u.isScheme('file') ? u.toFilePath() : null;
      } on FormatException {
        path = null;
      } on UnsupportedError {
        path = null;
      }
      if (path == null) {
        bad.add('$name → $raw');
        continue;
      }
      final canon = _canon(path);
      if (exact.any((a) => p.equals(a, canon))) {
        // O compilador só exige que o packageUri fique dentro do rootUri: o pub escreve sempre lib/, e
        // qualquer outra coisa (.dart_tool/x/, nada) desviaria os package: para uma pasta de fora da marca.
        if (packageUri != 'lib/' && packageUri != 'lib') bad.add('$name → $raw (packageUri $packageUri)');
      } else if (!inside.any((a) => _inside(a, canon))) {
        bad.add('$name → $raw');
      }
    }
    return bad;
  } on FormatException {
    return const ['package_config.json não é JSON'];
  } on FileSystemException {
    return const ['package_config.json não se lê'];
  }
}

String _canon(String path) => p.canonicalize(path);
bool _inside(String root, String path) => p.equals(root, path) || p.isWithin(root, path);

/// A cache do pub do utilizador (PUB_CACHE, ou a de omissão da plataforma).
String executionPubCacheDir(Map<String, String> env) {
  final c = env['PUB_CACHE'];
  if (c != null && c.isNotEmpty) return c;
  if (Platform.isWindows) {
    final local = env['LOCALAPPDATA'] ?? p.join(env['USERPROFILE'] ?? '.', 'AppData', 'Local');
    return p.join(local, 'Pub', 'Cache');
  }
  return p.join(env['HOME'] ?? '.', '.pub-cache');
}

/// O carimbo do build/ vive ao lado do ficheiro das marcas, fora de qualquer projeto.
String _buildStampStore(String store) => p.join(p.dirname(store), 'confianca_execucao_build.json');

/// O teto de ficheiros do build/ que o carimbo cobre: acima conta como de fora.
const _maxBuildFiles = 50000;

/// O carimbo de um build/ que não se pode carimbar (ligação, ou ficheiros a mais): nunca vale.
const _stampForeign = '!';

/// O carimbo do build/: o SHA-256 da lista ordenada «caminho relativo, tamanho, hora em ms» de cada ficheiro (e
/// os nomes das pastas). Acrescentar, apagar ou mudar um ficheiro (um runner pré-compilado) muda-o. null se
/// não há build/; [_stampForeign] se é uma ligação, tem uma ligação lá dentro ou passa de [maxFiles] ficheiros.
/// Corre num isolate (uma pasta grande não pesa no fio da interface).
String? _buildStamp(String projectDir, int maxFiles) {
  final root = p.join(projectDir, 'build');
  final t = FileSystemEntity.typeSync(root, followLinks: false);
  if (t == FileSystemEntityType.notFound) return null;
  if (t != FileSystemEntityType.directory) return _stampForeign;
  final entries = <String>[];
  var files = 0;
  var foreign = false;
  // Uma pilha em vez de recursão (uma árvore funda não rebenta a pilha) e as pastas contam para o teto.
  final pending = <String>[root];
  while (pending.isNotEmpty && !foreign) {
    final List<FileSystemEntity> items;
    try {
      items = Directory(pending.removeLast()).listSync(followLinks: false);
    } on FileSystemException {
      foreign = true;
      break;
    }
    for (final e in items) {
      final rel = p.relative(e.path, from: root).replaceAll(r'\', '/');
      final et = FileSystemEntity.typeSync(e.path, followLinks: false);
      if (et == FileSystemEntityType.link || ++files > maxFiles) {
        foreign = true;
        break;
      }
      if (et == FileSystemEntityType.directory) {
        entries.add('d|$rel');
        pending.add(e.path);
      } else if (et == FileSystemEntityType.file) {
        final s = e.statSync();
        entries.add('f|$rel|${s.size}|${s.modified.millisecondsSinceEpoch}');
      }
    }
  }
  if (foreign) return _stampForeign;
  entries.sort();
  return _hex(const DartSha256().hashSync(utf8.encode(entries.join('\n'))).bytes);
}

/// Se o build/ de [dir] é o que o IDE deixou no fim do último build: sem build/, sim; com ele, só se o
/// carimbo guardado ([executionStampBuild]) é o de agora. O cálculo corre num isolate.
Future<bool> executionBuildStampValid(String dir, {String? store, int maxFiles = _maxBuildFiles}) async {
  final projectDir = _real(dir);
  final stamp = await Isolate.run(() => _buildStamp(projectDir, maxFiles));
  if (stamp == null) return true;
  if (stamp == _stampForeign) return false;
  final s = _buildStampStore(store ?? executionTrustStorePath());
  if (!_storeOutside(projectDir, s)) return false;
  return _readMarks(s)[_key(projectDir)] == stamp;
}

/// Guarda o carimbo do build/ de [dir], no fim de um build do IDE. Devolve se guardou (sem build/, apaga-o).
Future<bool> executionStampBuild(String dir, {String? store, int maxFiles = _maxBuildFiles}) async {
  final projectDir = _real(dir);
  final s = _buildStampStore(store ?? executionTrustStorePath());
  if (!_storeOutside(projectDir, s)) return false;
  final stamp = await Isolate.run(() => _buildStamp(projectDir, maxFiles));
  final marks = _readMarks(s);
  if (stamp == null || stamp == _stampForeign) {
    if (marks.remove(_key(projectDir)) != null) _writeMarks(s, marks);
    return stamp == null;
  }
  _writeMarks(s, marks..[_key(projectDir)] = stamp);
  return true;
}

/// O que o IDE confere antes de executar com a marca válida: o `.dart_tool/package_config.json` só aponta
/// para a cache do pub, o SDK, o projeto e as dependências path:, e o build/ é o do último build do IDE. Tudo
/// corre num isolate (percorre pastas e lê ficheiros): nada pesa no fio da interface.
Future<bool> executionBuildArtifactsClean(
  String dir, {
  String? store,
  String? pubCacheDir,
  String? flutterSdkDir,
}) async {
  final projectDir = _real(dir);
  final config = await Isolate.run(
    () => executionPackageConfigProblems(projectDir, pubCacheDir: pubCacheDir, flutterSdkDir: flutterSdkDir),
  );
  if (config.isNotEmpty) return false;
  return executionBuildStampValid(projectDir, store: store);
}

/// A pasta do SDK do Flutter a partir de [flutterCmd]: o caminho completo do `bin/flutter` ou, se for só o
/// nome (o flutter vem do PATH), o primeiro `flutter` (ou `flutter.bat`/`flutter.cmd` no Windows) que o PATH
/// de [env] traz. null se não existe ou se a pasta de cima não parece um SDK (sem `packages/flutter`).
String? executionFlutterSdkDir(String flutterCmd, {Map<String, String>? env}) {
  final names = Platform.isWindows ? ['flutter.bat', 'flutter.cmd', 'flutter.exe'] : ['flutter'];
  final candidates = <String>[];
  if (p.isAbsolute(flutterCmd)) {
    candidates.add(flutterCmd);
  } else if (!flutterCmd.contains('/') && !flutterCmd.contains(r'\')) {
    final path = (env ?? Platform.environment)['PATH'] ?? '';
    for (final raw in path.split(Platform.isWindows ? ';' : ':')) {
      // O Windows aceita as entradas do PATH entre aspas.
      final d = raw.trim().replaceAll('"', '').trim();
      if (d.isEmpty) continue;
      final base = flutterCmd.toLowerCase() == 'flutter' ? names : [flutterCmd];
      for (final n in base) {
        candidates.add(p.join(d, n));
      }
    }
  }
  for (final c in candidates) {
    if (FileSystemEntity.typeSync(c) != FileSystemEntityType.file) continue;
    // O caminho tal como está (o flutter.bat escreve-o no package_config) e, se o ficheiro for uma ligação
    // para o SDK, o de verdade.
    final String real;
    try {
      real = File(c).resolveSymbolicLinksSync();
    } on FileSystemException {
      continue;
    }
    for (final sdk in [p.dirname(p.dirname(c)), p.dirname(p.dirname(real))]) {
      if (_looksLikeFlutterSdk(sdk)) return p.canonicalize(sdk);
    }
  }
  return null;
}

/// Uma pasta que tem o que um SDK do Flutter tem (os pacotes e o ficheiro da versão do motor).
bool _looksLikeFlutterSdk(String dir) =>
    Directory(p.join(dir, 'packages', 'flutter')).existsSync() &&
    File(p.join(dir, 'bin', 'internal', 'engine.version')).existsSync();
