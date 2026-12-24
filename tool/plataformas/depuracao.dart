// O Android em depuração da 1-3-1 (m6-plataformas-1-3-1): a descarga 1 B, DECISÃO do Líder. Só os
// dois artefactos de depuração do motor cf636b1 (io.flutter:flutter_embedding_debug e
// io.flutter:x86_64_debug, cada um com o jar e o pom), de download.flutter.io, para um repositório
// Maven local. O plugin do Flutter no Gradle monta o repositório do motor com o
// FLUTTER_STORAGE_BASE_URL ("$base/download.flutter.io", FlutterPlugin.kt): com ele a apontar para a
// pasta local, o `gradlew assembleDebug --offline` encontra os artefactos sem rede. Cada ficheiro
// descarregado fica registado com o nome, o tamanho e o SHA-256 (o ficheiro [ficheiroRegisto]), e a
// compilação só usa o repositório se cada ficheiro ainda bater com o registo.
//
// O registo prova que os ficheiros não mudaram desde a descarga, não que vieram autênticos: o
// SHA-256 é o do que chegou (por HTTPS, do endereço do Flutter, sem seguir redirecionamentos).
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;

import 'comum.dart';

/// O único motor para que a decisão 1 B vale.
const motorAutorizado = 'cf636b1dfb818dd6a3ff16e390e93b1a036969c8';

/// De onde o plugin do Flutter os vai buscar (o DEFAULT_MAVEN_HOST mais download.flutter.io).
const _origem = 'https://storage.googleapis.com/download.flutter.io';

/// Os dois artefactos autorizados.
const _artefactos = ['flutter_embedding_debug', 'x86_64_debug'];

/// O registo da descarga, na raiz do repositório local: uma linha por ficheiro, com o nome, o
/// tamanho em bytes e o SHA-256, separados por tabulação.
const ficheiroRegisto = 'descarga-1B.tsv';

/// O tempo máximo de cada ficheiro, do pedido ao último byte.
const _limitePorFicheiro = Duration(minutes: 10);

/// Um ficheiro do repositório do motor: o [nome], o [url] de onde vem e o [caminho] relativo no
/// repositório local (o do Maven, por baixo de download.flutter.io).
class ArtefactoMotor {
  const ArtefactoMotor(this.nome, this.url, this.caminho);
  final String nome;
  final String url;
  final String caminho;
}

/// O motor do Flutter em [raizFlutter]: o bin/cache/engine.stamp, que é o que o plugin do Gradle usa
/// na versão dos artefactos; sem ele, o bin/internal/engine.version. Se os dois divergirem (um
/// `flutter upgrade` sem `flutter precache`), pára: o Gradle pediria outra versão.
String motorDoFlutter(String raizFlutter) {
  final versao = File(p.join(raizFlutter, 'bin', 'internal', 'engine.version')).readAsStringSync().trim();
  final stamp = File(p.join(raizFlutter, 'bin', 'cache', 'engine.stamp'));
  if (!stamp.existsSync()) return versao;
  final s = stamp.readAsStringSync().trim();
  if (s != versao) {
    throw PediriaDescarga('o engine.stamp ($s) não é o engine.version ($versao): a cache do Flutter está '
        'desatualizada (o flutter precache iria descarregar)');
  }
  return s;
}

/// O realm do motor (bin/cache/engine.realm); vazio sem o ficheiro. Com um realm, o plugin vai a
/// outro endereço, que a decisão 1 B não cobre.
String realmDoFlutter(String raizFlutter) {
  final f = File(p.join(raizFlutter, 'bin', 'cache', 'engine.realm'));
  return f.existsSync() ? f.readAsStringSync().trim() : '';
}

/// Pára (vira PERGUNTA) se o [motor] não é o autorizado ou se há um [realm].
void exigirAutorizado(String motor, String realm) {
  if (motor != motorAutorizado) {
    throw PediriaDescarga('o motor do Flutter é $motor; a decisão 1 B só cobre o $motorAutorizado');
  }
  if (realm.isNotEmpty) {
    throw PediriaDescarga('o Flutter tem o realm "$realm": os artefactos viriam de outro endereço');
  }
}

