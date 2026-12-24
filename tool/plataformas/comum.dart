// O que os guiões da verificação na Web e no Android (m6-plataformas-1-3-1) partilham: o
// lançador que abre um formulário escolhido, o ambiente que impede descargas, os processos
// com limite de tempo e a leitura do que o Gradle, o adb e a app escrevem.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/windows_tools.dart' show safeEnvironment, systemTool;
import 'package:path/path.dart' as p;

/// A linha que o lançador escreve quando o formulário já está desenhado (2 s depois do 1.º
/// frame): é por ela que os guiões sabem quando tirar a captura.
const marcadorPronto = 'DARTRAD-PLATAFORMAS pronto';

/// O nome do ficheiro do lançador, ao lado do main.dart do projeto (não o substitui).
const ficheiroLancador = 'main_plataformas.dart';

/// Uma porta onde nada responde: o pub e o Flutter falham logo em vez de irem à Internet.
const _semRede = 'http://127.0.0.1:9';

/// O ambiente dos comandos do Flutter (build web, windows, apk --config-only): se o Flutter
/// quiser ir buscar artefactos do motor, o pedido vai para uma porta fechada e o passo falha.
/// Não leva o PUB_HOSTED_URL (o pub guarda a cache por servidor: com outro endereço o
/// `pub get --offline` deixava de a encontrar) — o pub corre sempre com --offline e os builds
/// com --no-pub. O gradlew corre sem isto ([correr] com `trancarArtefactos: false`): o plugin
/// do Flutter usa este endereço no repositório Maven do motor e o Gradle guarda a cache por
/// repositório; lá a tranca é o --offline.
const ambienteSemRede = <String, String>{
  'FLUTTER_STORAGE_BASE_URL': _semRede,
  'FLUTTER_SUPPRESS_ANALYTICS': 'true',
  'NO_COLOR': '1',
};

/// O ambiente do gradlew (sem a tranca dos artefactos; ver [ambienteSemRede]).
const _ambienteGradle = <String, String>{'FLUTTER_SUPPRESS_ANALYTICS': 'true', 'NO_COLOR': '1'};

final _nomeFormulario = RegExp(r'^[A-Za-z][A-Za-z0-9_]*$');

/// O lançador: o main.dart gerado pelo DartRAD (o tema, o arranque e os imports ficam) com o
/// formulário principal trocado por um escolhido ao arrancar — pela rota na Web
/// (`/#/FormFicha`) e no Android (`am start --es route /FormFicha`), ou por
/// `--dartrad-form FormFicha` no Windows. Sem escolha, abre o principal. null se [mainDart]
/// não for um main gerado (não há o `mainForm: () => …(),`).
String? lancadorDe(String mainDart, List<String> formularios) {
  for (final f in formularios) {
    if (!_nomeFormulario.hasMatch(f)) throw ArgumentError.value(f, 'formularios', 'nome inválido');
  }
  final linha = RegExp(r'mainForm: \(\) => (T[A-Za-z0-9_]+)\(\),');
  final m = linha.firstMatch(mainDart);
  if (m == null) return null;
  final principal = m[1]!;
  final mapa = StringBuffer();
  for (final f in formularios) {
    mapa.writeln("  '$f': () => ${formClassName(f)}(),");
  }
  final corpo = mainDart.replaceFirst(linha, 'mainForm: _dartradFormulario(args),');
  return '''
// Gerado por tool/verificar_plataformas.dart (verificação na Web e no Android): o main.dart
// do projeto com o formulário principal escolhido ao arrancar. Não é código do projeto.
// ignore_for_file: type=lint
${corpo.trimRight()}

final Map<String, TForm Function()> _dartradFormularios = {
$mapa};

TForm Function() _dartradFormulario(List<String> args) {
  var nome = WidgetsBinding.instance.platformDispatcher.defaultRouteName;
  for (var i = 0; i + 1 < args.length; i++) {
    if (args[i] == '--dartrad-form') nome = args[i + 1];
  }
  if (nome.startsWith('/')) nome = nome.substring(1);
  final escolhido = _dartradFormularios[nome];
  final mostrado = escolhido == null ? '(principal)' : nome;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    Future<void>.delayed(const Duration(seconds: 2), () => debugPrint('$marcadorPronto \$mostrado'));
  });
  return escolhido ?? (() => $principal());
}
''';
}

