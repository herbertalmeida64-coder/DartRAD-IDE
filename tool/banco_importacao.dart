// Banco de ensaio do importador Flutter → DartRAD.
//
//   dart run tool/banco_importacao.dart --saida <pasta> [--projetos tool/banco/projetos.txt]
//                                       [--so <nome>[,<nome>]] [--sem-analise]
//
// Para cada projeto Flutter da lista (um caminho por linha, # = comentário):
//  1. copia-o para <saida>/projetos/<nome> (sem build/, .dart_tool/, .git/, pastas
//     de plataforma, test/…); o original nunca é tocado;
//  2. no pubspec da cópia, as dependências path: relativas passam a absolutas
//     (apontam para os pacotes irmãos do original) e "resolution: workspace" sai;
//     se não houver pubspec (exemplos do acervo), sintetiza-se um a partir dos
//     imports package: do lib/;
//  3. procura os ecrãs candidatos (ficheiros do lib/ com classes que estendem
//     StatelessWidget/StatefulWidget/State) e importa-os com o conversor
//     (importFlutterSource, ficheiro a ficheiro, num isolate com limite de tempo:
//     uma exceção ou um bloqueio fica registado e o lote continua);
//  4. flutter pub get + dart analyze (o mesmo analisador do flutter analyze,
//     em formato máquina) na cópia;
//  5. escreve <saida>/resumo.md e <saida>/resumo.json: por projeto, ecrãs,
//     cobertura (componentes nativos vs TWidgetHost), erros do analisador (no
//     código gerado e fora dele) e exceções do importador; e, no total, os
//     histogramas do que ficou em TWidgetHost, das notas "a rever" e das
//     categorias de erro no código gerado (com exemplos).
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:dartrad_studio/core/codegen.dart' show hostLevels;
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_types.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/rotas_import.dart';
import 'package:dartrad_studio/core/route_map.dart';
import 'package:dartrad_studio/core/runtime_hide.dart';
import 'package:dartrad_studio/core/pubspec_sdk.dart';
import 'package:dartrad_studio/core/atomic_write.dart';
import 'package:dartrad_studio/core/windows_tools.dart' show systemTool;
import 'package:path/path.dart' as p;

import 'banco_gerado.dart';
import 'hosts_raiz.dart' show hostRootRows;
import 'cobertura_interior.dart';
import 'exemplos_oficiais.dart' show pinnedLockViolation;
import 'ganho_grupos.dart';
import 'portao_seguro.dart';

const _skipTop = {
  'build',
  '.dart_tool',
  '.git',
  '.idea',
  '.vscode',
  'android',
  'ios',
  'macos',
  'linux',
  'windows',
  'web',
  'test',
  'integration_test',
  'test_driver',
  'installer',
  'site',
  'docs',
  'tool',
  'node_modules',
  'coverage',
};
const _skipAny = {'build', '.dart_tool', '.git', 'node_modules'};

/// Pacotes que os exemplos do acervo usam e que não estão no pub.dev: o pubspec original vai
/// buscá-los a um repositório git, e o sintetizado faz o mesmo (url, caminho, commit fixo, para
/// a corrida ser repetível). Sem rede para o repositório, o pacote sai (ver runProject).
const _gitPackages = {
  // flutter/samples, desktop_photo_search
  'menubar': (
    'https://github.com/google/flutter-desktop-embedding.git',
    'plugins/menubar',
    'eb3964990cf19629c89ff8cb4a37640c7b3d5601',
  ),
};
const _sdkPackages = {
  'flutter',
  'flutter_test',
  'flutter_localizations',
  'flutter_web_plugins',
  'flutter_driver',
  'integration_test',
};
const _genericNames = {'app', 'material', 'fluent_ui', 'flutter', 'example'};

late String flutterExe, dartExe;

Future<void> main(List<String> args) async {
  String? opt(String name) {
    final i = args.indexOf(name);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  final dartrad = p.dirname(p.dirname(Platform.script.toFilePath()));
  final saida = opt('--saida');
  if (saida == null) {
    stderr.writeln(
      'Uso: dart run tool/banco_importacao.dart --saida <pasta> [--projetos <ficheiro>] [--so a,b] [--sem-analise]',
    );
    exit(64);
  }
  final listFile = opt('--projetos') ?? p.join(dartrad, 'tool', 'banco', 'projetos.txt');
  final only = opt('--so')?.split(',').map((s) => s.trim()).toSet();
  final analyse = !args.contains('--sem-analise');

  final io = prepareBanco(dartrad);
  stdout.writeln('Flutter: $flutterExe');
  final projects = readProjects(listFile, base: p.dirname(listFile));
  final out = Directory(saida)..createSync(recursive: true);
  final projDir = Directory(p.join(out.path, 'projetos'))..createSync(recursive: true);

  final results = <Map<String, Object?>>[];
  for (final (:slug, :src) in projects) {
    if (only != null && !only.contains(slug)) continue;
    stdout.writeln('\n=== $slug  ($src)');
    final sw = Stopwatch()..start();
    try {
      results.add(await runProject(io, src, p.join(projDir.path, slug), slug, analyse));
    } catch (e, st) {
      results.add({'nome': slug, 'origem': src, 'falhaGeral': '$e', 'pilha': _stackTop(st)});
      stdout.writeln('  FALHA GERAL: $e');
    }
    results.last['segundos'] = sw.elapsed.inSeconds;
  }

  // Se só se correram alguns, junta aos resultados anteriores (os outros ficam).
  final jsonFile = File(p.join(out.path, 'resumo.json'));
  if (only != null && jsonFile.existsSync()) {
    final old = (jsonDecode(jsonFile.readAsStringSync()) as Map)['projetos'] as List;
    final merged = <Map<String, Object?>>[];
    for (final o in old.cast<Map<String, Object?>>()) {
      final repl = results.where((r) => r['nome'] == o['nome']).firstOrNull;
      merged.add(repl ?? o);
    }
    for (final r in results) {
      if (!merged.any((m) => m['nome'] == r['nome'])) merged.add(r);
    }
    results
      ..clear()
      ..addAll(merged);
  }
  final summary = buildSummary(results);
  jsonFile.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(summary));
  File(p.join(out.path, 'resumo.md')).writeAsStringSync(renderMarkdown(summary));
  stdout.writeln('\nResumo: ${p.join(out.path, 'resumo.md')}');
  exit(0); // isolates presos (limite de tempo) não seguram o processo
}

/// Localiza o Flutter (preenche [flutterExe] e [dartExe]) e devolve o ProjectIO com
/// o runtime e as unidades opcionais deste repositório ([dartrad] é a raiz dele).
ProjectIO prepareBanco(String dartrad) {
  flutterExe = FlutterTool.detect(null);
  dartExe = p.join(p.dirname(flutterExe), Platform.isWindows ? 'dart.bat' : 'dart');
  return ProjectIO(
    FlutterTool(flutterExe),
    File(p.join(dartrad, 'lib', 'runtime', 'dartrad.dart')).readAsStringSync(),
    unitSources: ProjectIO.unitSourcesFrom(dartrad),
  );
}

/// Os projetos de uma lista (um caminho por linha, # = comentário), cada um com o
/// nome curto que o banco lhe dá. Caminhos relativos contam a partir de [base].
List<({String slug, String src})> readProjects(String listFile, {String? base}) {
  final out = <({String slug, String src})>[];
  final usedSlugs = <String>{};
  for (final l in File(listFile).readAsLinesSync()) {
    final line = l.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final src = base != null && !p.isAbsolute(line) ? p.normalize(p.join(base, line)) : line;
    var slug = p.basename(src);
    if (_genericNames.contains(slug) || usedSlugs.contains(slug)) slug = '${p.basename(p.dirname(src))}_$slug';
    slug = slug.replaceAll(RegExp(r'[^A-Za-z0-9_]+'), '_').toLowerCase();
    usedSlugs.add(slug);
    out.add((slug: slug, src: src));
  }
  return out;
}

// ---------------------------------------------------------------- um projeto

/// Para onde vão as linhas de progresso de [runProject]. O portão, com vários projetos ao mesmo
/// tempo (cada um no seu isolate, com a sua cópia desta variável), junta-as por projeto.
void Function(String line) logLine = stdout.writeln;

/// O nome da pasta de uma corrida: `<prefixo>-AAAAMMDD-HHMMSS-<pid>` (a hora em UTC).
final runDirName = RegExp(r'^[a-z]+-(\d{8})-(\d{6})-\d+$');

/// A pasta de uma corrida quando não se dá `--saida`: `<temp>/<name>/<prefixo>-<hora>-<pid>`.
/// Cada corrida tem a sua: com uma pasta fixa, duas ao mesmo tempo escreviam nas mesmas cópias, e
/// cada uma apaga a cópia de um projeto antes de o copiar (a outra ficava com projetos sem
/// pubspec.yaml, ou presa).
String runDir(String name, String prefix, {DateTime? now, int? processId, String? root}) {
  final t = (now ?? DateTime.now()).toUtc();
  String two(int n) => n.toString().padLeft(2, '0');
  final stamp = '${t.year}${two(t.month)}${two(t.day)}-${two(t.hour)}${two(t.minute)}${two(t.second)}';
  return p.join(root ?? Directory.systemTemp.path, name, '$prefix-$stamp-${processId ?? pid}');
}

/// Apaga, em [parent], as pastas de corridas (só as com o nome de [runDirName]) de há mais de
/// [age]: sem isto, com uma pasta por corrida, as cópias acumulavam-se na pasta temporária (as
/// da fidelidade guardam o build, centenas de MB cada). Não toca em mais nada. Devolve as que
/// apagou.
List<String> pruneRuns(String parent, {Duration age = const Duration(days: 2), DateTime? now}) {
  final dir = Directory(parent);
  if (!dir.existsSync()) return const [];
  final limit = (now ?? DateTime.now()).toUtc().subtract(age);
  final gone = <String>[];
  for (final e in dir.listSync(followLinks: false).whereType<Directory>()) {
    final m = runDirName.firstMatch(p.basename(e.path));
    if (m == null) continue;
    final d = m[1]!, h = m[2]!;
    final when = DateTime.utc(
      int.parse(d.substring(0, 4)),
      int.parse(d.substring(4, 6)),
      int.parse(d.substring(6, 8)),
      int.parse(h.substring(0, 2)),
      int.parse(h.substring(2, 4)),
      int.parse(h.substring(4, 6)),
    );
    if (!when.isBefore(limit)) continue;
    try {
      e.deleteSync(recursive: true);
      gone.add(e.path);
    } on FileSystemException catch (err) {
      // (um ficheiro preso por um processo que ainda corre: fica para a próxima)
      stderr.writeln('Não apaguei ${e.path}: ${err.message}');
    }
  }
  return gone;
}

