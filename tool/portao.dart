// Portão de regressão do importador Flutter → DartRAD.
//
//   dart run tool/portao.dart [--rapido | --completo] [--atualizar-base]
//                             [--corpus <pasta>]... [--so a,b] [--sem-abrir]
//                             [--paralelo N] [--guardar-build]
//                             [--saida <pasta>] [--base <ficheiro>]
//
// O QUE FAZ: importa um corpus fixo com o banco (tool/banco_importacao.dart), corre o
// analisador no código gerado, abre cada formulário importado num teste de widget e
// compara os números com a linha de base guardada em tool/portao_base.json. Sai com
// código 1 quando qualquer número piora (diz qual, em que projeto e em que ecrãs), 2
// quando falta a base de um projeto ou os argumentos estão errados, 3 quando há projetos
// NÃO MEDIDOS ou sem os tipos que tinham na base (repetem-se antes de abrir o lote), 0 no resto.
//
// MODOS:
//   --rapido    (o de omissão) os projetos de tool/banco/rapido.txt: a fixture
//               tool/banco/padroes e os exemplos pequenos. Para correr antes de cada
//               commit que mexa no importador.
//   --completo  os projetos todos de tool/banco/projetos.txt.
// Nos dois modos entram ainda as pastas de corpus a mais: as de --corpus e, se existir,
// test/importador_corpus/. Uma pasta de corpus é um projeto Flutter (tem lib/) ou uma
// pasta com um projeto por subpasta. Um corpus cujo pubspec aponta (`path:`) para uma pasta
// que esta máquina não tem fica de fora, com o aviso "corpus indisponível": não é regressão.
//
// COMPORTAMENTO: um projeto do corpus pode trazer testes em test/comportamento/*_test.dart,
// escritos contra os formulários gerados (package:<projeto>/forms/…). Correm na cópia, depois
// de importada; os que falham contam ("comport." na tabela) e uma falha nova fecha o portão.
// A fixture tool/banco/padroes tem os dela: é onde se põe o caso reduzido de uma regressão
// que compila e abre, mas faz outra coisa. Para um projeto que não é deste repositório (não se
// escreve nele), os testes ficam em tool/banco/comportamento/<projeto>/.
//
// ARNÊS: um projeto do corpus pode trazer test/portao_arnes.dart, com
// `montar(tester, app, formulario: 'FormX')` e `assentar(tester)`. Os testes de abertura usam-no para pôr à volta de cada formulário os
// serviços que só a app dele monta (Providers com dependências falsas), em vez dos que o
// portão inventa. Um corpus de teste pode ter um (ver o LEIA-ME.md dele).
//
// EXCEÇÕES CONHECIDAS: um formulário que não abre por um defeito da app ORIGINAL fica na base
// em "excecoesConhecidas" ("<projeto>/<formulário>": motivo, decisão, prova, registo). Continua
// a contar nos "não abrem"; o portão di-lo à parte com o motivo, e avisa quando já abre (tira-se
// da base). A prova é um teste de comportamento em tool/banco/comportamento/<projeto>/ que abre
// o ecrã original nas mesmas condições e mostra que rebenta igual. Escrevem-se à mão, com a
// decisão de quem coordena; --atualizar-base mantém-nas.
//
// O QUE MEDE, por projeto e no total: erros e avisos do analisador no código gerado,
// número de `dynamic`, notas "a rever" que o importador deixa, cobertura real (convertidos / (convertidos + widgets dentro de
// TWidgetHost)), exceções do importador, ecrãs importados, ecrãs que compilam (sem
// erros na unidade nem no .g.dart) e formulários que abrem (pumpWidget sem exceção).
//
// EM PARALELO: --paralelo N corre N projetos ao mesmo tempo, cada um no seu isolate e na sua
// pasta; os números e a base são os mesmos de um a um (a tabela sai na ordem da lista). Por
// omissão correm 4 (medido a 05/12/2026: o completo passou de 23 min para 9; com 6 demora o
// mesmo, porque o tempo é o dos projetos maiores). Com a máquina muito ocupada, baixa o N: os
// testes de abertura têm 60 s cada e um que passe do tempo conta como "não abre".
// --paralelo 1 corre um a um, com as linhas a sair à medida que acontecem.
//
// O QUE FICA NA PASTA DE SAÍDA: os relatórios (portao.json, portao.txt, resumo.md e, por
// projeto, _analyze.txt, _abrir.jsonl, _pubget.log) e a cópia de cada projeto com o código
// gerado. As pastas build/ e .dart_tool/ de cada cópia apagam-se no fim do projeto (eram
// 2,5 GB por corrida completa); --guardar-build deixa-as, para repetir um teste à mão.
//
// COMO ALTERAR A BASE: só com --atualizar-base, quando a mudança é intencional. A base
// guarda os números de cada projeto; correr um modo só atualiza os projetos desse modo.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:dartrad_studio/core/dados_desenho.dart';
import 'package:dartrad_studio/core/dados_desenho_rascunho.dart';
import 'package:dartrad_studio/core/flutter_import.dart' show pathDependencies;
import 'package:dartrad_studio/core/windows_tools.dart' show runProcess;
import 'package:path/path.dart' as p;

import 'appdata_isolado.dart';
import 'banco_gerado.dart' show filesUnder;
import 'banco_importacao.dart' as banco;
import 'hosts_raiz.dart' show hostRootsFile, renderHostRoots;
import 'cobertura_interior_base.dart';
import 'exemplos_oficiais.dart' show examplePrelude, officialExecRefusal;
import 'portao_seguro.dart';
import 'portao_dados.dart';

/// Projetos ao mesmo tempo, sem `--paralelo` (medido a 05/12/2026).
const _defaultParallel = 4;

/// Métricas em que menos é melhor e em que mais é melhor (a cobertura trata-se à parte).
const _lowerIsBetter = [
  'excecoes',
  'erros',
  'avisos',
  'dynamic',
  'aRever',
  'falhamAbrir',
  'naoTestavel',
  'comportamentoFalham',
];
const _higherIsBetter = ['ecras', 'compilam', 'formularios', 'abrem', 'comportamento'];

/// Métricas que entraram depois de a base existir: sem elas na base, valem 0 (uma falha logo na
/// primeira corrida aparece como "pior", em vez de passar por não haver com que comparar).
const _zeroIfMissing = {'comportamento', 'comportamentoFalham'};

/// A pasta, dentro de um projeto do corpus, com os testes de comportamento do código gerado.
const _behaviourDir = 'test/comportamento';

/// A pasta, em tool/banco, com os testes de comportamento dos projetos que não são deste
/// repositório (uma subpasta por projeto, com o nome dele na tabela).
const _extraBehaviourDir = 'comportamento';

/// A chave, na base, das exceções conhecidas: formulários que não abrem por um defeito da app
/// original, com o motivo, a decisão e a prova. `{"<projeto>/<formulário>": {"motivo": …}}`.
const _knownKey = 'excecoesConhecidas';

/// A chave, na base, das subidas de erros do analyze do código gerado que se aceitaram à mão (m5-ide-1-2-22):
/// `{"<projeto>": {"limite": N, "motivo": …, "estado": "<registo>.md"}}`. O portão só as lê e as mantém; sem uma
/// entrada com `limite` numérico a base nunca se atualiza com mais erros.
const _acceptedErrorsKey = 'errosAceites';

/// Os erros do analyze do código gerado que SOBEM de [old] (a base) para [now], uma linha por projeto (ordenadas), e os
/// projetos de [now] sem linha na base ([fresh], que só se avisam). Uma subida até ao `limite` de [accepted] não conta.
/// Um projeto que falhou a importar não entra (o portão já o diz).
({List<String> rises, List<String> fresh}) errorRises({
  required Map<String, Object?> old,
  required Map<String, Object?> now,
  Map<String, Object?> accepted = const {},
}) {
  final rises = <String>[], fresh = <String>[];
  for (final slug in now.keys.toList()..sort()) {
    final n = now[slug];
    if (n is! Map || n['falhou'] == true) continue;
    final ne = n['erros'];
    if (ne is! num) continue;
    final o = old[slug];
    if (o is! Map) {
      fresh.add('$slug: sem linha de base (erros no código gerado: $ne)');
      continue;
    }
    final oe = o['erros'];
    if (oe is! num || ne <= oe) continue;
    final limit = (accepted[slug] as Map?)?['limite'];
    if (limit is num && ne <= limit) continue;
    rises.add('$slug: erros no código gerado: $oe → $ne');
  }
  return (rises: rises, fresh: fresh);
}

/// As subidas de erros aceites à mão da base [f] ([_acceptedErrorsKey]).
Map<String, Object?> _readAcceptedErrors(File f) {
  if (!f.existsSync()) return {};
  final j = jsonDecode(f.readAsStringSync()) as Map<String, Object?>;
  return {for (final e in (j[_acceptedErrorsKey] as Map? ?? const {}).entries) e.key as String: e.value};
}
const _labels = {
  'excecoes': 'exceções do importador',
  'aRever': 'notas "a rever" do importador',
  'erros': 'erros no código gerado',
  'avisos': 'avisos no código gerado',
  'dynamic': 'dynamic',
  'ecras': 'ecrãs importados',
  'compilam': 'ecrãs que compilam',
  'formularios': 'formulários',
  'abrem': 'formulários que abrem',
  'falhamAbrir': 'formulários que não abrem',
  'naoTestavel': 'formulários não testáveis',
  'comportamento': 'testes de comportamento',
  'comportamentoFalham': 'testes de comportamento que falham',
  'cobertura': 'cobertura real (%)',
};