/// Os quatro ficheiros da descarga 1 B para o [motor]: o pom e o jar de cada artefacto.
List<ArtefactoMotor> artefactosDepuracao(String motor) => [
  for (final a in _artefactos)
    for (final ext in ['pom', 'jar'])
      ArtefactoMotor(
        '$a-1.0.0-$motor.$ext',
        '$_origem/io/flutter/$a/1.0.0-$motor/$a-1.0.0-$motor.$ext',
        p.join('download.flutter.io', 'io', 'flutter', a, '1.0.0-$motor', '$a-1.0.0-$motor.$ext'),
      ),
];

/// Se [url] é um dos quatro: o resto não se descarrega (uma guarda para mudanças futuras do código).
bool urlAutorizada(String url, String motor) => artefactosDepuracao(motor).any((x) => x.url == url);

/// O SHA-256 de [bytes], em hexadecimal.
Future<String> _sha256(List<int> bytes) async {
  final h = await Sha256().hash(bytes);
  return h.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

/// A linha do registo de um ficheiro: o nome, o tamanho e o SHA-256 (em hexadecimal).
Future<String> linhaRegisto(String nome, List<int> bytes) async => '$nome\t${bytes.length}\t${await _sha256(bytes)}';

/// O registo do repositório [repo]: o nome e a linha inteira de cada ficheiro.
Map<String, String> lerRegisto(String repo) {
  final f = File(p.join(repo, ficheiroRegisto));
  if (!f.existsSync()) return const {};
  return {
    for (final l in f.readAsLinesSync())
      if (l.split('\t') case [final nome, _, _]) nome: l,
  };
}

/// Se o repositório local tem os quatro ficheiros e o registo os tem a todos (sem os conferir).
bool repositorioPronto(String repo, String motor) {
  final reg = lerRegisto(repo);
  return artefactosDepuracao(motor).every((x) => File(p.join(repo, x.caminho)).existsSync() && reg.containsKey(x.nome));
}

/// A linha do registo de [x], se o ficheiro está no repositório e ainda bate com ela (o tamanho e o
/// SHA-256); null se falta, se não está no [registo] ou se foi mexido. Nunca refaz a linha a partir
/// do que está no disco: um ficheiro trocado não passa a contar como bom.
Future<String?> linhaGuardada(String repo, ArtefactoMotor x, Map<String, String> registo) async {
  final esperada = registo[x.nome];
  final f = File(p.join(repo, x.caminho));
  if (esperada == null || !f.existsSync()) return null;
  return await linhaRegisto(x.nome, f.readAsBytesSync()) == esperada ? esperada : null;
}

/// [repositorioPronto] e cada ficheiro ainda com o tamanho e o SHA-256 do registo (não foi mexido).
Future<bool> repositorioConfere(String repo, String motor) async {
  final reg = lerRegisto(repo);
  for (final x in artefactosDepuracao(motor)) {
    if (await linhaGuardada(repo, x, reg) == null) return false;
  }
  return true;
}

/// O ambiente do `gradlew assembleDebug`: o repositório do motor na pasta [repo] (o plugin junta
/// "/download.flutter.io" ao FLUTTER_STORAGE_BASE_URL, por isso sem barra no fim).
Map<String, String> ambienteGradleDepuracao(String repo) {
  var base = Uri.directory(p.absolute(repo), windows: Platform.isWindows).toString();
  while (base.endsWith('/')) {
    base = base.substring(0, base.length - 1);
  }
  return {'FLUTTER_SUPPRESS_ANALYTICS': 'true', 'NO_COLOR': '1', 'FLUTTER_STORAGE_BASE_URL': base};
}

/// O ambiente do gradlew para compilar: em [release], null (o de sempre: os artefactos de release
/// estão na cache do Gradle); em depuração, o do repositório local [repo], que tem de estar completo
/// e conferir com o registo — senão pára (vira PERGUNTA) com o comando que o prepara.
Future<Map<String, String>?> ambienteDaCompilacao({
  required bool release,
  required String repo,
  required String motor,
}) async {
  if (release) return null;
  const comando = '`dart run tool/verificar_plataformas.dart descarregar-depuracao`';
  if (!repositorioPronto(repo, motor)) {
    throw PediriaDescarga('o Android em depuração precisa dos artefactos do motor em $repo: com o "sim" da '
        'decisão 1 B, corre $comando');
  }
  if (!await repositorioConfere(repo, motor)) {
    throw PediriaDescarga('o repositório do motor em $repo não confere com o registo (um ficheiro mexido ou '
        'cortado): volta a correr $comando');
  }
  return ambienteGradleDepuracao(repo);
}

/// Recusa um corpo de [tamanho] bytes para [nome]: vazio, ou diferente do Content-Length [anunciado]
/// (-1 = sem ele).
void validarCorpo(String nome, int tamanho, int anunciado) {
  if (tamanho == 0) throw FalhaPasso('descarga 1 B', '$nome: veio vazio');
  if (anunciado >= 0 && tamanho != anunciado) {
    throw FalhaPasso('descarga 1 B', '$nome: vieram $tamanho bytes de $anunciado anunciados');
  }
}

/// Um ficheiro: o pedido (sem seguir redirecionamentos: só o endereço autorizado responde) e o corpo.
Future<Uint8List> _descarregarUm(HttpClient cliente, ArtefactoMotor x) async {
  final pedido = await cliente.getUrl(Uri.parse(x.url));
  pedido.followRedirects = false;
  final resposta = await pedido.close();
  if (resposta.statusCode != HttpStatus.ok) {
    await resposta.drain<void>();
    throw FalhaPasso('descarga 1 B', '${x.url}: HTTP ${resposta.statusCode} (só se aceita o 200, sem redirecionar)');
  }
  final corpo = BytesBuilder(copy: false);
  await resposta.forEach(corpo.add);
  final bytes = corpo.takeBytes();
  validarCorpo(x.nome, bytes.length, resposta.contentLength);
  return bytes;
}

/// A descarga 1 B: os quatro ficheiros do motor de [raizFlutter] para [repo], com o registo. Só
/// corre com o "sim" do utilizador (a decisão 1 B) e na vez da máquina; nada mais é descarregado.
/// Um ficheiro que já esteja no repositório e bata com o registo não se volta a descarregar; um que
/// não bata descarrega-se de novo. O registo escreve-se a cada ficheiro.
Future<void> descarregarDepuracao(String repo, String raizFlutter, {void Function(String)? linha}) async {
  final motor = motorDoFlutter(raizFlutter);
  exigirAutorizado(motor, realmDoFlutter(raizFlutter));
  final reg = lerRegisto(repo);
  final linhas = <String>[];
  void gravarRegisto() => File(p.join(repo, ficheiroRegisto))
    ..parent.createSync(recursive: true)
    ..writeAsStringSync('${linhas.join('\n')}\n');
  final cliente = HttpClient()..connectionTimeout = const Duration(seconds: 30);
  try {
    for (final x in artefactosDepuracao(motor)) {
      final guardada = await linhaGuardada(repo, x, reg);
      if (guardada != null) {
        linhas.add(guardada);
        continue;
      }
      if (!urlAutorizada(x.url, motor)) throw PediriaDescarga('fora da decisão 1 B: ${x.url}');
      final bytes = await _descarregarUm(cliente, x).timeout(_limitePorFicheiro);
      // Primeiro num ficheiro ao lado, e só no fim no lugar (uma descarga a meio não fica a contar).
      final destino = File(p.join(repo, x.caminho));
      destino.parent.createSync(recursive: true);
      final parcial = File('${destino.path}.parcial')..writeAsBytesSync(bytes, flush: true);
      parcial.renameSync(destino.path);
      final l = await linhaRegisto(x.nome, bytes);
      linhas.add(l);
      gravarRegisto();
      linha?.call('descarregado: $l');
    }
  } finally {
    cliente.close(force: true);
  }
  gravarRegisto();
}