/// Com [forTests], a cópia fica com o flutter_test nas dev_dependencies (o portão
/// abre os formulários importados em testes de widget).
Future<Map<String, Object?>> runProject(
  ProjectIO io,
  String src,
  String dest,
  String slug,
  bool analyse, {
  bool forTests = false,
  bool execute = true,
  String? pinnedLock,
  String? dartradLock,
  bool? gateTypes,
  Future<bool> Function()? waitForIdle,
  Future<ProcessResult> Function(List<String>)? getPackages,
}) async {
  // (fora da lista de confiança: o pub get sem pré-compilar os executáveis dos pacotes)
  final pubGet = ['pub', 'get', if (!execute) '--no-precompile'];
  final r = <String, Object?>{'nome': slug, 'origem': src};
  final d = Directory(dest);
  if (d.existsSync()) d.deleteSync(recursive: true);
  _copyTree(Directory(src), d, top: true);
  // (um exemplo oficial a medir: o lock fixo da Segurança, que a cópia não traz, entra antes do pub get; e a
  // seguir a cada pub get confere-se que os pacotes dele não mudaram e que nenhum tem build hook)
  if (pinnedLock != null) File(p.join(dest, 'pubspec.lock')).writeAsStringSync(pinnedLock);
  String? pinBroken() {
    if (pinnedLock == null) return null;
    final lock = File(p.join(dest, 'pubspec.lock'));
    if (!lock.existsSync()) return 'sem pubspec.lock depois do pub get';
    return pinnedLockViolation(
      Platform.environment['PUB_CACHE'] ?? '',
      pinnedLock,
      lock.readAsStringSync(),
      dartradLock: dartradLock,
    );
  }

  final notes = <String>[];
  r['notas'] = notes;
  // (a Info da Segurança no adfcef5: um .dart que a origem já traga em lib/forms esconderia um «por gravar»)
  if (existingFormsNote(src) case final String note) {
    notes.add(note);
    logLine('  AVISO: $note');
  }

  // pubspec: caminhos absolutos / sintetizado.
  final pubspec = File(p.join(dest, 'pubspec.yaml'));
  final synthesized = !pubspec.existsSync();
  if (synthesized) {
    pubspec.writeAsStringSync(_synthPubspec(dest, slug, notes));
  } else {
    _fixPaths(pubspec, src, notes);
  }
  // Como no IDE: abaixo do Dart 3 a cópia sobe o SDK (o runtime de lib/rad/ usa sintaxe de Dart 3).
  if (raiseProjectSdkFloor(dest) case final String note) {
    notes.add(note);
    logLine('  AVISO: $note');
  }
  if (forTests) _ensureFlutterTest(pubspec);
  final ovr = File(p.join(dest, 'pubspec_overrides.yaml'));
  if (ovr.existsSync()) _fixPaths(ovr, src, notes);
  // As exclusões de *.g.dart no analysis_options esconderiam os .g.dart do DartRAD.
  final ao = File(p.join(dest, 'analysis_options.yaml'));
  if (ao.existsSync()) {
    final t = ao.readAsStringSync();
    final t2 = t.split('\n').where((l) => !RegExp(r'^\s*-\s*.*\.g\.dart').hasMatch(l)).join('\n');
    if (t2 != t) {
      ao.writeAsStringSync(t2);
      notes.add('analysis_options: tirada a exclusão de *.g.dart (para ver os .g.dart gerados)');
    }
  }

  // Ecrãs candidatos.
  final lib = Directory(p.join(dest, 'lib'));
  final candidates = <String>[];
  if (lib.existsSync()) {
    for (final f in filesUnder(lib)) {
      final rel = p.relative(f.path, from: lib.path).replaceAll(r'\', '/');
      // (os ficheiros gerados nunca são ecrãs: m4-importador-1-1-22)
      if (!rel.endsWith('.dart') || isGeneratedDart(rel)) continue;
      if (rel.startsWith('forms/') || rel.startsWith('rad/')) continue;
      final t = f.readAsStringSync();
      if (RegExp(r'class\s+\w+(?:<[^>{]*>)?\s+extends\s+(StatelessWidget|StatefulWidget|State\s*<)').hasMatch(t)) {
        candidates.add(f.path);
      }
    }
  }
  candidates.sort();
  r['candidatos'] = candidates.length;
  logLine('  ${candidates.length} ficheiros candidatos');

  // pub get antes de importar: com ele o importador sabe os tipos reais (package:analyzer).
  Future<ProcessResult> run(List<String> args) =>
      getPackages?.call(args) ?? runTool(flutterExe, args, dest, const Duration(minutes: 6));
  Future<PubGetOutcome> pubGetHere() {
    // (o exemplo oficial, com o lock fixo: só da cache, nunca a rede)
    return pinnedLock != null ? offlineOnlyPubGet(run, pubGet) : resilientPubGet(run, pubGet);
  }
  // Só o portão manda repetir a preparação dos tipos. O banco avulso e o pub get
  // da análise mantêm a política de rede e de cache que já tinham.
  var pg0Out = gateTypes == null
      ? await pubGetHere()
      : await gatePubGet(run, pubGet, offline: pinnedLock != null, waitForIdle: waitForIdle ?? waitForQuietMachine);
  var pg0 = pg0Out.result;
  final pg0Attempts = [...pg0Out.attempts];
  final dropped = <String>[];
  // Um pubspec sintetizado pede no pub.dev tudo o que o código importa; um pacote que não
  // está lá (o original ia buscá-lo a um repositório git: `menubar`) fazia falhar o projeto
  // inteiro. Sai do pubspec, com nota: o código original que o usa fica com erros (não contam
  // como do código gerado) e o resto importa-se e analisa-se.
  for (var i = 0; synthesized && gateTypes != true && pg0.exitCode != 0 && i < 5; i++) {
    final out = '${pg0.stdout}\n${pg0.stderr}';
    final t = pubspec.readAsStringSync();
    // O que o pub.dev diz não ter; ou, sem rede para o repositório git, o pacote que vinha de lá.
    final missing =
        RegExp(r'could not find package (\w+) at https://pub\.dev').firstMatch(out)?[1] ??
        _gitPackages.keys.where((k) => t.contains('\n  $k:\n    git:\n')).firstOrNull;
    if (missing == null) break;
    final t2 = t.replaceFirst(
      RegExp('^  $missing:(?: any|\\r?\\n    git:(?:\\r?\\n      .*)*)\\r?\\n', multiLine: true),
      '',
    );
    if (t2 == t) break;
    pubspec.writeAsStringSync(t2);
    dropped.add(missing);
    notes.add(
      'pubspec sintetizado: não foi possível ir buscar `$missing` e saiu das dependências; os imports dele '
      'não se resolvem (não contam como erros do código gerado)',
    );
    pg0Out = await pubGetHere();
    pg0 = pg0Out.result;
    pg0Attempts.addAll(pg0Out.attempts);
  }
  // (o registo do primeiro pub get, ao lado do _pubget.log do segundo: de quem dependem os tipos)
  File(p.join(dest, '_pubget0.log')).writeAsStringSync(pubGet0Text(pg0Attempts));
  if (gateTypes == true && pg0.exitCode != 0) {
    r['tiposResolvidos'] = false;
    r['naoMedido'] = noTypes;
    r['pubGetErro'] = '$noTypes (ver _pubget0.log)';
    logLine('  $slug: $noTypes');
    return r;
  }
  if (pg0Out.offline && pg0.exitCode == 0) {
    // (os números podem vir de outras versões, as da cache: o portão compara-o mas não o grava na base)
    r['pubGetOffline'] = true;
    notes.add('pub get: sem rede ao pub.dev, resolvido com --offline (da cache)');
  }
  // Sem rede e sem cache: não se importa sem os tipos (os números desceriam sem mudança no código);
  // o projeto fica NÃO MEDIDO e o portão não o compara (DECISÃO do Líder, 10/12).
  if (pg0Out.notMeasured) {
    r['naoMedido'] = 'pub get';
    r['pubGetErro'] = notMeasuredReason(pg0, '_pubget0.log');
    logLine('  NÃO MEDIDO (pub get): ${r['pubGetErro']}');
    return r;
  }
  if (pinBroken() case final String why) {
    r['naoMedido'] = 'pub get';
    r['pubGetErro'] = 'lock fixo: $why';
    logLine('  NÃO MEDIDO (lock fixo): $why');
    return r;
  }
  r['tiposResolvidos'] = pg0.exitCode == 0;
  if (pg0.exitCode == 0) {
    await _buildRunner(src, dest, r, notes);
  } else if (buildRunnerPlan(dest) case (state: BuildRunnerState.corre || BuildRunnerState.naoPode, :final missing, reason: _)) {
    r['buildRunner'] = buildRunnerSkipped(missing: missing.length);
    notes.add('código gerado: faltam ${missing.length} ficheiros gerados e o build_runner não se tentou (o pub get falhou)');
  }
  final (proj, forms) = await io.adoptProject(dest);
  final screens = <Map<String, Object?>>[];
  final crashes = <Map<String, Object?>>[];
  final warnings = <String>[];
  final libDir = p.join(proj.dir, 'lib');
  // O mesmo que o IDE dá ao importador (importFlutterFile): os serviços que o projeto de
  // destino fornece e o que se sabe do pacote de origem (extensões do context, serviços pedidos
  // por outras classes, onde estão os tipos). Sem isto o banco media um importador que sabia
  // menos do que o do IDE. Aqui a origem e o destino são a mesma pasta: calcula-se uma vez.
  final provided = providedServices(proj.dir);
  final known = candidates.isEmpty ? null : sourceIndexes(candidates.first, proj.dir);
  // (o mapa de rotas do go_router da app, como na importação do IDE: as rotas de cada ficheiro e o
  // formulário de cada classe de ecrã; vai para a cópia depois da gravação)
  final foundRoutes = <List<FoundRoute>>[];
  final screenForms = <String, String>{};
  final ambiguousScreens = <String>{};
  // Uma coleção de análise por projeto, reutilizada em todos os ficheiros, e um limite de tempo por
  // ficheiro (DECISÃO do Líder, 10/12): com uma coleção por ficheiro, o invoiceninja (526 ficheiros)
  // não acabava. O ficheiro que passa do limite segue sem tipos, com uma nota.
  final types = TypeResolver(limit: defaultResolveLimit);
  // Os nomes de topo do runtime: cada unidade importa-o com hide dos que também vê do projeto, como
  // no IDE (o formatDate de um projeto real).
  final runtimeNames = topLevelNames(io.runtimeSource);
  final namesCache = <String, Set<String>>{};
  try {
    for (final file in candidates) {
      final rel = p.relative(file, from: dest).replaceAll(r'\', '/');
      final source = File(file).readAsStringSync();
      foundRoutes.add(routesInSource(source, warnings: warnings));
      final sourceImport = p.relative(file, from: p.join(libDir, 'forms')).replaceAll(r'\', '/');
      final taken = proj.forms.toSet();
      try {
        final resolved = pg0.exitCode == 0 ? await types.resolve(file) : ResolvedTypes.empty;
        final res = await _importIsolated(source, sourceImport, taken, resolved, provided, known!, file);
        for (final w in res.warnings) {
          warnings.add('$rel: $w');
        }
        for (final s in res.screens) {
          // (a mesma classe em dois ficheiros com formulários diferentes: não se sabe qual a rota abre)
          final before = screenForms[s.className];
          if (before != null && before != s.form.name) ambiguousScreens.add(s.className);
          screenForms[s.className] = s.form.name;
          proj.forms.add(s.form.name);
          forms.add((root: s.form, code: hideRuntimeNames(s.code, unitClashes(s.code, proj.dir, runtimeNames, cache: namesCache))));
          screens.add({..._screenInfo(rel, s), 'fragmento': _isFragment(source, s.className)});
        }
      } catch (e, st) {
        crashes.add({'ficheiro': rel, 'erro': '${e.runtimeType}: $e'.split('\n').first, 'pilha': _stackTop(st)});
        logLine('  EXCEÇÃO em $rel: $e');
      }
    }
  } finally {
    await types.dispose();
  }
  for (final file in types.timedOut) {
    final note = typesTimeoutNote(p.relative(file, from: dest).replaceAll(r'\', '/'), defaultResolveLimit);
    notes.add(note);
    logLine('  $note');
  }
  // (o disjuntor: depois de 2 cortes seguidos o resto do pacote seguiu sem tipos)
  for (final root in types.disabledPackages) {
    final note = typesDisabledNote(p.relative(root, from: dest).replaceAll(r'\', '/'));
    notes.add(note);
    logLine('  $note');
  }
  final main = forms.where((f) => f.root.name == proj.mainForm).firstOrNull;
  if (main != null && main.root.children.isEmpty) {
    final imported = forms.where((f) => f.root.name != proj.mainForm && f.root.children.isNotEmpty).lastOrNull;
    if (imported != null) proj.mainForm = imported.root.name;
  }
  try {
    // (os avisos da gravação, como a propriedade com um número não finito que saiu, vão para as notas)
    await io.saveProject(proj, forms, log: (line, isError) {
      if (isError) notes.add('gravação: $line');
    });
  } catch (e, st) {
    final erro = '$e'.split('\n').first;
    crashes.add({'ficheiro': '(saveProject)', 'erro': erro, 'pilha': _stackTop(st)});
    logLine('  EXCEÇÃO na gravação (saveProject): $erro');
  }
  // Os formulários que a gravação não chegou a escrever: contam como não compilam e fecham o portão
  // (no cab6f41 o Infinity rebentou o saveProject a meio e os que ficaram por gravar contavam como
  // «compilam»; DECISÃO do Líder, 09/12).
  final unsaved = formsNotWritten(dest, [for (final s in screens) s['unidade']! as String]);
  r['porGravar'] = unsaved;
  if (unsaved.isNotEmpty) logLine('  ${unsavedNote(unsaved)}');
  for (final c in ambiguousScreens) {
    screenForms.remove(c);
    warnings.add('rotas: a classe de ecrã `$c` está em mais de um ficheiro: as rotas para ela ficaram fora do mapa');
  }
  r['rotas'] = writeRoutesForCopy(proj, foundRoutes, screenForms, warnings);
  r['ecras'] = screens;
  r['excecoes'] = crashes;
  r['avisos'] = warnings;
  // O interior dos widgets da app que os hosts chamam e o banco não conta (a «cobertura com
  // interior», ao lado da do banco; DECISÃO do Líder, 10/12). Só lê a cópia já gerada.
  try {
    final interior = interiorHosts(Directory(p.join(dest, 'lib')), {for (final s in screens) s['classe']! as String});
    r['interior'] = interior;
    if (interior['nota'] case final String nota) notes.add(nota); // (o teto de visitas: sem número)
  } catch (e, st) {
    // (uma exceção fora da conversão: vai às exceções e ao registo, e fecha o portão)
    final erro = '$e'.split('\n').first;
    notes.add('cobertura com interior: não se mediu ($erro)');
    crashes.add({'ficheiro': '(cobertura com interior)', 'erro': erro, 'pilha': _stackTop(st)});
    logLine('  EXCEÇÃO na cobertura com interior: $erro');
  }
  logLine('  ${screens.length} ecrãs, ${crashes.length} exceções');

  if (!analyse) return r;
  // pub get
  final pgOut = await pubGetHere();
  final pg = pgOut.result;
  File(p.join(dest, '_pubget.log')).writeAsStringSync(pubGet0Text(pgOut.attempts));
  if (pgOut.notMeasured) {
    r['naoMedido'] = 'pub get';
    r['pubGetErro'] = notMeasuredReason(pg, '_pubget.log');
    logLine('  NÃO MEDIDO (pub get): ${r['pubGetErro']}');
    return r;
  }
  if (pinBroken() case final String why) {
    r['naoMedido'] = 'pub get';
    r['pubGetErro'] = 'lock fixo: $why';
    logLine('  NÃO MEDIDO (lock fixo): $why');
    return r;
  }
  if (pgOut.offline && pg.exitCode == 0) {
    r['pubGetOffline'] = true;
    notes.add('pub get (análise): sem rede ao pub.dev, resolvido com --offline (da cache)');
  }
  r['pubGet'] = pg.exitCode == 0;
  if (pg.exitCode != 0) {
    final lines = '${pg.stdout}\n${pg.stderr}'.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    r['pubGetErro'] = lines
        .where((l) => !l.startsWith('Resolving') && !l.startsWith('Downloading'))
        .take(8)
        .join(' | ');
    logLine('  pub get FALHOU');
    return r;
  }
  // análise (sem os plugins do analisador que o projeto declara: o dart analyze corria-os, e são
  // código do projeto; o ACHADO da Segurança de 08/12)
  notes.addAll(neutralizeAnalyzerPlugins(dest));
  final an = await runTool(dartExe, ['analyze', '--format=machine', 'lib'], dest, const Duration(minutes: 10));
  final raw = '${an.stdout}\n${an.stderr}';
  File(p.join(dest, '_analyze.txt')).writeAsStringSync(raw);
  final diags = <Map<String, Object?>>[];
  for (final line in const LineSplitter().convert(raw)) {
    final m = RegExp(r'^(ERROR|WARNING|INFO)\|(\w+)\|(\w+)\|(.*?)\|(\d+)\|(\d+)\|(\d+)\|(.*)$').firstMatch(line.trim());
    if (m == null) continue;
    final file = m[4]!.replaceAll(r'\\', r'\').replaceAll(r'\:', ':');
    final relf = p.relative(file, from: dest).replaceAll(r'\', '/');
    final ln = int.parse(m[5]!);
    final zone = _zone(file, ln);
    diags.add({
      'sev': m[1],
      'tipo': m[2],
      'codigo': m[3]!.toLowerCase(),
      'ficheiro': relf,
      'linha': ln,
      'coluna': int.parse(m[6]!),
      'msg': m[8]!.replaceAll(r'\|', '|'),
      // O import de um pacote que o banco não conseguiu ir buscar não é erro do importador.
      'gerado':
          (relf.startsWith('lib/forms/') || relf.startsWith('lib/rad/')) &&
          !(m[3] == 'URI_DOES_NOT_EXIST' && dropped.any((d) => m[8]!.contains("'package:$d/"))),
      'zona': zone,
      'trecho': _line(file, ln),
    });
  }
  r['diagnosticos'] = diags;
  final errs = diags.where((x) => x['sev'] == 'ERROR');
  logLine('  análise: ${errs.length} erros (${errs.where((x) => x['gerado'] == true).length} no código gerado)');
  return r;
}

/// O código gerado do projeto (m4-importador-1-1-22): na cópia em [dest], com o pub get feito, corre o
/// build_runner quando o projeto o declara e faltam ficheiros gerados (`part 'x.g.dart'`), com o
/// limite de [buildRunnerLimit]. O resultado fica em r['buildRunner'] e, quando não correu bem, numa
/// nota do relatório do projeto: a falha nunca se cala.
Future<void> _buildRunner(String src, String dest, Map<String, Object?> r, List<String> notes) async {
  final plan = buildRunnerPlan(dest);
  if (plan.state == BuildRunnerState.naoPrecisa) return;
  // (só nos projetos da lista de confiança: o build_runner corre os construtores do projeto, código
  // dele; os corpora de terceiros ficam não testáveis, com o porquê)
  if (!trustedForExecution(src, readExecutionTrust(executionTrustFile()))) {
    r['buildRunner'] = buildRunnerUntrusted(missing: plan.missing.length);
    notes.add('código gerado: faltam ${plan.missing.length} ficheiros gerados e o build_runner não corre fora da lista de confiança: não testável (terceiros)');
    logLine('  build_runner: não corre (fora da lista de confiança; não testável: código gerado em falta)');
    return;
  }
  if (plan.state == BuildRunnerState.naoPode) {
    r['buildRunner'] = {'estado': 'naoPode', 'faltavam': plan.missing.length, 'motivo': plan.reason};
    notes.add('código gerado: ${plan.reason}');
    logLine('  build_runner: não pode correr (${plan.reason})');
    return;
  }
  final watch = Stopwatch()..start();
  final run = await runTool(flutterExe, ['pub', 'run', ...buildRunnerArgs], dest, buildRunnerLimit);
  final outcome = buildRunnerOutcome(
    exitCode: run.exitCode,
    seconds: watch.elapsed.inSeconds,
    output: '${run.stdout}\n${run.stderr}',
    // (acabar bem não prova que os gerados em falta apareceram: conta-se outra vez)
    stillMissing: run.exitCode == 0 ? generatedPartsMissing(p.join(dest, 'lib')).length : 0,
  )..['faltavam'] = plan.missing.length;
  r['buildRunner'] = outcome;
  logLine('  build_runner: ${outcome['estado']} (${plan.missing.length} ficheiros gerados em falta, ${outcome['segundos']} s)');
  if (outcome['estado'] != 'corrido') {
    final reason = '${outcome['motivo']}'.split('\n').last;
    notes.add('código gerado: o build_runner ${outcome['estado']} (${plan.missing.length} ficheiros em falta): $reason');
  }
}

/// importFlutterSource num isolate próprio (só strings vão para lá), com limite de tempo.
Future<FlutterImportResult> _importIsolated(
  String source,
  String sourceImport,
  Set<String> taken,
  ResolvedTypes resolved,
  Set<String> provided,
  ({
    Map<String, Set<String>> indirect,
    Map<String, String> extensions,
    Map<String, String> typeImports,
    Map<String, String> memberTypes,
    Map<String, double> maxWidths,
    Map<String, double> cards,
  })
  known,
  String file,
) => Isolate.run(
  () => importFlutterSource(
    source,
    sourceImport: sourceImport,
    taken: taken,
    resolved: resolved,
    provided: provided,
    indirect: known.indirect,
    extensions: known.extensions,
    typeImports: known.typeImports,
    memberTypes: known.memberTypes,
    maxWidths: known.maxWidths,
    cards: known.cards,
    chartCurrencies: chartCurrencyImports(file, source),
  ),
).timeout(const Duration(seconds: 60));

/// O mapa de rotas do go_router da app na cópia [proj] (o degrau 7, m7-importador-100-7): as rotas de
/// [found] cujo ecrã foi importado ([forms]: classe → formulário) vão para o rotas.json e para a unidade
/// lib/rad/rotas.g.dart, para os testes de comportamento navegarem pelo Application.openRoute. A cópia é
/// adotada, e aí a gravação do projeto não gera a unidade: escreve-a o banco. Só com rotas, e só se o mapa
/// passar a validação; os avisos vão para [warnings]. Devolve quantas rotas escreveu.
int writeRoutesForCopy(
  RadProject proj,
  List<List<FoundRoute>> found,
  Map<String, String> forms,
  List<String> warnings,
) {
  final routeWarnings = <String>[];
  final routes = routeMapFor(found, forms, routeWarnings);
  warnings.addAll(routeWarnings.map((w) => 'rotas: $w'));
  if (routes.isEmpty) return 0;
  final errors = validateRouteMap(routes, proj.forms.toSet());
  if (errors.isNotEmpty) {
    warnings.addAll(errors.map((e) => 'rotas (o mapa não foi escrito): $e'));
    return 0;
  }
  try {
    File(p.join(proj.dir, routesFile)).writeProjectText(proj.dir, encodeRouteMap(routes));
    final unit = File(p.join(proj.dir, routesUnitFile));
    unit.parent.createSync(recursive: true);
    unit.writeProjectText(proj.dir, generateRoutesUnit(routes));
  } on FileSystemException catch (e) {
    warnings.add('rotas (o mapa não foi escrito): ${e.message}');
    return 0;
  }
  return routes.length;
}

/// O widget original não tinha Scaffold (nem no State): era um pedaço de um ecrã, que no
/// original vivia dentro de outro (uma lista que rola, um separador). O teste de abertura do
/// portão abre esses numa janela alta, porque a altura que tinham era a que o pai lhes dava.
bool _isFragment(String source, String cls) {
  final starts = [
    RegExp('^class ${RegExp.escape(cls)} ', multiLine: true).firstMatch(source)?.start,
    RegExp('^class \\w+ extends State<${RegExp.escape(cls)}>', multiLine: true).firstMatch(source)?.start,
  ].nonNulls;
  if (starts.isEmpty) return false;
  for (final start in starts) {
    final end = source.indexOf('\n}', start);
    if ((end < 0 ? source.substring(start) : source.substring(start, end)).contains('Scaffold(')) return false;
  }
  return true;
}

Map<String, Object?> _screenInfo(String rel, ImportedScreen s) {
  final types = <String, int>{};
  for (final c in s.form.descendants) {
    types[c.type] = (types[c.type] ?? 0) + 1;
  }
  final hosts = _hostsOf(s.code);
  return {
    'ficheiro': rel,
    'classe': s.className,
    'form': s.form.name,
    'tipo': s.form.type,
    'unidade': unitName(s.form.name),
    'convertidos': s.converted,
    'hosts': s.hosted,
    'componentes': types,
    'hostsDetalhe': hosts,
    // As raízes dos hosts, com a origem e o motivo (m4-importador-1-1-36: o hosts_raiz.md do portão).
    'hostsRaiz': hostRootRows(rel, s, hosts: hosts),
    'nosEmHosts': hosts.fold<int>(0, (a, h) => a + (h['nos'] as int)),
    // Os hosts pelo nível (m4-importador-1-1-18): estruturado, com componentes convertidos lá dentro,
    // e opaco, só código. Os componentes dentro de um host estruturado contam como nativos.
    'hostsEstruturados': hostLevels(s.form).structured,
    'hostsOpacos': hostLevels(s.form).opaque,
    // Declarações com dynamic no código gerado (o que os tipos resolvidos devem baixar).
    'dynamic': RegExp(r'\bdynamic\b').allMatches(s.code).length,
    'todos': s.todos,
    // Os parâmetros do widget original, que viraram campos `late` (o portão dá-lhes valores de exemplo).
    // Só os do formulário ("dá-lhe o valor antes de show()"): os das molduras da mesma unidade
    // ("vem no construtor") são dados pelo código gerado.
    'parametros': [
      for (final m in RegExp(
        r'^\s+late (.+?) (\w+);\s*// era um parâmetro do widget: dá-lhe',
        multiLine: true,
      ).allMatches(s.code))
        {'tipo': m[1], 'nome': m[2]},
    ],
  };
}

/// Os builders dos TWidgetHost na unidade gerada: que construção ficou lá e
/// quantos widgets (chamadas a construtores com maiúscula) traz dentro.
List<Map<String, Object?>> hostsOfUnit(String code) => _hostsOf(code);

List<Map<String, Object?>> _hostsOf(String code) {
  final unit = parseString(content: code, throwIfDiagnostics: false).unit;
  final v = _HostFinder();
  unit.accept(v);
  return v.hosts;
}

class _HostFinder extends RecursiveAstVisitor<void> {
  final hosts = <Map<String, Object?>>[];

  /// A classe onde está o builder (o formulário ou uma moldura): dois hosts com o mesmo nome curto
  /// numa unidade (LOW 3 da revisão da 1-1-36).
  String? _class;

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final outer = _class;
    _class = node.namePart.typeName.lexeme;
    super.visitClassDeclaration(node);
    _class = outer;
  }
  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    final lhs = node.leftHandSide.toSource();
    final rhs = node.rightHandSide;
    if (lhs.endsWith('.builder') && rhs is FunctionExpression && rhs.body is ExpressionFunctionBody) {
      var e = (rhs.body as ExpressionFunctionBody).expression;
      // O Material transparente que o importador põe à volta dos hosts de um ficheiro em
      // package:material_ui não é um widget do original: não conta para a cobertura.
      if (e is MethodInvocation &&
          e.target == null &&
          e.methodName.name == 'Material' &&
          e.argumentList.arguments.length == 2 &&
          e.argumentList.arguments.first.toSource() == 'type: MaterialType.transparency') {
        final child = e.argumentList.arguments.last;
        if (child is NamedArgument && child.name.lexeme == 'child') e = child.argumentExpression;
      }
      // O mesmo para a lista que o importador põe à volta de um sliver que ficou num host.
      if (e is MethodInvocation &&
          e.target == null &&
          e.methodName.name == 'CustomScrollView' &&
          e.argumentList.arguments.first.toSource() == 'shrinkWrap: true') {
        final slivers = e.argumentList.arguments.last;
        if (slivers is NamedArgument && slivers.name.lexeme == 'slivers') {
          final list = slivers.argumentExpression;
          if (list is ListLiteral && list.elements.length == 1 && list.elements.single is Expression) {
            e = list.elements.single as Expression;
          }
        }
      }
      final counter = _WidgetCounter();
      e.accept(counter);
      final kind = _classify(e);
      // (o nome do host, `hostCard` de `hostCard.builder`: as raízes do relatório, 1-1-36)
      final target = node.leftHandSide;
      final name = target is PrefixedIdentifier
          ? target.prefix.name
          : (target is PropertyAccess ? target.target?.toSource().split('.').last : null);
      hosts.add({
        'tipo': kind,
        'nos': counter.n,
        'widgets': counter.types.toList(),
        'contagem': counter.counts,
        'nome': ?name,
        'classe': ?_class,
      });
    }
    super.visitAssignmentExpression(node);
  }
}

class _WidgetCounter extends RecursiveAstVisitor<void> {
  int n = 0;
  final types = <String>{};

  /// Quantas vezes aparece cada tipo (a soma é [n]).
  final counts = <String, int>{};
  void _add(String type) {
    n++;
    types.add(type);
    counts[type] = (counts[type] ?? 0) + 1;
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _add(node.constructorName.type.name.lexeme);
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final t = node.target;
    if (t == null && RegExp(r'^[A-Z]').hasMatch(node.methodName.name)) {
      _add(node.methodName.name);
    } else if (t is SimpleIdentifier && RegExp(r'^[A-Z]').hasMatch(t.name) && RegExp(r'^[A-Z]').hasMatch(t.name[0])) {
      // Image.asset(...), ListView.builder(...) — mas não Theme.of(context)
      // (as listas vivem em cobertura_interior.dart: a medida do interior conta com as mesmas regras;
      // o Application, a API do runtime da tradução do go_router, entrou no curto do degrau 7)
      if (!hostCounterSkipMethods.contains(node.methodName.name) && !hostCounterSkipTargets.contains(t.name)) {
        _add('${t.name}.${node.methodName.name}');
      }
    }
    super.visitMethodInvocation(node);
  }
}

String _classify(Expression e) {
  if (e is ParenthesizedExpression) return _classify(e.expression);
  if (e is ConditionalExpression) return '<condicional ?:>';
  String? typeOf(Expression x) {
    if (x is InstanceCreationExpression) {
      final c = x.constructorName.name?.name;
      return c == null ? x.constructorName.type.name.lexeme : '${x.constructorName.type.name.lexeme}.$c';
    }
    if (x is MethodInvocation) {
      final t = x.target;
      if (t == null && RegExp(r'^[A-Z]').hasMatch(x.methodName.name)) return x.methodName.name;
      if (t is SimpleIdentifier && RegExp(r'^[A-Z]').hasMatch(t.name)) return '${t.name}.${x.methodName.name}';
    }
    return null;
  }

  final t = typeOf(e);
  if (t != null) {
    // O host gerado para filhos em código: Column(children: [<for/spread/if-else>]).
    if (t == 'Column' || t == 'Row') {
      final args = e is InstanceCreationExpression ? e.argumentList : (e as MethodInvocation).argumentList;
      if (args.arguments.length == 1) {
        final a = args.arguments.first;
        if (a is NamedArgument && a.name.lexeme == 'children') {
          final l = a.argumentExpression;
          if (l is ListLiteral && l.elements.length == 1 && l.elements.first is! Expression) {
            final el = l.elements.first;
            if (el is ForElement) return '<filhos: for (...)>';
            if (el is SpreadElement) {
              final inner = el.expression;
              final s = inner.toSource();
              if (RegExp(r'\.map\(').hasMatch(s)) return '<filhos: ...x.map(...)>';
              return '<filhos: ...spread>';
            }
            if (el is IfElement) return el.elseElement != null ? '<filhos: if/else>' : '<filhos: if com for/spread>';
            return '<filhos: ${el.runtimeType}>';
          }
        }
      }
    }
    return t;
  }
  if (e is MethodInvocation) {
    if (e.target == null) return '<chamada a método local _x()>';
    final s = e.toSource();
    if (RegExp(r'\.map\(').hasMatch(s) && RegExp(r'\.toList\(\)$').hasMatch(s)) return '<x.map(...).toList()>';
    return '<chamada .${e.methodName.name}()>';
  }
  if (e is SimpleIdentifier || e is PrefixedIdentifier || e is PropertyAccess) return '<variável/campo>';
  if (e is ListLiteral) return '<lista>';
  if (e is FunctionExpressionInvocation) return '<invocação de função>';
  if (e is SwitchExpression) return '<switch expression>';
  if (e is BinaryExpression) return '<expressão binária (?? …)>';
  return '<${e.runtimeType.toString().replaceAll('Impl', '')}>';
}

// ---------------------------------------------------------------- utilidades

void _copyTree(Directory from, Directory to, {bool top = false}) {
  to.createSync(recursive: true);
  for (final e in from.listSync(followLinks: false)) {
    final name = p.basename(e.path);
    if (e is Directory) {
      if (_skipAny.contains(name) || (top && _skipTop.contains(name))) continue;
      _copyTree(e, Directory(p.join(to.path, name)));
    } else if (e is File) {
      if (top && (name == 'pubspec.lock' || name.endsWith('.radproj') || name.startsWith('importacao_'))) continue;
      e.copySync(p.join(to.path, name));
    }
  }
}

void _ensureFlutterTest(File pubspec) {
  final t = pubspec.readAsStringSync();
  if (RegExp(r'^\s+flutter_test:', multiLine: true).hasMatch(t)) return;
  const dep = '  flutter_test:\n    sdk: flutter\n';
  final m = RegExp(r'^dev_dependencies:[ \t]*\r?\n', multiLine: true).firstMatch(t);
  pubspec.writeAsStringSync(
    m == null ? '${t.trimRight()}\ndev_dependencies:\n$dep' : t.replaceRange(m.end, m.end, dep),
  );
}

/// As dependências `path:` de um pubspec ([text]) com o caminho absoluto a partir de [origDir] (a
/// cópia fica noutra pasta), e quantas mudaram. Só as dependências path: o `path` de dentro de uma
/// dependência `git:` é o subdiretório no repositório e o pub exige-o relativo (reescrito, o pub get
/// falhava: finamp/isar, io_flip/flame, pilipala/media_kit_libs_video). A mãe de cada `path:` é a
/// linha anterior com menos indentação (sem contar as vazias e os comentários).
(String, int) absolutePathDeps(String text, String origDir) {
  final pathLine = RegExp(r'''^(\s+path:\s*)(['"]?)([^'"\n#]+?)\2(\s*(?:#.*)?)$''');
  final lines = text.split('\n');
  int indent(String l) => l.length - l.trimLeft().length;
  // A linha anterior a [i] com menos indentação do que [ind] (sem as vazias e os comentários).
  int? above(int i, int ind) {
    for (var j = i - 1; j >= 0; j--) {
      final t = lines[j].trim();
      if (t.isEmpty || t.startsWith('#')) continue;
      if (indent(lines[j]) < ind) return j;
    }
    return null;
  }

  var n = 0;
  for (var i = 0; i < lines.length; i++) {
    final cr = lines[i].endsWith('\r');
    final line = cr ? lines[i].substring(0, lines[i].length - 1) : lines[i];
    final m = pathLine.firstMatch(line);
    if (m == null) continue;
    final v = m[3]!.trim();
    if (p.isAbsolute(v)) continue;
    // (debaixo de uma secção de topo, `  path: ^1.9.0` é o pacote path com a versão; debaixo de um
    // pacote é sempre um caminho, mesmo sem barra: o `path: api` do flutter_news_example ficava
    // relativo e o pacote vinha por duas origens, a da cópia e a da origem)
    final parent = above(i, indent(line));
    if (parent == null || indent(lines[parent]) == 0) continue;
    // (só nas secções de dependências: um `path:` de um asset ou da configuração de uma ferramenta
    // aponta para ficheiros da própria cópia, e absoluto deixava de os achar)
    var top = parent;
    while (indent(lines[top]) > 0) {
      final up = above(top, indent(lines[top]));
      if (up == null) break;
      top = up;
    }
    final section = lines[top].trim().replaceFirst(RegExp(r'\s*:.*$'), '');
    if (!const {'dependencies', 'dev_dependencies', 'dependency_overrides'}.contains(section)) continue;
    // (um `git:` debaixo de um pacote é a fonte git; debaixo de uma secção de topo, como
    // `dependencies:`, é um pacote chamado git, e o path dele é uma dependência path)
    if (RegExp(r'^git\s*:').hasMatch(lines[parent].trim())) {
      final grand = above(parent, indent(lines[parent]));
      if (grand != null && indent(lines[grand]) > 0) continue;
    }
    n++;
    final abs = p.normalize(p.join(origDir, v)).replaceAll(r'\', '/').replaceAll("'", "''");
    lines[i] = "${m[1]}'$abs'${m[4]}${cr ? '\r' : ''}";
  }
  return (lines.join('\n'), n);
}

void _fixPaths(File f, String origDir, List<String> notes) {
  var (t, n) = absolutePathDeps(f.readAsStringSync(), origDir);
  if (RegExp(r'^resolution:\s*workspace', multiLine: true).hasMatch(t)) {
    t = t.replaceAll(RegExp(r'^resolution:\s*workspace\s*$', multiLine: true), '');
    notes.add('${p.basename(f.path)}: tirado "resolution: workspace"');
  }
  if (n > 0) notes.add('${p.basename(f.path)}: $n dependência(s) path: passaram a absolutas');
  f.writeAsStringSync(t);
}

/// "3.13.0" a partir de Platform.version ("3.13.7 (stable) …").
String _sdkVersion() {
  final m = RegExp(r'^(\d+)\.(\d+)').firstMatch(Platform.version);
  return m == null ? '3.9.0' : '${m[1]}.${m[2]}.0';
}

String _synthPubspec(String dir, String slug, List<String> notes) {
  final lib = Directory(p.join(dir, 'lib'));
  final pkgs = <String, Set<String>>{};
  if (lib.existsSync()) {
    for (final f in filesUnder(lib).where((f) => f.path.endsWith('.dart'))) {
      for (final m in RegExp(
        r'''(?:import|export)\s+['"]package:([a-z0-9_]+)/([^'"]+)['"]''',
      ).allMatches(f.readAsStringSync())) {
        (pkgs[m[1]!] ??= {}).add(m[2]!);
      }
    }
  }
  String? self;
  for (final e in pkgs.entries) {
    if (e.value.every((rest) => File(p.join(lib.path, rest)).existsSync())) {
      self = e.key;
      break;
    }
  }
  final name = self ?? slug;
  final b = StringBuffer()
    ..writeln('name: $name')
    ..writeln('description: pubspec sintetizado pelo banco de importação do DartRAD')
    ..writeln("publish_to: 'none'")
    ..writeln('environment:')
    // Os exemplos do flutter/samples acompanham o Dart estável: com uma versão de linguagem
    // antiga, o que usam de novo (parâmetros nomeados privados, 3.12) dava erros que não
    // são do importador. Fica a versão do SDK que está a correr.
    ..writeln('  sdk: ^${_sdkVersion()}')
    ..writeln('dependencies:')
    ..writeln('  flutter:')
    ..writeln('    sdk: flutter');
  final deps = <String>[];
  for (final k in pkgs.keys.toList()..sort()) {
    if (k == name || k == 'flutter') continue;
    if (_sdkPackages.contains(k)) {
      b
        ..writeln('  $k:')
        ..writeln('    sdk: flutter');
    } else if (_gitPackages[k] case (final url, final path, final ref)) {
      b
        ..writeln('  $k:')
        ..writeln('    git:')
        ..writeln('      url: $url')
        ..writeln('      path: $path')
        ..writeln('      ref: $ref');
      notes.add('pubspec sintetizado: `$k` não está no pub.dev; vem do repositório git do original ($url)');
    } else {
      b.writeln('  $k: any');
    }
    deps.add(k);
  }
  b
    ..writeln('flutter:')
    ..writeln('  uses-material-design: true');
  if (pkgs.containsKey('flutter_localizations')) b.writeln('  generate: true');
  notes.add('pubspec sintetizado (o acervo não o tem): name $name, deps ${deps.isEmpty ? '—' : deps.join(', ')}');
  return b.toString();
}

/// O evento com que o `flutter test --reporter json` diz que acabou (ver [runTool]).
const testsDone = '"type":"done"';

/// Uma saída presa (ver [runTool]): diz-se na consola e acrescenta-se uma linha (data em UTC,
/// projeto, o que corria, segundos) a `<temp>/dartrad_portao/saidas_presas.log`, para se saber
/// com que frequência acontece. [log] muda o ficheiro (nos testes).
void logStuck(String project, String what, int seconds, {String? log}) {
  final file = File(log ?? p.join(Directory.systemTemp.path, 'dartrad_portao', 'saidas_presas.log'));
  stdout.writeln('  SAÍDA PRESA: $project ($what) acabou os testes mas não saiu; parado aos $seconds s e contado.');
  try {
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(
      '${DateTime.now().toUtc().toIso8601String()}\t$project\t$what\t$seconds\n',
      mode: FileMode.append,
    );
  } on FileSystemException catch (e) {
    stderr.writeln('Não consegui registar a saída presa em ${file.path}: ${e.message}');
  }
}

/// Corre [exe] em [cwd] e devolve a saída; passado [limit], mata a árvore do processo e devolve
/// o código -1 com o que já tinha saído.
///
/// [doneMarker]: o texto com que o processo diz que acabou (o evento `"type":"done"` do
/// `flutter test --reporter json`). Visto ele, se o processo não sair em [grace], está preso só
/// na saída (aconteceu: os testes acabados e escritos, o `flutter test` parado com um dartvm
/// filho, e o portão à espera para sempre). Mata-se a árvore, chama-se [onStuck] com os segundos
/// desde o arranque, e o código é o do marcador: 0 se a linha dele traz `"success":true`, senão 1.
/// Sem o marcador, o limite conta como falha (faltam resultados).
///
/// O processo corre código do projeto medido (o ACHADO da Segurança de 08/12): sem shell e com o
/// ambiente reduzido do portão ([portaoEnvironment] de [environmentFrom], por omissão o do
/// portão), sem as chaves nem os tokens do utilizador. Um .bat (o flutter e o dart do Flutter, que
/// o Windows corre pelo cmd) com uma pasta ou um argumento que o cmd interpretaria é recusado: o
/// código 2, sem arrancar.
/// Mata a árvore do processo [pid] e só depois o próprio processo ([kill], o `proc.kill`): com o pai já
/// morto, o taskkill /T não encontra os filhos. O processo de cima morre mesmo que matar a árvore lance
/// (o erro segue depois). [killTree] troca a forma de matar a árvore (nos testes).
void killTreeThenProcess(int pid, bool Function(ProcessSignal) kill, {void Function(int pid)? killTree}) {
  try {
    (killTree ?? _killTreeOf)(pid);
  } finally {
    kill(ProcessSignal.sigkill);
  }
}

/// A árvore de [pid]: o taskkill pelo caminho completo do System32 (um taskkill.exe na pasta da cópia
/// nunca corre) ou, fora do Windows, a árvore do ps.
void _killTreeOf(int pid) {
  if (Platform.isWindows) {
    Process.runSync(systemTool('taskkill'), ['/F', '/T', '/PID', '$pid']);
  } else {
    killPosixTree(pid);
  }
}

/// O texto do _pubget0.log: cada tentativa do primeiro pub get (o pubspec sintetizado pode tentar
/// outra vez sem um pacote), com o código de saída, a saída e os erros.
/// As unidades de [units] cujo formulário não ficou gravado em [dest] (sem `lib/forms/<unidade>.dart`),
/// por ordem.
List<String> formsNotWritten(String dest, Iterable<String> units) => [
  for (final u in units)
    if (!File(p.join(dest, 'lib', 'forms', '$u.dart')).existsSync()) u,
]..sort();

/// O aviso quando o projeto de origem [src] já traz unidades `.dart` em lib/forms: a cópia fica com
/// elas, e uma delas com o nome de um formulário que a gravação não escreveu esconderia esse
/// «por gravar» ([formsNotWritten] só vê se o ficheiro existe). Null sem nenhuma.
String? existingFormsNote(String src) {
  final dir = Directory(p.join(src, 'lib', 'forms'));
  if (!dir.existsSync()) return null;
  final n = filesUnder(dir).where((f) => f.path.endsWith('.dart')).length;
  if (n == 0) return null;
  return 'a origem já tem $n ficheiro(s) .dart em lib/forms: um formulário por gravar com o mesmo nome '
      'passaria por gravado';
}

/// A linha do registo para os formulários que ficaram por gravar (os seis primeiros, pelo nome).
String unsavedNote(List<String> units) =>
    '${units.length} formulários por gravar (contam como não compilam): '
    '${units.take(6).join(', ')}${units.length > 6 ? ', …' : ''}';

/// Se o pub get falhou por falta de rede: um sinal de rede na saída (socket error, host lookup,
/// ligação recusada, fechada ou esgotada) ou o pub get pendurado (-1: passou o limite de tempo).
/// O código 69 sozinho não chega: o pub sai com ele também quando um pacote não existe (o menubar do
/// pubspec sintetizado), num erro de git ou num HTTP 4xx, e isso é uma falha do projeto (HIGH 1 da
/// Segurança).
bool isNetworkFailure(ProcessResult r) {
  if (r.exitCode == 0) return false;
  if (r.exitCode == -1) return true;
  final out = '${r.stdout ?? ''}\n${r.stderr ?? ''}'.toLowerCase();
  if (out.contains('could not find package') || out.contains('git error') || RegExp(r'http status 4\d\d').hasMatch(out)) {
    return false;
  }
  return const [
    'socket error',
    'failed host lookup',
    'connection refused',
    'connection closed',
    'timed out',
    'handshake',
    'os error',
  ].any(out.contains);
}

/// A razão de um pub get que ficou NÃO MEDIDO: o código e as últimas linhas da última tentativa
/// (a do --offline), não um «sem rede» que se presume (MEDIUM 4 da Segurança).
String notMeasuredReason(ProcessResult last, String log) {
  final lines = '${last.stdout ?? ''}\n${last.stderr ?? ''}'
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty && !l.startsWith('Resolving'))
      .toList();
  final tail = lines.length > 3 ? lines.sublist(lines.length - 3) : lines;
  return 'pub get sem rede e o --offline falhou (código ${last.exitCode}): ${tail.join(' | ')} (registo em $log)';
}

/// O que deu um [resilientPubGet]: a última tentativa, todas, se foi a do --offline e se o projeto
/// fica «NÃO MEDIDO (pub get)» (a rede falhou e nem a cache chegou).
typedef PubGetOutcome = ({ProcessResult result, List<ProcessResult> attempts, bool offline, bool notMeasured});

/// O pub get que a rede não deita abaixo (DECISÃO do Líder, 10/12, depois do portão 7c3ecabc):
/// (1) o normal; (2) se falhar por rede, outra vez depois de [wait]; (3) depois com `--offline` (da
/// cache do pub); (4) se ainda falhar, [PubGetOutcome.notMeasured]. Um erro que não é de rede volta
/// logo (é uma falha do projeto, como antes). [run] corre o flutter com os argumentos.
Future<PubGetOutcome> resilientPubGet(
  Future<ProcessResult> Function(List<String> args) run,
  List<String> pubGet, {
  Duration wait = const Duration(seconds: 30),
  Future<void> Function(Duration)? sleep,
}) async {
  final attempts = <ProcessResult>[];
  var r = await run(pubGet);
  attempts.add(r);
  if (!isNetworkFailure(r)) return (result: r, attempts: attempts, offline: false, notMeasured: false);
  await (sleep ?? Future<void>.delayed)(wait);
  r = await run(pubGet);
  attempts.add(r);
  if (!isNetworkFailure(r)) return (result: r, attempts: attempts, offline: false, notMeasured: false);
  r = await run([...pubGet, '--offline']);
  attempts.add(r);
  return (result: r, attempts: attempts, offline: true, notMeasured: r.exitCode != 0);
}

/// O pub get do caminho oficial do portão: uma só chamada com `--offline` (da cache), sem espera, sem segunda
/// tentativa e sem ir à rede (m5-ide-1-2-17). Se faltar um pacote na cache, o projeto fica NÃO MEDIDO.
Future<PubGetOutcome> offlineOnlyPubGet(Future<ProcessResult> Function(List<String> args) run, List<String> pubGet) async {
  final r = await run([...pubGet, '--offline']);
  return (result: r, attempts: [r], offline: true, notMeasured: r.exitCode != 0);
}

const noTypes = 'AMBIENTE: sem tipos resolvidos';

/// O portão corre em Dart e o relançamento com APPDATA isolado pode ter ficado
/// à espera no processo pai. Só se desconta a cadeia de lançamento, nunca os
/// filhos (incluindo os dos restantes projetos a correr em paralelo).
bool machineBusy(String processes, int self) {
  final parents = <int, int>{}, active = <int>{};
  for (final line in const LineSplitter().convert(processes)) {
    final cols = line.trim().split(RegExp(r'\s+'));
    if (cols.length < 3) continue;
    final id = int.tryParse(cols[0]), parent = int.tryParse(cols[1]);
    if (id == null || parent == null) continue;
    parents[id] = parent;
    final name = cols[2].toLowerCase().replaceFirst(RegExp(r'\.exe$'), '');
    if (const {'dart', 'dartaotruntime', 'dartvm', 'flutter_tester', 'flutter.bat', 'flutter'}.contains(name)) {
      active.add(id);
    }
  }
  if (!parents.containsKey(self)) return true;
  for (int? id = self; id != null && id != 0; id = parents.remove(id)) {
    active.remove(id);
  }
  return active.isNotEmpty;
}

Future<bool> _busy() async {
  // O flutter.bat aparece como cmd.exe. A linha de comando nunca sai da consulta.
  const query = r'''
$ErrorActionPreference = 'Stop'
Get-CimInstance Win32_Process -Property ProcessId,ParentProcessId,Name,CommandLine | ForEach-Object {
  $name = $_.Name
  if ($name -eq 'cmd.exe' -and $_.CommandLine -match '\bflutter\.bat\b') { $name = 'flutter.bat' }
  "$($_.ProcessId) $($_.ParentProcessId) $name"
}''';
  final r = await runTool(
    Platform.isWindows ? systemTool('powershell') : '/bin/ps',
    Platform.isWindows ? ['-NoProfile', '-NonInteractive', '-Command', query] : ['-eo', 'pid=,ppid=,comm='],
    Directory.current.path,
    const Duration(seconds: 10),
  );
  return r.exitCode != 0 || machineBusy(r.stdout as String, pid);
}

/// Uma leitura falhada não prova que a máquina esteja livre. Esgotado o
/// limite, não se arrisca outra chamada nem se dá o projeto por medido.
Future<bool> waitForQuietMachine({
  Future<bool> Function() busy = _busy,
  Duration Function()? elapsed,
  Future<void> Function(Duration) sleep = Future<void>.delayed,
}) async {
  final watch = Stopwatch()..start();
  Duration now() => elapsed?.call() ?? watch.elapsed;
  Duration? since;
  while (now() < const Duration(minutes: 10)) {
    try {
      if (await busy()) {
        since = null;
      } else {
        since ??= now();
        if (now() - since >= const Duration(seconds: 60)) return true;
      }
    } on ProcessException catch (e) {
      logLine('  Não se pôde verificar a máquina: $e');
      return false;
    }
    await sleep(const Duration(seconds: 1));
  }
  logLine('  Não houve 60 segundos seguidos com a máquina livre.');
  return false;
}

/// O primeiro pub get do portão tem no máximo duas tentativas, mesmo num erro
/// de rede. Preserva --no-precompile e o modo só de leitura da cache dos exemplos.
Future<PubGetOutcome> gatePubGet(
  Future<ProcessResult> Function(List<String>) run,
  List<String> pubGet, {
  required bool offline,
  required Future<bool> Function() waitForIdle,
}) async {
  final args = [...pubGet, if (offline) '--offline'];
  Future<ProcessResult> attempt() async {
    try {
      return await run(args);
    } on ProcessException catch (e) {
      return ProcessResult(0, -1, '', e.message);
    }
  }

  final attempts = [await attempt()];
  if (attempts.last.exitCode != 0 && await waitForIdle()) attempts.add(await attempt());
  final last = attempts.last;
  return (
    result: last,
    attempts: attempts,
    offline: offline,
    notMeasured: last.exitCode != 0 && (offline || isNetworkFailure(last)),
  );
}

String pubGet0Text(List<ProcessResult> attempts) => [
  for (final (i, a) in attempts.indexed) '== tentativa ${i + 1} (código ${a.exitCode})\n${a.stdout ?? ''}\n${a.stderr ?? ''}',
].join('\n');

Future<ProcessResult> runTool(
  String exe,
  List<String> args,
  String cwd,
  Duration limit, {
  String? doneMarker,
  Duration grace = const Duration(seconds: 30),
  void Function(int seconds)? onStuck,
  Map<String, String>? environmentFrom,
}) async {
  final started = Stopwatch()..start();
  final batch = RegExp(r'\.(bat|cmd)$', caseSensitive: false).hasMatch(exe);
  if (batch && (!safeForBatchLine(cwd) || args.any((a) => !safeForBatchArg(a)))) {
    return ProcessResult(0, 2, '', 'caminho recusado para o $exe (o cmd interpretaria): $cwd ${args.join(' ')}');
  }
  final proc = await Process.start(
    exe,
    args,
    workingDirectory: cwd,
    environment: portaoEnvironment(environmentFrom ?? Platform.environment),
    includeParentEnvironment: false,
  );
  final out = StringBuffer(), err = StringBuffer();
  final outDone = Completer<void>(), errDone = Completer<void>(), marked = Completer<String>();
  proc.stdout
      .transform(const Utf8Decoder(allowMalformed: true))
      .listen(
        (s) {
          out.write(s);
          if (doneMarker != null && !marked.isCompleted && s.contains(doneMarker)) {
            final line = s.split('\n').lastWhere((l) => l.contains(doneMarker), orElse: () => s);
            marked.complete(line);
          }
        },
        onDone: outDone.complete,
        onError: (_) {},
      );
  proc.stderr
      .transform(const Utf8Decoder(allowMalformed: true))
      .listen(err.write, onDone: errDone.complete, onError: (_) {});
  // (primeiro a árvore e só depois o processo: com o pai já morto, o taskkill /T não encontra os
  // filhos, que ficavam vivos e presos à pasta, os órfãos de 06/12)
  // (fora do Windows, a árvore sai do ps: só com o proc.kill os filhos ficavam órfãos)
  void killTree() => killTreeThenProcess(proc.pid, proc.kill);

  // O que acontece primeiro: o processo sai, o limite passa, ou o marcador aparece e o processo
  // continua vivo depois da folga. (Com Timers, que se cancelam: um Future.delayed do limite
  // mantinha o programa vivo até ele passar.)
  final first = Completer<(String, int)>();
  void finish(String how, int code) {
    if (!first.isCompleted) first.complete((how, code));
  }

  unawaited(proc.exitCode.then((c) => finish('saiu', c)));
  final limitTimer = Timer(limit, () => finish('limite', -1));
  Timer? graceTimer;
  unawaited(
    marked.future.then((line) {
      graceTimer = Timer(grace, () => finish('preso', line.contains('"success":true') ? 0 : 1));
    }),
  );
  final (how, code) = await first.future;
  limitTimer.cancel();
  graceTimer?.cancel();
  if (how != 'saiu') {
    killTree();
    if (how == 'preso') onStuck?.call(started.elapsed.inSeconds);
  }
  // (um neto que ficou com o tubo aberto não deixa a leitura acabar: não se espera para sempre)
  const drain = Duration(seconds: 10);
  await Future.wait([outDone.future, errDone.future]).timeout(drain, onTimeout: () => const []);
  return ProcessResult(proc.pid, code, out.toString(), err.toString());
}

final _lineCache = <String, List<String>>{};
String _line(String file, int ln) {
  final lines = _lineCache.putIfAbsent(file, () {
    try {
      return File(file).readAsLinesSync();
    } catch (_) {
      return const [];
    }
  });
  if (ln < 1 || ln > lines.length) return '';
  final s = lines[ln - 1].trim();
  return s.length > 180 ? '${s.substring(0, 180)}…' : s;
}

/// Em que parte da unidade gerada caiu a linha.
String _zone(String file, int ln) {
  final f = file.replaceAll(r'\', '/');
  if (f.contains('/lib/rad/')) return 'runtime lib/rad';
  if (!f.contains('/lib/forms/')) return 'fora do gerado';
  if (f.endsWith('.g.dart')) return 'base gerada (.g.dart)';
  final lines = _lineCache.putIfAbsent(file, () {
    try {
      return File(file).readAsLinesSync();
    } catch (_) {
      return const [];
    }
  });
  for (var i = ln - 1; i >= 0 && i < lines.length; i--) {
    final l = lines[i];
    if (l.startsWith('// ---- Copiado')) return 'declarações privadas copiadas';
    if (l.startsWith('    ') && l.contains('.builder = (context) =>')) return 'TWidgetHost.builder';
    if (l.startsWith('class ')) return 'cabeçalho da classe';
    if (l.startsWith('import ') || l.startsWith('export ')) return 'imports';
    if (l.startsWith('  ') &&
        !l.startsWith('   ') &&
        l.trim().isNotEmpty &&
        !l.trim().startsWith('//') &&
        !l.trim().startsWith('}')) {
      final t = l.trim();
      if (t.startsWith('void formCreate')) return 'formCreate (initState)';
      if (t.startsWith('void formClose')) return 'formClose (dispose)';
      if (t.startsWith('void _updateTexts')) return '_updateTexts (textos/estado)';
      if (t.startsWith('void _prepareBuild')) return '_prepareBuild (código do build)';
      if (RegExp(r'^void \w+\(TComponent sender\)').hasMatch(t)) return 'handler de evento';
      if (t.contains('// era uma variável do build()')) return 'campo (variável do build)';
      if (t.contains('// era um parâmetro do widget')) return 'campo (parâmetro do widget)';
      return 'membro copiado do State';
    }
  }
  return 'topo do ficheiro';
}

List<String> _stackTop(StackTrace st) =>
    st.toString().split('\n').where((l) => l.trim().isNotEmpty).take(6).map((l) => l.trim()).toList();

// ---------------------------------------------------------------- resumo

/// O resumo do banco. [flutterClasses]: as classes públicas do SDK do Flutter para o ganho por grupo (as
/// desta máquina, se não vierem; os testes passam as suas, para não ler o SDK).
Map<String, Object?> buildSummary(List<Map<String, Object?>> results, {Set<String>? flutterClasses}) {
  final hostTypes = <String, Map<String, Object?>>{}; // tipo → {n, nos, projetos}
  final todoCats = <String, Map<String, Object?>>{};
  final traversed = <String, Map<String, Object?>>{};
  final colors = <String, Map<String, Object?>>{};
  final errCodes = <String, Map<String, Object?>>{};
  final errZones = <String, int>{};
  void bump(
    Map<String, Map<String, Object?>> h,
    String k,
    String proj, {
    int nodes = 0,
    Map<String, Object?>? example,
  }) {
    final e = h.putIfAbsent(k, () => {'n': 0, 'nos': 0, 'projetos': <String>{}, 'exemplos': <Map<String, Object?>>[]});
    e['n'] = (e['n'] as int) + 1;
    e['nos'] = (e['nos'] as int) + nodes;
    (e['projetos'] as Set<String>).add(proj);
    final ex = e['exemplos'] as List<Map<String, Object?>>;
    if (example != null && ex.length < 3 && !ex.any((x) => x['projeto'] == proj)) ex.add(example);
  }

  final table = <Map<String, Object?>>[];
  for (final r in results) {
    final name = r['nome']! as String;
    final screens = (r['ecras'] as List? ?? const []).cast<Map<String, Object?>>();
    var conv = 0, hosts = 0, hostNodes = 0;
    final comps = <String, int>{};
    for (final s in screens) {
      conv += s['convertidos']! as int;
      hosts += s['hosts']! as int;
      hostNodes += s['nosEmHosts']! as int;
      (s['componentes']! as Map).forEach((k, v) => comps[k as String] = (comps[k] ?? 0) + (v as int));
      for (final h in (s['hostsDetalhe']! as List).cast<Map<String, Object?>>()) {
        bump(hostTypes, h['tipo']! as String, name, nodes: h['nos']! as int);
      }
      for (final t in (s['todos']! as List).cast<String>()) {
        final tv = RegExp(r'^O widget `(\w+)` à volta foi retirado').firstMatch(t);
        if (tv != null) bump(traversed, tv[1]!, name);
        final cv = RegExp(r'^Cor `(.*)` não convertida').firstMatch(t);
        if (cv != null) bump(colors, _normColor(cv[1]!), name);
        bump(todoCats, _normTodo(t), name);
      }
    }
    final diags = (r['diagnosticos'] as List? ?? const []).cast<Map<String, Object?>>();
    final errs = diags.where((d) => d['sev'] == 'ERROR').toList();
    final genErrs = errs.where((d) => d['gerado'] == true).toList();
    for (final d in genErrs) {
      bump(
        errCodes,
        d['codigo']! as String,
        name,
        example: {
          'projeto': name,
          'ficheiro': d['ficheiro'],
          'linha': d['linha'],
          'msg': d['msg'],
          'trecho': d['trecho'],
          'zona': d['zona'],
        },
      );
      errZones[d['zona']! as String] = (errZones[d['zona']] ?? 0) + 1;
    }
    final topMsgs = <String, int>{};
    for (final d in genErrs) {
      final k = '${d['codigo']}: ${_normMsg(d['msg']! as String)}';
      topMsgs[k] = (topMsgs[k] ?? 0) + 1;
    }
    final native = comps.entries.where((e) => e.key != 'TWidgetHost').fold<int>(0, (a, e) => a + e.value);
    table.add({
      'nome': name,
      'origem': r['origem'],
      'candidatos': r['candidatos'],
      'ecras': screens.length,
      'convertidos': conv,
      'hosts': hosts,
      'cobertura': conv + hosts == 0 ? null : conv / (conv + hosts),
      'nosEmHosts': hostNodes,
      'coberturaPorNos': conv + hostNodes == 0 ? null : conv / (conv + hostNodes),
      'nosPorContar': (r['interior'] as Map?)?['nosPorContar'],
      'hostsComWidgetsDaApp': (r['interior'] as Map?)?['hostsComWidgetsDaApp'],
      'coberturaComInterior': coberturaComInterior(conv, hostNodes, (r['interior'] as Map?)?['nosPorContar'] as int?),
      'componentesNativos': native,
      'dynamic': screens.fold<int>(0, (a, e) => a + ((e['dynamic'] as int?) ?? 0)),
      'tiposResolvidos': r['tiposResolvidos'],
      'componentesPorTipo': Map.fromEntries(comps.entries.toList()..sort((a, b) => b.value.compareTo(a.value))),
      'excecoes': (r['excecoes'] as List? ?? const []).length,
      'pubGet': r['pubGet'],
      'pubGetErro': r['pubGetErro'],
      if (r['naoMedido'] != null) 'naoMedido': r['naoMedido'],
      if (r['pubGetOffline'] == true) 'pubGetOffline': true,
      'erros': r['diagnosticos'] == null ? null : errs.length,
      'errosGerado': r['diagnosticos'] == null ? null : genErrs.length,
      'errosFora': r['diagnosticos'] == null ? null : errs.length - genErrs.length,
      'avisosGerado': diags.where((d) => d['sev'] == 'WARNING' && d['gerado'] == true).length,
      'topErrosGerado': _sorted(topMsgs).take(5).map((e) => '${e.value}× ${e.key}').toList(),
      'falhaGeral': r['falhaGeral'],
      'notas': r['notas'],
      'segundos': r['segundos'],
    });
  }
  List<Map<String, Object?>> hist(Map<String, Map<String, Object?>> h) {
    final l = h.entries.toList()..sort((a, b) => (b.value['n'] as int).compareTo(a.value['n'] as int));
    return [
      for (final e in l)
        {
          'chave': e.key,
          'n': e.value['n'],
          'nos': e.value['nos'],
          'projetos': (e.value['projetos'] as Set<String>).toList()..sort(),
          if ((e.value['exemplos'] as List).isNotEmpty) 'exemplos': e.value['exemplos'],
        },
    ];
  }

  final hostSummary = hostTables(results, flutterClasses: flutterClasses);
  // O total com o interior: só quando todos os projetos o têm (um resumo antigo junto com --so fica —).
  final measured = table.every((t) => t['nosPorContar'] != null);
  final tConv = table.fold<int>(0, (a, t) => a + (t['convertidos']! as int));
  final tNodes = table.fold<int>(0, (a, t) => a + (t['nosEmHosts']! as int));
  final tHidden = measured ? table.fold<int>(0, (a, t) => a + (t['nosPorContar']! as int)) : null;
  hostSummary['totaisHosts'] = {
    ...(hostSummary['totaisHosts']! as Map<String, Object?>),
    'nosPorContar': tHidden,
    'coberturaComInterior': table.isEmpty ? null : coberturaComInterior(tConv, tNodes, tHidden),
  };
  return {
    'gerado': DateTime.now().toIso8601String(),
    'tabela': table,
    ...hostSummary,
    'histHosts': hist(hostTypes),
    'histAtravessados': hist(traversed),
    'histCores': hist(colors),
    'histTodos': hist(todoCats),
    'histErrosGerado': hist(errCodes),
    'errosGeradoPorZona': Map.fromEntries(_sorted(errZones)),
    'excecoes': [
      for (final r in results)
        for (final c in (r['excecoes'] as List? ?? const []).cast<Map<String, Object?>>()) {'projeto': r['nome'], ...c},
    ],
    'projetos': results,
  };
}

/// Os widgets do Flutter que o importador converte num componente ou atravessa (os `case` do
/// conversor em lib/core/flutter_import.dart, a 05/12/2026). Só serve para a estimativa do
/// resumo: quando se acrescenta um widget ao conversor, acrescenta-se aqui.
const _convertible = {
  'Column', 'Row', 'Wrap', 'Scaffold', 'AppBar', 'SliverAppBar', 'ListView', 'ListView.builder', //
  'ListView.separated', 'SliverList.builder', 'SliverList.separated', 'SingleChildScrollView', 'Padding',
  'SliverPadding', 'Center', 'Align', 'Expanded', 'Flexible', 'Spacer', 'SizedBox', 'Container', 'Card',
  'DecoratedBox', 'Text', 'SelectableText', 'ElevatedButton', 'FilledButton', 'OutlinedButton', 'TextButton',
  'FloatingActionButton', 'IconButton', 'Icon', 'TextField', 'TextFormField', 'Checkbox', 'Switch',
  'CheckboxListTile', 'SwitchListTile', 'Slider', 'Image.asset', 'Image.network', 'Image.memory',
  'CircularProgressIndicator', 'LinearProgressIndicator', 'ExpansionTile', 'Divider', 'ListTile',
  'DefaultTabController', 'TabBar', 'Tab', 'TabBarView', 'SafeArea', 'Tooltip', 'Opacity', 'AnimatedOpacity',
  'Visibility', 'ColoredBox', 'ClipRRect', 'InkWell', 'GestureDetector', 'RefreshIndicator',
  'SliverToBoxAdapter', 'FutureBuilder',
};

/// Construtores que aparecem dentro dos hosts e não são widgets: estilos, medidas, dados e
/// peças de outros widgets. O contador de nós conta-os (qualquer construtor com maiúscula); o
/// resumo separa-os, para se ver quanto do que está nos hosts é mesmo widget.
const _notWidgets = {
  'TextStyle', 'BoxDecoration', 'EdgeInsets', 'EdgeInsetsDirectional', 'BorderRadius', 'Border', 'BorderSide', //
  'Radius', 'Duration', 'Color', 'Offset', 'Size', 'Rect', 'InputDecoration', 'OutlineInputBorder',
  'UnderlineInputBorder', 'RoundedRectangleBorder', 'StadiumBorder', 'CircleBorder', 'BeveledRectangleBorder',
  'ContinuousRectangleBorder', 'LinearGradient', 'RadialGradient', 'SweepGradient', 'BoxShadow', 'Shadow',
  'TextSpan', 'ValueKey', 'Key', 'ObjectKey', 'UniqueKey', 'PageStorageKey', 'GlobalKey', 'AlwaysStoppedAnimation',
  'Tween', 'CurvedAnimation', 'CurveTween', 'ColorTween', 'Interval', 'MaterialPageRoute', 'CupertinoPageRoute',
  'PageRouteBuilder', 'DataColumn', 'DataRow', 'DataCell', 'TableRow', 'ButtonSegment', 'BottomNavigationBarItem',
  'DateTime', 'RegExp', 'Locale', 'Uri', 'BoxConstraints', 'Alignment', 'AlignmentDirectional', 'FractionalOffset',
  'WidgetStatePropertyAll', 'MaterialStatePropertyAll', 'ButtonStyle', 'IconThemeData', 'ThemeData',
  'ColorScheme', 'TextTheme', 'DecorationImage', 'AssetImage', 'NetworkImage', 'MemoryImage', 'FileImage',
  'ClipboardData', 'TextSelection', 'TextEditingController', 'FocusNode', 'ScrollController', 'PageController',
  'TabController', 'AnimationController', 'Matrix4', 'Paint', 'Path', 'StrutStyle', 'TextHeightBehavior',
  'SliverGridDelegateWithFixedCrossAxisCount', 'SliverGridDelegateWithMaxCrossAxisExtent',
  'SliverChildBuilderDelegate', 'SliverChildListDelegate', 'FixedColumnWidth', 'FlexColumnWidth',
  'IntrinsicColumnWidth', 'BouncingScrollPhysics', 'ClampingScrollPhysics', 'NeverScrollableScrollPhysics',
  'AlwaysScrollableScrollPhysics', 'FilteringTextInputFormatter', 'LengthLimitingTextInputFormatter',
  'TextInputType', 'VisualDensity', 'Exception', 'StateError', 'ArgumentError', 'Future', 'List', 'Map', 'Set',
  'String', 'DateFormat', 'NumberFormat',
};

/// O que é um tipo que aparece dentro de um host: 'converte' (o importador já o sabe converter
/// noutro sítio), 'nao-widget' (estilo, medida, dado) ou 'outro' (widget do Flutter que o
/// importador não conhece, ou widget do projeto).
String hostNodeClass(String type) {
  if (_convertible.contains(type)) return 'converte';
  final head = type.split('.').first;
  return _notWidgets.contains(head) ? 'nao-widget' : 'outro';
}

/// As duas tabelas do que fica em TWidgetHost, para decidir o que vale a pena converter:
///  - `hostsPorRaiz`: por tipo da raiz do host (o widget que o importador não converteu), quantos
///    hosts, os nós que trazem dentro e o ganho estimado da cobertura real, em pontos
///    percentuais, se essa raiz passasse a ser convertida: `ganhoMin` (só a raiz vira
///    componente) e `ganhoProvavel` (a raiz e os filhos que o importador já sabe converter);
///  - `nosEmHostsPorTipo`: por tipo de nó dentro dos hosts, quantos são e em quantos hosts;
///  - `ganhoPorGrupo`: o `ganhoProvavel` somado nos seis grupos de [gruposGanho], com as classes do
///    SDK do Flutter [flutterClasses] (as desta máquina, se não vierem).
/// Com [only], só os projetos com esses nomes.
Map<String, Object?> hostTables(
  List<Map<String, Object?>> results, {
  Set<String>? only,
  Set<String>? flutterClasses,
}) {
  var conv = 0, hostNodes = 0;
  final roots = <String, Map<String, Object?>>{}, nodes = <String, Map<String, Object?>>{};
  for (final r in results) {
    final name = r['nome']! as String;
    if (only != null && !only.contains(name)) continue;
    for (final s in (r['ecras'] as List? ?? const []).cast<Map<String, Object?>>()) {
      conv += s['convertidos']! as int;
      hostNodes += s['nosEmHosts']! as int;
      for (final h in (s['hostsDetalhe']! as List).cast<Map<String, Object?>>()) {
        final counts = ((h['contagem'] as Map?) ?? const {}).cast<String, int>();
        final e = roots.putIfAbsent(
          h['tipo']! as String,
          () => {'n': 0, 'nos': 0, 'conhecidos': 0, 'naoWidgets': 0, 'projetos': <String>{}},
        );
        e['n'] = (e['n']! as int) + 1;
        e['nos'] = (e['nos']! as int) + (h['nos']! as int);
        (e['projetos']! as Set<String>).add(name);
        counts.forEach((type, k) {
          final cls = hostNodeClass(type);
          if (cls == 'converte') e['conhecidos'] = (e['conhecidos']! as int) + k;
          if (cls == 'nao-widget') e['naoWidgets'] = (e['naoWidgets']! as int) + k;
          final t = nodes.putIfAbsent(type, () => {'n': 0, 'hosts': 0, 'classe': cls, 'projetos': <String>{}});
          t['n'] = (t['n']! as int) + k;
          t['hosts'] = (t['hosts']! as int) + 1;
          (t['projetos']! as Set<String>).add(name);
        });
      }
    }
  }
  final total = conv + hostNodes;
  double pp(int g) => total == 0 ? 0 : (g * 1000 / total).round() / 10;
  final byRoot = roots.entries.toList()..sort((a, b) => (b.value['nos']! as int).compareTo(a.value['nos']! as int));
  final byNode = nodes.entries.toList()..sort((a, b) => (b.value['n']! as int).compareTo(a.value['n']! as int));
  final hostsPorRaiz = [
    for (final e in byRoot)
      {
        'chave': e.key,
        ...e.value,
        'projetos': (e.value['projetos']! as Set<String>).toList()..sort(),
        // Uma raiz que não é um construtor (`<variável/campo>`) não tem nó para converter.
        'ganhoMin': pp(e.key.startsWith('<') ? 0 : (e.value['n']! as int).clamp(0, e.value['nos']! as int)),
        'ganhoProvavel': pp(
          e.key.startsWith('<')
              ? e.value['conhecidos']! as int
              // (uma raiz que o importador conhece mas deixou num host já está nos conhecidos)
              : ((_convertible.contains(e.key) ? 0 : e.value['n']! as int) + (e.value['conhecidos']! as int)).clamp(
                  0,
                  e.value['nos']! as int,
                ),
        ),
      },
  ];
  final sdk = flutterClasses ?? _flutterClassesHere;
  return {
    'totaisHosts': {
      'convertidos': conv,
      'nosEmHosts': hostNodes,
      'naoWidgets': nodes.values.where((t) => t['classe'] == 'nao-widget').fold<int>(0, (a, t) => a + (t['n']! as int)),
      'conhecidos': nodes.values.where((t) => t['classe'] == 'converte').fold<int>(0, (a, t) => a + (t['n']! as int)),
    },
    'hostsPorRaiz': hostsPorRaiz,
    // (o ganho provável por grupo, para a meta por nós da m4-importador-1-1-4; sem o SDK do Flutter, o
    // grupo "flutter" fica nas apps e classesSdk diz 0)
    'ganhoPorGrupo': ganhoPorGrupo(hostsPorRaiz, sdk),
    'classesSdk': sdk.length,
    'nosEmHostsPorTipo': [
      for (final e in byNode)
        {'chave': e.key, ...e.value, 'projetos': (e.value['projetos']! as Set<String>).toList()..sort()},
    ],
  };
}

/// As classes públicas do SDK do Flutter desta máquina (lidas uma vez, quando o resumo as pede).
final _flutterClassesHere = flutterSdkClasses();

List<MapEntry<String, int>> _sorted(Map<String, int> m) =>
    m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

String _normTodo(String t) => t
    .replaceAll(RegExp(r'`[^`]*`'), '`…`')
    .replaceAll(RegExp(r'\b(Host|Btn|Label|Edit|Memo|Check|Switch|Tile|IconBtn|TrackBar)\w*\d+\b'), r'$1N')
    .replaceAll(RegExp(r'\b(drawer|bottomNavigationBar|bottomSheet|didChangeDependencies|didUpdateWidget)\b'), r'$1')
    .replaceAll(RegExp(r'\b[a-z]\w*\.On\w+\b'), 'x.OnEvento')
    .replaceAll(RegExp(r'\b[a-z]\w*(OnClick|OnChange|OnRefresh)\b'), 'handler');

String _normColor(String c) {
  var s = c.replaceAll(RegExp(r'\s+'), '');
  s = s.replaceAll(RegExp(r'Theme\.of\(context\)'), 'Theme');
  if (RegExp(r'^Colors\.\w+\.with(Opacity|Values|Alpha)').hasMatch(s)) return 'Colors.x.withOpacity/withValues(...)';
  if (RegExp(r'colorScheme\.\w+\.with(Opacity|Values|Alpha)').hasMatch(s)) {
    return 'colorScheme.x.withOpacity/withValues(...)';
  }
  final cs = RegExp(r'colorScheme\.(\w+)$').firstMatch(s);
  if (cs != null) return 'colorScheme.${cs[1]} (sem clX)';
  if (RegExp(r'^Colors\.\w+').hasMatch(s)) return 'Colors.${RegExp(r'^Colors\.(\w+)').firstMatch(s)![1]}…';
  if (RegExp(r'^Color\(').hasMatch(s)) return 'Color(não literal)';
  if (RegExp(r'^CupertinoColors\.').hasMatch(s)) return 'CupertinoColors.x';
  if (RegExp(r'^[A-Za-z_][\w.]*$').hasMatch(s)) return '<identificador/constante da app>';
  if (s.contains('?')) return '<condicional>';
  return '<outra expressão>';
}

String _normMsg(String m) => m.replaceAll(RegExp(r"'[^']*'"), "'…'");

String renderMarkdown(Map<String, Object?> s) {
  final b = StringBuffer()
    ..writeln('# Banco de importação Flutter → DartRAD')
    ..writeln()
    ..writeln('Gerado: ${s['gerado']}')
    ..writeln()
    ..writeln(
      'Cobertura = convertidos / (convertidos + TWidgetHost), contando nós do conversor. '
      '"Por nós" conta também os widgets que ficaram DENTRO dos TWidgetHost (cada construtor com maiúscula). '
      '"Com interior" conta ainda o interior dos widgets da própria app que um host chama (o build deles, que o '
      'banco não vê: os "nós por contar"); a regra do portão continua a ser a "por nós".',
    )
    ..writeln()
    ..writeln(
      '| Projeto | Ficheiros | Ecrãs | Conv. | Hosts | Cobertura | Nós em hosts | Cob. por nós | Nós por contar | Cob. com interior | Exceções | pub get | Erros gerado | Erros fora | Avisos gerado | dynamic |',
    )
    ..writeln('|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|---:|---:|---:|---:|');
  String pct(Object? v) => v == null ? '—' : '${((v as double) * 100).round()}%';
  // (a cobertura com interior com uma casa decimal, como no relatório: 70,4 %)
  String pct1(Object? v) => v == null ? '—' : '${((v as double) * 100).toStringAsFixed(1).replaceAll('.', ',')} %';
  final t = (s['tabela']! as List).cast<Map<String, Object?>>();
  var tc = 0, th = 0, tn = 0, ts = 0, tg = 0, tx = 0, td = 0;
  for (final r in t) {
    tc += (r['convertidos'] as int?) ?? 0;
    th += (r['hosts'] as int?) ?? 0;
    tn += (r['nosEmHosts'] as int?) ?? 0;
    ts += (r['ecras'] as int?) ?? 0;
    tg += (r['errosGerado'] as int?) ?? 0;
    tx += (r['excecoes'] as int?) ?? 0;
    td += (r['dynamic'] as int?) ?? 0;
    b.writeln(
      '| ${r['nome']} | ${r['candidatos'] ?? '—'} | ${r['ecras']} | ${r['convertidos']} | ${r['hosts']} | ${pct(r['cobertura'])} | '
      '${r['nosEmHosts']} | ${pct(r['coberturaPorNos'])} | ${r['nosPorContar'] ?? '—'} | ${pct1(r['coberturaComInterior'])} | ${r['excecoes']} | ${r['naoMedido'] == noTypes ? noTypes : r['naoMedido'] != null ? 'NÃO MEDIDO (pub get)' : r['pubGet'] == null ? '—' : (r['pubGet'] == true ? 'ok' : 'FALHOU')} | '
      '${r['errosGerado'] ?? '—'} | ${r['errosFora'] ?? '—'} | ${r['avisosGerado']} | ${r['dynamic'] ?? '—'} |',
    );
  }
  b
    ..writeln(
      '| **Total** | | **$ts** | **$tc** | **$th** | **${pct(tc + th == 0 ? null : tc / (tc + th))}** | **$tn** | '
      '**${pct(tc + tn == 0 ? null : tc / (tc + tn))}** | **${(s['totaisHosts'] as Map?)?['nosPorContar'] ?? '—'}** | '
      '**${pct1((s['totaisHosts'] as Map?)?['coberturaComInterior'])}** | **$tx** | | **$tg** | | | **$td** |',
    )
    ..writeln();
  for (final r in t) {
    final extra = [
      if (r['falhaGeral'] != null) 'falha geral: ${r['falhaGeral']}',
      if (r['pubGetErro'] != null) 'pub get: ${r['pubGetErro']}',
      for (final n in (r['notas'] as List? ?? const [])) '$n',
    ];
    final top = (r['topErrosGerado'] as List? ?? const []);
    if (extra.isEmpty && top.isEmpty) continue;
    b.writeln('### ${r['nome']}');
    for (final e in extra) {
      b.writeln('- $e');
    }
    if (top.isNotEmpty) {
      b.writeln('- Erros mais comuns no código gerado:');
      for (final x in top) {
        b.writeln('  - $x');
      }
    }
    final comps = (r['componentesPorTipo'] as Map? ?? const {});
    if (comps.isNotEmpty) b.writeln('- Componentes: ${comps.entries.map((e) => '${e.key} ${e.value}').join(', ')}');
    b.writeln();
  }
  void hist(String title, String key, {int top = 40, bool nodes = false}) {
    final h = (s[key]! as List).cast<Map<String, Object?>>();
    b
      ..writeln('## $title')
      ..writeln()
      ..writeln(nodes ? '| # | Construção | Vezes | Widgets dentro | Projetos |' : '| # | Chave | Vezes | Projetos |')
      ..writeln(nodes ? '|---:|---|---:|---:|---|' : '|---:|---|---:|---|');
    var i = 0;
    for (final e in h.take(top)) {
      i++;
      final projs = (e['projetos']! as List).join(', ');
      final k = '${e['chave']}'.replaceAll('|', r'\|');
      b.writeln(nodes ? '| $i | `$k` | ${e['n']} | ${e['nos']} | $projs |' : '| $i | $k | ${e['n']} | $projs |');
    }
    b.writeln();
  }

  hist('O que ficou em TWidgetHost (tipo da raiz de cada host)', 'histHosts', nodes: true);
  final grupos = (s['ganhoPorGrupo'] as Map?)?.cast<String, Object?>();
  if (grupos != null) {
    b
      ..writeln('## Ganho provável por grupo (pontos de cobertura por nós)')
      ..writeln()
      ..writeln(
        'A soma do "ganho provável" da tabela das raízes, por grupo: o que a cobertura por nós subiria se as '
        'raízes desse grupo passassem a ser convertidas. "Outros widgets do Flutter" são as classes públicas do '
        'SDK do Flutter desta máquina.',
      )
      ..writeln()
      ..writeln('| Grupo | Ganho provável (pontos) |')
      ..writeln('|---|---:|');
    for (final g in gruposGanho) {
      b.writeln('| ${nomesGruposGanho[g]} | ${grupos[g] ?? 0} |');
    }
    b
      ..writeln('| **Total** | **${grupos['total'] ?? 0}** |')
      ..writeln();
    if ((s['classesSdk'] as int? ?? 0) == 0) {
      b
        ..writeln(
          '**AVISO:** o SDK do Flutter não foi encontrado nesta máquina (FLUTTER_ROOT ou acima do executável): '
          'os outros widgets do Flutter estão contados nos widgets das apps.',
        )
        ..writeln();
    }
  }
  final hostTotals = (s['totaisHosts'] as Map?)?.cast<String, Object?>();
  if (hostTotals != null) {
    final all = (hostTotals['convertidos']! as int) + (hostTotals['nosEmHosts']! as int);
    b
      ..writeln('## TWidgetHost por tipo da raiz: nós e ganho estimado da cobertura real')
      ..writeln()
      ..writeln(
        'Convertidos ${hostTotals['convertidos']}; nós em hosts ${hostTotals['nosEmHosts']} (dos quais ${hostTotals['naoWidgets']} não são '
        'widgets: estilos, medidas, dados; e ${hostTotals['conhecidos']} são widgets que o importador já converte noutros '
        'sítios). Ganho em pontos percentuais sobre $all nós: "mín." = só a raiz vira componente; "provável" = a raiz '
        'e os filhos que o importador já sabe converter.',
      )
      ..writeln()
      ..writeln(
        '| # | Raiz do host | Hosts | Nós dentro | Já convertíveis | Não widgets | Ganho mín. | Ganho provável | Projetos |',
      )
      ..writeln('|---:|---|---:|---:|---:|---:|---:|---:|---|');
    var i = 0;
    for (final e in (s['hostsPorRaiz']! as List).cast<Map<String, Object?>>().take(30)) {
      i++;
      b.writeln(
        '| $i | `${'${e['chave']}'.replaceAll('|', r'\|')}` | ${e['n']} | ${e['nos']} | ${e['conhecidos']} | '
        '${e['naoWidgets']} | ${e['ganhoMin']} | ${e['ganhoProvavel']} | ${(e['projetos']! as List).join(', ')} |',
      );
    }
    b
      ..writeln()
      ..writeln('## Nós dentro dos TWidgetHost, por tipo')
      ..writeln()
      ..writeln('| # | Tipo | Nós | Hosts | O que é | Projetos |')
      ..writeln('|---:|---|---:|---:|---|---:|');
    i = 0;
    for (final e in (s['nosEmHostsPorTipo']! as List).cast<Map<String, Object?>>().take(40)) {
      i++;
      b.writeln(
        '| $i | `${e['chave']}` | ${e['n']} | ${e['hosts']} | ${e['classe']} | ${(e['projetos']! as List).length} |',
      );
    }
    b.writeln();
  }
  hist('Widgets desconhecidos atravessados (retirados)', 'histAtravessados', top: 30);
  hist('Cores não convertidas', 'histCores', top: 20);
  hist('Notas "a rever" (normalizadas)', 'histTodos', top: 40);
  b
    ..writeln('## Erros do analisador no código gerado (por código)')
    ..writeln()
    ..writeln(
      'Por zona da unidade: ${(s['errosGeradoPorZona']! as Map).entries.map((e) => '${e.key} ${e.value}').join('; ')}',
    )
    ..writeln();
  for (final e in (s['histErrosGerado']! as List).cast<Map<String, Object?>>().take(25)) {
    b.writeln('### ${e['chave']} — ${e['n']} (${(e['projetos']! as List).join(', ')})');
    for (final x in (e['exemplos'] as List? ?? const []).cast<Map<String, Object?>>()) {
      b
        ..writeln('- ${x['projeto']}: `${x['ficheiro']}:${x['linha']}` [${x['zona']}] — ${x['msg']}')
        ..writeln('  `${'${x['trecho']}'.replaceAll('`', "'")}`');
    }
    b.writeln();
  }
  b
    ..writeln('## Exceções do importador')
    ..writeln();
  final ex = (s['excecoes']! as List).cast<Map<String, Object?>>();
  if (ex.isEmpty) b.writeln('Nenhuma.');
  for (final x in ex) {
    b.writeln('- ${x['projeto']} `${x['ficheiro']}`: ${x['erro']}');
    for (final l in (x['pilha'] as List? ?? const []).take(4)) {
      b.writeln('  - `$l`');
    }
  }
  return b.toString();
}