Future<void> main(List<String> args) async {
  // Nunca com o APPDATA nem o LOCALAPPDATA verdadeiros: relança-se com os dois numa pasta temporária (e o
  // PUB_CACHE no verdadeiro); tudo o que lança herda esse ambiente.
  final isolatedExit = await relaunchIsolated(args);
  if (isolatedExit != null) exit(isolatedExit);
  final dartrad = p.dirname(p.dirname(Platform.script.toFilePath()));
  String? opt(String name) {
    final i = args.indexOf(name);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  const known = {
    '--rapido',
    '--completo',
    '--atualizar-base',
    '--sem-abrir',
    '--guardar-build',
    '--sem-guiao',
    '--sem-corpora',
    '--execucao-oficial',
  };
  const withValue = {'--corpus', '--so', '--saida', '--base', '--base-corpora', '--paralelo'};
  for (var i = 0; i < args.length; i++) {
    if (withValue.contains(args[i]) && i + 1 < args.length) {
      i++;
    } else if (!known.contains(args[i])) {
      stderr.writeln('Argumento desconhecido: ${args[i]}');
      stderr.writeln(
        'Uso: dart run tool/portao.dart [--rapido | --completo] [--atualizar-base] [--corpus <pasta>]... '
        '[--so a,b] [--sem-abrir] [--paralelo N] [--guardar-build] [--sem-guiao] [--saida <pasta>] [--base <ficheiro>] '
        '[--sem-corpora] [--base-corpora <ficheiro>] [--execucao-oficial (só com --so de UM exemplo oficial)]',
      );
      exit(2);
    }
  }
  final full = args.contains('--completo');
  final mode = full ? 'completo' : 'rapido';
  final update = args.contains('--atualizar-base');
  final open = !args.contains('--sem-abrir');
  final keepBuild = args.contains('--guardar-build');
  // Projetos ao mesmo tempo: 4 de cada vez, nos dois modos.
  final parallel = int.tryParse(opt('--paralelo') ?? '') ?? _defaultParallel;
  if (parallel < 1) {
    stderr.writeln('--paralelo pede um número de 1 para cima.');
    exit(2);
  }
  final only = opt('--so')?.split(',').map((s) => s.trim()).toSet();
  // (a execução dos exemplos oficiais do flutter/packages, só dentro das proteções do parecer da Segurança
  // e só para UM projeto de cada vez: ver [examplePrelude] e o lock fixo)
  final official = args.contains('--execucao-oficial');
  if (official && (only == null || only.length != 1)) {
    stderr.writeln('--execucao-oficial pede --so com um só exemplo.');
    exit(2);
  }
  final baseFile = File(opt('--base') ?? p.join(dartrad, 'tool', 'portao_base.json'));
  // Sem --saida, uma pasta por corrida (ver banco.runDir): duas corridas ao mesmo tempo numa pasta
  // fixa apagavam as cópias uma da outra. As de há mais de dois dias saem.
  final saida = opt('--saida');
  if (saida == null) {
    for (final gone in banco.pruneRuns(p.join(Directory.systemTemp.path, 'dartrad_portao'))) {
      stdout.writeln('Apagada uma corrida antiga: $gone');
    }
  }
  final out = Directory(saida ?? banco.runDir('dartrad_portao', mode))..createSync(recursive: true);
  final sw = Stopwatch()..start();

  // O corpus: a lista do modo e as pastas a mais.
  final bancoDir = p.join(dartrad, 'tool', 'banco');
  final projects = banco.readProjects(p.join(bancoDir, full ? 'projetos.txt' : 'rapido.txt'), base: bancoDir).toList();
  final extra = [
    for (var i = 0; i < args.length - 1; i++)
      if (args[i] == '--corpus') args[i + 1],
    if (Directory(p.join(dartrad, 'test', 'importador_corpus')).existsSync())
      p.join(dartrad, 'test', 'importador_corpus'),
  ];
  // Corpus que depende de pastas de fora do repositório (`path:` no pubspec) que esta máquina
  // não tem: fica de fora, e não conta como regressão nem como projeto sem base.
  final unavailable = <String>[];
  for (final dir in extra) {
    final found = _corpusProjects(dir);
    if (found.isEmpty) {
      stderr.writeln('Corpus sem projetos (nem lib/ nem subpastas com lib/): $dir');
      exit(2);
    }
    for (final src in found) {
      final slug = corpusSlug(src, {for (final e in projects) e.slug});
      final gone = _missingPathDeps(src);
      if (gone.isNotEmpty) {
        unavailable.add('corpus indisponível: $slug (não existe ${gone.first}); não entra nesta corrida');
        continue;
      }
      projects.add((slug: slug, src: src));
    }
  }
  // As apps de fora (tool/banco/corpora.txt), só no completo: a segunda linha de base, com a base
  // à parte (tool/portao_base_corpora.json; ORDEM do Líder, 09/12 22:45). --sem-corpora tira-as.
  final corporaFile = File(p.join(bancoDir, 'corpora.txt'));
  final corporaBaseFile = File(opt('--base-corpora') ?? p.join(dartrad, 'tool', 'portao_base_corpora.json'));
  final corporaSlugs = <String>{};
  if (full && !args.contains('--sem-corpora') && corporaFile.existsSync()) {
    final root = corporaRoot(dartrad);
    final found = root == null
        ? const <({String slug, String src})>[]
        : corporaProjects(corporaFile.path, {for (final e in projects) e.slug}, unavailable, root: root);
    if (root == null) unavailable.add('corpora indisponíveis: não há biblioteca\\corpora acima de $dartrad');
    for (final e in found) {
      projects.add(e);
      corporaSlugs.add(e.slug);
    }
  }

  final selected = [
    for (final e in projects)
      if (only == null || only.contains(e.slug)) e,
  ];
  // (um --so com um nome que não existe neste modo corria 0 projetos e abria o portão; MEDIUM 3)
  if (only != null) {
    final unknown = unknownOnly(only, {for (final e in projects) e.slug});
    if (unknown.isNotEmpty) {
      stderr.writeln('--so: não há neste modo ($mode): ${unknown.join(', ')}');
      exit(2);
    }
  }
  final workers = parallel.clamp(1, selected.isEmpty ? 1 : selected.length);
  stdout.writeln(
    'Portão ($mode): ${selected.length} projetos${workers > 1 ? ', $workers em paralelo' : ''}; saída em ${out.path}',
  );
  unavailable.forEach(stdout.writeln);
  final projDir = Directory(p.join(out.path, 'projetos'))..createSync(recursive: true);
  // Com vários projetos ao mesmo tempo, cada `flutter test` fica com a sua parte dos núcleos
  // (por omissão queria-os quase todos, e os testes de abertura passavam do limite de tempo).
  final testJobs = workers > 1 ? (Platform.numberOfProcessors ~/ workers).clamp(2, 8) : null;
  final outcomes = <String, _Outcome>{};
  final base = _readBase(baseFile);
  final corporaBase = _readBase(corporaBaseFile);
  final queue = [
    for (final e in selected)
      (
        dartrad: dartrad,
        slug: e.slug,
        gateTypes: hadTypes((corporaSlugs.contains(e.slug) ? corporaBase : base)[e.slug]),
        src: e.src,
        dest: p.join(projDir.path, e.slug),
        open: open,
        keepBuild: keepBuild,
        testJobs: testJobs,
        capture: workers > 1,
        official: official,
      ),
  ];
  Future<void> worker(List<_Job> queue) async {
    while (queue.isNotEmpty) {
      final job = queue.removeAt(0);
      if (workers == 1) {
        // Um de cada vez: tudo neste isolate, com as linhas a sair à medida que acontecem.
        stdout.writeln('\n=== ${job.slug}  (${job.src})');
        outcomes[job.slug] = await _runOne(job);
      } else {
        // Em paralelo: cada projeto no seu isolate (a resolução de tipos e a importação gastam
        // CPU deste processo); as linhas dele saem juntas, quando acaba.
        _Outcome o;
        try {
          o = await _spawn(job);
        } catch (e) {
          final r = <String, Object?>{'nome': job.slug, 'origem': job.src, 'falhaGeral': '$e', 'segundos': 0};
          final (m, d) = _measure(r, const {}, open);
          o = (r: r, m: m, d: d, log: ['  FALHA GERAL: $e']);
        }
        outcomes[job.slug] = o;
        stdout.writeln('\n=== ${job.slug}  (${job.src})');
        o.log.forEach(stdout.writeln);
      }
    }
  }

  // Primeiro os do repositório, com os trabalhadores de sempre; depois as apps de fora, no máximo
  // [corporaParallel] de cada vez (com 4, o ficheiro de paginação do Windows chegou aos 19 GB).
  final repoQueue = [
    for (final j in queue)
      if (!corporaSlugs.contains(j.slug)) j,
  ];
  final corporaQueue = [
    for (final j in queue)
      if (corporaSlugs.contains(j.slug)) j,
  ];
  await Future.wait([for (var i = 0; i < workers; i++) worker(repoQueue)]);
  if (corporaQueue.isNotEmpty) {
    final n = corporaWorkers(workers);
    stdout.writeln('\nAs apps de fora: ${corporaQueue.length} projetos, $n de cada vez.');
    await Future.wait([for (var i = 0; i < n; i++) worker(corporaQueue)]);
  }
  // Na ordem da lista, seja qual for a ordem em que acabaram: a tabela e a base ficam iguais.
  final results = <Map<String, Object?>>[];
  final current = <String, Map<String, Object?>>{};
  final details = <String, Map<String, Object?>>{};
  for (final e in selected) {
    final o = outcomes[e.slug]!;
    results.add(o.r);
    // (um projeto NÃO MEDIDO não se compara nem entra nos totais nem na base: nunca conta como
    // piorou nem como igual; DECISÃO do Líder, 10/12)
    if (o.r['naoMedido'] != null) continue;
    current[e.slug] = o.m;
    details[e.slug] = o.d;
  }
  final notMeasured = notMeasuredSlugs(results);
  final environment = environmentSlugs(results);
  final offline = offlineSlugs(results);

  // O resumo do banco (histogramas, erros por projeto) fica ao lado, para investigar.
  final summary = banco.buildSummary(results);
  File(p.join(out.path, 'resumo.json')).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(summary));
  File(p.join(out.path, 'resumo.md')).writeAsStringSync(banco.renderMarkdown(summary));
  File(p.join(out.path, 'portao.json')).writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert({
      'modo': mode, 'projetos': current, 'detalhe': details,
      if (environment.isNotEmpty) 'ambiente': {for (final slug in environment) slug: banco.noTypes},
    }),
  );
  // Os hosts por raiz: o formulário, o host, a origem e o motivo (m4-importador-1-1-36). Depois do
  // portao.json e sem derrubar o portão: é só um relatório (LOW 4 da revisão).
  try {
    File(p.join(out.path, hostRootsFile)).writeAsStringSync(renderHostRoots(results, corpora: corporaSlugs));
  } on Object catch (e) {
    stderr.writeln('hosts_raiz.md: não se escreveu ($e)');
  }

  // Duas linhas de base: a do repositório e a das apps de fora (cada projeto compara com a sua).
  final (repoNow, corporaNow) = splitBases(current, corporaSlugs);
  final lines = <String>[];
  final worse = <String>[], better = <String>[], missing = <String>[];
  for (final (now, against) in [(repoNow, base), (corporaNow, corporaBase)]) {
    for (final slug in now.keys) {
      // (formulários por gravar e exceções fora da conversão: vermelho com ou sem base)
      worse.addAll(phaseFailures(slug, now[slug]!, details[slug]!));
      final b = against[slug];
      if (b == null) {
        missing.add(slug);
        continue;
      }
      _compare(slug, b, now[slug]!, details[slug]!, open, worse, better);
    }
  }
  // Totais dos projetos corridos, contra os mesmos projetos na base: um para o repositório e,
  // quando correram, outro para as apps de fora.
  ({List<String> withBase, Map<String, Object?> now, Map<String, Object?> base}) totals(
    Map<String, Map<String, Object?>> now,
    Map<String, Map<String, Object?>> against,
  ) {
    final withBase = [
      for (final s in now.keys)
        if (against[s] != null) s,
    ];
    return (
      withBase: withBase,
      now: _total([for (final s in withBase) now[s]!]),
      base: _total([for (final s in withBase) against[s]!]),
    );
  }

  final (:withBase, now: totalNow, base: totalBase) = totals(repoNow, base);
  _compare('TOTAL', totalBase, totalNow, const {}, open, worse, better, totalOnly: true);
  final corporaTotals = totals(corporaNow, corporaBase);
  if (corporaTotals.withBase.isNotEmpty) {
    _compare(
      'TOTAL dos corpora',
      corporaTotals.base,
      corporaTotals.now,
      const {},
      open,
      worse,
      better,
      totalOnly: true,
    );
  }

  lines
    ..add('')
    ..add('Portão ($mode) — ${current.length} projetos, ${_fmt(sw.elapsed)}')
    ..add(
      _row('projeto', const [
        'ecrãs',
        'compilam',
        'abrem',
        'não abrem',
        'não test.',
        'comport.',
        'erros',
        'avisos',
        'dynamic',
        'cobertura',
        'a rever',
        'exceções',
      ]),
    );
  String cell(Map<String, Object?> m, String k) => m['falhou'] == true ? '—' : '${m[k]}';
  final rows = [
    ...current.entries,
    MapEntry('TOTAL', _total(current.values.toList())),
    if (withBase.isNotEmpty) MapEntry('TOTAL na base', totalBase),
  ];
  for (final e in rows) {
    final m = e.value;
    lines.add(
      _row(e.key + (m['falhou'] == true ? ' (FALHOU)' : ''), [
        cell(m, 'ecras'),
        cell(m, 'compilam'),
        open ? '${cell(m, 'abrem')}/${cell(m, 'formularios')}' : '—',
        open ? cell(m, 'falhamAbrir') : '—',
        open ? cell(m, 'naoTestavel') : '—',
        // testes de comportamento: os que passam / os que há (— = o projeto não os tem)
        ((m['comportamento'] as int?) ?? 0) == 0
            ? '—'
            : '${(m['comportamento']! as int) - ((m['comportamentoFalham'] as int?) ?? 0)}/${m['comportamento']}',
        cell(m, 'erros'),
        cell(m, 'avisos'),
        cell(m, 'dynamic'),
        m['falhou'] == true ? '—' : '${m['cobertura']} %',
        cell(m, 'aRever'),
        cell(m, 'excecoes'),
      ]),
    );
  }
  lines.add('');
  // Os medidos sem execução: os corpora de terceiros (fora da lista de confiança).
  final withoutExecution = [
    for (final d in details.entries)
      if (d.value['semExecucao'] != null) d.key,
  ];
  if (withoutExecution.isNotEmpty) {
    lines
      ..add(
        'MEDIDOS SEM EXECUÇÃO (${withoutExecution.length}): ${withoutExecution.join(', ')} '
        '(fora da lista de confiança: só converte e analisa, sem flutter test nem build_runner, até haver um sandbox)',
      )
      ..add('');
  }
  // Os não abrem e os não testáveis, por motivo (a lista por formulário está no portao.json e na base).
  for (final (key, title) in [('naoAbrem', 'NÃO ABREM'), ('naoTestaveis', 'NÃO TESTÁVEIS')]) {
    final byReason = <String, List<String>>{};
    for (final d in details.entries) {
      ((d.value[key] as Map?) ?? const {}).forEach((form, why) {
        final k = '$why'.replaceAll(RegExp(r'`[^`]*`|<[^>]*>|#\w+|\d+'), '…');
        (byReason[k.length > 100 ? k.substring(0, 100) : k] ??= []).add('${d.key}/$form');
      });
    }
    if (byReason.isEmpty) continue;
    final sorted = byReason.entries.toList()..sort((a, b) => b.value.length.compareTo(a.value.length));
    lines.add('$title, por motivo:');
    for (final e in sorted) {
      lines.add('  ${e.value.length}× ${e.key}  (ex.: ${e.value.first})');
    }
    lines.add('');
  }
  // As exceções conhecidas (defeitos da app original, decididos e provados): as que continuam
  // a não abrir dizem-se com o motivo; uma que já abre, ou cuja prova desapareceu, pede que se
  // tire da base.
  final accepted = _readKnown(baseFile);
  final knownLines = <String>[];
  for (final e in accepted.entries) {
    final slug = e.key.split('/').first, form = e.key.split('/').last;
    final d = details[slug];
    if (d == null || !open || current[slug]?['falhou'] == true) continue; // o projeto não correu
    final proof = e.value['prova'] as String?;
    if (((d['naoAbrem'] as Map?) ?? const {}).containsKey(form)) {
      knownLines.add('  ${e.key} — ${e.value['motivo']}');
      if (proof != null && !File(p.join(dartrad, proof)).existsSync()) {
        knownLines.add('      ATENÇÃO: falta a prova ($proof): sem ela a exceção está só declarada.');
      }
    } else {
      knownLines.add(
        '  ${e.key} — JÁ ABRE (ou já não existe): tira-a de "$_knownKey" em ${p.basename(baseFile.path)}.',
      );
    }
  }
  if (knownLines.isNotEmpty) {
    lines
      ..add('EXCEÇÕES CONHECIDAS (contam nos "não abrem"; a prova corre nos testes de comportamento):')
      ..addAll(knownLines)
      ..add('');
  }
  final behaviourFailures = [
    for (final d in details.entries)
      for (final e in ((d.value['comportamento'] as Map?) ?? const {}).entries) '  ${d.key}: ${e.key} — ${e.value}',
  ];
  if (behaviourFailures.isNotEmpty) {
    lines
      ..add('COMPORTAMENTO, testes que falham:')
      ..addAll(behaviourFailures)
      ..add('');
  }
  lines.addAll(unavailable);
  if (better.isNotEmpty) {
    lines
      ..add('MELHOROU (${better.length}):')
      ..addAll(better.map((l) => '  + $l'));
  }
  if (missing.isNotEmpty) {
    lines.add('SEM LINHA DE BASE: ${missing.join(', ')}');
  }
  // m5-ide-1-2-6: no completo (e sem --so), o guião base do próprio IDE: criar projeto, pôr um componente,
  // gravar, executar. Se falhar, o portão fecha, com o passo que falhou.
  if (full && only == null && !args.contains('--sem-guiao')) {
    lines.add('Guião do IDE (ide_base): ${p.join(out.path, 'guiao-ide-base')}');
    final why = await _runIdeScript(dartrad, out.path);
    if (why != null) worse.add(why);
  }
  // A cobertura com interior guardada no repositório (m4-importador-1-1-46): só no completo sem --so. Uma
  // descida, ou uma fonte incompleta, fecha o portão; o --atualizar-base escreve os números novos.
  final interiorFile = File(p.join(dartrad, 'tool', interiorBaseFile));
  final interiorCheck = full && only == null;
  final interiorNow = interiorCheck ? interiorNumbers(summary, source: p.basename(out.path)) : null;
  // (com --atualizar-base, as descidas vão para o aviso «ATENÇÃO», como nas outras bases; LOW 2 da revisão)
  final interiorWorse = <String>[];
  if (interiorCheck) {
    Map<String, Object?>? saved;
    try {
      saved = readInteriorBase(interiorFile);
    } on Object catch (e) {
      // (um JSON partido, por exemplo um conflito de junção, não derruba o portão; LOW 1 da revisão)
      interiorWorse.add('tool/$interiorBaseFile ilegível: $e');
    }
    if (saved != null && interiorNow != null) {
      final gaps = interiorSourceGaps(saved);
      if (gaps.isNotEmpty) interiorWorse.add('tool/$interiorBaseFile incompleto: ${gaps.join('; ')}');
      // (a medida desta corrida sumida também conta: um projeto pedido sem número; LOW 4. Sem total: o do resumo é o de
      // todos os projetos do banco, não o dos 3 hosts; lote 43)
      final nowGaps = interiorSourceGaps(interiorNow, required: interiorProjects.where((s) => !environment.contains(s)).toList());
      if (nowGaps.isNotEmpty) interiorWorse.add('cobertura com interior desta corrida: ${nowGaps.join('; ')}');
      interiorWorse.addAll(interiorDrops(saved, interiorNow));
    }
  }
  worse.addAll(interiorWorse);
  if (worse.isNotEmpty) {
    lines
      ..add('PIOROU (${worse.length}):')
      ..addAll(worse.map((l) => '  - $l'));
  }

  int updateBases() {
    var errorsRose = false;
    for (final (file, old, now) in [(baseFile, base, repoNow), (corporaBaseFile, corporaBase, corporaNow)]) {
      // (a base dos corpora só se escreve quando eles correram)
      if (now.isEmpty && file == corporaBaseFile) continue;
      final known = file == baseFile ? accepted : _readKnown(file);
      // (m5-ide-1-2-22: a base não se atualiza com mais erros do analyze no gerado; só uma exceção escrita à mão em
      // `errosAceites`, com limite, motivo e o registo, deixa subir; um projeto novo só se avisa)
      final acceptedErrors = _readAcceptedErrors(file);
      final errs = errorRises(old: old, now: now, accepted: acceptedErrors);
      lines.addAll(errs.fresh.map((l) => 'AVISO: $l'));
      if (errs.rises.isNotEmpty) {
        lines
          ..add('BASE NÃO ATUALIZADA (${file.path}): os erros do analyze do código gerado SUBIRAM:')
          ..addAll(errs.rises.map((l) => '  - $l'))
          ..add('  Corrige o código; só uma exceção escrita à mão em "$_acceptedErrorsKey" (limite, motivo e o ESTADO.md) a deixa subir.');
        errorsRose = true;
        continue;
      }
      final upd = baseUpdate(old: old, now: now, offline: offline, notMeasured: notMeasured);
      final merged = upd.merged;
      final sorted = {for (final k in merged.keys.toList()..sort()) k: merged[k]};
      file.writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert({
          'nota': 'Linha de base do portão (tool/portao.dart). Só se altera com --atualizar-base.',
          // (escritas à mão, com a decisão de quem coordena: o portão só as lê e as mantém)
          if (known.isNotEmpty) _knownKey: known,
          if (acceptedErrors.isNotEmpty) _acceptedErrorsKey: acceptedErrors,
          'projetos': sorted,
        })}\n',
      );
      lines.add('Base atualizada: ${file.path} (${now.length} projetos deste modo).');
    }
    if (interiorNow != null) {
      // (só com os 3 projetos medidos: uma corrida sem um deles não estraga a base; LOW da revisão)
      final nowGaps = interiorSourceGaps(interiorNow);
      if (nowGaps.isEmpty) {
        interiorFile.writeAsStringSync(interiorBaseText(interiorNow));
        lines.add('Cobertura com interior atualizada: ${interiorFile.path}');
      } else {
        lines.add('Cobertura com interior NÃO atualizada (${nowGaps.join('; ')}): ${interiorFile.path}');
      }
    }
    if (worse.isNotEmpty) lines.add('ATENÇÃO: a base nova ficou PIOR do que a anterior nos pontos acima.');
    final upd = baseUpdate(old: const {}, now: const {}, offline: offline, notMeasured: notMeasured);
    lines.addAll(upd.lines);
    return errorsRose ? 1 : upd.code;
  }

  final v = gateVerdict(
    worse: worse,
    missing: missing,
    notMeasured: notMeasured,
    environment: environment,
    updateBases: update ? updateBases : null,
    offline: offline,
    mode: '--$mode',
    better: better.isNotEmpty,
    outPath: out.path,
  );
  lines.addAll(v.lines);
  final text = lines.join('\n');
  File(p.join(out.path, 'portao.txt')).writeAsStringSync('$text\n');
  stdout.writeln(text);
  await stdout.flush();
  exit(v.code); // isolates presos (limite de tempo do importador) não seguram o processo
}

