// Atualizações verificadas (m6-plataformas-1-3-2, parte 2), sem Flutter.
//
// O site publica um envelope JSON: {"manifesto": base64(bytes do JSON), "assinatura": base64(64 bytes)}.
// A assinatura Ed25519 é sobre [kPrefixoAssinatura] seguido dos bytes exatos do manifesto: não há forma
// canónica a acertar, e a chave não pode ser usada para fazer passar outra coisa por um manifesto.
// O IDE leva só a chave pública; a privada fica com o utilizador, fora do repositório.
// Nada aqui descarrega nem corre ficheiros: a interface descarrega só depois de o utilizador aceitar,
// e só corre um [SetupVerificado], que só [conferirSetup] cria.
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';

import '../l10n/marcas.dart';

/// O que a chave assina antes dos bytes do manifesto (separação de domínio).
const kPrefixoAssinatura = 'DartRAD-Studio-update-v1\n';

/// Os únicos sítios de onde se aceita descarregar um setup (sem outros subdomínios).
const kHostsAtualizacoes = {'vbcsoftsuite.com', 'dartrad.vbcsoftsuite.com'};

/// O maior prazo de validade de um manifesto (validoAte - emitidoEm).
const kPrazoMaximo = Duration(days: 30);

/// A plataforma e o canal deste IDE; um manifesto doutros não serve.
const kPlataforma = 'windows-x64';
const kCanal = 'estavel';

const _maxEnvelope = 64 * 1024;
const _maxManifesto = 16 * 1024;
const _maxTamanhoSetup = 1024 * 1024 * 1024;
const _maxBuild = 1 << 31;
const _maxNota = 4096;
const _maxNotas = 8;

/// Tolerância a um relógio local adiantado ou atrasado ao conferir as datas do manifesto.
const kFolgaRelogio = Duration(hours: 12);

/// O manifesto não é de confiança: assinatura errada, envelope estragado, fora de prazo ou campos inválidos.
class ManifestoInvalido implements Exception {
  ManifestoInvalido(this.motivo, [this.args = const []]);

  /// O motivo em português, com marcas {0}… para os valores de [args] (o ecrã passa-o por trf).
  final String motivo;
  final List<Object?> args;
  @override
  String toString() => 'Manifesto de atualização inválido: ${preencheMarcas(motivo, args)}';
}

/// O manifesto é válido e assinado, mas não traz nada mais novo do que a versão instalada:
/// o IDE está em dia. Só surge depois de a assinatura e os campos conferirem; o prazo não conta,
/// porque um manifesto que não traz nada novo nunca se instala.
class ManifestoSemNovidade extends ManifestoInvalido {
  ManifestoSemNovidade(this.versao, this.instalada)
      : super('a versão $versao não é mais nova do que a instalada ($instalada)');
  final VersaoApp versao;
  final VersaoApp instalada;
}

/// Uma versão como a do pubspec: `1.0.0+12` (o build é 0 quando falta).
class VersaoApp implements Comparable<VersaoApp> {
  const VersaoApp(this.partes, this.build);

  factory VersaoApp.ler(String texto) {
    final m = RegExp(r'^(\d{1,6})\.(\d{1,6})\.(\d{1,6})(?:\+(\d{1,10}))?$').firstMatch(texto.trim());
    if (m == null) throw FormatException('versão mal escrita', texto);
    return VersaoApp([for (var i = 1; i <= 3; i++) int.parse(m.group(i)!)], int.parse(m.group(4) ?? '0'));
  }

  final List<int> partes;
  final int build;

  @override
  int compareTo(VersaoApp outra) {
    for (var i = 0; i < 3; i++) {
      final d = partes[i].compareTo(outra.partes[i]);
      if (d != 0) return d;
    }
    return build.compareTo(outra.build);
  }

  bool operator <(VersaoApp o) => compareTo(o) < 0;
  bool operator >(VersaoApp o) => compareTo(o) > 0;
  @override
  bool operator ==(Object other) => other is VersaoApp && compareTo(other) == 0;
  @override
  int get hashCode => Object.hash(partes[0], partes[1], partes[2], build);
  @override
  String toString() => '${partes.join('.')}+$build';
}

/// O manifesto já verificado: só existe depois de a assinatura, o prazo e os campos conferirem.
class Manifesto {
  const Manifesto._(this.versao, this.url, this.tamanho, this.sha256, this.emitidoEm, this.validoAte, this._notas);

  final VersaoApp versao;
  final Uri url;
  final int tamanho;

  /// Em hexadecimal, minúsculas.
  final String sha256;
  final DateTime emitidoEm;
  final DateTime validoAte;
  final Map<String, String> _notas;