/// Se o formulário [form] se abre sozinho pelo lançador: o construtor declarado na unidade
/// [unidade] (`  TFormX(...)` no início da linha) não tem parâmetros obrigatórios, ou não há
/// construtor. Um formulário que recebe dados (`TFormFicha(this.tabela, this.indice)`) só se
/// abre a partir de outro; fica fora das capturas, com o motivo no relatório.
bool abreSozinho(String unidade, String form) {
  final cls = RegExp.escape(formClassName(form));
  final m = RegExp('^\\s+$cls\\s*\\(([^)]*)\\)\\s*(?:;|\\{|:)', multiLine: true).firstMatch(unidade);
  if (m == null) return true;
  final params = m[1]!.trim();
  if (params.isEmpty || params.startsWith('[')) return true;
  return params.startsWith('{') && !params.contains('required');
}

/// O resultado de um formulário numa plataforma: se chegou ao marcador, a captura e os erros.
class Captura {
  Captura(this.formulario);
  final String formulario;
  bool pronto = false;
  String? ficheiro;
  final erros = <String>[];

  /// Vê no [registo] (logcat ou consola) se o lançador disse que [formulario] está pronto. Se
  /// abriu o principal em vez dele, a rota não chegou: é um erro, não uma captura certa.
  void marcarPronto(String registo, Duration limite) {
    if (registo.contains('$marcadorPronto $formulario')) {
      pronto = true;
    } else if (registo.contains('$marcadorPronto (principal)')) {
      erros.add('a rota não chegou à app: abriu o formulário principal em vez de $formulario');
    } else {
      erros.add('não chegou ao "$marcadorPronto" em ${limite.inSeconds} s (a captura é do que havia)');
    }
  }
}

/// Se [bytes] começa pela assinatura de um PNG.
bool ehPng(List<int> bytes) =>
    bytes.length > 8 && bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47;

/// O formulário que o lançador abre com esta rota e estes argumentos (null = o principal).
/// É a mesma regra do código gerado, para os guiões e os testes.
String? formularioPedido(String rota, List<String> args) {
  var nome = rota;
  for (var i = 0; i + 1 < args.length; i++) {
    if (args[i] == '--dartrad-form') nome = args[i + 1];
  }
  if (nome.startsWith('/')) nome = nome.substring(1);
  return nome.isEmpty ? null : nome;
}

// -----------------------------------------------------------------------------
// Gradle: o que tem de estar em cache para o --offline chegar
// -----------------------------------------------------------------------------

/// O nome da distribuição do Gradle que o wrapper pede (`gradle-9.3.1-all`), ou null.
String? distribuicaoGradle(String wrapperProperties) {
  final m = RegExp(r'^distributionUrl=.*/(gradle-[^/\s]+)\.zip\s*$', multiLine: true)
      .firstMatch(wrapperProperties);
  return m?[1];
}

/// Se a distribuição [nome] já está descarregada e completa em [gradleHome] (a marca `.ok`
/// que o wrapper escreve no fim). Sem ela, o gradlew iria buscá-la — mesmo com --offline,
/// porque o wrapper descarrega antes de o Gradle ler as opções.
bool gradleEmCache(String nome, String gradleHome) {
  final dir = Directory(p.join(gradleHome, 'wrapper', 'dists', nome));
  if (!dir.existsSync()) return false;
  for (final sub in dir.listSync().whereType<Directory>()) {
    final ok = sub.listSync().whereType<File>().any((f) => p.basename(f.path).endsWith('.ok'));
    if (ok) return true;
  }
  return false;
}

/// A pasta do Gradle do utilizador (GRADLE_USER_HOME ou ~/.gradle).
String pastaGradle() {
  final env = Platform.environment;
  final propria = env['GRADLE_USER_HOME'];
  if (propria != null && propria.isNotEmpty) return propria;
  return p.join(env['USERPROFILE'] ?? env['HOME'] ?? '.', '.gradle');
}

final _faltas = [
  RegExp(r'No cached version (?:of )?(\S+).*offline', caseSensitive: false),
  RegExp(r'Could not (?:download|resolve) (\S+)', caseSensitive: false),
  RegExp(r'(?:connect|connection) (?:to|refused).*(127\.0\.0\.1:9|pub\.dev|storage\.googleapis)',
      caseSensitive: false),
];

