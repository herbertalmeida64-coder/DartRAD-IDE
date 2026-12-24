// A verificação na Web e no Android (m6-plataformas-1-3-1), sem descarregar nada.
//
//   dart run tool/verificar_plataformas.dart preparar [<pasta>] [--clientes <projeto>]
//       Copia a app de exemplo Clientes (C:\DartRAD-Exemplos\Clientes, sem build/) para
//       <pasta> e grava-a com o runtime atual; gera ao lado os projetos Componentes (um
//       formulário por componente do runtime principal) e ComponentesUnidades (os das
//       unidades à parte), a partir da mesma cópia: não há `flutter create`, que iria à rede.
//       <pasta> por omissão: build/plataformas.
//
//   dart run tool/verificar_plataformas.dart verificar <projeto> [--web] [--android [--android-release]]
//       [--windows] [--avd <nome>] [--dispositivo <serial>] [--saida <pasta>] [--gpu-software] [--sem-janela]
//       Com --gpu-software, o emulador desenha por software (-gpu swiftshader_indirect), para
//       quando a GPU do anfitrião o faz cair ao arrancar. Com --sem-janela, arranca sem janela
//       (-no-window); as capturas vêm do adb na mesma.
//       Escreve lib/main_plataformas.dart (o main do projeto com o formulário escolhido ao
//       arrancar), corre `flutter pub get --offline` e, para cada plataforma pedida, compila
//       e tira uma captura de cada formulário para <saida>/<plataforma>/<formulário>.png.
//       No fim escreve <saida>/relatorio.md. <saida> por omissão: <projeto>/capturas_plataformas.
//
//   dart run tool/verificar_plataformas.dart descarregar-depuracao [<repo>]
//       A descarga 1 B (DECISÃO do Líder), só com o "sim" e na vez da máquina: os dois artefactos de
//       depuração do motor cf636b1 (flutter_embedding_debug e x86_64_debug, jar e pom) para o
//       repositório Maven local <repo>, com o nome, o tamanho e o SHA-256 em <repo>/descarga-1B.tsv.
//       <repo> por omissão: build/plataformas/motor-depuracao. O --android sem --android-release
//       (em depuração) usa esse repositório (--repo-motor <repo> para outro) e pára sem ele.
//
// Sem descargas (fora a 1 B): o pub e o Gradle correm com --offline, o ambiente aponta o pub e os
// artefactos do Flutter para uma porta fechada, o Gradle do wrapper tem de estar em cache e
// o Edge só chega a 127.0.0.1. Cada passo tem limite de tempo (a árvore de processos morre).
//
// Códigos de saída: 0 tudo verificado; 1 algum formulário com erro ou sem captura;
// 3 parou porque um passo iria descarregar (vira PERGUNTA); 64 uso errado.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:path/path.dart' as p;

import 'plataformas/android.dart';
import 'plataformas/comum.dart';
import 'plataformas/depuracao.dart';
import 'plataformas/web.dart';

const _clientesPorOmissao = r'C:\DartRAD-Exemplos\Clientes';

/// O repositório local do motor de depuração (a descarga 1 B), por omissão.
String get _repoMotorPorOmissao => p.absolute(p.join('build', 'plataformas', 'motor-depuracao'));

/// A pasta do Flutter a partir do executável (…/bin/flutter(.bat)).
String _raizFlutter(String flutter) => p.dirname(p.dirname(flutter));

/// O que não se copia de um projeto (compilações, caches e guiões antigos).
const _naoCopiar = {'build', '.dart_tool', '.gradle', 'ephemeral', 'guioes', 'capturas_plataformas'};

Future<void> main(List<String> args) async {
  if (args.isEmpty) _uso();
  final resto = args.sublist(1);
  switch (args.first) {
    case 'preparar':
      await _preparar(resto);
    case 'verificar':
      exit(await _verificar(resto));
    case 'descarregar-depuracao':
      exit(await _descarregarDepuracao(resto));
    default:
      _uso();
  }
}

