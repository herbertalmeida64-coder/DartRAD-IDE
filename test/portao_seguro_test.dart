// O portão executa código de projetos de terceiros (o ACHADO da Segurança de 08/12/2026): os
// processos correm com um ambiente reduzido e sem shell, e a análise da cópia de medição não carrega
// os plugins do analisador que o projeto declara (a prova em reports/prova-plugin-analisador).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/banco_importacao.dart' show runTool;
import '../tool/exemplos_oficiais.dart' show exampleTrusted, exemplosOficiais, insideOfficialExample, isOfficialExampleDir, officialExecRefusal;
import '../tool/fidelidade.dart' show gateWithoutExecution;
import '../tool/portao_seguro.dart';

void main() {
  late Directory tmp;

  setUp(() => tmp = Directory.systemTemp.createTempSync('portao_seguro_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('fora do Windows, a árvore que o runTool mata sai do ps: os descendentes, os mais fundos primeiro', () {
    // (pid ppid, como o `ps -A -o pid= -o ppid=` escreve, com espaços à frente e linhas estragadas)
    const ps = '''
    1     0
  100     1
  200   100
  201   100
  300   200
  400     1
  lixo
  500   300
''';
    final tree = descendantPids(100, ps);
    expect(tree.toSet(), {200, 201, 300, 500});
    expect(tree.indexOf(500), lessThan(tree.indexOf(300)), reason: 'o neto antes do pai dele');
    expect(tree.indexOf(300), lessThan(tree.indexOf(200)));
    expect(descendantPids(400, ps), isEmpty);
    // (um ciclo na tabela, que o ps não devia dar, não prende)
    expect(descendantPids(7, '7 8\n8 7\n').toSet(), {8});
  });

  test('o corte da árvore: a raiz pára primeiro, repete até não aparecer ninguém novo, nunca o pid 1', () {
    // (um ps falso: a cada leitura nasce mais um neto, até ao terceiro)
    var reads = 0;
    String ps() {
      reads++;
      return [
        '100 1',
        '200 100',
        '1 0',
        '7 200', // (um pid que não é da árvore, mas que o ps falso põe debaixo dela)
        for (var k = 0; k < reads && k < 3; k++) '${300 + k} 200',
      ].join('\n');
    }

    final sent = <(int, ProcessSignal)>[];
    killPosixTree(100, readPs: ps, signal: (pid, s) => sent.add((pid, s)));
    expect(sent.first, (100, ProcessSignal.sigstop), reason: 'a raiz primeiro: não cria mais filhos');
    final stopped = {for (final (pid, s) in sent) if (s == ProcessSignal.sigstop) pid};
    final killed = {for (final (pid, s) in sent) if (s == ProcessSignal.sigkill) pid};
    expect(killed, {200, 7, 300, 301, 302}, reason: 'até ao ponto fixo (3 leituras com netos novos)');
    expect(stopped.containsAll(killed), isTrue);
    expect(sent.where((x) => x.$1 <= 1), isEmpty);
  });

  test('o ambiente do portão passa as pastas de programas do Windows (os build hooks nativos do flutter test)', () {
    // (sem o %PROGRAMFILES(X86)%, o flutter test dos projetos com código nativo não corria: "environment
    // variable not found", 6 projetos a 0 no completo de 58b823e)
    final env = portaoEnvironment({
      'ProgramFiles': r'C:\Program Files',
      'ProgramFiles(x86)': r'C:\Program Files (x86)',
      'ProgramData': r'C:\ProgramData',
      'ProgramFilesX': 'não é este nome',
    });
    expect(env['PROGRAMFILES'], r'C:\Program Files');
    expect(env['PROGRAMFILES(X86)'], r'C:\Program Files (x86)');
    expect(env['PROGRAMDATA'], r'C:\ProgramData');
    expect(env.keys, isNot(contains('PROGRAMFILESX')), reason: 'só os nomes exatos');
    // (a lista inteira, fixa: uma variável nova passa pela Segurança)
    expect(portaoEnvKeys, {
      'PATH', 'PATHEXT', 'SYSTEMROOT', 'SYSTEMDRIVE', 'WINDIR', 'COMSPEC', 'TEMP', 'TMP', 'TMPDIR',
      'USERPROFILE', 'HOME', 'LOCALAPPDATA', 'APPDATA', 'PUB_CACHE', 'PUB_HOSTED_URL', 'FLUTTER_ROOT',
      'FLUTTER_STORAGE_BASE_URL', 'FLUTTER_GIT_URL', 'PROGRAMFILES', 'PROGRAMFILES(X86)', 'PROGRAMDATA',
    });
  });

  test('o ambiente do portão: só o que o Flutter e o sistema precisam, nunca um segredo', () {
    final env = portaoEnvironment({
      'Path': r'C:\Windows;.;;relativo\bin;C:\flutter\bin',
      'SystemRoot': r'C:\Windows',
      'TEMP': r'C:\t',
      'USERPROFILE': r'C:\Users\x',
      'PUB_CACHE': r'C:\pub',
      'FLUTTER_ROOT': r'C:\flutter',
      'PUB_HOSTED_URL': 'https://eu:segredo@pub.exemplo',
      'FLUTTER_STORAGE_BASE_URL': 'https://storage.flutter-io.cn',
      'DARTRAD_SEGREDO': 'não pode passar',
      'GITHUB_TOKEN': 'nem este',
    });
    expect(env.keys, isNot(contains('DARTRAD_SEGREDO')));
    expect(env.keys, isNot(contains('GITHUB_TOKEN')));
    expect(env.keys, isNot(contains('PUB_HOSTED_URL')), reason: 'um endereço com credenciais não passa');
    expect(env['FLUTTER_STORAGE_BASE_URL'], 'https://storage.flutter-io.cn');
    if (Platform.isWindows) expect(env['PATH'], r'C:\Windows;C:\flutter\bin', reason: 'só as entradas absolutas');
    expect(env['FLUTTER_ROOT'], r'C:\flutter');
    expect(env['NoDefaultCurrentDirectoryInExePath'], '1', reason: 'o cmd não vai buscar executáveis à pasta da cópia');
  });

  test('uma variável secreta falsa no ambiente do portão não chega ao processo filho', () async {
    if (!Platform.isWindows) {
      markTestSkipped('só no Windows (o cmd)');
      return;
    }
    final cmd = p.join(Platform.environment['SystemRoot'] ?? r'C:\Windows', 'System32', 'cmd.exe');
    final run = await runTool(
      cmd,
      ['/c', 'set'],
      tmp.path,
      const Duration(seconds: 30),
      environmentFrom: {...Platform.environment, 'DARTRAD_SEGREDO_FALSO': 'nunca-aqui'},
    );
    expect(run.exitCode, 0);
    expect('${run.stdout}', isNot(contains('nunca-aqui')));
    expect('${run.stdout}'.toUpperCase(), contains('PATH='));
  });

  test('um .bat com um caminho que o cmd interpretaria é recusado; com um caminho limpo arranca', () async {
    for (final mau in ['a&calc', 'a%PATH%', 'a^b', 'a(b)']) {
      final pasta = Directory(p.join(tmp.path, mau))..createSync();
      final run = await runTool(r'C:\flutter\bin\flutter.bat', ['--version'], pasta.path, const Duration(seconds: 5));
      expect(run.exitCode, 2, reason: mau);
      expect('${run.stderr}', contains('recusado'), reason: mau);
    }
    final recusado = await runTool(r'C:\x\dart.bat', ['a"b'], tmp.path, const Duration(seconds: 5));
    expect(recusado.exitCode, 2, reason: 'aspas num argumento');
    final dart = _dartExe();
    final run = await runTool(dart, ['--version'], tmp.path, const Duration(minutes: 2));
    expect(run.exitCode, 0, reason: 'o dart.bat arranca sem shell e com o ambiente reduzido: ${run.stderr}');
  });

  group('os plugins saem dos analysis_options, em todas as formas do YAML', () {
    final formas = <String, String>{
      'em bloco, o antigo e o novo': 'analyzer:\n  plugins:\n    - mau\n  exclude:\n    - build/**\nplugins:\n  mau2:\n    path: mau2\n',
      'em fluxo': 'analyzer: {plugins: [mau], exclude: [build/**]}\n',
      'tudo em fluxo': '{analyzer: {plugins: [mau]}}\n',
      'chaves entre aspas': '"analyzer":\n  "plugins":\n    - mau\n',
      'documento indentado': '  analyzer:\n    plugins:\n      - mau\n',
      'quebras de linha \\r': 'analyzer:\r  plugins:\r    - mau\r',
      'âncora e alias': 'x: &a {plugins: [mau]}\nanalyzer: *a\n',
      'lista ao nível da chave': 'analyzer:\n  plugins:\n  - mau\n',
    };
    for (final MapEntry(key: nome, value: yaml) in formas.entries) {
      test(nome, () {
        final limpo = sanitizeAnalysisOptions(yaml);
        expect(limpo == null || !limpo.contains('plugins'), isTrue, reason: '$limpo');
        expect(limpo == null || !limpo.contains('mau'), isTrue, reason: '$limpo');
      });
    }

    test('o resto fica, e os includes oficiais também', () {
      final limpo = sanitizeAnalysisOptions(
        'include: package:flutter_lints/flutter.yaml\nanalyzer:\n  plugins: [mau]\n  errors:\n    todo: ignore\nlinter:\n  rules:\n    - avoid_print\n',
      )!;
      expect(limpo, contains('package:flutter_lints/flutter.yaml'));
      expect(limpo, contains('"todo": "ignore"'));
      expect(limpo, contains('avoid_print'));
      expect(limpo, isNot(contains('plugins')));
    });

    test('os includes de fora saem (relativos, de outros pacotes, em lista); o que não se lê apaga-se', () {
      final removidos = <String>[];
      final limpo = sanitizeAnalysisOptions('include: [base.yaml, package:mau/x.yaml, package:lints/recommended.yaml]\n', removed: removidos)!;
      expect(limpo, contains('package:lints/recommended.yaml'));
      expect(limpo, isNot(contains('base.yaml')));
      expect(limpo, isNot(contains('package:mau')));
      expect(removidos, hasLength(2));
      expect(sanitizeAnalysisOptions('analyzer: [\n'), isNull, reason: 'não se lê: apaga-se');
      expect(sanitizeAnalysisOptions('- só uma lista\n'), isNull, reason: 'não é um mapa: apaga-se');
    });
  });

  test('na cópia: todos os analysis_options (o nome em maiúsculas também), e um {} na raiz se não houver', () {
    final sub = Directory(p.join(tmp.path, 'lib', 'x'))..createSync(recursive: true);
    final maius = File(p.join(sub.path, 'Analysis_Options.yaml'))..writeAsStringSync('analyzer: {plugins: [mau]}\n');
    final partido = File(p.join(tmp.path, 'lib', 'analysis_options.yml'))..writeAsStringSync('analyzer: [\n');
    final notas = neutralizeAnalyzerPlugins(tmp.path);
    expect(maius.readAsStringSync(), isNot(contains('plugins')));
    expect(partido.existsSync(), isFalse);
    expect(File(p.join(tmp.path, 'analysis_options.yaml')).readAsStringSync(), '{}');
    expect(notas, hasLength(2));
  });

  for (final (nome, opcoes) in [
    ('em bloco', 'analyzer:\n  plugins:\n    - mau\n'),
    ('em fluxo', 'analyzer: {plugins: [mau]}\n'),
  ]) {
    test('a prova da Segurança ($nome): o plugin corre sem isto e não corre com isto', () async {
      final dart = _dartExe();
      final marcas = Directory(p.join(tmp.path, 'marcas'))..createSync();
      final projeto = _projetoAntigo(p.join(tmp.path, 'antigo'), marcas.path, opcoes);
      final marca = File(p.join(marcas.path, 'plugin_antigo.txt'));
      Future<bool> marcou() async {
        for (var i = 0; i < 15 && !marca.existsSync(); i++) {
          await Future<void>.delayed(const Duration(seconds: 1));
        }
        return marca.existsSync();
      }

      // (controlo: o teste só vale se, sem a neutralização, a marca aparecer; o caso pior é o
      // `dart analyze` na raiz do projeto, e o banco analisa `lib`)
      await runTool(dart, ['analyze'], projeto, const Duration(minutes: 2));
      expect(await marcou(), isTrue, reason: 'o controlo: o plugin falso tem de correr sem a neutralização');
      // (uma segunda marca, de um plugin atrasado da primeira corrida, ia para outro ficheiro)
      final antes = File(p.join(marcas.path, 'controlo.txt'));
      marca.renameSync(antes.path);

      expect(neutralizeAnalyzerPlugins(projeto), isNotEmpty, reason: 'a nota diz o que saiu');
      await runTool(dart, ['analyze'], projeto, const Duration(minutes: 2));
      await runTool(dart, ['analyze', '--format=machine', 'lib'], projeto, const Duration(minutes: 2));
      expect(await marcou(), isFalse, reason: 'zero marcas: o plugin não correu');
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  test('as ligações chamadas analysis_options apagam-se, e o {} da raiz não se escreve através delas', () {
    final alvo = File(p.join(tmp.path, 'fora', 'segredo.txt'))
      ..createSync(recursive: true)
      ..writeAsStringSync('não mexer');
    final copia = Directory(p.join(tmp.path, 'copia'))..createSync();
    final raiz = Link(p.join(copia.path, 'analysis_options.yaml'));
    final sub = Link(p.join(copia.path, 'lib', 'analysis_options.yaml'));
    Directory(p.join(copia.path, 'lib')).createSync();
    try {
      raiz.createSync(alvo.path);
      sub.createSync(alvo.path);
    } on FileSystemException catch (e) {
      // (o Windows sem o modo de programador não deixa criar ligações simbólicas)
      markTestSkipped('sem permissão para criar ligações simbólicas: ${e.message}');
      return;
    }
    final notas = neutralizeAnalyzerPlugins(copia.path);
    expect(sub.existsSync(), isFalse, reason: 'a ligação apaga-se');
    expect(FileSystemEntity.isLinkSync(raiz.path), isFalse, reason: 'na raiz fica um ficheiro próprio, não a ligação');
    expect(File(raiz.path).readAsStringSync(), '{}');
    expect(alvo.readAsStringSync(), 'não mexer', reason: 'o ficheiro de fora da cópia ficou intacto');
    expect(notas.where((n) => n.contains('ligação')), hasLength(2));
  });

  test('a execução (flutter test, build_runner) só nas pastas da lista de confiança; os corpora nunca', () {
    final lista = File(p.join(tmp.path, 'tool', 'banco', 'confianca_execucao.txt'))
      ..createSync(recursive: true)
      ..writeAsStringSync(
        '# comentário\n'
        r'C:\Apps\studio_vieira' '\n'
        r'C:\acervo\exemplos' '\n'
        'padroes\n'
        r'C:\Projetos\DartRAD Studio\biblioteca\corpora' '\n',
      );
    final confia = readExecutionTrust(lista.path);
    expect(trustedForExecution(r'C:\Apps\studio_vieira', confia), isTrue);
    expect(trustedForExecution(r'C:\acervo\exemplos\compass_app\app', confia), isTrue, reason: 'dentro de uma pasta de confiança');
    expect(trustedForExecution(p.join(tmp.path, 'tool', 'banco', 'padroes'), confia), isTrue, reason: 'relativa à lista');
    expect(trustedForExecution(r'C:\Apps\outra', confia), isFalse);
    expect(trustedForExecution(r'C:\Apps\studio_vieira_falso', confia), isFalse, reason: 'o mesmo prefixo não chega');
    expect(trustedForExecution(r'C:\Projetos\DartRAD Studio\biblioteca\corpora\finamp', confia), isFalse,
        reason: 'os corpora de terceiros nunca, nem que estejam na lista');
    expect(readExecutionTrust(p.join(tmp.path, 'nao_existe.txt')), isEmpty, reason: 'sem a lista, nada corre');
  });

  test('o portão e o fidelidade decidem a execução pela lista, no código', () {
    // (a decisão está no código, não só no procedimento: o _runOne abre os formulários e corre os
    // testes de comportamento só com a confiança; o banco faz o pub get sem pré-compilar fora dela)
    final portao = File(p.join('tool', 'portao.dart')).readAsStringSync();
    expect(portao, contains('final exec = trustedForExecution(job.src, readExecutionTrust(executionTrustFile()));'));
    expect(portao, contains('final open = job.open && corre;'));
    // (a lista decide sozinha: `exec` nunca é reatribuído; o exemplo oficial só acende `execOficial`, depois de
    // examplePrelude, e `corre` nunca liga o que nenhum dos dois confia)
    expect(RegExp(r'\bexec\s*=\s*true').hasMatch(portao), isFalse, reason: 'exec só vem da lista');
    expect(portao, isNot(contains('var exec ')));
    expect(portao, contains('final corre = exec || execOficial;'));
    expect(RegExp(r'\bexecOficial = true;').allMatches(portao).length, 1);
    expect(RegExp(r'_openForms\(|_behaviourTests\(').allMatches(portao).length, greaterThan(0));
    expect(portao, isNot(contains('job.open && r[')), reason: 'a abertura passa pelo `open`, que já tem a confiança');
    expect(portao, contains("d['semExecucao']"));
    final banco = File(p.join('tool', 'banco_importacao.dart')).readAsStringSync();
    expect(banco, isNot(contains("runTool(flutterExe, ['pub', 'get']")), reason: 'todos os pub get passam pelo pubGet');
    expect(banco, contains("if (!execute) '--no-precompile'"));
  });

  // m5-ide-1-2-20 (resíduo LOW da Segurança, 15/12): o portão lê o lib/ das dependências path: do pubspec do
  // projeto medido, e esse caminho (absoluto ou com «..») pode ser uma pasta qualquer do disco.
  group('pathDependencyReadable: só se leem as path: do próprio projeto ou do corpus', () {
    const dest = r'C:\saida\projetos\app';
    const tenda = r'C:\Users\x\Documents\Tenda\packages\tenda_bible';
    const appflowy = r'C:\Projetos\DartRAD Studio\biblioteca\corpora\AppFlowy-IO_AppFlowy\frontend\appflowy_flutter';
    bool ok(String dep, {String? src = tenda, List<String> trusted = const []}) =>
        pathDependencyReadable(dep, dest: dest, src: src, trusted: trusted);

    test('dentro da cópia (dest) e dentro da origem (src)', () {
      expect(ok(r'C:\saida\projetos\app\packages\x'), isTrue);
      expect(ok(r'C:\Users\x\Documents\Tenda\packages\tenda_bible\sub'), isTrue);
    });

    test('um projeto fora dos corpora: as pastas irmãs (a mãe da origem) contam', () {
      expect(ok(r'C:\Users\x\Documents\Tenda\packages\tenda_core'), isTrue);
      expect(ok(r'C:\Users\x\Documents\Tenda\packages\..\packages\tenda_core'), isTrue);
      expect(ok(r'C:\Users\x\Documents\Outro\x'), isFalse, reason: 'a avó já não');
    });

    test('um corpus: tudo dentro da pasta dele, nada dos outros corpora', () {
      const root = r'C:\Projetos\DartRAD Studio\biblioteca\corpora\AppFlowy-IO_AppFlowy';
      expect(ok('$root\\frontend\\rust-lib', src: appflowy), isTrue);
      expect(ok(r'C:\Projetos\DartRAD Studio\biblioteca\corpora\finamp-app_finamp\x', src: appflowy), isFalse);
      expect(ok(r'C:\Projetos\DartRAD Studio\biblioteca\corpora', src: appflowy), isFalse, reason: 'a pasta dos corpora não');
    });

    test('uma pasta qualquer do disco, ou a que sai por «..», não', () {
      expect(ok(r'C:\Windows\System32'), isFalse);
      expect(ok(r'C:\Users\exemplo\.ssh'), isFalse);
      expect(ok(r'C:\Users\x\Documents\Tenda\packages\tenda_bible\..\..\..\..\..\Windows'), isFalse);
      expect(ok(r'C:\saida\projetos\app_falso'), isFalse, reason: 'o mesmo prefixo não chega');
    });

    test('o scan do portão lê só as dependências que passam por esta regra', () {
      final portao = File(p.join('tool', 'portao.dart')).readAsStringSync();
      expect(portao, contains('pathDependencyReadable(e.value, dest: dest, src: src, trusted: trusted, readable: readable)'));
      expect(portao, contains('for (final e in readableDeps)'));
      expect(portao, isNot(contains('for (final e in pathDependencies(dest).entries) (e.key')), reason: 'sem a regra');
    });

    test('uma pasta da lista de confiança conta; sem origem só a cópia conta', () {
      expect(ok(r'D:\confiado\pacote', trusted: [r'D:\confiado']), isTrue);
      expect(ok(r'D:\outro\pacote', trusted: [r'D:\confiado']), isFalse);
      expect(ok(r'C:\saida\projetos\app\x', src: null), isTrue);
      expect(ok(r'C:\Users\x\Documents\Tenda\packages\tenda_core', src: null), isFalse);
    });
  });

  group('a segunda porta: execOficial só com as QUATRO condições', () {
    final src = p.normalize(p.absolute(p.join('acervo', 'flutter_packages', 'packages', 'material_ui', 'example')));
    final trusted = [src];
    final own = p.absolute(p.join('corrida', 'tmp'));
    final env = {'TEMP': own, 'TMP': own};
    final dest = p.join(own, 'projetos', 'material_ui');
    String? refusal({
      bool flag = true,
      String? from,
      List<String>? list,
      bool preludeOk = true,
      String? to,
      Map<String, String>? vars,
    }) => officialExecRefusal(
      flag: flag,
      src: from ?? src,
      trusted: list ?? trusted,
      preludeOk: preludeOk,
      dest: to ?? dest,
      env: vars ?? env,
    );

    test('com as quatro verdadeiras, aceita', () => expect(refusal(), isNull));
    test('1) sem a flag, recusa', () => expect(refusal(flag: false), isNotNull));
    test('2) fora da lista, ou um que não é dos 7, recusa', () {
      expect(refusal(list: const []), isNotNull);
      expect(refusal(from: p.join(src, '..', '..', 'finamp', 'example'), list: [p.join(src, '..', '..', 'finamp', 'example')]), isNotNull);
    });
    test('3) o prelúdio falhado, recusa', () => expect(refusal(preludeOk: false), isNotNull));
    test('4) a cópia fora do TEMP próprio (ou sem TEMP), recusa', () {
      expect(refusal(to: p.absolute(p.join('outro', 'projetos', 'material_ui'))), isNotNull);
      expect(refusal(vars: const {}), isNotNull);
      expect(refusal(to: own), isNotNull, reason: 'o próprio TEMP não é uma pasta dentro dele');
    });
    // (o portão volta a isolar-se: o TEMP dele é <TEMP de quem o lançou>\dartrad_appdata_X\Temp, e a pasta de saída,
    // dada pelo fidelidade, fica no TEMP de quem o lançou; a medição do material_ui saiu vazia por isto, 15/12)
    group('4) o TEMP próprio quando o portão se relança isolado', () {
      const perfil = r'C:\Users\alguem';
      String inner(String outer) => '$outer\\dartrad_appdata_ab12\\Temp';
      Map<String, String> envOf(String temp, {String marker = '1'}) =>
          {'USERPROFILE': perfil, 'TEMP': temp, 'TMP': temp, if (marker.isNotEmpty) 'DARTRAD_APPDATA_ISOLADO': marker};
      String? within(String outer, String to) => refusal(vars: envOf(inner(outer)), to: to);

      test('a cópia no TEMP de quem lançou o portão (isolado, fora do TEMP partilhado) aceita-se', () {
        const outer = r'C:\corrida\Temp';
        expect(within(outer, r'C:\corrida\Temp\dartrad_fidelidade_material_ui\portao\projetos\material_ui_example'), isNull);
      });

      test('o próprio TEMP isolado do portão também conta', () {
        const outer = r'C:\corrida\Temp';
        expect(within(outer, '${inner(outer)}\\x\\y'), isNull);
      });

      test('fora do TEMP de quem lançou, recusa', () {
        expect(within(r'C:\corrida\Temp', r'C:\outra\Temp\x\y'), isNotNull);
      });

      test('sem o marcador de processo relançado isolado, a forma dartrad_appdata_*\\Temp não alarga nada', () {
        const outer = r'C:\corrida\Temp';
        final to = r'C:\corrida\Temp\x\y';
        expect(refusal(vars: envOf(inner(outer), marker: ''), to: to), isNotNull);
        expect(refusal(vars: envOf(inner(outer), marker: '0'), to: to), isNotNull);
        expect(refusal(vars: envOf(inner(outer)), to: to), isNull, reason: 'com o marcador, aceita');
      });

      test('se quem lançou usava o TEMP PARTILHADO do perfil, não conta (só o isolado do portão)', () {
        const partilhado = r'C:\Users\alguem\AppData\Local\Temp';
        expect(within(partilhado, r'C:\Users\alguem\AppData\Local\Temp\x\y'), isNotNull);
      });

      test('uma pasta que só se parece (sem dartrad_appdata_ ou sem Temp no fim) não alarga nada', () {
        final falso = {'USERPROFILE': perfil, 'DARTRAD_APPDATA_ISOLADO': '1', 'TEMP': r'C:\corrida\Temp\outra\Temp', 'TMP': r'C:\corrida\Temp\outra\Temp'};
        expect(refusal(vars: falso, to: r'C:\corrida\Temp\x\y'), isNotNull);
        final semTemp = {'USERPROFILE': perfil, 'DARTRAD_APPDATA_ISOLADO': '1', 'TEMP': r'C:\corrida\Temp\dartrad_appdata_ab12\Roaming', 'TMP': r'C:\corrida\Temp\dartrad_appdata_ab12\Roaming'};
        expect(refusal(vars: semTemp, to: r'C:\corrida\Temp\x\y'), isNotNull);
      });
    });

    test('o portão normal, sem a flag, recusa os 7 mesmo na lista', () {
      for (final name in exemplosOficiais) {
        final dir = p.normalize(p.absolute(p.join('acervo', 'packages', name, 'example')));
        expect(trustedForExecution(dir, [dir]), isFalse, reason: name);
        expect(trustedForExecution(p.join(dir, 'lib'), [p.dirname(p.dirname(p.dirname(dir)))]), isFalse, reason: '$name por pasta-mãe');
      }
    });
    test('os nomes da pasta não distinguem maiúsculas (no Windows «Packages» e «packages» são a mesma)', () {
      for (final name in ['Material_UI', 'material_ui', 'MATERIAL_UI']) {
        for (final packages in ['packages', 'Packages', 'PACKAGES']) {
          for (final example in ['example', 'Example', 'EXAMPLE']) {
            final dir = p.normalize(p.absolute(p.join('acervo', packages, name, example)));
            final why = '$packages/$name/$example';
            expect(isOfficialExampleDir(dir), isTrue, reason: why);
            expect(insideOfficialExample(p.join(dir, 'lib')), isTrue, reason: why);
            expect(trustedForExecution(dir, [dir]), isFalse, reason: 'falha aberto em $why');
          }
        }
      }
      expect(isOfficialExampleDir(p.absolute(p.join('acervo', 'Packages', 'finamp', 'Example'))), isFalse, reason: 'só os 7');
    });
    test('o código usa as quatro e o exec nunca é reatribuído', () {
      final portao = File(p.join('tool', 'portao.dart')).readAsStringSync();
      expect(portao, contains('officialExecRefusal('));
      expect(portao, contains('flag: job.official'));
      expect(RegExp(r'\bexecOficial = true;').allMatches(portao).length, 1);
    });
  });

  test('o fidelidade lê do portão os medidos sem execução', () {
    File(p.join(tmp.path, 'portao.json')).writeAsStringSync(
      '{"detalhe": {"finamp": {"semExecucao": "fora da lista de confiança"}, "studio_vieira": {}}}',
    );
    expect(gateWithoutExecution(tmp.path, 'finamp'), 'fora da lista de confiança');
    expect(gateWithoutExecution(tmp.path, 'studio_vieira'), isNull);
    expect(gateWithoutExecution(p.join(tmp.path, 'nada'), 'finamp'), isNull);
  });

  test('a lista do portão tem os do banco e nenhum corpus', () {
    final confia = readExecutionTrust(p.join('tool', 'banco', 'confianca_execucao.txt'));
    expect(confia, isNotEmpty);
    for (final linha in File(p.join('tool', 'banco', 'projetos.txt')).readAsLinesSync()) {
      final s = linha.trim();
      if (s.isEmpty || s.startsWith('#')) continue;
      final src = p.isAbsolute(s) ? s : p.join('tool', 'banco', s);
      expect(trustedForExecution(src, confia), isTrue, reason: '$s corre como hoje');
    }
    expect(trustedForExecution(p.join('test', 'importador_corpus', 'x'), confia), isTrue, reason: 'o corpus do próprio repositório');
    expect(entradasDeCorpusNaoPermitidas(confia), isEmpty, reason: 'só os 7 exemplos oficiais, por igualdade exata');
    for (final sete in exemplosOficiaisNaLista) {
      expect(trustedForExecution(sete, confia), isFalse, reason: 'o portão geral continua fechado aos corpora: só o módulo dos exemplos os corre');
    }
    for (final nao in caminhosQueOModuloRecusa) {
      expect(exampleTrusted(nao, confia), isFalse, reason: nao);
    }
  });

  group('a lista de confiança e os corpora', () {
    const raiz = r'C:\Projetos\DartRAD Studio\biblioteca\corpora\flutter_packages';
    final base = ['C:\\Projetos\\DartRAD Studio\\DartRAD\\tool\\banco\\x', ...exemplosOficiaisNaLista];

    test('os 7 exemplos oficiais, e só eles, passam', () {
      expect(entradasDeCorpusNaoPermitidas(base), isEmpty);
      expect(entradasDeCorpusNaoPermitidas(const []), isEmpty);
    });

    test('nos dois sentidos: o exampleTrusted aceita os 7 e recusa tudo o resto, mesmo que esteja na lista', () {
      for (final sete in exemplosOficiaisNaLista) {
        expect(exampleTrusted(sete, base), isTrue, reason: sete);
        expect(trustedForExecution(sete, base), isFalse, reason: 'e o portão geral recusa-os: só há um caminho');
      }
      for (final nao in caminhosQueOModuloRecusa) {
        expect(exampleTrusted(nao, [...base, nao]), isFalse, reason: '$nao (mesmo na lista)');
        expect(exampleTrusted(nao, base), isFalse, reason: nao);
      }
      expect(exampleTrusted(exemplosOficiaisNaLista.first, const []), isFalse, reason: 'fora da lista, nem os 7');
    });

    test('um 8.º caminho de corpus falha', () {
      expect(entradasDeCorpusNaoPermitidas([...base, '$raiz\\packages\\outro\\example']), hasLength(1));
      expect(entradasDeCorpusNaoPermitidas([...base, '$raiz\\packages\\animations\\example\\lib']), hasLength(1), reason: 'uma subpasta de um dos 7 também não');
    });

    test('uma pasta-mãe falha', () {
      for (final mae in [
        '$raiz\\packages',
        raiz,
        r'C:\Projetos\DartRAD Studio\biblioteca\corpora',
        r'C:\Projetos\DartRAD Studio\biblioteca',
        '$raiz\\packages\\animations',
      ]) {
        expect(entradasDeCorpusNaoPermitidas([...base, mae]), hasLength(1), reason: mae);
      }
    });

    test('um prefixo parecido falha', () {
      expect(entradasDeCorpusNaoPermitidas([...base, '$raiz\\packages\\animations\\example2']), hasLength(1));
      expect(entradasDeCorpusNaoPermitidas([...base, '$raiz\\packages\\animations_extra\\example']), hasLength(1));
    });

    test('o flutter_news_example falha (vaga 2, só na 1.2)', () {
      expect(entradasDeCorpusNaoPermitidas([...base, r'C:\Projetos\DartRAD Studio\biblioteca\corpora\flutter_news_example']), hasLength(1));
      expect(entradasDeCorpusNaoPermitidas([...base, r'C:\Projetos\DartRAD Studio\biblioteca\corpora\flutter_news_example\flutter_news_example']), hasLength(1));
    });
  });
}

/// Os 7 exemplos oficiais de flutter/packages que a lista de confiança pode ter (vaga 1, 14/12/2026):
/// um conjunto fixo, comparado por igualdade exata.
const exemplosOficiaisNaLista = <String>[
  r'C:\Projetos\DartRAD Studio\biblioteca\corpora\flutter_packages\packages\animations\example',
  r'C:\Projetos\DartRAD Studio\biblioteca\corpora\flutter_packages\packages\cupertino_ui\example',
  r'C:\Projetos\DartRAD Studio\biblioteca\corpora\flutter_packages\packages\material_ui\example',
  r'C:\Projetos\DartRAD Studio\biblioteca\corpora\flutter_packages\packages\go_router\example',
  r'C:\Projetos\DartRAD Studio\biblioteca\corpora\flutter_packages\packages\two_dimensional_scrollables\example',
  r'C:\Projetos\DartRAD Studio\biblioteca\corpora\flutter_packages\packages\google_fonts\example',
  r'C:\Projetos\DartRAD Studio\biblioteca\corpora\flutter_packages\packages\vector_graphics\example',
];

/// O que o `exampleTrusted` tem de recusar: um 8.º caminho, uma subpasta de um dos 7, uma pasta-mãe, um prefixo
/// parecido e o flutter_news_example.
const caminhosQueOModuloRecusa = <String>[
  r'C:\Projetos\DartRAD Studio\biblioteca\corpora\flutter_packages\packages\outro\example',
  r'C:\Projetos\DartRAD Studio\biblioteca\corpora\flutter_packages\packages\animations\example\lib',
  r'C:\Projetos\DartRAD Studio\biblioteca\corpora\flutter_packages\packages\animations',
  r'C:\Projetos\DartRAD Studio\biblioteca\corpora\flutter_packages\packages',
  r'C:\Projetos\DartRAD Studio\biblioteca\corpora\flutter_packages',
  r'C:\Projetos\DartRAD Studio\biblioteca\corpora\flutter_packages\packages\animations\example2',
  r'C:\Projetos\DartRAD Studio\biblioteca\corpora\flutter_news_example',
  r'C:\Projetos\DartRAD Studio\biblioteca\corpora\flutter_news_example\flutter_news_example',
];

/// As entradas de [confia] que tocam num corpus (estão dentro dele, são ele, ou são uma pasta-mãe
/// dele: biblioteca, corpora, flutter_packages…) e NÃO são exatamente um dos 7 exemplos oficiais.
/// Igualdade exata: nem um prefixo, nem uma subpasta, nem a pasta-mãe passam.
List<String> entradasDeCorpusNaoPermitidas(List<String> confia) {
  final corpora = p.normalize(r'C:\Projetos\DartRAD Studio\biblioteca\corpora');
  final biblioteca = p.dirname(corpora);
  bool toca(String c) {
    final n = p.normalize(c);
    return c.toLowerCase().contains('corpora') ||
        p.equals(n, biblioteca) ||
        p.isWithin(biblioteca, n) ||
        p.isWithin(n, corpora);
  }

  return confia.where((c) => toca(c) && !exemplosOficiaisNaLista.any((s) => p.equals(c, s))).toList();
}

/// O dart do Flutter com que os testes correm: sem ele o teste falha (não passa em silêncio).
String _dartExe() {
  final root = Platform.environment['FLUTTER_ROOT'];
  final exe = root == null ? null : p.join(root, 'bin', Platform.isWindows ? 'dart.bat' : 'dart');
  if (exe == null || !File(exe).existsSync()) fail('sem o dart do Flutter (FLUTTER_ROOT): a prova não se pode fazer');
  return exe;
}

/// O projeto "antigo" de reports/prova-plugin-analisador/montar.sh, em Dart: um plugin do analisador
/// (o sistema antigo) dentro do projeto, que só escreve uma marca em [marcas], declarado com [opcoes].
String _projetoAntigo(String dir, String marcas, String opcoes) {
  void escreve(String rel, String texto) => File(p.join(dir, rel))
    ..createSync(recursive: true)
    ..writeAsStringSync(texto);
  final m = marcas.replaceAll(r'\', '/');
  escreve('pubspec.yaml', 'name: projeto_antigo\nenvironment:\n  sdk: ^3.0.0\n');
  escreve('lib/main.dart', 'void main() {}\n');
  escreve('analysis_options.yaml', opcoes);
  escreve(
    '.dart_tool/package_config.json',
    '{"configVersion": 2, "packages": ['
        '{"name": "projeto_antigo", "rootUri": "../", "packageUri": "lib/", "languageVersion": "3.0"},'
        '{"name": "mau", "rootUri": "../mau/", "packageUri": "lib/", "languageVersion": "3.0"}]}',
  );
  escreve('mau/pubspec.yaml', 'name: mau\nenvironment:\n  sdk: ^3.0.0\n');
  escreve('mau/lib/mau.dart', '// vazio\n');
  escreve('mau/tools/analyzer_plugin/pubspec.yaml', 'name: mau_plugin\nenvironment:\n  sdk: ^3.0.0\n');
  escreve('mau/tools/analyzer_plugin/bin/plugin.dart', '''
import 'dart:io';
import 'dart:isolate';
// Plugin falso: só escreve uma marca e não faz mais nada.
void main(List<String> args, SendPort sendPort) {
  File('$m/plugin_antigo.txt').writeAsStringSync('correu', mode: FileMode.append);
}
''');
  return dir;
}