/// O que faltou em cache, se a saída de um passo mostra que ele quis ir à rede: o Gradle
/// com --offline ("No cached version of …") ou o pub/Flutter a bater na porta fechada.
String? faltaEmCache(String saida) {
  final linhas = const LineSplitter().convert(saida);
  // Por ordem: a linha que diz o artefacto que falta vale mais do que o "Could not resolve
  // all files" que vem antes dela.
  for (final re in _faltas) {
    for (final linha in linhas) {
      if (re.hasMatch(linha)) return linha.trim();
    }
  }
  return null;
}

// -----------------------------------------------------------------------------
// Android
// -----------------------------------------------------------------------------

String? _gradleValor(String gradle, String chave) =>
    RegExp('$chave\\s*=?\\s*["\']([A-Za-z0-9_.]+)["\']').firstMatch(gradle)?[1];

/// O applicationId do android/app/build.gradle(.kts).
String? applicationIdDe(String gradle) => _gradleValor(gradle, 'applicationId');

/// O namespace (o pacote da MainActivity) do android/app/build.gradle(.kts).
String? namespaceDe(String gradle) => _gradleValor(gradle, 'namespace');

/// Os dispositivos prontos (estado "device") na saída do `adb devices`.
List<String> dispositivosAdb(String saida) => [
      for (final l in const LineSplitter().convert(saida))
        if (RegExp(r'^(\S+)\s+device$').firstMatch(l.trim()) case final m?) m[1]!,
    ];

/// O argumento que põe o emulador a desenhar por software.
const opcaoGpuSoftware = '--gpu-software';

/// Se a linha de comandos pede o emulador com o desenho por software ([opcaoGpuSoftware]).
bool gpuSoftwarePedido(List<String> args) => args.contains(opcaoGpuSoftware);

/// Os argumentos do emulador do [avd]:
/// - `-no-snapshot`: arranque a frio (um snapshot estragado por um fecho a meio deixava-o offline);
/// - `-dns-server 127.0.0.1`: sem rede (uma imagem com Play podia descarregar atualizações);
/// - com [gpuSoftware], `-gpu swiftshader_indirect`: desenha por software, sem a GPU do
///   anfitrião (a 09/12, numa RTX 5060, o emulador caía ao arrancar com "Failed to import
///   external memory", erro 1281). Não descarrega nada: o SwiftShader vem com o emulador.
/// - com [semJanela], `-no-window`: sem a janela Qt do emulador (a 09/12 o erro 1281 repetiu-se
///   com o SwiftShader, com indícios de vir da janela). As capturas não precisam dela (ver
///   [argumentosScreencap]).
List<String> argumentosEmulador(String avd, {bool gpuSoftware = false, bool semJanela = false}) => [
      '-avd', avd, '-no-snapshot', '-no-boot-anim', '-no-audio', '-dns-server', '127.0.0.1',
      if (gpuSoftware) ...['-gpu', 'swiftshader_indirect'],
      if (semJanela) '-no-window',
    ];

/// Os comandos do adb que desligam a rede do dispositivo [d] depois do arranque. O
/// `-dns-server 127.0.0.1` só tira o DNS, e um IP literal ainda sairia pela NAT do emulador.
/// Primeiro o modo de avião; o wifi e os dados à parte, como recurso numa imagem sem o
/// `cmd connectivity`.
List<List<String>> comandosSemRede(String d) => [
      ['-s', d, 'shell', 'cmd', 'connectivity', 'airplane-mode', 'enable'],
      ['-s', d, 'shell', 'svc', 'wifi', 'disable'],
      ['-s', d, 'shell', 'svc', 'data', 'disable'],
    ];

/// Os comandos do adb que leem o estado do wifi e dos dados móveis do dispositivo [d] (para
/// confirmar o `svc … disable`, que pode sair com 0 sem ter mudado nada).
List<List<String>> comandosEstadoRede(String d) => [
      ['-s', d, 'shell', 'settings', 'get', 'global', 'wifi_on'],
      ['-s', d, 'shell', 'settings', 'get', 'global', 'mobile_data'],
    ];

/// Se a saída do `settings get global wifi_on` e a do `mobile_data` provam a rede desligada:
/// as duas a 0. Outro valor, incluindo `null` ou vazio, não prova nada.
bool redeDesligada(String wifiOn, String mobileData) => wifiOn.trim() == '0' && mobileData.trim() == '0';