/// Nas bases antigas só se conhece o resultado final do projeto. As novas
/// distinguem o pub get inicial do da análise, que pode falhar separadamente.
bool hadTypes(Map<String, Object?>? saved) => (saved?['tiposResolvidos'] as bool?) ?? saved?['falhou'] == false;

List<String> environmentSlugs(Iterable<Map<String, Object?>> results) => [
  for (final r in results)
    if (r['naoMedido'] == banco.noTypes) '${r['nome']}',
];

/// Os projetos que o banco marcou «NÃO MEDIDO (pub get)» (sem rede ao pub.dev e sem a cache), por ordem.
List<String> notMeasuredSlugs(Iterable<Map<String, Object?>> results) => [
  for (final r in results)
    if (r['naoMedido'] != null && r['naoMedido'] != banco.noTypes) '${r['nome']}',
];

/// Os projetos cujo pub get só se resolveu com --offline (da cache): comparam-se, mas os números podem
/// vir de outras versões dos pacotes; não entram na base (HIGH 2 da Segurança).
List<String> offlineSlugs(Iterable<Map<String, Object?>> results) => [
  for (final r in results)
    if (r['pubGetOffline'] == true) '${r['nome']}',
];

/// Os nomes do --so [only] que não são projetos deste modo ([available]), por ordem.
List<String> unknownOnly(Set<String> only, Set<String> available) =>
    [for (final s in only) if (!available.contains(s)) s]..sort();

/// As linhas dos projetos por medir: quais e o comando inteiro para os repetir ([mode]: --rapido ou
/// --completo; o --so sem o modo certo corria 0 projetos e abria o portão; MEDIUM 3).
List<String> notMeasuredLines(List<String> slugs, {String mode = '--rapido'}) => [
  'NÃO MEDIDOS (pub get, ${slugs.length}): ${slugs.join(', ')}',
  '  o pub get falhou sem rede e o --offline também: não se compararam (nem piorou nem igual).',
  '  Repete-os antes de abrir o lote: dart run tool/portao.dart $mode --so "${slugs.join(',')}"',
];

/// A base nova com --atualizar-base: os projetos resolvidos com --offline ficam com os números que
/// tinham (não se gravam os da cache); os NÃO MEDIDOS nunca entram (não estão em [now]). Com não
/// medidos o código é 3 e diz-se que a base deles ficou como estava (MEDIUM 6).
({Map<String, Object?> merged, int code, List<String> lines}) baseUpdate({
  required Map<String, Object?> old,
  required Map<String, Object?> now,
  required List<String> offline,
  required List<String> notMeasured,
}) {
  final merged = <String, Object?>{
    ...old,
    for (final e in now.entries)
      if (!offline.contains(e.key)) e.key: e.value,
  };
  final lines = <String>[
    if (offline.isNotEmpty)
      'Resolvidos com --offline (${offline.length}): ${offline.join(', ')}; a base destes ficou como estava.',
    if (notMeasured.isNotEmpty) ...[
      'A base dos NÃO MEDIDOS ficou como estava (${notMeasured.join(', ')}).',
      ...notMeasuredLines(notMeasured),
    ],
  ];
  return (merged: merged, code: notMeasured.isEmpty ? 0 : 3, lines: lines);
}

/// Antes de qualquer escrita nas três bases, os projetos sem tipos mandam repetir o lote.
/// No portão normal (DECISÃO do Líder, 10/12): piores → 1 (fechado); sem
/// piores mas com projetos NÃO MEDIDOS → 3 (o lote não abre até se repetirem); sem base → 2; o resto
/// → 0 (aberto). Os não medidos dizem-se sempre.
({int code, List<String> lines}) gateVerdict({
  required List<String> worse,
  required List<String> missing,
  required List<String> notMeasured,
  List<String> offline = const [],
  List<String> environment = const [],
  int Function()? updateBases,
  String mode = '--rapido',
  bool better = false,
  String outPath = '.',
}) {
  final lines = <String>[];
  if (environment.isNotEmpty) {
    return (code: 3, lines: [
      for (final name in environment) '$name: ${banco.noTypes}',
      if (updateBases != null) 'BASE NÃO ATUALIZADA: ${environment.join(', ')}.',
      'ABERTO por ambiente: repetir o portão antes de aceitar o lote.',
      if (notMeasured.isNotEmpty) ...notMeasuredLines(notMeasured, mode: mode),
    ]);
  }
  if (updateBases != null) return (code: updateBases(), lines: lines);
  var code = 0;
  if (worse.isNotEmpty) {
    lines.add('PORTÃO FECHADO: há números piores do que a linha de base. Erros de cada projeto em');
    lines.add('  ${p.join(outPath, 'projetos', '<projeto>', '_analyze.txt')} e resumo em ${p.join(outPath, 'resumo.md')}');
    code = 1;
  } else if (notMeasured.isNotEmpty) {
    lines.add('PORTÃO POR DECIDIR: há projetos que não se mediram (pub get sem rede).');
    code = 3;
  } else if (missing.isNotEmpty) {
    lines.add('PORTÃO FECHADO: projetos sem linha de base. Confere os números e corre com --atualizar-base.');
    code = 2;
  } else {
    lines.add(
      better
          ? 'PORTÃO ABERTO: nada piorou. Para fixar as melhorias, corre com --atualizar-base.'
          : 'PORTÃO ABERTO: tudo igual à linha de base.',
    );
  }
  if (notMeasured.isNotEmpty) lines.addAll(notMeasuredLines(notMeasured, mode: mode));
  if (offline.isNotEmpty) {
    lines.add('RESOLVIDOS COM --offline (${offline.length}): ${offline.join(', ')}');
    lines.add('  compararam-se com os pacotes da cache (as versões podem ser outras); não entram na base.');
  }
  return (code: code, lines: lines);
}

/// O que se pede para um projeto (só textos e números: vai para outro isolate) e o que vem dele.
typedef _Job = ({
  String dartrad,
  String slug,
  bool gateTypes,
  String src,
  String dest,
  bool open,
  bool keepBuild,
  int? testJobs,
  bool capture,
  bool official,
});
typedef _Outcome = ({Map<String, Object?> r, Map<String, Object?> m, Map<String, Object?> d, List<String> log});

/// [_runOne] noutro isolate. (Numa função à parte para o fecho só levar o [job].)
Future<_Outcome> _spawn(_Job job) => Isolate.run(() => _runOne(job));

/// Os argumentos do `dart` que corre o guião base do IDE ([dartrad] = a raiz do repositório), com a saída
/// (absoluta) dentro da pasta da corrida [outDir].
List<String> ideScriptArgs(String dartrad, String outDir) => [
  'run',
  p.join(dartrad, 'tool', 'guiao_ide.dart'),
  '--guiao',
  p.join(dartrad, 'tool', 'guioes', 'ide_base.json'),
  '--saida',
  p.join(outDir, 'guiao-ide-base'),
];

/// O veredicto do guião do IDE pelo código de saída [code] e pelas linhas do registo [log]: null se passou
/// (código 0 e "FIM ok"); senão, a linha que vai para o PIOROU (o passo que falhou, se o houver).
String? ideScriptVerdict(int code, List<String> log) {
  const head = 'guião do IDE (ide_base): ';
  final lines = [for (final l in log) if (l.trim().isNotEmpty) l.trim()];
  if (code == 0 && lines.isNotEmpty && lines.last == 'FIM ok') return null;
  final failed = lines.where((l) => l.startsWith('FALHOU') || l.startsWith('INVALIDO')).firstOrNull;
  if (failed != null) return '$head$failed';
  if (lines.isEmpty) return '${head}não correu (código $code, sem registo)';
  return '${head}não chegou ao fim (código $code)';
}

/// A linha do registo com o que o guião do IDE apagou da sua pasta temporária (o `limpeza-temp.txt` que
/// ele deixa na saída, `<bytes> <pasta>`; ORDEM do Líder de 10/12), em MB com vírgula.
String ideTempCleanupLine(String outDir) {
  const head = 'guião do IDE: ';
  final f = File(p.join(outDir, 'guiao-ide-base', 'limpeza-temp.txt'));
  final parts = f.existsSync() ? f.readAsStringSync().trim().split(' ') : const <String>[];
  final bytes = parts.isEmpty ? null : int.tryParse(parts.first);
  if (bytes == null) return '${head}sem registo da limpeza da pasta temporária';
  final mb = (bytes / 1048576).toStringAsFixed(1).replaceAll('.', ',');
  return '${head}pasta temporária apagada ($mb MB: ${parts.skip(1).join(' ')})';
}

/// Corre o guião base do IDE e devolve o veredicto ([ideScriptVerdict]). O guião abre o IDE em depuração
/// (flutter run -d windows): só no Windows; noutro sistema fica dito, sem fechar o portão.
Future<String?> _runIdeScript(String dartrad, String outDir) async {
  if (!Platform.isWindows) {
    stdout.writeln('  guião do IDE saltado: só corre no Windows');
    return null;
  }
  final args = ideScriptArgs(dartrad, outDir);
  final r = await runProcess(Platform.resolvedExecutable, args, workingDirectory: dartrad);
  stdout.writeln('  ${ideTempCleanupLine(outDir)}');
  final log = File(p.join(outDir, 'guiao-ide-base', 'ide_base.log'));
  final lines = log.existsSync() ? log.readAsLinesSync() : const <String>[];
  return ideScriptVerdict(r.exitCode, lines);
}

/// Um projeto do princípio ao fim: importar e analisar (o banco), abrir os formulários, medir e
/// arrumar. Com [_Job.capture] as linhas que escreveria vêm em `log` em vez de saírem logo.
Future<_Outcome> _runOne(_Job job) async {
  final log = <String>[];
  Future<_Outcome> body() async {
    final io = banco.prepareBanco(job.dartrad);
    final t = Stopwatch()..start();
    // (fora da lista de confiança, os corpora de terceiros: só se converte e analisa, sem flutter
    // test nem build_runner, até haver um sandbox; decisão do Líder de 08/12)
    final exec = trustedForExecution(job.src, readExecutionTrust(executionTrustFile()));
    // (um exemplo oficial, com --execucao-oficial: só por exampleTrusted e com o que o parecer pede; o
    // trustedForExecution não muda, os corpora de terceiros continuam fechados; `exec` é só a lista e
    // nunca é reatribuído: o exemplo oficial acrescenta `execOficial`, e quem corre é `corre`)
    String? pinnedLock;
    var execOficial = false;
    if (!exec && job.official) {
      final pre = await examplePrelude(
        name: p.basename(p.dirname(job.src)),
        src: job.src,
        trusted: readExecutionTrust(executionTrustFile()),
        env: Platform.environment,
        dartradRoot: job.dartrad,
      );
      final refusal = pre.why ??
          officialExecRefusal(
            flag: job.official,
            src: job.src,
            trusted: readExecutionTrust(executionTrustFile()),
            preludeOk: true,
            dest: job.dest,
            env: Platform.environment,
          );
      if (refusal != null) {
        banco.logLine('  execução oficial recusada: $refusal');
      } else {
        execOficial = true;
        pinnedLock = pre.lock;
      }
    }
    final corre = exec || execOficial;
    // (o lock do DartRAD: sem ele, vazio, todo o pacote acrescentado fica recusado)
    final dartradLockFile = File(p.join(job.dartrad, 'pubspec.lock'));
    final dartradLock = execOficial ? (dartradLockFile.existsSync() ? dartradLockFile.readAsStringSync() : '') : null;
    final open = job.open && corre;
    if (!corre) banco.logLine('  medido sem execução (fora da lista de confiança: só converte e analisa)');
    Map<String, Object?> r;
    try {
      r = await banco.runProject(io, job.src, job.dest, job.slug, true,
          forTests: open, execute: corre, pinnedLock: pinnedLock, dartradLock: dartradLock, gateTypes: job.gateTypes);
    } catch (e) {
      r = {'nome': job.slug, 'origem': job.src, 'falhaGeral': '$e'};
      banco.logLine('  FALHA GERAL: $e');
    }
    final opened = open && r['diagnosticos'] != null
        ? await _openForms(job.dest, r, jobs: job.testJobs, src: job.src)
        : <String, String?>{};
    // (o exemplo oficial não corre testes de comportamento vindos da pasta dele: só o que o parecer admite)
    final behaviour = open && !job.official && r['diagnosticos'] != null
        ? await _behaviourTests(
            job.src,
            job.dest,
            jobs: job.testJobs,
            extra: p.join(job.dartrad, 'tool', 'banco', _extraBehaviourDir, job.slug),
          )
        : null;
    if (!job.keepBuild) _tidy(job.dest);
    r['segundos'] = t.elapsed.inSeconds;
    final (m, d) = _measure(r, opened, open, behaviour: behaviour);
    if (!corre) d['semExecucao'] = 'fora da lista de confiança: só converte e analisa, sem flutter test nem build_runner';
    banco.logLine(
      '  ${m['ecras']} ecrãs, ${m['compilam']} compilam, ${job.open ? '${m['abrem']}/${m['formularios']} abrem, ${m['falhamAbrir']} não abrem, ${m['naoTestavel']} não testáveis' : 'abrir: saltado'}'
      '${behaviour == null ? '' : ', comportamento: ${behaviour.failed.length} de ${behaviour.total} falham'}'
      ' (${t.elapsed.inSeconds} s)',
    );
    return (r: r, m: m, d: d, log: log);
  }

  // (este isolate é só deste projeto: a variável do banco é a cópia dele)
  if (job.capture) banco.logLine = log.add;
  return body();
}

/// Apaga o que a corrida deixa de pesado na cópia do projeto e não serve depois da medição:
/// `build/` (centenas de MB por projeto, dos testes de abertura) e `.dart_tool/`. Ficam os
/// relatórios (`_analyze.txt`, `_abrir.jsonl`, `_pubget.log`) e o código gerado, para investigar.
void _tidy(String dest) {
  for (final name in const ['build', '.dart_tool']) {
    final d = Directory(p.join(dest, name));
    try {
      if (d.existsSync()) d.deleteSync(recursive: true);
    } catch (_) {
      // Um ficheiro ainda preso por um processo a acabar: fica, não é motivo para falhar a corrida.
    }
  }
}

/// As dependências `path:` do pubspec de [dir] que não existem nesta máquina (um corpus pode
/// trazer só os ecrãs e ir buscar o resto da app a uma pasta de fora do repositório).
List<String> _missingPathDeps(String dir) => [
  for (final d in pathDependencies(dir, existing: false).values)
    if (!Directory(d).existsSync()) d,
];