  /// As notas (texto simples, para mostrar sem formatação nem ligações) na língua pedida; noutra, as inglesas.
  String notas(String lingua) => _notas[lingua] ?? _notas['en'] ?? '';

  bool eAtualizacaoDe(VersaoApp instalada) => versao > instalada;

  /// O nome do ficheiro local: de um molde fixo, nunca do URL.
  String get nomeFicheiro => 'DartRAD_IDE_${versao.partes.join('.')}_${versao.build}_setup.exe';
}

/// Confere o envelope com [chavePublica] e devolve o manifesto.
///
/// Recusa (com [ManifestoInvalido]): sem chave pública; assinatura que não confere; fora do prazo
/// ([agora], com [kFolgaRelogio] de folga); outra plataforma ou outro canal; uma versão abaixo de
/// [maiorAceite], a maior que este IDE já aceitou (impede repetir um manifesto antigo).
Future<Manifesto> verificarManifesto(
  String envelope,
  List<int> chavePublica, {
  required DateTime agora,
  required VersaoApp instalada,
  VersaoApp? maiorAceite,
}) =>
    verificarManifestoComChaves(envelope, [chavePublica], agora: agora, instalada: instalada, maiorAceite: maiorAceite);

/// Como [verificarManifesto], mas com uma lista de chaves públicas (m6-plataformas-1-3-5): a atual (K0)
/// e as de reserva (K1…), para se poder trocar de chave sem deixar de aceitar os manifestos já emitidos.
/// Basta uma chave conferir. Recusa se a lista estiver vazia ou se alguma chave não tiver 32 bytes (uma
/// constante estragada é um erro, não se ignora em silêncio).
Future<Manifesto> verificarManifestoComChaves(
  String envelope,
  List<List<int>> chavesPublicas, {
  required DateTime agora,
  required VersaoApp instalada,
  VersaoApp? maiorAceite,
}) async {
  if (chavesPublicas.isEmpty || chavesPublicas.any((c) => c.length != 32)) {
    throw ManifestoInvalido('não há chave pública de atualizações');
  }
  if (envelope.length > _maxEnvelope) throw ManifestoInvalido('envelope grande demais');
  final List<int> bytes;
  final List<int> assinatura;
  try {
    final env = jsonDecode(envelope);
    if (env is! Map || env['manifesto'] is! String || env['assinatura'] is! String) {
      throw ManifestoInvalido('envelope sem manifesto ou sem assinatura');
    }
    bytes = base64Decode(env['manifesto'] as String);
    assinatura = base64Decode(env['assinatura'] as String);
  } on FormatException catch (e) {
    throw ManifestoInvalido('envelope mal formado ({0})', [e.message]);
  }
  if (assinatura.length != 64) throw ManifestoInvalido('assinatura com tamanho errado');
  if (bytes.isEmpty || bytes.length > _maxManifesto) throw ManifestoInvalido('manifesto vazio ou grande demais');
  final assinado = [...utf8.encode(kPrefixoAssinatura), ...bytes];
  var valida = false;
  for (final chave in chavesPublicas) {
    valida = await Ed25519().verify(
      assinado,
      signature: Signature(assinatura, publicKey: SimplePublicKey(chave, type: KeyPairType.ed25519)),
    );
    if (valida) break;
  }
  if (!valida) throw ManifestoInvalido('a assinatura não confere com a chave do DartRAD IDE');
  final m = _lerCampos(bytes);
  // Antes das datas: um manifesto assinado da versão instalada (ou anterior) quer dizer «em dia»,
  // mesmo fora do prazo; nunca devolve um Manifesto, por isso nada se instala.
  if (!m.eAtualizacaoDe(instalada)) {
    throw ManifestoSemNovidade(m.versao, instalada);
  }
  if (agora.isBefore(m.emitidoEm.subtract(kFolgaRelogio))) {
    throw ManifestoInvalido('emitido no futuro: confere o relógio do computador');
  }
  if (agora.isAfter(m.validoAte.add(kFolgaRelogio))) {
    throw ManifestoInvalido('fora do prazo: o site deve ter um manifesto mais recente (ou confere o relógio)');
  }
  if (maiorAceite != null && m.versao < maiorAceite) {
    throw ManifestoInvalido('versão {0} abaixo da {1}, já aceite: manifesto antigo repetido', [m.versao, maiorAceite]);
  }
  return m;
}