Never _uso() {
  stderr.writeln('Uso: dart run tool/verificar_plataformas.dart preparar [<pasta>] [--clientes <projeto>]');
  stderr.writeln('     dart run tool/verificar_plataformas.dart verificar <projeto> [--web] [--android [--android-release]] [--windows]');
  stderr.writeln('          [--avd <nome>] [--dispositivo <serial>] [--saida <pasta>] [--repo-motor <repo>] [--gpu-software] [--sem-janela]');
  stderr.writeln('     dart run tool/verificar_plataformas.dart descarregar-depuracao [<repo>]');
  exit(64);
}

/// A descarga 1 B (ver o cabeçalho). 0 feita e conferida; 3 fora da decisão (outro motor ou um
/// realm); 1 se falhou ou não confere.
Future<int> _descarregarDepuracao(List<String> args) async {
  final pos = _posicionais(args);
  if (pos.length > 1) _uso();
  final repo = pos.isEmpty ? _repoMotorPorOmissao : p.absolute(pos.single);
  final raiz = _raizFlutter(FlutterTool.detect(null));
  final String motor;
  try {
    motor = motorDoFlutter(raiz);
    await descarregarDepuracao(repo, raiz, linha: stdout.writeln);
  } on PediriaDescarga catch (e) {
    stderr.writeln('Parei: $e');
    return 3;
  } on FalhaPasso catch (e) {
    stderr.writeln('${e.passo}: ${e.saida}');
    return 1;
  } on TimeoutException catch (e) {
    stderr.writeln('A descarga passou do limite de tempo: $e');
    return 1;
  } on IOException catch (e) {
    stderr.writeln('A descarga falhou: $e');
    return 1;
  }
  final ok = await repositorioConfere(repo, motor);
  stdout.writeln(ok ? 'Pronto: $repo (registo em $ficheiroRegisto)' : 'O repositório não confere com o registo.');
  return ok ? 0 : 1;
}

String? _opcao(List<String> args, String nome) {
  final i = args.indexOf(nome);
  if (i < 0) return null;
  if (i + 1 >= args.length) _uso();
  return args[i + 1];
}

List<String> _posicionais(List<String> args) {
  final r = <String>[];
  for (var i = 0; i < args.length; i++) {
    if (const {'--clientes', '--avd', '--dispositivo', '--saida', '--repo-motor'}.contains(args[i])) {
      i++;
    } else if (!args[i].startsWith('--')) {
      r.add(args[i]);
    }
  }
  return r;
}

ProjectIO _io() {
  final dartrad = Directory.current.path;
  final runtime = File(p.join(dartrad, 'lib', 'runtime', 'dartrad.dart'));
  if (!runtime.existsSync()) {
    stderr.writeln('Corre a partir da pasta do DartRAD (falta lib/runtime/dartrad.dart).');
    exit(64);
  }
  return ProjectIO(FlutterTool(FlutterTool.detect(null)), runtime.readAsStringSync(),
      unitSources: ProjectIO.unitSourcesFrom(dartrad));
}

// -----------------------------------------------------------------------------
// preparar
// -----------------------------------------------------------------------------