/// O nome de um projeto de corpus em [src] no portão (a chave dele no portao.json): o nome da pasta,
/// em minúsculas, com _ no lugar do resto. Uma pasta `example` leva o nome do pai à frente
/// (`animations_example`): o flutter_packages tem 18, uma por pacote. Um nome que já está em
/// [taken] leva `corpus_` à frente, como sempre, e depois um número (`_2`, `_3`…) até ficar
/// livre (antes, o terceiro choque repetia o nome do segundo).
String corpusSlug(String src, Set<String> taken) {
  String clean(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9_]+'), '_').toLowerCase();
  // (o separador do Windows também, para o mesmo nome em qualquer sistema)
  final parts = src.split(RegExp(r'[\\/]+')).where((s) => s.isNotEmpty).toList();
  final name = parts.isEmpty ? src : parts.last;
  var slug = clean(name);
  if (slug == 'example' && parts.length > 1) slug = '${clean(parts[parts.length - 2])}_example';
  if (!taken.contains(slug)) return slug;
  slug = 'corpus_$slug';
  if (!taken.contains(slug)) return slug;
  var n = 2;
  while (taken.contains('${slug}_$n')) {
    n++;
  }
  return '${slug}_$n';
}

/// Os projetos da lista das apps de fora [listFile] (tool/banco/corpora.txt: um caminho por linha,
/// `#` = comentário), com o nome de corpus ([corpusSlug], contra [taken] e os anteriores da lista).
/// Uma pasta sem lib/ nesta máquina, ou com uma dependência `path:` que falte, vai para
/// [unavailable] e não entra. Cada linha tem de ser um caminho absoluto dentro de [root] (a
/// biblioteca\corpora): uma relativa, ou fora dela (também com `..`), vai para [unavailable] com a
/// razão (o LOW da Segurança no 2018eb4: a lista não pode levar o portão a outras pastas).
List<({String slug, String src})> corporaProjects(
  String listFile,
  Set<String> taken,
  List<String> unavailable, {
  required String root,
}) {
  final out = <({String slug, String src})>[];
  final used = {...taken};
  final base = p.normalize(p.absolute(root));
  for (final l in File(listFile).readAsLinesSync()) {
    final line = l.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final src = p.normalize(line);
    final slug = corpusSlug(src, used);
    used.add(slug);
    if (!p.isAbsolute(line)) {
      unavailable.add('corpus indisponível: $slug (caminho relativo: $line; só caminhos absolutos em $base)');
      continue;
    }
    if (!p.isWithin(base, src)) {
      unavailable.add('corpus indisponível: $slug ($src está fora de $base); não entra nesta corrida');
      continue;
    }
    if (!Directory(p.join(src, 'lib')).existsSync()) {
      unavailable.add('corpus indisponível: $slug (não existe ${p.join(src, 'lib')}); não entra nesta corrida');
      continue;
    }
    final gone = _missingPathDeps(src);
    if (gone.isNotEmpty) {
      unavailable.add('corpus indisponível: $slug (não existe ${gone.first}); não entra nesta corrida');
      continue;
    }
    out.add((slug: slug, src: src));
  }
  return out;
}

/// Quantas apps de fora correm ao mesmo tempo no completo (ORDEM do Líder, 09/12: com 4, 7 dart e
/// 5 flutter_tester juntos levaram o ficheiro de paginação do Windows aos 19 GB).
const corporaParallel = 2;

/// Os trabalhadores para as apps de fora, com [workers] para o resto: no máximo [corporaParallel].
int corporaWorkers(int workers) => workers.clamp(1, corporaParallel);

/// A pasta biblioteca\corpora da instalação: a primeira acima de [dartrad] (o repositório ou uma
/// worktree dele) que a tenha; null se nenhuma tiver.
String? corporaRoot(String dartrad) {
  var dir = p.normalize(p.absolute(dartrad));
  while (true) {
    final candidate = p.join(dir, 'biblioteca', 'corpora');
    if (Directory(candidate).existsSync()) return candidate;
    final up = p.dirname(dir);
    if (up == dir) return null;
    dir = up;
  }
}

/// Os números de [current] repartidos pelas duas linhas de base: a do repositório e a das apps de
/// fora ([corpora], os nomes que vieram da tool/banco/corpora.txt).
(Map<String, Map<String, Object?>>, Map<String, Map<String, Object?>>) splitBases(
  Map<String, Map<String, Object?>> current,
  Set<String> corpora,
) => (
  {
    for (final e in current.entries)
      if (!corpora.contains(e.key)) e.key: e.value,
  },
  {
    for (final e in current.entries)
      if (corpora.contains(e.key)) e.key: e.value,
  },
);

/// Os projetos de uma pasta de corpus: ela própria, se tiver lib/, ou as subpastas que tenham.
List<String> _corpusProjects(String dir) {
  final d = Directory(dir);
  if (!d.existsSync()) return const [];
  if (Directory(p.join(dir, 'lib')).existsSync()) return [p.normalize(d.absolute.path)];
  final subs = [
    for (final e in d.listSync().whereType<Directory>())
      if (Directory(p.join(e.path, 'lib')).existsSync()) p.normalize(e.absolute.path),
  ]..sort();
  return subs;
}

// ---------------------------------------------------------------- abrir os formulários