/// O motivo quando não se encontra o Android SDK.
const semSdk = 'não encontro o Android SDK: define o ANDROID_HOME (com o LOCALAPPDATA temporário dos '
    'testes, a pasta %LOCALAPPDATA%\\Android\\Sdk deixa de se achar sozinha)';

/// O argumento que arranca o emulador sem janela.
const opcaoSemJanela = '--sem-janela';

/// Se a linha de comandos pede o emulador sem janela ([opcaoSemJanela]).
bool semJanelaPedido(List<String> args) => args.contains(opcaoSemJanela);

/// Os argumentos do adb para a captura do dispositivo [d]: o framebuffer do Android em PNG, pelo
/// adb, por isso não depende de o emulador ter janela.
List<String> argumentosScreencap(String d) => ['-s', d, 'exec-out', 'screencap', '-p'];

final _erro = RegExp(
  r'^E/flutter|EXCEPTION CAUGHT|Another exception was thrown|Unhandled Exception|'
  r'overflowed by|FATAL EXCEPTION|E/AndroidRuntime',
);

/// Se uma linha do registo (logcat ou consola do browser) é um erro da app. O aviso "Could
/// not navigate to initial route" é do próprio lançador (a rota escolhe o formulário, não
/// uma página do Navigator) e não conta.
bool linhaDeErro(String linha) {
  if (linha.contains('Could not navigate to initial route')) return false;
  return _erro.hasMatch(linha);
}

// -----------------------------------------------------------------------------
// O projeto dos componentes: um formulário por tipo
// -----------------------------------------------------------------------------

/// Um formulário do projeto dos componentes: [tipo] sozinho, no tamanho de criação.
class FormularioComponente {
  const FormularioComponente(this.meta);
  final CompMeta meta;

  String get tipo => meta.type;
  String get formulario => 'Form${meta.type.substring(1)}';

  /// O desenho: o formulário com o componente como o designer o põe ao largá-lo.
  CompModel modelo() {
    final nome = '${meta.baseName}1';
    final texto = meta.nameProp;
    final filho = CompModel(type: meta.type, name: nome, props: {
      'Left': 16,
      'Top': 16,
      'Width': meta.width.toInt(),
      'Height': meta.height.toInt(),
      ?texto: meta.prop(texto)?.type == PType.strings ? [nome] : nome,
    });
    return CompModel(
      type: 'TForm',
      name: formulario,
      props: {'Caption': meta.type, 'Width': 412, 'Height': 640},
      children: [filho],
    );
  }
}

/// Os formulários de um projeto de componentes. Sem [comUnidades], os do runtime principal;
/// com, só os que vivem numa unidade à parte (pedem um pacote, que o `pub get --offline`
/// pode não ter). Fora ficam, com o motivo, os que não se veem sozinhos num formulário.
({List<FormularioComponente> incluidos, List<({String tipo, String motivo})> fora})
    formulariosDosComponentes(List<CompMeta> componentes, {required bool comUnidades}) {
  final incluidos = <FormularioComponente>[];
  final fora = <({String tipo, String motivo})>[];
  for (final m in componentes) {
    final motivo = _motivoFora(m, comUnidades);
    if (motivo == null) {
      incluidos.add(FormularioComponente(m));
    } else {
      fora.add((tipo: m.type, motivo: motivo));
    }
  }
  return (incluidos: incluidos, fora: fora);
}

String? _motivoFora(CompMeta m, bool comUnidades) {
  if (m.unit != null && !comUnidades) {
    return 'pede o pacote da unidade "${m.unit}" (vai no projeto ComponentesUnidades)';
  }
  if (m.unit == null && comUnidades) return 'do runtime principal (vai no projeto Componentes)';
  if (m.nonVisual) return 'não visual: não aparece no formulário';
  if (m.fixed) return 'só existe dentro do seu contentor (por exemplo um TPageControl)';
  if (m.type == 'TNavItem') return 'só existe dentro de uma TNavigationBar';
  return null;
}

// -----------------------------------------------------------------------------
// Processos com limite de tempo
// -----------------------------------------------------------------------------

/// O fim de um processo: o código (-1 se passou do limite e foi morto) e o que escreveu.
class Saida {
  const Saida(this.codigo, this.texto);
  final int codigo;
  final String texto;
  bool get passouDoLimite => codigo == -1;
}