Future<void> _preparar(List<String> args) async {
  final pos = _posicionais(args);
  final pasta = p.absolute(pos.isEmpty ? p.join('build', 'plataformas') : pos.single);
  final origem = _opcao(args, '--clientes') ?? _clientesPorOmissao;
  if (!File(p.join(origem, 'Clientes.radproj')).existsSync()) {
    stderr.writeln('Não encontro a app de exemplo em $origem (corre antes tool/prova_do_zero.dart).');
    exit(64);
  }
  final io = _io();
  final clientes = p.join(pasta, 'Clientes');
  _copiarProjeto(origem, clientes);
  final (proj, forms) = await io.openProject(p.join(clientes, 'Clientes.radproj'));
  await io.saveProject(proj, forms);
  stdout.writeln('Clientes: ${proj.forms.length} formulários, gravado com o runtime atual.');

  for (final (nome, comUnidades) in [('Componentes', false), ('ComponentesUnidades', true)]) {
    final r = formulariosDosComponentes(radComponents, comUnidades: comUnidades);
    final dir = p.join(pasta, nome);
    _copiarProjeto(origem, dir);
    // Da cópia só fica o esqueleto do Flutter (android, web, windows, pubspec).
    for (final sub in ['forms', 'app']) {
      final d = Directory(p.join(dir, 'lib', sub));
      if (d.existsSync()) d.deleteSync(recursive: true);
    }
    File(p.join(dir, 'Clientes.radproj')).deleteSync();
    _mudarApplicationId(dir, 'com.dartrad.${nome.toLowerCase()}');
    final formularios = [for (final f in r.incluidos) f.formulario];
    final novo = RadProject(dir: dir, name: nome, forms: formularios, mainForm: formularios.first, title: nome);
    await io.saveProject(novo, [
      for (final f in r.incluidos) (root: f.modelo(), code: initialUserUnit(f.formulario)),
    ]);
    File(p.join(dir, 'fora.md')).writeAsStringSync([
      '# $nome: componentes sem formulário próprio',
      '',
      for (final s in r.fora) '- ${s.tipo}: ${s.motivo}',
      '',
    ].join('\n'));
    stdout.writeln('$nome: ${formularios.length} formulários (fora: ${r.fora.length}, lista em fora.md).');
  }
  stdout.writeln('Projetos em $pasta.');
}

/// Copia o projeto [de] para [para] (que tem de não existir ou estar vazia), sem as pastas
/// de compilação e cache.
void _copiarProjeto(String de, String para) {
  final destino = Directory(para);
  if (destino.existsSync() && destino.listSync().isNotEmpty) {
    stderr.writeln('A pasta já existe e não está vazia: $para (escolhe outra pasta).');
    exit(64);
  }
  void copiar(Directory d, String alvo) {
    Directory(alvo).createSync(recursive: true);
    for (final e in d.listSync(followLinks: false)) {
      final nome = p.basename(e.path);
      if (e is Directory && !_naoCopiar.contains(nome)) copiar(e, p.join(alvo, nome));
      if (e is File) e.copySync(p.join(alvo, nome));
    }
  }

  copiar(Directory(de), para);
}

void _mudarApplicationId(String dir, String id) {
  for (final nome in ['build.gradle.kts', 'build.gradle']) {
    final f = File(p.join(dir, 'android', 'app', nome));
    if (!f.existsSync()) continue;
    final t = f.readAsStringSync();
    f.writeAsStringSync(t.replaceFirstMapped(
        RegExp(r'''(applicationId\s*=?\s*["'])[A-Za-z0-9_.]+(["'])'''), (m) => '${m[1]}$id${m[2]}'));
  }
}

// -----------------------------------------------------------------------------
// verificar
// -----------------------------------------------------------------------------

/// O resultado de um formulário numa plataforma (o mesmo na Web, no Android e no Windows).
typedef _Resultado = ({String? ficheiro, List<String> erros});