/// Abre cada formulário importado (os que compilam) num teste de widget, na cópia do
/// projeto. Devolve, por formulário, null se abriu ou o motivo por que não abriu.
///
/// Se o projeto de origem ([src]) trouxer um arnês ([_harnessFile]), os testes usam-no no lugar
/// dos Providers que o portão sabe inventar: é ele que põe os serviços da app à volta.
Future<Map<String, String?>> _openForms(String dest, Map<String, Object?> r, {int? jobs, String? src}) async {
  final forms = _screens(r).where((s) => s['tipo'] == 'TForm').toList();
  final broken = _unitsNotCompiling(r);
  final result = <String, String?>{};
  final name = RegExp(
    r'^name:\s*(\S+)',
    multiLine: true,
  ).firstMatch(File(p.join(dest, 'pubspec.yaml')).readAsStringSync())?[1];
  final testDir = Directory(p.join(dest, 'test', 'portao'));
  if (testDir.existsSync()) testDir.deleteSync(recursive: true);
  // (o banco não copia a pasta test/ do projeto: o arnês vai à parte)
  final harnessSrc = src == null ? null : File(p.join(src, _harnessFile));
  final harness = harnessSrc != null && harnessSrc.existsSync();
  if (harness) {
    Directory(p.join(dest, p.dirname(_harnessFile))).createSync(recursive: true);
    harnessSrc.copySync(p.join(dest, _harnessFile));
  }
  final byUnit = <String, String>{};
  final invented = <String>{}; // as unidades cujo teste leva um valor inventado
  final ctx = name == null ? null : _ProjectContext.scan(dest, name, src: src);
  // Os dados de desenho (m4-importador-1-1-20): o rascunho na cópia, a decisão de correr e as
  // amostras; os formulários não testáveis com amostra de todos os parâmetros abrem à parte.
  final design = ctx == null ? null : _prepareDesign(dest, src ?? dest, forms, ctx);
  final designUnits = <String, String>{};
  final designDir = Directory(p.join(dest, 'test', 'portao_dados'));
  if (designDir.existsSync()) designDir.deleteSync(recursive: true);
  for (final s in forms) {
    final form = s['form']! as String, unit = s['unidade']! as String;
    if (broken.contains(unit)) {
      result[form] = 'não compila';
      continue;
    }
    if (ctx == null) {
      result[form] = 'pubspec sem name:';
      continue;
    }
    // Valores de exemplo para os parâmetros do ecrã original (campos `late` do formulário).
    final imports = <String>{}, setters = <String>[], values = <String, String>{};
    String? blocked;
    ctx.invented = false;
    for (final prm in (s['parametros'] as List? ?? const []).cast<Map>()) {
      final value = ctx.exampleFor('${prm['tipo']}', imports);
      if (value == null) {
        blocked ??= '${_notTestable}parâmetro `${prm['nome']}` do tipo `${prm['tipo']}` sem valor de exemplo';
      } else {
        setters.add('    form.${prm['nome']} = $value;');
        values['${prm['nome']}'] = value;
      }
    }
    if (blocked != null) {
      result[form] = blocked;
      if (design != null && _writeDesignTest(designDir, name!, ctx.uiImports, unit, form, s, design)) {
        designUnits[unit] = form;
      }
      continue;
    }
    if (ctx.l10nImport != null) imports.add(ctx.l10nImport!);
    imports.addAll(ctx.delegates.values);
    final providers = harness ? const <String>[] : ctx.providers(imports);
    if (harness) imports.add("import '../${p.basename(_harnessFile)}' as arnes;");
    String app(String child) => 'MaterialApp(${ctx.appArgs}home: ${ctx.material}(child: $child))';
    // Com um valor inventado (ver _ProjectContext.invented), um segundo teste abre o ecrã
    // ORIGINAL com os mesmos valores, para se saber de quem é a culpa se o formulário não abrir.
    final original = ctx.invented ? _originalCall(dest, name!, s, values) : null;
    if (ctx.invented) invented.add(unit);
    if (original != null) imports.add(original.import);
    // Com o arnês do projeto: os serviços da app à volta, e tempo para o ecrã acabar de carregar.
    String mountLine(String child) =>
        harness ? "    final withServices = await arnes.montar(tester, ${app(child)}, formulario: '$form');\n" : '';
    final settle = harness ? '    await arnes.assentar(tester);\n' : '';
    String test(String title, String prelude, String child) =>
        '''
  testWidgets('$title', (tester) async {
$prelude
    // A primeira exceção com tudo o que o Flutter sabe dela (onde foi, que widget), que o
    // takeException não traz.
    FlutterErrorDetails? first;
    final report = FlutterError.onError;
    FlutterError.onError = (details) {
      // No teste não há rede (o flutter_test responde 400 a tudo): uma imagem da Internet
      // que não carrega não é o formulário a falhar.
      if ('\${details.exception}'.startsWith('HTTP request failed')) return;
      first ??= details;
      report?.call(details);
    };
${mountLine(child)}    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _Assets(),
        child: ${harness
            ? 'withServices'
            : providers.isEmpty
            ? app(child)
            : 'prov.MultiProvider(providers: [${providers.join(', ')}], child: ${app(child)})'},
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
$settle    FlutterError.onError = report;
    final e = tester.takeException();
    if (e != null) {
      // Com a pilha de onde rebentou (um `!` num null não diz mais nada), para se achar a causa.
      final where = first != null ? '\\n\$first' : (e is Error ? '\\n\${e.stackTrace}' : '');
      fail('exceção ao abrir: \$e\$where');
    }
${title.startsWith('abre ') ? _hiddenListCheck : ''}    await tester.pumpWidget(const SizedBox());
$settle    await tester.pump(const Duration(minutes: 1));
  });''';
    final tall = [if (s['fragmento'] == true) _tallWindow];
    byUnit[unit] = form;
    String file(String body) =>
        '''
// Gerado pelo portão do DartRAD (tool/portao.dart): abre o formulário importado.
import 'dart:convert';
import 'dart:typed_data';

${ctx.uiImports}
import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter/widgets.dart' show Axis, DefaultAssetBundle, Scrollable, ScrollableState;
import 'package:flutter_test/flutter_test.dart';
import 'package:$name/forms/$unit.dart';
${(imports.toList()..sort()).join('\n')}

/// Os exemplos do acervo vêm sem a pasta de assets (e um parâmetro com o nome de uma imagem leva
/// um texto de exemplo): a imagem que faltar é um PNG de 1×1. O resto falha como falhava.
class _Assets extends CachingAssetBundle {
  static final _image = RegExp(r'\\.(png|jpe?g|gif|webp|bmp)\$', caseSensitive: false);

  @override
  Future<ByteData> load(String key) async {
    try {
      return await rootBundle.load(key);
    } catch (_) {
      if (key.contains('.') && !_image.hasMatch(key)) rethrow;
      return ByteData.sublistView(
        base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=='),
      );
    }
  }
}

void main() {
$body
}
''';
    File(p.join(testDir.path, '${unit}_test.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync(
        file(test('abre $form', ['    final form = T$form();', ...setters, ...tall].join('\n'), 'form.widget()')),
      );
    // (noutro ficheiro: se o original não compilar com estes valores, o teste do formulário corre na mesma)
    if (original != null) {
      File(p.join(testDir.path, '$unit$_originalSuffix'))
          .writeAsStringSync(file(test('original de $form', tall.join('\n'), original.call)));
    }
  }
  if (design != null) await _runDesign(dest, r, design, designUnits);
  if (byUnit.isEmpty) return result;

  final run = await banco.runTool(
    banco.flutterExe,
    [
      'test',
      '--no-pub',
      '--reporter',
      'json',
      '--timeout',
      '60s',
      if (jobs != null) '--concurrency=$jobs',
      'test/portao',
    ],
    dest,
    Duration(minutes: 4, seconds: 20 * (byUnit.length + invented.length)),
    doneMarker: banco.testsDone,
    onStuck: (s) => banco.logStuck(p.basename(dest), 'testes de abertura', s),
  );
  File(p.join(dest, '_abrir.jsonl')).writeAsStringSync('${run.stdout}\n${run.stderr}');
  final suiteUnit = <int, String>{}, testSuite = <int, int>{};
  final ok = <String>{}, failed = <String, String>{}, raw = <String, String>{};
  // O segundo teste de uma unidade com valores inventados: o ecrã original com os mesmos valores.
  final originalSuites = <int>{}, originalTests = <int>{};
  final originalOk = <String>{}, originalFailed = <String, String>{};
  for (final line in const LineSplitter().convert(run.stdout as String)) {
    if (!line.startsWith('{')) continue;
    Map<String, Object?> ev;
    try {
      ev = jsonDecode(line) as Map<String, Object?>;
    } catch (_) {
      continue;
    }
    switch (ev['type']) {
      case 'suite':
        final s = ev['suite']! as Map;
        final file = p.basename('${s['path']}'.replaceAll(r'\', '/'));
        if (file.endsWith(_originalSuffix)) {
          suiteUnit[s['id'] as int] = file.substring(0, file.length - _originalSuffix.length);
          originalSuites.add(s['id'] as int);
        } else if (file.endsWith('_test.dart')) {
          suiteUnit[s['id'] as int] = file.substring(0, file.length - '_test.dart'.length);
        }
      case 'testStart':
        final t = ev['test']! as Map;
        testSuite[t['id'] as int] = t['suiteID'] as int;
        if (originalSuites.contains(t['suiteID'])) originalTests.add(t['id'] as int);
      case 'print':
        // A exceção verdadeira vem impressa ("EXCEPTION CAUGHT BY…"); o evento error só diz "Test failed".
        final unit = suiteUnit[testSuite[ev['testID']]];
        final message = '${ev['message']}';
        if (unit != null && message.contains('EXCEPTION CAUGHT')) {
          if (originalTests.contains(ev['testID'])) {
            originalFailed.putIfAbsent(unit, () => _firstLine(message));
          } else {
            failed.putIfAbsent(unit, () => _firstLine(message));
            raw.putIfAbsent(unit, () => message);
          }
        }
      case 'error':
        final unit = suiteUnit[testSuite[ev['testID']]];
        if (unit != null) {
          (originalTests.contains(ev['testID']) ? originalFailed : failed).putIfAbsent(
            unit,
            () => _firstLine('${ev['error']}'),
          );
        }
      case 'testDone':
        final unit = suiteUnit[testSuite[ev['testID']]];
        if (unit == null || ev['hidden'] == true) break;
        if (originalTests.contains(ev['testID'])) {
          if (ev['result'] == 'success') {
            originalOk.add(unit);
          } else {
            originalFailed.putIfAbsent(unit, () => 'teste ${ev['result']}');
          }
        } else if (ev['result'] == 'success') {
          ok.add(unit);
        } else {
          failed.putIfAbsent(unit, () => 'teste ${ev['result']}');
        }
    }
  }
  for (final e in byUnit.entries) {
    final why = failed[e.key] ?? (ok.contains(e.key) ? null : 'o teste não chegou a correr');
    // Um serviço que só a app dá (Provider, router) não se consegue montar no teste.
    final ambient = why != null && _ambient.any(why.contains);
    // O mesmo para um InheritedWidget do projeto (o `BibleScope` de um projeto real, que entrega os
    // serviços como um Provider mínimo): quem rebentou foi o `X.of(context)` dele.
    final scope = why == null ? null : ctx?.missingScope(raw[e.key] ?? '');
    // Com um valor inventado só é "não abre" se o ecrã original abrir com o mesmo valor: se
    // ele também rebenta (ou não se conseguiu abrir para comparar), a culpa é do valor.
    final guess = why != null && invented.contains(e.key) && !originalOk.contains(e.key);
    result[e.value] = ambient
        ? '$_notTestable$why'
        : scope != null
        ? '${_notTestable}falta à volta o `$scope` que só a app monta'
        : guess
        ? '${_notTestable}com um valor de exemplo inventado ${originalFailed.containsKey(e.key) ? 'o ecrã original também não abre' : 'não abre, e o ecrã original não se pôde abrir para comparar'}: $why'
        : why;
  }
  return result;
}

/// O arnês de um projeto do corpus: um ficheiro do próprio projeto que sabe montar os serviços
/// que só a app dele dá (Providers com dependências falsas). Tem duas funções:
/// `Future<Widget> montar(WidgetTester tester, Widget app)`, que devolve [app] com os serviços
/// à volta, e `Future<void> assentar(WidgetTester tester)`, que deixa o ecrã acabar de carregar.
/// Com ele o portão não inventa Providers: os formulários abrem com o que a app lhes daria.
const _harnessFile = 'test/portao_arnes.dart';

/// No teste de abertura de um formulário: uma lista que rola na vertical com menos de uma linha
/// de altura (30 px) e conteúdo por baixo esconde-o — é um TScrollBox que ficou com a altura de
/// omissão (25). Os textos estão lá (um teste que os procura passa), mas não se veem; conta como
/// não abrir, com o motivo.
const _hiddenListCheck = '''
    for (final s in tester.stateList<ScrollableState>(find.byType(Scrollable))) {
      final p = s.position;
      if (p.axis == Axis.vertical && p.hasContentDimensions && p.viewportDimension < 30 && p.maxScrollExtent > 0) {
        fail('lista que rola com \${p.viewportDimension.round()} px de altura: o conteúdo fica escondido');
      }
    }
''';

/// O fim do nome do ficheiro de teste que abre o ecrã original de uma unidade com valores inventados.
const _originalSuffix = '_original_test.dart';

/// O ecrã original de [s] construído com os mesmos valores de exemplo ([values]: nome do
/// parâmetro → expressão), e o import dele; null se não se consegue (classe privada, um
/// parâmetro obrigatório do construtor que não é dos que viraram campos do formulário).
({String call, String import})? _originalCall(String dest, String package, Map s, Map<String, String> values) {
  final cls = '${s['classe']}', rel = '${s['ficheiro']}';
  if (cls.startsWith('_') || !rel.startsWith('lib/')) return null;
  final file = File(p.join(dest, rel));
  if (!file.existsSync()) return null;
  final decl = parseString(
    content: file.readAsStringSync(),
    throwIfDiagnostics: false,
  ).unit.declarations.whereType<ClassDeclaration>().where((c) => c.namePart.typeName.lexeme == cls).firstOrNull;
  if (decl == null) return null;
  final ctors = decl.body.members.whereType<ConstructorDeclaration>().toList();
  final ctor = ctors.where((x) => x.name == null).firstOrNull;
  if (ctor == null && ctors.isNotEmpty) return null;
  final args = <String>[];
  for (final fp in ctor?.parameters.parameters ?? const <FormalParameter>[]) {
    final n = fp.name?.lexeme;
    final value = n == null ? null : values[n];
    if (value == null) {
      if (fp.isRequiredPositional || fp.isRequiredNamed) return null;
      if (fp.isOptionalPositional) break;
      continue;
    }
    args.add(fp.isNamed ? '$n: $value' : value);
  }
  return (call: 'orig.$cls(${args.join(', ')})', import: "import 'package:$package/${rel.substring(4)}' as orig;");
}

/// Corre os testes de comportamento do projeto (os de [_behaviourDir], escritos contra os
/// formulários gerados: `package:<projeto>/forms/…`) na cópia, depois de importada. Abrir sem
/// exceção não diz se o formulário faz o que o original fazia (uma lista que não se refaz
/// quando a língua muda, um elemento novo que não aparece); estes testes dizem. Devolve quantos
/// há e, dos que falham, o nome e a primeira linha do motivo; null se o projeto não os tem.
///
/// Vêm de dois sítios: da pasta [_behaviourDir] do próprio projeto e, para os projetos que não
/// são deste repositório (não se escreve neles), de [extra] (`tool/banco/comportamento/<projeto>`).
/// É em [extra] que ficam as provas das exceções conhecidas.
Future<({int total, Map<String, String> failed})?> _behaviourTests(
  String src,
  String dest, {
  int? jobs,
  String? extra,
}) async {
  final sources = [
    Directory(p.join(src, _behaviourDir)),
    if (extra != null) Directory(extra),
  ].where((d) => d.existsSync()).toList();
  if (sources.isEmpty) return null;
  // (o banco não copia a pasta test/ do projeto: os testes dele não são para o código gerado)
  final dir = Directory(p.join(dest, _behaviourDir))..createSync(recursive: true);
  final files = <File>[];
  for (final from in sources) {
    for (final f in from.listSync().whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final copy = f.copySync(p.join(dir.path, p.basename(f.path)));
      if (copy.path.endsWith('_test.dart')) files.add(copy);
    }
  }
  if (files.isEmpty) return null;
  final run = await banco.runTool(
    banco.flutterExe,
    [
      'test',
      '--no-pub',
      '--reporter',
      'json',
      '--timeout',
      '60s',
      if (jobs != null) '--concurrency=$jobs',
      _behaviourDir,
    ],
    dest,
    Duration(minutes: 4, seconds: 30 * files.length),
    doneMarker: banco.testsDone,
    onStuck: (s) => banco.logStuck(p.basename(dest), 'testes de comportamento', s),
  );
  File(p.join(dest, '_comportamento.jsonl')).writeAsStringSync('${run.stdout}\n${run.stderr}');
  final names = <int, String>{}, suiteFile = <int, String>{}, testSuite = <int, int>{}, printed = <int, String>{};
  final failed = <String, String>{};
  var total = 0;
  for (final line in const LineSplitter().convert(run.stdout as String)) {
    if (!line.startsWith('{')) continue;
    Map<String, Object?> ev;
    try {
      ev = jsonDecode(line) as Map<String, Object?>;
    } catch (_) {
      continue;
    }
    switch (ev['type']) {
      case 'suite':
        final s = ev['suite']! as Map;
        suiteFile[s['id'] as int] = p.basename('${s['path']}'.replaceAll(r'\', '/'));
      case 'testStart':
        final t = ev['test']! as Map;
        names[t['id'] as int] = '${t['name']}';
        testSuite[t['id'] as int] = t['suiteID'] as int;
      case 'error':
        final id = ev['testID'] as int?;
        final name = names[id] ?? 'teste $id';
        // Um ficheiro que não compila aparece como o teste "loading <ficheiro>" a falhar.
        final key = name.startsWith('loading ') ? '${suiteFile[testSuite[id]] ?? name} (não carrega)' : name;
        failed.putIfAbsent(key, () => _behaviourReason(printed[id], '${ev['error']}'));
      case 'print':
        // O motivo de um teste de widget que falha vem aqui, antes do erro ("See exception logs above").
        final id = ev['testID'] as int?;
        if (id != null) printed[id] = '${printed[id] ?? ''}${ev['message']}\n';
      case 'testDone':
        final id = ev['testID'] as int?;
        final name = names[id] ?? 'teste $id';
        if (name.startsWith('loading ')) {
          // Só conta se não carregou (conta como um teste que falha).
          if (ev['result'] != 'success') {
            total++;
            failed.putIfAbsent(
              '${suiteFile[testSuite[id]] ?? name} (não carrega)',
              () => 'o ficheiro de teste não carrega',
            );
          }
          break;
        }
        if (ev['hidden'] == true) break;
        total++;
        if (ev['result'] != 'success') failed.putIfAbsent(name, () => 'teste ${ev['result']}');
    }
  }
  if (total == 0) {
    // Nem um teste correu (o flutter test rebentou antes): é uma falha, não zero testes.
    return (
      total: files.length,
      failed: {
        for (final f in files) '${p.basename(f.path)} (não correu)': 'o flutter test não chegou a correr os testes',
      },
    );
  }
  return (total: total, failed: failed);
}

/// No teste de um formulário cujo widget original não tinha Scaffold (um pedaço de um ecrã: uma
/// secção de uma lista que rola, o conteúdo de um separador): uma janela alta. No original a
/// altura era a que o pai lhe dava; na janela de 800×600 do teste o pedaço transbordava em
/// baixo sem ter defeito. A largura fica a do teste: transbordar para o lado continua a contar.
const _tallWindow = '''
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);''';

/// Prefixo do motivo dos formulários que o teste não consegue construir (não são "não abrem").
const _notTestable = 'não testável: ';

/// Falhas ao abrir que são falta de um serviço da app à volta, não um defeito do formulário.
const _ambient = ['Could not find the correct Provider', 'No GoRouter found in context'];

/// O que o teste de abertura precisa de saber do projeto: onde estão os enums (para dar
/// o primeiro valor a um parâmetro) e as localizações geradas (para o MaterialApp).
class _ProjectContext {
  _ProjectContext(
    this.enums,
    this.l10nImport,
    this.l10nClass, {
    this.materialUi = false,
    this.cupertinoUi = false,
    this.delegates = const {},
    this.classes = const {},
    this.scopes = const {},
    this.typedefs = const {},
    this.packages = const {},
    this.models = const {},
    this.provided = const {},
  });

  /// Os tipos que os ecrãs do projeto vão buscar ao Provider (`context.read<X>()` e parecidos).
  final Set<String> provided;

  /// As classes que o teste sabe criar para as dar pelo Provider (ver [_DataClass.model]): as
  /// de dados e os ChangeNotifier de construtor simples, por nome.
  final Map<String, _DataClass> models;

  /// Os typedef de função do projeto (`typedef OnSearch = void Function(String)`): nome → o
  /// tipo de função (só nomes sem ambiguidade).
  final Map<String, String> typedefs;

  /// Os pacotes que o projeto tem (os do pubspec.lock da cópia, ou os do pubspec.yaml).
  final Set<String> packages;

  /// Enum público → import `package:` do ficheiro que o declara (só nomes sem ambiguidade).
  final Map<String, String> enums;
  final String? l10nImport;

  /// A classe das localizações geradas do projeto (gen-l10n), ou null.
  final String? l10nClass;

  /// O projeto usa `package:material_ui` / `package:cupertino_ui` (o Material e o Cupertino
  /// fora do SDK): as classes deles não são as de `package:flutter/material.dart`, por isso a
  /// app à volta do formulário tem de ser a do projeto. O runtime do DartRAD continua a ser
  /// do Flutter e precisa do Material e das localizações do Flutter: o teste dá os dois.
  final bool materialUi, cupertinoUi;

  /// Os delegados de localização escritos à mão no projeto (uma classe que estende
  /// `LocalizationsDelegate`, ou um `static const ... delegate`): a expressão que cria cada um
  /// → o import de que precisa. A app original monta-os no MaterialApp; o teste também.
  final Map<String, String> delegates;

  /// As classes de dados do projeto que o teste sabe construir (ver [_DataClass]), por nome.
  final Map<String, _DataClass> classes;

  /// Os InheritedWidget do projeto (classes públicas que estendem InheritedWidget,
  /// InheritedNotifier ou InheritedModel): só a app os monta à volta dos ecrãs.
  final Set<String> scopes;

  /// O InheritedWidget do projeto cujo `of(context)` rebentou no topo da pilha de [message]
  /// (não estava montado à volta do formulário), ou null.
  String? missingScope(String message) {
    if (scopes.isEmpty) return null;
    final frame = RegExp('^#[0-4] +(${scopes.join('|')})\\.\\w+ \\(', multiLine: true).firstMatch(message);
    return frame?[1];
  }

  /// Os imports da biblioteca de UI no teste: a do projeto sem prefixo; a do Flutter com `fm.`
  /// quando não é a do projeto.
  String get uiImports => [
    if (materialUi) ...[
      "import 'package:flutter/cupertino.dart' as fc;",
      "import 'package:flutter/material.dart' as fm;",
      "import 'package:material_ui/material_ui.dart';",
    ] else
      "import 'package:flutter/material.dart';",
    if (cupertinoUi) "import 'package:cupertino_ui/cupertino_ui.dart' as cui;",
  ].join('\n');

  /// O Material à volta do formulário, que é o do runtime (Flutter).
  String get material => materialUi ? 'fm.Material' : 'Material';

  /// Os argumentos do MaterialApp do teste: as localizações do projeto, mais as do Flutter e
  /// do cupertino_ui quando a app não as dá sozinha.
  String get appArgs {
    final all = [
      if (l10nClass != null) '...l10n.$l10nClass.localizationsDelegates',
      if (materialUi) ...['fm.DefaultMaterialLocalizations.delegate', 'fc.DefaultCupertinoLocalizations.delegate'],
      if (cupertinoUi) 'cui.DefaultCupertinoLocalizations.delegate',
      ...delegates.keys,
    ];
    return [
      if (all.isNotEmpty) 'localizationsDelegates: [${all.join(', ')}], ',
      if (l10nClass != null) 'supportedLocales: l10n.$l10nClass.supportedLocales, ',
    ].join();
  }

  static _ProjectContext scan(String dest, String package, {String? src}) {
    final trusted = readExecutionTrust(executionTrustFile());
    final enums = <String, String>{}, ambiguous = <String>{}, delegates = <String, String>{};
    final classes = <String, _DataClass>{}, models = <String, _DataClass>{}, ambiguousClasses = <String>{};
    final scopes = <String>{}, provided = <String>{};
    final typedefs = <String, String>{}, ambiguousTypedefs = <String>{};
    String? l10nImport, l10nClass;
    // O projeto e os pacotes dele que estão ao lado (`path:`): num corpus que só traz os ecrãs,
    // os enums, as classes de dados e as localizações estão no pacote da app.
    // (m5-ide-1-2-20: só as do próprio projeto ou do corpus; as outras ficam por ler, com nota)
    final readable = readReadablePaths(readablePathsFile());
    final readableDeps = <MapEntry<String, String>>[];
    for (final e in pathDependencies(dest).entries) {
      if (pathDependencyReadable(e.value, dest: dest, src: src, trusted: trusted, readable: readable)) {
        readableDeps.add(e);
      } else {
        banco.logLine('  dependência path: fora do projeto e do corpus, não lida: ${e.key} (${e.value})');
      }
    }
    final files = [
      for (final (pkg, dir) in [
        (package, Directory(p.join(dest, 'lib'))),
        for (final e in readableDeps) (e.key, Directory(p.join(e.value, 'lib'))),
      ])
        if (dir.existsSync())
          for (final f in filesUnder(dir).where((f) => f.path.endsWith('.dart')))
            (pkg, p.relative(f.path, from: dir.path).replaceAll(r'\', '/'), f),
    ];
    for (final (package, rel, f) in files) {
      if (rel.startsWith('forms/') || rel.startsWith('rad/')) continue;
      final t = f.readAsStringSync();
      // O que os ecrãs vão buscar ao Provider: `context.read<X>()`, `watch<X>`, `select<X, R>`,
      // `Provider.of<X>`, `Consumer<X>`, `Selector<X, R>`.
      // (só o `of` do Provider: `Localizations.of<AppLocalization>(…)` não é um Provider)
      for (final m in RegExp(
        r'\b(?:read|watch|select|Provider\.of|Consumer|Selector)<\s*([A-Z]\w*)\s*[,>]',
      ).allMatches(t)) {
        provided.add(m[1]!);
      }
      if (RegExp(r'^part of ', multiLine: true).hasMatch(t)) continue;
      for (final m in RegExp(r'^enum\s+([A-Z]\w*)', multiLine: true).allMatches(t)) {
        if (enums.containsKey(m[1]) || ambiguous.contains(m[1])) {
          enums.remove(m[1]);
          ambiguous.add(m[1]!);
        } else {
          enums[m[1]!] = 'package:$package/$rel';
        }
      }
      for (final m in RegExp(
        r'^class ([A-Z]\w*)(?:<[^>]*>)? extends Inherited(?:Widget|Notifier|Model)\b',
        multiLine: true,
      ).allMatches(t)) {
        scopes.add(m[1]!);
      }
      for (final m in RegExp(
        r'^typedef\s+([A-Z]\w*)\s*=\s*([^;\n]*\bFunction\([^;\n]*\))\s*;',
        multiLine: true,
      ).allMatches(t)) {
        if (typedefs.containsKey(m[1]) || ambiguousTypedefs.contains(m[1])) {
          typedefs.remove(m[1]);
          ambiguousTypedefs.add(m[1]!);
        } else {
          typedefs[m[1]!] = m[2]!.trim();
        }
      }
      // Os typedef de registos (`typedef Estado = ({Auto auto, List<Linha> linhas});`, em várias
      // linhas e com comentários): o valor de exemplo é um registo com um exemplo em cada campo.
      for (final m in RegExp(r'^typedef\s+([A-Z]\w*)\s*=\s*(\((?:[^;])*\))\s*;', multiLine: true).allMatches(t)) {
        final body = m[2]!.replaceAll(RegExp(r'//[^\n]*'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
        if (body.contains('Function(')) continue;
        if (typedefs.containsKey(m[1]) || ambiguousTypedefs.contains(m[1])) {
          typedefs.remove(m[1]);
          ambiguousTypedefs.add(m[1]!);
        } else {
          typedefs[m[1]!] = body;
        }
      }
      for (final c in _DataClass.inFile(t, 'package:$package/$rel')) {
        if (models.containsKey(c.name) || ambiguousClasses.contains(c.name)) {
          classes.remove(c.name);
          models.remove(c.name);
          ambiguousClasses.add(c.name);
        } else {
          models[c.name] = c;
          // (como valor de um parâmetro, só as classes de dados de sempre)
          if (!c.model) classes[c.name] = c;
        }
      }
      // As localizações geradas (gen-l10n): uma classe com localizationsDelegates e supportedLocales.
      final l = RegExp(
        r'abstract class (\w+)\s*\{[\s\S]*?static const List<LocalizationsDelegate<dynamic>> localizationsDelegates',
      ).firstMatch(t);
      if (l != null && l10nImport == null && t.contains('supportedLocales')) {
        l10nImport = "import 'package:$package/$rel' as l10n;";
        l10nClass = l[1];
      }
      if (l != null) continue;
      // Delegados escritos à mão: `static const LocalizationsDelegate<X> delegate` numa classe
      // pública, ou uma classe pública `extends LocalizationsDelegate<X>` (construtor sem argumentos).
      final prefix = 'd${rel.hashCode.toRadixString(36).replaceAll('-', 'n')}';
      final import = "import 'package:$package/$rel' as $prefix;";
      final holders = <String>{};
      for (final m in RegExp(
        r'^class ([A-Z]\w*)[^{]*\{(?:(?!^\}).|\n)*?static const LocalizationsDelegate<\w+> delegate\b',
        multiLine: true,
      ).allMatches(t)) {
        delegates['$prefix.${m[1]}.delegate'] = import;
        holders.add(m[1]!);
      }
      for (final m in RegExp(
        r'^class ([A-Z]\w*) extends LocalizationsDelegate<(\w+)>',
        multiLine: true,
      ).allMatches(t)) {
        if (!holders.contains(m[2])) delegates['$prefix.${m[1]}()'] = import;
      }
    }
    final pubspec = File(p.join(dest, 'pubspec.yaml')).readAsStringSync();
    bool uses(String package) => RegExp('^  $package:', multiLine: true).hasMatch(pubspec);
    return _ProjectContext(
      enums,
      l10nImport,
      l10nClass,
      materialUi: uses('material_ui'),
      cupertinoUi: uses('cupertino_ui'),
      delegates: delegates,
      classes: classes,
      models: models,
      provided: provided,
      scopes: scopes,
      typedefs: typedefs,
      packages: {
        // (o pubspec.lock traz também os que vêm por outros pacotes: um modelo de um pacote
        // `path:` pode ter campos de um tipo que a app não declara)
        for (final f in [File(p.join(dest, 'pubspec.lock')), File(p.join(dest, 'pubspec.yaml'))])
          if (f.existsSync())
            for (final m in RegExp(r'^  (\w+):', multiLine: true).allMatches(f.readAsStringSync())) m[1]!,
      },
    );
  }

  /// Uma expressão Dart com um valor de exemplo para um parâmetro do tipo [type], ou null
  /// se o teste não o sabe construir. Os imports de que a expressão precisa vão para [imports].
  String? exampleFor(String type, Set<String> imports, [int depth = 0]) {
    final t = type.trim();
    if (t.endsWith('?')) {
      // Um parâmetro anulável de uma classe de dados do projeto (`Demo? demo`, que o original usa
      // com `demo!`) leva um valor; os outros anuláveis ficam a null.
      final inner = t.substring(0, t.length - 1);
      return (classes.containsKey(inner) ? exampleFor(inner, imports, depth) : null) ?? 'null';
    }
    if (t == 'dynamic' || t == 'Object') return t == 'Object' ? '0' : 'null';
    const simple = {
      'String': "'exemplo'",
      'int': '1',
      'double': '1.0',
      'num': '1',
      'bool': 'false',
      'Widget': 'const SizedBox()',
      'Color': 'const Color(0xFF2196F3)',
      'IconData': 'Icons.star',
      'Duration': 'Duration.zero',
      'DateTime': 'DateTime(2026, 1, 15)',
      'TextEditingController': 'TextEditingController()',
      'FocusNode': 'FocusNode()',
      'ScrollController': 'ScrollController()',
      'Animation<double>': 'kAlwaysCompleteAnimation',
      'EdgeInsets': 'EdgeInsets.zero',
      'EdgeInsetsGeometry': 'EdgeInsets.zero',
      'VoidCallback': '() {}',
      'GestureTapCallback': '() {}',
      'WidgetBuilder': '(_) => const SizedBox()',
      'IndexedWidgetBuilder': '(_, i) => const SizedBox()',
      'Key': "const ValueKey('exemplo')",
    };
    if (simple.containsKey(t)) return simple[t];
    // Tipos do Flutter que não são do projeto: um enum leva um valor dele, o resto um valor neutro.
    // (um enum ou uma classe do projeto com o nome de um tipo do Flutter, como o `TimeOfDay` do
    // compass_app, é o do projeto)
    if (_flutterExamples.containsKey(t) && !enums.containsKey(t) && !classes.containsKey(t)) {
      return _flutterExamples[t];
    }
    // Decimal (package:decimal), quando o projeto o traz: aparece nos modelos de apps de contas.
    if (t == 'Decimal' && packages.contains('decimal')) {
      imports.add("import 'package:decimal/decimal.dart' as dec;");
      return 'dec.Decimal.one';
    }
    // ValueNotifier<T> / ValueListenable<T>: um ValueNotifier com um T de exemplo (o tipo vem do campo).
    final holder = RegExp(r'^(ValueNotifier|ValueListenable)<(.+)>$').firstMatch(t);
    if (holder != null && depth < 3) {
      final inner = exampleFor(holder[2]!, imports, depth + 1);
      return inner == null ? null : 'ValueNotifier($inner)';
    }
    // Um typedef de função do projeto (`typedef OnSearch = void Function(String query)`).
    final alias = typedefs[t];
    if (alias != null && depth < 3) return exampleFor(alias, imports, depth + 1);
    // Um registo (`({A a, B b})`, `(A, B)`): um exemplo em cada campo, com o mesmo nome.
    if (t.startsWith('(') && t.endsWith(')') && depth < 3) return _recordExample(t, imports, depth);
    if (RegExp(r'^(List|Iterable)<.*>$').hasMatch(t) || t == 'List') return '[]';
    if (RegExp(r'^(Set|Map)<.*>$').hasMatch(t)) return '{}';
    if (RegExp(r'^GlobalKey<\w+>$').hasMatch(t)) return '$t()';
    if (RegExp(r'^(ValueChanged|ValueSetter)<.*>$').hasMatch(t)) return '(_) {}';
    // void Function(a, b): só parâmetros posicionais obrigatórios.
    final fn = RegExp(r'^(void|Future<void>) Function\((.*)\)$').firstMatch(t);
    if (fn != null) {
      final params = fn[2]!.trim();
      if (params.contains('{') || params.contains('[')) return null;
      var depth = 0, n = params.isEmpty ? 0 : 1;
      for (final c in params.split('')) {
        if (c == '<' || c == '(') depth++;
        if (c == '>' || c == ')') depth--;
        if (c == ',' && depth == 0) n++;
      }
      if (params.endsWith(',')) n--;
      // (nomes diferentes: `(_, _)` só é aceite a partir do Dart 3.7, e o projeto pode ser mais antigo)
      return '(${[for (var i = 0; i < n; i++) 'p$i'].join(', ')}) ${fn[1] == 'void' ? '' : 'async '}{}';
    }
    final import = enums[t];
    if (import != null) {
      // Cada ficheiro com o seu prefixo, para os nomes não chocarem com os do teste.
      final prefix = 'e${import.hashCode.toRadixString(36).replaceAll('-', 'n')}';
      imports.add("import '$import' as $prefix;");
      return '$prefix.$t.values.first';
    }
    // Uma classe de dados do projeto: o construtor com um valor de exemplo em cada parâmetro
    // obrigatório (até três níveis, para uma classe que se contém a si mesma não dar a volta).
    final data = classes[t];
    if (data != null && depth < 3) return _construct(data, imports, depth);
    return null;
  }

  /// O exemplo de um tipo registo [t] (`({A a, B b})` → `(a: ex, b: ex)`, `(A, B)` → `(ex, ex)`), ou
  /// null se algum campo não tem exemplo.
  String? _recordExample(String t, Set<String> imports, int depth) {
    var inner = t.substring(1, t.length - 1).trim();
    String? named;
    final brace = inner.indexOf('{');
    if (brace >= 0 && inner.endsWith('}')) {
      named = inner.substring(brace + 1, inner.length - 1);
      inner = inner.substring(0, brace).trim();
      if (inner.endsWith(',')) inner = inner.substring(0, inner.length - 1);
    }
    final out = <String>[];
    for (final f in inner.isEmpty ? const <String>[] : _splitTypeArgs(inner)) {
      if (f.isEmpty) continue;
      final m = RegExp(r'^(.+?)(?:\s+\w+)?$').firstMatch(f.trim())!;
      final v = exampleFor(m[1]!.trim(), imports, depth + 1);
      if (v == null) return null;
      out.add(v);
    }
    for (final f in named == null ? const <String>[] : _splitTypeArgs(named)) {
      if (f.isEmpty) continue;
      final i = f.trim().lastIndexOf(' ');
      if (i < 0) return null;
      final v = exampleFor(f.trim().substring(0, i), imports, depth + 1);
      if (v == null) return null;
      out.add('${f.trim().substring(i + 1)}: $v');
    }
    if (out.isEmpty) return null;
    // (um registo de um só campo posicional leva a vírgula: `(1,)`)
    invented = true; // (um registo de exemplo: o original pode querer outros valores)
    return out.length == 1 && named == null ? '(${out.first},)' : '(${out.join(', ')})';
  }

  /// `prefixo.Classe(argumentos de exemplo)`, ou null se algum parâmetro obrigatório não tem
  /// exemplo. Os imports vão para [imports].
  String? _construct(_DataClass data, Set<String> imports, int depth) {
    final own = <String>{};
    final args = <String>[];
    var guessed = data.invented;
    for (final prm in data.required) {
      // Uma lista obrigatória (os 12 meses de um gráfico) vazia não é um valor plausível: o
      // original rebentava com ela. Leva um elemento de exemplo, que é um valor INVENTADO
      // (o original pode querer doze): ver [invented].
      String? value;
      final list = RegExp(r'^(List|Iterable|Set)<(.+)>$').firstMatch(prm.type);
      final map = RegExp(r'^Map<(.+)>$').firstMatch(prm.type);
      if (list != null) {
        final item = exampleFor(list[2]!, own, depth + 1);
        // (um elemento que não se sabe criar, como uma classe abstrata: a lista vai vazia, e o
        // valor conta como inventado na mesma)
        value = item == null ? (list[1] == 'Set' ? '{}' : '[]') : (list[1] == 'Set' ? '{$item}' : '[$item]');
        guessed = true;
      } else if (map != null) {
        final parts = _splitTypeArgs(map[1]!);
        final key = parts.length == 2 ? exampleFor(parts[0], own, depth + 1) : null;
        final item = parts.length == 2 ? exampleFor(parts[1], own, depth + 1) : null;
        value = key == null || item == null ? null : '{$key: $item}';
        guessed = true;
      } else if (RegExp(r'^(List|Iterable|Set|Map)\b').hasMatch(prm.type)) {
        return null; // (sem o tipo dos elementos não há o que inventar)
      } else {
        value = exampleFor(prm.type, own, depth + 1);
      }
      if (value == null) return null;
      args.add(prm.name == null ? value : '${prm.name}: $value');
    }
    if (guessed) invented = true;
    final prefix = 'c${data.import.hashCode.toRadixString(36).replaceAll('-', 'n')}';
    imports
      ..addAll(own)
      ..add("import '${data.import}' as $prefix;");
    return '$prefix.${data.name}(${args.join(', ')})';
  }

  /// Os argumentos de tipo de `Map<K, V>` (`String, List<int>` → [String, List<int>]).
  static List<String> _splitTypeArgs(String args) {
    final out = <String>[];
    var depth = 0, start = 0;
    for (var i = 0; i < args.length; i++) {
      final c = args[i];
      if (c == '<' || c == '(') depth++;
      if (c == '>' || c == ')') depth--;
      if (c == ',' && depth == 0) {
        out.add(args.substring(start, i).trim());
        start = i + 1;
      }
    }
    return out..add(args.substring(start).trim());
  }

  /// Algum valor de exemplo dado desde a última vez que isto foi posto a false é INVENTADO: uma
  /// lista obrigatória com um elemento, ou uma classe cujo construtor faz contas ou verifica o
  /// que recebe (lista de inicialização, `const factory` do freezed). O ecrã original pode não
  /// aceitar esse valor; por isso, quando o formulário não abre com um valor inventado, o
  /// portão abre também o ecrã original com o mesmo valor e só conta "não abre" se o original
  /// abrir (ver [_openForms]).
  bool invented = false;

  /// O Provider de [type] que o teste monta à volta do formulário quando a app não está lá para
  /// o dar: `ChangeNotifierProvider<X>(create: (_) => X(…))` (ou `Provider<X>`), com um X feito
  /// de valores de exemplo. Null se o projeto não usa o pacote provider ou se o X não é uma
  /// classe que o teste saiba criar (um serviço com repositórios, uma classe abstrata).
  String? providerFor(String type, Set<String> imports) {
    if (!packages.contains('provider')) return null;
    final data = models[type];
    if (data == null) return null;
    final own = <String>{};
    final value = _construct(data, own, 0);
    if (value == null) return null;
    final prefix = value.split('.').first;
    imports
      ..addAll(own)
      ..add("import 'package:provider/provider.dart' as prov;");
    return 'prov.${data.notifier ? 'ChangeNotifierProvider' : 'Provider'}<$prefix.$type>(create: (_) => $value)';
  }

  /// Os Providers que o teste monta à volta de cada formulário, no lugar da app: um por tipo
  /// que os ecrãs leem e que o teste sabe criar ([providerFor]). São preguiçosos (o modelo só é
  /// criado se o formulário o ler), por isso vão todos para todos os formulários. O que a app
  /// monta com mais do que valores de exemplo (um serviço com repositórios, uma lista
  /// obrigatória) fica de fora, e o formulário continua "não testável".
  List<String> providers(Set<String> imports) => [
    for (final type in provided.toList()..sort()) ?providerFor(type, imports),
  ];
}

/// Valores de exemplo para parâmetros de tipos do Flutter (não os do projeto): os enums mais
/// usados em parâmetros de widgets e as classes de estilo e de medida com um valor neutro.
const _flutterExamples = {
  'Axis': 'Axis.horizontal',
  'TextAlign': 'TextAlign.start',
  'TextDirection': 'TextDirection.ltr',
  'TextOverflow': 'TextOverflow.ellipsis',
  'MainAxisAlignment': 'MainAxisAlignment.start',
  'CrossAxisAlignment': 'CrossAxisAlignment.center',
  'MainAxisSize': 'MainAxisSize.max',
  'VerticalDirection': 'VerticalDirection.down',
  'WrapAlignment': 'WrapAlignment.start',
  'BoxFit': 'BoxFit.cover',
  'Clip': 'Clip.none',
  'StackFit': 'StackFit.loose',
  'Brightness': 'Brightness.light',
  'Orientation': 'Orientation.portrait',
  'TargetPlatform': 'TargetPlatform.android',
  'ThemeMode': 'ThemeMode.system',
  'FontWeight': 'FontWeight.normal',
  'Curve': 'Curves.linear',
  'TextInputType': 'TextInputType.text',
  'TextStyle': 'const TextStyle()',
  'ColorScheme': 'const ColorScheme.light()',
  'ThemeData': 'ThemeData()',
  'Size': 'const Size(100, 100)',
  'Offset': 'Offset.zero',
  'Rect': 'Rect.zero',
  'Radius': 'Radius.zero',
  'Alignment': 'Alignment.center',
  'AlignmentGeometry': 'Alignment.center',
  'BorderRadius': 'BorderRadius.zero',
  'BorderRadiusGeometry': 'BorderRadius.zero',
  'BorderSide': 'BorderSide.none',
  'BoxConstraints': 'const BoxConstraints()',
  'BoxDecoration': 'const BoxDecoration()',
  'Decoration': 'const BoxDecoration()',
  'TimeOfDay': 'const TimeOfDay(hour: 9, minute: 0)',
  'Locale': "const Locale('pt')",
  'Uri': "Uri.parse('https://example.com')",
  // (o TestVSync é do flutter_test, que o teste de abertura já importa)
  'AnimationController': 'AnimationController(vsync: const TestVSync(), duration: const Duration(milliseconds: 300))',
  // (uma animação parada no fim: o ecrã desenha-se como depois de animar)
  'Animation<double>': 'const AlwaysStoppedAnimation(1.0)',
  'CurvedAnimation': 'CurvedAnimation(parent: const AlwaysStoppedAnimation(1.0), curve: Curves.linear)',
  'PreferredSizeWidget': 'const PreferredSize(preferredSize: Size.fromHeight(56), child: SizedBox())',
};

/// Uma classe de dados do projeto que o teste de abertura sabe construir para dar valor a um
/// parâmetro (`Demo(name: …, route: …, builder: …)`): pública, sem `extends` nem `with`, com
/// um construtor sem nome `const` ou de corpo vazio (só guarda o que recebe: construí-la não
/// faz nada). Serviços, view models e repositórios ficam de fora: esses só a app os monta.
///
/// Com [model] é um modelo que a app dá pelo Provider e que o teste também sabe criar: a mesma
/// regra, mas pode ser um ChangeNotifier (`extends`/`with ChangeNotifier`, [notifier]) e pode
/// não declarar construtor nenhum (`Favorites()`). Só serve para montar o Provider em falta.
class _DataClass {
  _DataClass(this.name, this.import, this.required, {this.model = false, this.notifier = false, this.invented = false});

  final String name, import;

  /// Os parâmetros obrigatórios do construtor: o tipo e, nos que têm nome, o nome.
  final List<({String type, String? name})> required;
  final bool model, notifier;

  /// O construtor não se limita a guardar o que recebe: tem uma lista de inicialização (contas
  /// e `assert`) ou é o `const factory X(…) = _X;` do freezed. Um valor de exemplo pode não lhe
  /// servir: o que se constrói com ela conta como valor inventado.
  final bool invented;

  static List<_DataClass> inFile(String source, String import) {
    final out = <_DataClass>[];
    for (final c in parseString(content: source, throwIfDiagnostics: false).unit.declarations) {
      if (c is! ClassDeclaration) continue;
      final name = c.namePart.typeName.lexeme;
      final header = c.toSource().split('{').first;
      // (genérica é `class X<T>`; `class X implements Comparable<X>` não é)
      if (name.startsWith('_') || RegExp('\\bclass\\s+$name\\s*<').hasMatch(header)) continue;
      // `class X extends ChangeNotifier`, `class X with ChangeNotifier`: um modelo do Provider.
      // (uma classe abstrata não: `abstract class AuthRepository extends ChangeNotifier` só a app a monta)
      final notifier =
          !RegExp(r'\b(abstract|sealed|mixin|interface)\b').hasMatch(header) &&
          RegExp(r'\bclass \w+ (extends|with) ChangeNotifier\s*$').hasMatch(header.trim());
      // O freezed: `abstract class X with _$X { const factory X({…}) = _X; }`. O construtor
      // sem nome é a fábrica, e o que ela cria vem do ficheiro gerado.
      final freezed = RegExp('\\bwith _\\\$$name\\s*\$').hasMatch(header.trim());
      if (!notifier && !freezed && RegExp(r'\b(abstract|sealed|mixin|interface|extends|with)\b').hasMatch(header)) {
        continue;
      }
      final ctors = c.body.members.whereType<ConstructorDeclaration>().toList();
      if (ctors.isEmpty) {
        // Sem construtor declarado: constrói-se sem argumentos. (Só como modelo do Provider.)
        out.add(_DataClass(name, import, const [], model: true, notifier: notifier));
        continue;
      }
      final ctor = ctors.where((x) => x.name == null).firstOrNull;
      final code = ctor?.toSource().trim() ?? '';
      if (ctor == null || !code.endsWith(';')) continue;
      final factory = ctor.factoryKeyword != null;
      if (factory != freezed || (factory && ctor.redirectedConstructor == null)) continue;
      // Uma lista de inicialização só com contas e verificações (`: total = a + b,
      // assert(a > 0)`): constrói-se, mas o valor de exemplo pode não passar.
      if (ctor.initializers.any((i) => i is! ConstructorFieldInitializer && i is! AssertInitializer)) continue;
      final invented = freezed || ctor.initializers.isNotEmpty;
      final fields = {
        for (final f in c.body.members.whereType<FieldDeclaration>())
          if (f.fields.type != null)
            for (final v in f.fields.variables) v.name.lexeme: f.fields.type!.toSource(),
      };
      final required = <({String type, String? name})>[];
      var ok = true;
      for (final fp in ctor.parameters.parameters) {
        if (fp.isOptionalPositional || (fp.isNamed && !fp.isRequiredNamed)) continue;
        // `required this.name`, `this.name`, `String name`: o tipo vem do campo ou do parâmetro.
        var text = fp.toSource().split('=').first.trim();
        text = text.replaceFirst(RegExp(r'^(required |final |covariant )+'), '');
        String? type, prm;
        if (text.startsWith('this.')) {
          prm = text.substring(5);
          type = fields[prm];
          // (um parâmetro com nome privado, `{required this._key}`: quem chama escreve `key:`)
          if (fp.isNamed && prm.startsWith('_')) prm = prm.substring(1);
        } else if (!text.startsWith('super.') && text.contains(' ') && !text.contains('(')) {
          final i = text.lastIndexOf(' ');
          type = text.substring(0, i).trim();
          prm = text.substring(i + 1);
        }
        if (type == null || prm == null) {
          ok = false;
          break;
        }
        required.add((type: type, name: fp.isNamed ? prm : null));
      }
      if (ok) {
        out.add(_DataClass(name, import, required, model: notifier, notifier: notifier, invented: invented));
      }
    }
    return out;
  }
}

/// O motivo de um teste de comportamento que falha, numa linha: o que o expect esperava e o que
/// teve (e o `reason`), e a linha do teste. [printed] é o que o teste escreveu (o bloco
/// "EXCEPTION CAUGHT BY FLUTTER TEST FRAMEWORK"); [error] o erro do evento.
String _behaviourReason(String? printed, String error) {
  final lines = (printed ?? '').split('\n');
  final i = lines.indexWhere((l) => l.contains('was thrown running a test:'));
  if (i < 0) return _firstLine(error);
  final why = lines
      .skip(i + 1)
      .takeWhile((l) => !l.startsWith('When the exception was thrown'))
      .map((l) => l.trim().replaceAll(RegExp(r'\s+'), ' '))
      .where((l) => l.isNotEmpty)
      .join('; ');
  final at = RegExp(r'_test\.dart:(\d+):\d+\)').firstMatch(printed!)?[1];
  return _cut('$why${at == null ? '' : ' (linha $at)'}');
}

String _firstLine(String error) {
  final lines = error.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty && !l.startsWith('═')).toList();
  // "The following assertion was thrown…:" é o cabeçalho; o motivo vem a seguir.
  final own = lines.where((l) => l.startsWith('exceção ao abrir: ')).firstOrNull;
  if (own != null) return _cut(own.substring('exceção ao abrir: '.length));
  final i = lines.indexWhere((l) => l.startsWith('The following'));
  // O cabeçalho traz o estado inteiro do widget: fica só "ao construir X:" e a linha do motivo.
  final head = i < 0 ? null : RegExp(r'thrown (\w+(?: \w+)?) (\w+)').firstMatch(lines[i]);
  // O cabeçalho pode ocupar várias linhas e acaba em ":"; o motivo é a linha a seguir.
  var j = i;
  while (j >= 0 && j < lines.length - 1 && !lines[j].endsWith(':')) {
    j++;
  }
  final pick = i >= 0 && j + 1 < lines.length
      ? '${head == null ? lines[i] : '${head[1]} ${head[2]}:'} ${lines[j + 1]}'
      : (lines.isEmpty ? '' : lines.first);
  return _cut(pick);
}

String _cut(String s) => s.length > 220 ? '${s.substring(0, 220)}…' : s;

// ---------------------------------------------------------------- medir

List<Map<String, Object?>> _screens(Map<String, Object?> r) =>
    (r['ecras'] as List? ?? const []).cast<Map<String, Object?>>();

/// As unidades (lib/forms/x.dart ou x.g.dart) com erros do analisador.
Set<String> _unitsWithErrors(Map<String, Object?> r) => {
  for (final d in (r['diagnosticos'] as List? ?? const []).cast<Map<String, Object?>>())
    if (d['sev'] == 'ERROR' && '${d['ficheiro']}'.startsWith('lib/forms/'))
      p.basename('${d['ficheiro']}').replaceAll(RegExp(r'(\.g)?\.dart$'), ''),
};

/// As unidades que não compilam: as com erros do analisador e as que a gravação não chegou a
/// escrever (`porGravar` do banco; sem ficheiro não há erros, e antes contavam como «compilam»).
Set<String> _unitsNotCompiling(Map<String, Object?> r) => {
  ..._unitsWithErrors(r),
  ...(r['porGravar'] as List? ?? const []).cast<String>(),
};

/// Os formulários dos ecrãs que não compilam (ver [_unitsNotCompiling]), por ordem.
List<String> notCompilingForms(Map<String, Object?> r) {
  final broken = _unitsNotCompiling(r);
  return [
    for (final s in _screens(r))
      if (broken.contains(s['unidade'])) s['form']! as String,
  ]..sort();
}

/// O que fecha o portão de [slug] mesmo sem linha de base (DECISÃO do Líder, 09/12): formulários
/// por gravar ([m] `porGravar`) e exceções fora da conversão de um ficheiro ([d] `excecoes` com o
/// «ficheiro» entre parênteses, como `(saveProject)` ou `(cobertura com interior)`).
List<String> phaseFailures(String slug, Map<String, Object?> m, Map<String, Object?> d) {
  final unsaved = (m['porGravar'] as List? ?? const []).cast<String>();
  return [
    if (unsaved.isNotEmpty) '$slug: ${banco.unsavedNote(unsaved)}',
    for (final x in (d['excecoes'] as List? ?? const []).cast<String>())
      if (x.startsWith('(')) '$slug: exceção fora da conversão: $x',
  ];
}

/// Os números de um projeto (o que vai para a base) e o detalhe (o que se mostra quando piora).
(Map<String, Object?>, Map<String, Object?>) _measure(
  Map<String, Object?> r,
  Map<String, String?> opened,
  bool open, {
  ({int total, Map<String, String> failed})? behaviour,
}) {
  final failed = r['falhaGeral'] != null || r['diagnosticos'] == null;
  if (failed) {
    return (
      {'falhou': true, 'tiposResolvidos': ?r['tiposResolvidos']},
      {'motivo': r['falhaGeral'] ?? r['pubGetErro'] ?? 'pub get falhou'},
    );
  }
  final screens = _screens(r);
  final diags = (r['diagnosticos']! as List).cast<Map<String, Object?>>();
  final gen = diags.where((d) => d['gerado'] == true).toList();
  var conv = 0, hostNodes = 0, dyn = 0, review = 0, structured = 0, opaque = 0;
  for (final s in screens) {
    conv += s['convertidos']! as int;
    hostNodes += s['nosEmHosts']! as int;
    dyn += (s['dynamic'] as int?) ?? 0;
    review += (s['todos'] as List? ?? const []).length;
    structured += (s['hostsEstruturados'] as int?) ?? 0;
    opaque += (s['hostsOpacos'] as int?) ?? 0;
  }
  final notCompiling = notCompilingForms(r);
  final forms = screens.where((s) => s['tipo'] == 'TForm').length;
  final notOpening = {
    for (final e in opened.entries)
      if (e.value != null && !e.value!.startsWith(_notTestable)) e.key: e.value!,
  };
  final untestable = {
    for (final e in opened.entries)
      if (e.value != null && e.value!.startsWith(_notTestable)) e.key: e.value!.substring(_notTestable.length),
  };
  final errors = gen.where((d) => d['sev'] == 'ERROR').toList();
  return (
    {
      'falhou': false,
      'tiposResolvidos': ?r['tiposResolvidos'],
      'ecras': screens.length,
      'compilam': screens.length - notCompiling.length,
      'formularios': forms,
      if (open) 'abrem': forms - notOpening.length - untestable.length,
      if (open) 'falhamAbrir': notOpening.length,
      if (open) 'naoTestavel': untestable.length,
      // Os que abrem com os dados de desenho: sempre à parte dos que abrem sozinhos, nunca somados
      // (m4-importador-1-1-20).
      if (open) 'abremComDados': ((r['dadosDesenho'] as Map?)?['abrem'] as List?)?.length ?? 0,
      if (open) 'falhamComDados': ((r['dadosDesenho'] as Map?)?['falham'] as Map?)?.length ?? 0,
      if (behaviour != null) 'comportamento': behaviour.total,
      if (behaviour != null) 'comportamentoFalham': behaviour.failed.length,
      'erros': errors.length,
      'avisos': gen.where((d) => d['sev'] == 'WARNING').length,
      'dynamic': dyn,
      'convertidos': conv,
      'nosEmHosts': hostNodes,
      'cobertura': _pct(conv, hostNodes),
      // (só informação: a cobertura publicada continua a ser só a nativa; m4-importador-1-1-18)
      'hostsEstruturados': structured,
      'hostsOpacos': opaque,
      'aRever': review,
      'excecoes': (r['excecoes'] as List? ?? const []).length,
      'naoCompilam': notCompiling,
      // (os formulários que a gravação não escreveu: fecham o portão, ver phaseFailures)
      'porGravar': (r['porGravar'] as List? ?? const []).cast<String>(),
      // Por ecrã, para o portão dizer onde piorou (só os que não são zero).
      'aReverPorEcra': {
        for (final s in screens)
          if ((s['todos'] as List? ?? const []).isNotEmpty) s['form']: (s['todos']! as List).length,
      },
      'dynamicPorEcra': {
        for (final s in screens)
          if (((s['dynamic'] as int?) ?? 0) > 0) s['form']: s['dynamic'],
      },
      if (open) 'naoAbrem': notOpening.keys.toList()..sort(),
      // Listados com o motivo: a meta é não crescerem.
      if (open) 'naoTestaveis': {for (final k in untestable.keys.toList()..sort()) k: untestable[k]},
      if (behaviour != null) 'comportamentoFalhas': behaviour.failed.keys.toList()..sort(),
    },
    {
      'naoAbrem': notOpening,
      'naoTestaveis': untestable,
      if (behaviour != null) 'comportamento': behaviour.failed,
      'erros': [for (final d in errors) '${d['ficheiro']}:${d['linha']} ${d['codigo']}: ${d['msg']}'],
      'avisos': [
        for (final d in gen.where((d) => d['sev'] == 'WARNING'))
          '${d['ficheiro']}:${d['linha']} ${d['codigo']}: ${d['msg']}',
      ],
      'excecoes': [
        for (final c in (r['excecoes'] as List? ?? const []).cast<Map<String, Object?>>())
          '${c['ficheiro']}: ${c['erro']}',
      ],
      'notas': {
        for (final s in screens)
          if ((s['todos'] as List? ?? const []).isNotEmpty) s['form']: s['todos'],
      },
    },
  );
}

/// Percentagem com uma casa decimal.
double _pct(int conv, int hostNodes) => conv + hostNodes == 0 ? 0 : (conv * 1000 / (conv + hostNodes)).round() / 10;

Map<String, Object?> _total(List<Map<String, Object?>> ms) {
  final t = <String, Object?>{'falhou': false};
  for (final k in [..._lowerIsBetter, ..._higherIsBetter, 'convertidos', 'nosEmHosts']) {
    t[k] = ms.fold<int>(0, (a, m) => a + ((m[k] as int?) ?? 0));
  }
  t['falharam'] = ms.where((m) => m['falhou'] == true).length;
  t['cobertura'] = _pct(t['convertidos']! as int, t['nosEmHosts']! as int);
  return t;
}

// ---------------------------------------------------------------- comparar

Map<String, Map<String, Object?>> _readBase(File f) {
  if (!f.existsSync()) return {};
  final j = jsonDecode(f.readAsStringSync()) as Map<String, Object?>;
  return {
    for (final e in (j['projetos'] as Map? ?? const {}).entries)
      e.key as String: (e.value as Map).cast<String, Object?>(),
  };
}

/// As exceções conhecidas da base ([_knownKey]): por `<projeto>/<formulário>`, o motivo, a
/// decisão, a prova e onde ficou registado.
Map<String, Map<String, Object?>> _readKnown(File f) {
  if (!f.existsSync()) return {};
  final j = jsonDecode(f.readAsStringSync()) as Map<String, Object?>;
  return {
    for (final e in (j[_knownKey] as Map? ?? const {}).entries)
      e.key as String: (e.value as Map).cast<String, Object?>(),
  };
}

void _compare(
  String slug,
  Map<String, Object?> base,
  Map<String, Object?> now,
  Map<String, Object?> detail,
  bool open,
  List<String> worse,
  List<String> better, {
  bool totalOnly = false,
}) {
  final where = slug;
  if (totalOnly) {
    final fb = (base['falharam'] as int?) ?? 0, fn = (now['falharam'] as int?) ?? 0;
    if (fn > fb) worse.add('$where: projetos que falham antes de importar: $fb → $fn');
    if (fn < fb) better.add('$where: projetos que falham antes de importar: $fb → $fn');
  } else if (base['falhou'] == true || now['falhou'] == true) {
    if (base['falhou'] != true) {
      worse.add('$where: o projeto deixou de se importar/analisar (${detail['motivo']})');
    } else if (now['falhou'] != true) {
      better.add('$where: o projeto passou a importar-se (falhava na base)');
    }
    return;
  }
  List<String> gone(String key) {
    Iterable<String> names(Object? v) => v is Map ? v.keys.cast<String>() : ((v as List?) ?? const []).cast<String>();
    final b = names(base[key]).toSet();
    return [
      for (final x in names(now[key]))
        if (!b.contains(x)) x,
    ];
  }

  /// Os ecrãs em que a contagem [k] subiu, com as notas do importador nos "a rever".
  List<String> grown(String k) {
    final b = (base['${k}PorEcra'] as Map?) ?? const {}, n = (now['${k}PorEcra'] as Map?) ?? const {};
    return [
      for (final e in n.entries)
        if ((e.value as int) > ((b[e.key] as int?) ?? 0)) ...[
          '${e.key}: ${b[e.key] ?? 0} → ${e.value}',
          if (k == 'aRever')
            for (final t in (((detail['notas'] as Map?)?[e.key] as List?) ?? const []).take(5)) '    · ${_cut('$t')}',
        ],
    ];
  }

  for (final k in [..._lowerIsBetter, ..._higherIsBetter, 'cobertura']) {
    if (!open && const {'abrem', 'formularios', 'falhamAbrir', 'naoTestavel'}.contains(k)) continue;
    final n = now[k] as num?;
    final b = (base[k] as num?) ?? (n != null && _zeroIfMissing.contains(k) ? 0 : null);
    if (b == null || n == null || b == n) continue;
    final lower = _lowerIsBetter.contains(k);
    final isWorse = lower ? n > b : n < b;
    var msg = '$where: ${_labels[k]}: $b → $n';
    if (isWorse && !totalOnly) {
      final extra = switch (k) {
        'compilam' => gone('naoCompilam').map((f) => 'deixou de compilar: $f'),
        'falhamAbrir' => gone('naoAbrem').map((f) => 'deixou de abrir: $f — ${(detail['naoAbrem'] as Map?)?[f] ?? ''}'),
        'naoTestavel' => gone(
          'naoTestaveis',
        ).map((f) => 'passou a não testável: $f — ${(detail['naoTestaveis'] as Map?)?[f] ?? ''}'),
        'comportamentoFalham' => gone(
          'comportamentoFalhas',
        ).map((f) => 'passou a falhar: $f — ${(detail['comportamento'] as Map?)?[f] ?? ''}'),
        'erros' => ((detail['erros'] as List?) ?? const []).take(6).cast<String>(),
        'avisos' => ((detail['avisos'] as List?) ?? const []).take(6).cast<String>(),
        'excecoes' => ((detail['excecoes'] as List?) ?? const []).take(6).cast<String>(),
        'dynamic' || 'aRever' => grown(k),
        _ => const <String>[],
      };
      for (final x in extra) {
        msg += '\n      $x';
      }
    }
    (isWorse ? worse : better).add(msg);
  }
  // O mesmo número com ecrãs diferentes também é uma regressão (um passou, outro partiu).
  if (!totalOnly) {
    for (final (key, metric, label) in [
      ('naoCompilam', 'compilam', 'deixou de compilar'),
      if (open) ('naoAbrem', 'falhamAbrir', 'deixou de abrir'),
      if (open) ('naoTestaveis', 'naoTestavel', 'passou a não testável'),
      if (open) ('comportamentoFalhas', 'comportamentoFalham', 'teste de comportamento passou a falhar'),
    ]) {
      if ((base[metric] ?? (_zeroIfMissing.contains(metric) ? 0 : null)) != now[metric]) continue; // já dito acima
      for (final f in gone(key)) {
        final dk = key == 'comportamentoFalhas' ? 'comportamento' : key;
        final why = key == 'naoCompilam' ? '' : ' — ${(detail[dk] as Map?)?[f] ?? ''}';
        worse.add('$where: $label: $f$why');
      }
    }
  }
}

String _row(String name, List<String> cells) => '  ${name.padRight(34)}${cells.map((c) => c.padLeft(11)).join()}';

String _fmt(Duration d) => '${d.inMinutes} min ${d.inSeconds % 60} s';

/// Para os testes: o valor de exemplo que o portão dá a um parâmetro do tipo [type] no projeto da
/// pasta [dir] (pacote [package]), ou null se não sabe; e os imports de que precisa.
({String? value, Set<String> imports}) exampleValue(String dir, String package, String type) {
  final imports = <String>{};
  return (value: _ProjectContext.scan(dir, package).exampleFor(type, imports), imports: imports);
}

// ---- Dados de desenho (m4-importador-1-1-20) ----

/// O que o portão sabe dos dados de desenho de uma cópia: o estado da decisão de correr, as fugas e,
/// com o estado confiado, o que o dados.dart da cópia tem.
typedef _Design = ({DesignRunState state, List<String> leaks, DesignData? data, String? hash});

/// Escreve na cópia em [dest] o rascunho do dartrad_design/dados.dart (só se a cópia ainda não o
/// tiver: o do projeto fica como está), com uma amostra neutra por parâmetro dos formulários que o
/// exampleFor não sabe abrir e um TODO para o resto, e decide se o dados.dart pode correr. A
/// confiança do portão fica na pasta de saída, fora da cópia.
_Design _prepareDesign(String dest, String src, List<Map<String, Object?>> forms, _ProjectContext ctx) {
  final params = <String, List<FormParam>>{};
  for (final s in forms) {
    final ps = [
      for (final prm in (s['parametros'] as List? ?? const []).cast<Map>())
        (name: '${prm['nome']}', type: '${prm['tipo']}'),
    ];
    if (ps.any((x) => ctx.exampleFor(x.type, <String>{}) == null)) params['${s['form']}'] = ps;
  }
  ctx.invented = false;
  String? example(String type, Set<String> uris) {
    final own = <String>{};
    final v = ctx.exampleFor(type, own);
    for (final line in own) {
      // (só imports de pacote, sem prefixo: o rascunho escreve-os ele, um por linha)
      final m = RegExp(r"^import '(package:[^']+)';$").firstMatch(line.trim());
      if (m == null) return null;
      uris.add(m[1]!);
    }
    return v;
  }

  final store = designGateStore(dest);
  writeDraftTrusted(copyDir: dest, draft: designDataDraft(params: params, example: example), store: store);
  final check = designRunCheck(copyDir: dest, sourceDir: src, store: store);
  final data = check.state == DesignRunState.confiado ? readDesignData(dest) : null;
  // (o hash com que ficou confiado: o _runDesign volta a calculá-lo antes de correr)
  final hash = check.state == DesignRunState.confiado ? designTrustHash(dest) : null;
  return (state: check.state, leaks: check.leaks, data: data, hash: hash);
}

/// Escreve em [dir] o teste que abre o formulário [form] (da unidade [unit]) com as amostras do
/// dados.dart e o envolver à volta da app, se ele tiver amostra de todos os parâmetros. Os valores
/// vão por dynamic: o teste não precisa dos tipos da app. Devolve se escreveu.
bool _writeDesignTest(Directory dir, String pkg, String uiImports, String unit, String form, Map<String, Object?> s, _Design design) {
  final data = design.data;
  if (design.state != DesignRunState.confiado || data == null || data.problems.isNotEmpty || !data.hasEnvolver) return false;
  // (o pacote e a unidade vão para um import do teste gerado: só nomes Dart, sem $ nem aspas)
  final name = RegExp(r'^[a-z_][a-z0-9_]*$');
  if (!name.hasMatch(pkg) || !name.hasMatch(unit)) return false;
  final setters = <String>[];
  for (final prm in (s['parametros'] as List? ?? const []).cast<Map>()) {
    final key = data.sampleFor(form, (name: '${prm['nome']}', type: '${prm['tipo']}'));
    if (key == null) return false;
    setters.add("    f.${prm['nome']} = dados.amostras[${_designQuote(key)}]!();");
  }
  final settle = data.hasAssentar ? '    await dados.assentar(tester);\n' : '';
  File(p.join(dir.path, '${unit}_test.dart'))
    ..createSync(recursive: true)
    ..writeAsStringSync('''
// Gerado pelo portão do DartRAD (tool/portao.dart): abre o formulário com os dados de desenho.
$uiImports
import 'package:flutter_test/flutter_test.dart';
import 'package:$pkg/forms/$unit.dart';

import '../../$designDataFile' as dados;

void main() {
  testWidgets(${_designQuote('abre $form com dados de desenho')}, (tester) async {
    final form = T$form();
    final dynamic f = form;
${setters.join('\n')}
    await tester.pumpWidget(dados.envolver(MaterialApp(home: Material(child: form.widget()))));
    await tester.pump(const Duration(milliseconds: 200));
$settle    final e = tester.takeException();
    if (e != null) fail('exceção ao abrir: \$e');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });
}
''');
  return true;
}

/// O texto Dart entre plicas de uma chave das amostras (as chaves são nomes: sem escapes).
String _designQuote(String s) => "'${s.replaceAll(r'\', r'\\').replaceAll("'", r"\'").replaceAll(r'$', r'\$')}'";

/// Corre os testes de [units] (unidade → formulário) com os dados de desenho, à parte dos de
/// abertura: pelo runDesignTool (sem shell, ambiente limpo, Job Object, tempo limite), e só com o
/// estado confiado. Guarda em r['dadosDesenho'] o estado, os que abrem, os que falham e as fugas.
Future<void> _runDesign(String dest, Map<String, Object?> r, _Design design, Map<String, String> units) async {
  final out = <String, Object?>{'estado': design.state.name, 'abrem': <String>[], 'falham': <String, String>{}};
  if (design.leaks.isNotEmpty) out['fugas'] = [for (final l in design.leaks) p.relative(l, from: dest)];
  r['dadosDesenho'] = out;
  if (design.state != DesignRunState.confiado || units.isEmpty) return;
  // (a confiança volta a ver-se mesmo antes de correr: se o dados.dart, o pubspec ou o lock da
  // cópia mudaram desde a decisão, não corre; a revisão da m4-importador-1-1-20)
  if (design.hash == null || designTrustHash(dest) != design.hash) {
    out['estado'] = 'naoCorreu';
    out['motivo'] = 'os dados de desenho mudaram depois de confiados';
    return;
  }
  final ProcessResult run;
  try {
    // (o mesmo tempo do teste de abertura: a primeira compilação desta pasta de testes é a frio)
    run = await runDesignTool(
      banco.flutterExe,
      dest,
      ['test', '--no-pub', '--reporter', 'json', '--timeout', '60s', 'test/portao_dados'],
      Duration(minutes: 4, seconds: 20 * units.length),
    );
  } on ProcessException catch (e) {
    out['estado'] = 'naoCorreu';
    out['motivo'] = 'o flutter não arrancou: ${e.message}';
    return;
  }
  File(p.join(dest, '_abrir_dados.jsonl')).writeAsStringSync('${run.stdout}\n${run.stderr}');
  final suiteUnit = <int, String>{}, testSuite = <int, int>{};
  final ok = <String>{}, failed = <String, String>{};
  for (final line in const LineSplitter().convert(run.stdout as String)) {
    if (!line.startsWith('{')) continue;
    final Map<String, Object?> ev;
    try {
      ev = jsonDecode(line) as Map<String, Object?>;
    } on FormatException {
      continue;
    }
    switch (ev['type']) {
      case 'suite':
        final file = p.basename('${(ev['suite']! as Map)['path']}'.replaceAll(r'\', '/'));
        if (file.endsWith('_test.dart')) suiteUnit[(ev['suite']! as Map)['id'] as int] = file.substring(0, file.length - 10);
      case 'testStart':
        final t = ev['test']! as Map;
        testSuite[t['id'] as int] = t['suiteID'] as int;
      case 'testDone' when ev['hidden'] != true:
        final unit = suiteUnit[testSuite[ev['testID']]];
        if (unit == null) continue;
        if (ev['result'] == 'success') {
          ok.add(unit);
        } else {
          failed.putIfAbsent(unit, () => 'não abre com os dados de desenho');
        }
    }
  }
  designOutcome(out, units, ok: ok, failed: failed, exitCode: run.exitCode);
}