Manifesto _lerCampos(List<int> bytes) {
  final Object? dados;
  try {
    dados = jsonDecode(utf8.decode(bytes));
  } on FormatException catch (e) {
    throw ManifestoInvalido('manifesto mal formado ({0})', [e.message]);
  }
  if (dados is! Map<String, Object?>) throw ManifestoInvalido('o manifesto não é um objeto JSON');
  final mapa = dados;
  T campo<T>(String nome) {
    final v = mapa[nome];
    if (v is! T) throw ManifestoInvalido('falta o campo "{0}" ou tem o tipo errado', [nome]);
    return v;
  }

  if (campo<String>('tipo') != 'dartrad-update') throw ManifestoInvalido('não é um manifesto de atualização');
  if (campo<String>('plataforma') != kPlataforma) throw ManifestoInvalido('manifesto para outra plataforma');
  if (campo<String>('canal') != kCanal) throw ManifestoInvalido('manifesto de outro canal');
  final texto = campo<String>('versao');
  final build = campo<int>('build');
  if (build < 0 || build >= _maxBuild) throw ManifestoInvalido('build fora dos limites');
  final VersaoApp versao;
  try {
    versao = VersaoApp.ler('$texto+$build');
  } on FormatException {
    throw ManifestoInvalido('versão mal escrita: "{0}"', [texto]);
  }
  final url = Uri.tryParse(campo<String>('url'));
  if (url == null || !urlPermitido(url)) throw ManifestoInvalido('o setup só pode vir de {0}', [kHostsAtualizacoes.map((h) => 'https://$h').join(', ')]);
  final tamanho = campo<int>('tamanho');
  if (tamanho <= 0 || tamanho > _maxTamanhoSetup) throw ManifestoInvalido('tamanho fora dos limites');
  final sha = campo<String>('sha256').toLowerCase();
  if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(sha)) throw ManifestoInvalido('SHA-256 inválido');
  final emitido = DateTime.tryParse(campo<String>('emitidoEm'));
  final valido = DateTime.tryParse(campo<String>('validoAte'));
  if (emitido == null || valido == null || !emitido.isUtc || !valido.isUtc || !valido.isAfter(emitido)) {
    throw ManifestoInvalido('datas inválidas (UTC, com validoAte depois de emitidoEm)');
  }
  if (valido.difference(emitido) > kPrazoMaximo) throw ManifestoInvalido('prazo de validade acima de 30 dias');
  final notas = campo<Map<String, Object?>>('notas');
  if (notas.length > _maxNotas) throw ManifestoInvalido('notas a mais');
  final lingua = RegExp(r'^[a-z]{2}(-[A-Za-z]{2})?$');
  final texto2 = <String, String>{};
  for (final e in notas.entries) {
    final v = e.value;
    if (!lingua.hasMatch(e.key) || v is! String || v.length > _maxNota) throw ManifestoInvalido('nota inválida: "{0}"', [e.key]);
    texto2[e.key] = v;
  }
  return Manifesto._(versao, url, tamanho, sha, emitido, valido, texto2);
}

/// Só https, sem porta nem credenciais nem fragmento, num dos [kHostsAtualizacoes] (lista fechada).
/// A descarga confere com isto também cada redireccionamento.
bool urlPermitido(Uri url) =>
    url.scheme == 'https' &&
    (!url.hasPort || url.port == 443) &&
    url.userInfo.isEmpty &&
    !url.hasFragment &&
    kHostsAtualizacoes.contains(url.host);

/// Um setup descarregado que conferiu com o manifesto: o único que a interface pode correr.
class SetupVerificado {
  const SetupVerificado._(this.ficheiro, this.manifesto);
  final File ficheiro;
  final Manifesto manifesto;
}

/// Confere o ficheiro já gravado e fechado (deve estar numa pasta nova e privada, e correr-se logo a
/// seguir): o tamanho e o SHA-256 do manifesto, lidos do disco aos bocados. Devolve o
/// [SetupVerificado], ou o motivo da recusa.
Future<(SetupVerificado?, String?)> conferirSetup(File ficheiro, Manifesto m) async {
  if (!ficheiro.existsSync()) return (null, 'o ficheiro descarregado não existe');
  final tamanho = ficheiro.lengthSync();
  if (tamanho != m.tamanho) return (null, 'o tamanho não confere com o do manifesto');
  final sink = Sha256().newHashSink();
  await for (final bocado in ficheiro.openRead()) {
    sink.add(bocado);
  }
  sink.close();
  final hash = (await sink.hash()).bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  if (hash != m.sha256) return (null, 'o SHA-256 não confere');
  return (SetupVerificado._(ficheiro, m), null);
}

/// Procura no máximo uma vez por dia, e nunca com a opção desligada. Uma última data no futuro
/// (o relógio andou para trás) não conta.
bool deveProcurar({required bool ligado, required DateTime? ultima, required DateTime agora}) {
  if (!ligado) return false;
  if (ultima == null || ultima.isAfter(agora)) return true;
  return agora.difference(ultima) >= const Duration(days: 1);
}