Future<int> _verificar(List<String> args) async {
  final pos = _posicionais(args);
  if (pos.length != 1) _uso();
  final dir = p.absolute(pos.single);
  final radproj = Directory(dir).listSync().whereType<File>().where((f) => f.path.endsWith('.radproj')).toList();
  if (radproj.isEmpty) {
    stderr.writeln('Não é um projeto DartRAD (falta o .radproj): $dir');
    return 64;
  }
  final proj = RadProject.fromJson(dir, jsonDecode(radproj.first.readAsStringSync()) as Map<String, Object?>);
  final saida = p.absolute(_opcao(args, '--saida') ?? p.join(dir, 'capturas_plataformas'));
  final plataformas = [for (final x in ['web', 'android', 'windows']) if (args.contains('--$x')) x];
  if (plataformas.isEmpty) _uso();
  final flutter = FlutterTool.detect(null);
  void registo(String l) => stdout.writeln('  $l');

  // Só os formulários que se abrem sozinhos: os que recebem dados no construtor abrem-se a
  // partir de outro e ficam listados no relatório.
  final porArgumentos = [
    for (final f in proj.forms)
      if (!abreSozinho(_unidade(proj, f), f)) f,
  ];
  final forms = [for (final f in proj.forms) if (!porArgumentos.contains(f)) f];
  final lancador = lancadorDe(File(p.join(dir, 'lib', 'main.dart')).readAsStringSync(), forms);
  if (lancador == null) {
    stderr.writeln('O lib/main.dart não é o gerado pelo DartRAD (projeto adotado?): não sei escolher o formulário.');
    return 64;
  }
  File(p.join(dir, 'lib', ficheiroLancador)).writeAsStringSync(lancador);
  const alvo = 'lib/$ficheiroLancador';

  stdout.writeln('flutter pub get --offline');
  final pub = await correr(flutter, ['pub', 'get', '--offline'], cwd: dir, limite: const Duration(minutes: 3));
  if (pub.codigo != 0) {
    stdout.writeln(pub.texto);
    stdout.writeln('NÃO VERIFICADO: o pub get --offline falhou (pacotes fora da cache?). Nada foi descarregado.');
    return 3;
  }

  final relatorio = _Relatorio(proj.name, forms)
    ..porArgumentos.addAll(porArgumentos)
    ..androidRelease = args.contains('--android-release');
  var codigo = 0;
  for (final plat in plataformas) {
    stdout.writeln('== $plat');
    try {
      final r = switch (plat) {
        'web' => await _web(dir, flutter, alvo, forms, p.join(saida, 'web'), relatorio, registo),
        'android' => await _android(dir, flutter, alvo, forms, p.join(saida, 'android'), args, registo),
        _ => await _windows(dir, flutter, alvo, forms, p.join(saida, 'windows'), registo),
      };
      relatorio.resultados[plat] = r;
      if (r.values.any((x) => x.erros.isNotEmpty || x.ficheiro == null) && codigo == 0) codigo = 1;
    } on PediriaDescarga catch (e) {
      relatorio.naoVerificado[plat] = '$e. Parado sem descarregar: vai como PERGUNTA.';
      codigo = 3;
    } on FalhaPasso catch (e) {
      relatorio.naoVerificado[plat] = '${e.passo}:\n\n```\n${_cauda(e.saida)}\n```';
      if (codigo == 0) codigo = 1;
    }
  }
  final md = File(p.join(saida, 'relatorio.md'))
    ..createSync(recursive: true)
    ..writeAsStringSync(relatorio.markdown(saida));
  stdout.writeln('Relatório: ${md.path} (código $codigo)');
  return codigo;
}

/// O código do programador do formulário [form] ('' se o ficheiro não existir).
String _unidade(RadProject proj, String form) {
  final f = File(proj.userUnitFile(form));
  return f.existsSync() ? f.readAsStringSync() : '';
}

/// As últimas linhas de uma saída longa (o relatório não leva o registo inteiro).
String _cauda(String s, [int n = 40]) {
  final l = const LineSplitter().convert(s);
  return l.length <= n ? l.join('\n') : l.sublist(l.length - n).join('\n');
}