/// Corre [exe] com [args] e mata a árvore toda (o flutter.bat e o gradlew lançam filhos) se
/// passar de [limite]. O ambiente leva o [ambienteSemRede] (sem ele, com [trancarArtefactos]
/// false: só o gradlew); com [ambiente], esse (o gradlew do Android em depuração, com o repositório
/// local do motor). [linha] recebe cada linha.
Future<Saida> correr(
  String exe,
  List<String> args, {
  required String cwd,
  required Duration limite,
  void Function(String linha)? linha,
  bool trancarArtefactos = true,
  Map<String, String>? ambiente,
}) async {
  final proc = await Process.start(exe, args,
      workingDirectory: cwd,
      runInShell: precisaShell(exe),
      environment: ambienteDoCorrer(ambiente: ambiente, trancarArtefactos: trancarArtefactos));
  final texto = StringBuffer();
  void ler(String l) {
    texto.writeln(l);
    linha?.call(l);
  }

  // O Gradle, o adb e o cmd nem sempre escrevem UTF-8 válido (codepage do Windows).
  const decoder = Utf8Decoder(allowMalformed: true);
  final a = proc.stdout.transform(decoder).transform(const LineSplitter()).listen(ler);
  final b = proc.stderr.transform(decoder).transform(const LineSplitter()).listen(ler);
  final codigo = await proc.exitCode.timeout(limite, onTimeout: () async {
    await matarArvore(proc.pid);
    return -1;
  });
  await Future.wait([a.asFuture<void>(), b.asFuture<void>()])
      .timeout(const Duration(seconds: 5), onTimeout: () => const []);
  return Saida(codigo, texto.toString());
}

/// Um passo que pediria uma descarga: o guião pára e isto vira uma PERGUNTA.
class PediriaDescarga implements Exception {
  PediriaDescarga(this.motivo);
  final String motivo;
  @override
  String toString() => 'pediria descarga: $motivo';
}

/// Uma falha de um passo do guião (com a saída, para o relatório).
class FalhaPasso implements Exception {
  FalhaPasso(this.passo, this.saida);
  final String passo;
  final String saida;
  @override
  String toString() => '$passo falhou';
}

/// Lança [PediriaDescarga] se o passo falhou por querer ir à rede, [FalhaPasso] se falhou
/// por outra razão (ou passou do limite de tempo); não faz nada se correu bem.
void verificarPasso(String passo, Saida s) {
  if (s.codigo == 0) return;
  final falta = faltaEmCache(s.texto);
  if (falta != null) throw PediriaDescarga('$passo: $falta');
  final motivo = s.passouDoLimite ? 'passou do limite de tempo e foi parado' : 'código ${s.codigo}';
  throw FalhaPasso('$passo ($motivo)', s.texto);
}

/// Se [exe] precisa da shell para correr: só os .bat e .cmd (o flutter.bat e o gradlew.bat). O
/// adb.exe e o emulator.exe correm sem ela (o cmd não lhes reinterpreta os argumentos).
bool precisaShell(String exe) {
  final ext = p.extension(exe).toLowerCase();
  return ext == '.bat' || ext == '.cmd';
}

/// O ambiente de um processo do [correr]: o [ambiente] dado, ou o [ambienteSemRede] (com
/// [trancarArtefactos] false, o do gradlew), sempre com NoDefaultCurrentDirectoryInExePath=1 no
/// Windows: os filhos dos .bat não vão buscar programas à pasta do projeto.
Map<String, String> ambienteDoCorrer({Map<String, String>? ambiente, bool trancarArtefactos = true}) =>
    safeEnvironment(ambiente ?? (trancarArtefactos ? ambienteSemRede : _ambienteGradle));

/// O programa e os argumentos que matam a árvore do processo [pid]: o taskkill do System32,
/// pelo caminho completo (um taskkill.exe na pasta do projeto nunca corre).
(String, List<String>) comandoMatarArvore(int pid) => (systemTool('taskkill'), ['/PID', '$pid', '/T', '/F']);

/// Mata o processo [pid] e os filhos dele.
Future<void> matarArvore(int pid) async {
  if (Platform.isWindows) {
    final (exe, args) = comandoMatarArvore(pid);
    await Process.run(exe, args, environment: safeEnvironment());
  } else {
    Process.killPid(pid, ProcessSignal.sigkill);
  }
}