Future<Map<String, _Resultado>> _web(String dir, String flutter, String alvo, List<String> forms, String saida,
    _Relatorio rel, void Function(String) registo) async {
  final edge = caminhoEdge();
  if (edge == null) throw FalhaPasso('Edge', 'não encontro o msedge.exe');
  final build = await correr(flutter, ['build', 'web', '--release', '--no-pub', '--no-web-resources-cdn', '-t', alvo],
      cwd: dir, limite: const Duration(minutes: 10), linha: registo);
  verificarPasso('flutter build web', build);
  final server = await servirPasta(p.join(dir, 'build', 'web'));
  try {
    final caps = await capturarWeb(
      edge: edge,
      base: Uri.parse('http://127.0.0.1:${server.port}/'),
      formularios: forms,
      saida: saida,
      pedidosFora: rel.pedidosFora,
      registo: registo,
    );
    return {for (final c in caps) c.formulario: (ficheiro: c.ficheiro, erros: c.erros)};
  } finally {
    await server.close(force: true);
  }
}

Future<Map<String, _Resultado>> _android(String dir, String flutter, String alvo, List<String> forms, String saida,
    List<String> args, void Function(String) registo) async {
  final sdk = pastaSdk();
  if (sdk == null) throw FalhaPasso('Android SDK', semSdk);
  final gradle = [for (final n in ['build.gradle.kts', 'build.gradle']) File(p.join(dir, 'android', 'app', n))]
      .where((f) => f.existsSync())
      .map((f) => f.readAsStringSync())
      .firstOrNull;
  final appId = gradle == null ? null : applicationIdDe(gradle);
  final ns = gradle == null ? null : namespaceDe(gradle);
  if (appId == null || ns == null) throw FalhaPasso('android/app/build.gradle', 'sem applicationId ou namespace');
  final android = Android(sdk, registo: registo);
  try {
    final release = args.contains('--android-release');
    // Em depuração, os artefactos do motor vêm do repositório local da descarga 1 B (e sem ele pára).
    final ambiente = await ambienteDaCompilacao(
        release: release,
        repo: _opcao(args, '--repo-motor') ?? _repoMotorPorOmissao,
        motor: motorDoFlutter(_raizFlutter(flutter)));
    final apk = await android.compilar(dir, flutter, alvo: alvo, release: release, ambienteGradle: ambiente);
    final d = await android.dispositivo(
        pedido: _opcao(args, '--dispositivo'), avd: _opcao(args, '--avd') ?? avdPorOmissao,
        registoEmulador: p.join(saida, 'emulador.log'),
        gpuSoftware: gpuSoftwarePedido(args),
        semJanela: semJanelaPedido(args));
    final caps = await android.capturar(
        dispositivo: d, apk: apk, applicationId: appId, namespace: ns, formularios: forms, saida: saida);
    return {for (final c in caps) c.formulario: (ficheiro: c.ficheiro, erros: c.erros)};
  } finally {
    await android.fechar();
  }
}

Future<Map<String, _Resultado>> _windows(
    String dir, String flutter, String alvo, List<String> forms, String saida, void Function(String) registo) async {
  final build = await correr(flutter, ['build', 'windows', '--debug', '--no-pub', '-t', alvo],
      cwd: dir, limite: const Duration(minutes: 15), linha: registo);
  verificarPasso('flutter build windows', build);
  final exeDir = p.join(dir, 'build', 'windows', 'x64', 'runner', 'Debug');
  final exes = Directory(exeDir).existsSync()
      ? Directory(exeDir).listSync().whereType<File>().where((f) => f.path.toLowerCase().endsWith('.exe')).toList()
      : const <File>[];
  if (exes.isEmpty) throw FalhaPasso('flutter build windows', 'compilou mas não há nenhum .exe em $exeDir');
  final exe = exes.first;
  Directory(saida).createSync(recursive: true);
  final appData = Directory.systemTemp.createTempSync('dartrad_plataformas_appdata_');
  final r = <String, _Resultado>{};
  for (final f in forms) {
    registo('windows: $f');
    final guiao = File(p.join(saida, '$f.json'))
      ..writeAsStringSync(jsonEncode([
        {'resize': [larguraTelemovel, alturaTelemovel]},
        {'wait': 1500},
        {'screenshot': '$f.png'},
        {'close': true},
      ]));
    final proc = await Process.start(exe.path, ['--dartrad-form', f, '--dartrad-drive', guiao.path],
        workingDirectory: exeDir, environment: {'APPDATA': appData.path});
    unawaited(proc.stdout.drain<void>());
    unawaited(proc.stderr.drain<void>());
    final code = await proc.exitCode.timeout(const Duration(seconds: 120), onTimeout: () async {
      await matarArvore(proc.pid);
      return -1;
    });
    final png = File(p.join(saida, '$f.png'));
    final log = File(p.join(saida, '$f.log'));
    r[f] = (
      ficheiro: png.existsSync() ? png.path : null,
      erros: [
        if (code != 0) 'a automação terminou com o código $code',
        if (log.existsSync()) ...log.readAsLinesSync().where(linhaDeErro),
      ],
    );
  }
  return r;
}

class _Relatorio {
  _Relatorio(this.projeto, this.formularios);
  final String projeto;
  final List<String> formularios;
  final resultados = <String, Map<String, _Resultado>>{};
  final naoVerificado = <String, String>{};
  final pedidosFora = <String>{};
  final porArgumentos = <String>[];
  var androidRelease = false;

  String markdown(String saida) {
    final plats = [...resultados.keys];
    final b = StringBuffer()
      ..writeln('# Verificação nas plataformas: $projeto')
      ..writeln()
      ..writeln('Gerado por tool/verificar_plataformas.dart em ${DateTime.now().toIso8601String()}.')
      ..writeln();
    final emRelease = [
      if (plats.contains('web')) 'a Web',
      if (plats.contains('android') && androidRelease) 'o Android',
    ];
    if (emRelease.isNotEmpty) {
      b
        ..writeln('${emRelease.join(' e ')} compila${emRelease.length > 1 ? 'm' : ''} em release: sem asserts, um overflow ou um')
        ..writeln('erro de layout não chega ao registo. Vê-se pela captura, e no Windows (depuração).')
        ..writeln();
    }
    if (plats.isNotEmpty) {
      b
        ..writeln('| Formulário | ${plats.join(' | ')} |')
        ..writeln('|---|${plats.map((_) => '---').join('|')}|');
      for (final f in formularios) {
        b.writeln('| $f | ${[for (final pl in plats) _celula(resultados[pl]![f], saida)].join(' | ')} |');
      }
      b.writeln();
    }
    if (porArgumentos.isNotEmpty) {
      b
        ..writeln('## Formulários sem captura própria')
        ..writeln()
        ..writeln('Recebem dados no construtor: só se abrem a partir de outro formulário (por exemplo, ao tocar')
        ..writeln('numa linha da lista). Para os ver, é preciso conduzir a app até eles.')
        ..writeln();
      for (final f in porArgumentos) {
        b.writeln('- $f');
      }
      b.writeln();
    }
    for (final e in naoVerificado.entries) {
      b
        ..writeln('## Não verificado em ${e.key}')
        ..writeln()
        ..writeln(e.value)
        ..writeln();
    }
    if (pedidosFora.isNotEmpty) {
      b
        ..writeln('## Pedidos para fora na Web (bloqueados: o Edge só chega a 127.0.0.1)')
        ..writeln();
      for (final u in pedidosFora) {
        b.writeln('- $u');
      }
      b.writeln();
    }
    b
      ..writeln('## O que não bate com o Windows')
      ..writeln()
      ..writeln('(a preencher ao comparar as capturas, formulário a formulário)');
    return b.toString();
  }

  String _celula(_Resultado? r, String saida) {
    if (r == null) return '—';
    final img = r.ficheiro == null ? 'sem captura' : '![](${p.relative(r.ficheiro!, from: saida).replaceAll(r'\', '/')})';
    if (r.erros.isEmpty) return img;
    final erros = r.erros.take(3).map((e) => e.replaceAll('|', '/')).join('<br>');
    return '$img<br>**${r.erros.length} erro(s):** $erros';
  }
}
