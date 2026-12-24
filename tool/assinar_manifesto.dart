// Publicar uma atualização do DartRAD IDE: gera o par de chaves e assina o estavel.json.
//
//   dart run tool/assinar_manifesto.dart gerar-chaves --privada <ficheiro>
//   dart run tool/assinar_manifesto.dart assinar --setup <exe> --privada <ficheiro>
//        --versao 1.0.1 --build 13 --url https://vbcsoftsuite.com/... [--dias 14]
//        --nota pt="Correções." --nota en="Fixes." --saida <estavel.json> [--substituir]
//
// A chave privada nunca vive num repositório git: a ferramenta recusa gravá-la ou lê-la numa
// pasta dentro deste projeto ou dentro de qualquer repositório (procura .git acima dela).
// Guarda-a fora, de preferência num disco cifrado, e faz uma cópia de segurança offline: perdê-la
// obriga a publicar um IDE novo com outra chave pública.
// O envelope gerado passa por verificarManifesto (o mesmo código do IDE) antes de ser gravado.
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:dartrad_studio/core/atualizacoes.dart';
import 'package:path/path.dart' as p;

const _diasPorOmissao = 14;

/// Um pedido que a ferramenta recusa, com o motivo para o utilizador.
class ErroAssinatura implements Exception {
  ErroAssinatura(this.motivo);
  final String motivo;
  @override
  String toString() => motivo;
}

/// O caminho real: segue symlinks e junctions no antepassado mais próximo que exista.
String _real(String caminho) {
  var base = p.canonicalize(p.absolute(caminho));
  final resto = <String>[];
  while (FileSystemEntity.typeSync(base) == FileSystemEntityType.notFound) {
    final acima = p.dirname(base);
    if (acima == base) break;
    resto.insert(0, p.basename(base));
    base = acima;
  }
  final resolvido = FileSystemEntity.typeSync(base) == FileSystemEntityType.notFound
      ? base
      : Directory(base).resolveSymbolicLinksSync();
  return p.canonicalize(p.joinAll([resolvido, ...resto]));
}

/// Recusa [ficheiro] se estiver dentro de [raizRepositorio] ou de qualquer repositório git
/// (com symlinks e junctions resolvidos).
void _foraDoRepositorio(File ficheiro, Directory raizRepositorio) {
  final alvo = _real(ficheiro.path);
  final raiz = _real(raizRepositorio.path);
  if (p.equals(alvo, raiz) || p.isWithin(raiz, alvo)) {
    throw ErroAssinatura('a chave privada não pode estar dentro do projeto ($raiz)');
  }
  var pasta = p.dirname(alvo);
  while (true) {
    if (FileSystemEntity.typeSync(p.join(pasta, '.git')) != FileSystemEntityType.notFound) {
      throw ErroAssinatura('a chave privada não pode estar dentro de um repositório git ($pasta)');
    }
    final acima = p.dirname(pasta);
    if (acima == pasta) return;
    pasta = acima;
  }
}

/// Gera um par Ed25519, grava a semente privada (base64) em [privada] e devolve a chave pública.
/// Não sobrescreve um ficheiro que já exista.
Future<List<int>> gerarChaves(File privada, {required Directory raizRepositorio}) async {
  _foraDoRepositorio(privada, raizRepositorio);
  if (FileSystemEntity.typeSync(privada.path, followLinks: false) != FileSystemEntityType.notFound) {
    throw ErroAssinatura('${privada.path} já existe: não sobrescrevo uma chave');
  }
  privada.parent.createSync(recursive: true);
  _foraDoRepositorio(privada, raizRepositorio); // de novo, já com as pastas criadas
  privada.createSync(exclusive: true);
  try {
    _soParaMim(privada);
    final par = await Ed25519().newKeyPair();
    privada.writeAsStringSync('${base64Encode(await par.extractPrivateKeyBytes())}\n', flush: true);
    return (await par.extractPublicKey()).bytes;
  } on Object {
    if (privada.existsSync()) privada.deleteSync();
    rethrow;
  }
}

/// No Windows, tira as permissões herdadas: só o utilizador atual lê e escreve a chave.
void _soParaMim(File f) {
  if (!Platform.isWindows) return;
  final utilizador = Platform.environment['USERNAME'];
  if (utilizador == null || utilizador.isEmpty) throw ErroAssinatura('não sei o nome do utilizador para proteger a chave');
  final r = Process.runSync('icacls', [f.path, '/inheritance:r', '/grant:r', '$utilizador:(R,W)']);
  if (r.exitCode != 0) throw ErroAssinatura('não consegui restringir as permissões da chave (icacls: ${r.exitCode})');
}

Future<SimpleKeyPair> _lerChave(File privada, Directory raizRepositorio) async {
  _foraDoRepositorio(privada, raizRepositorio);
  if (!privada.existsSync()) throw ErroAssinatura('não encontro a chave privada em ${privada.path}');
  final List<int> semente;
  try {
    semente = base64Decode(privada.readAsStringSync().trim());
  } on FormatException {
    throw ErroAssinatura('a chave privada em ${privada.path} não é base64');
  }
  if (semente.length != 32) throw ErroAssinatura('a chave privada em ${privada.path} não tem 32 bytes');
  return Ed25519().newKeyPairFromSeed(semente);
}

Future<String> _sha256(File f) async {
  final sink = Sha256().newHashSink();
  await for (final bocado in f.openRead()) {
    sink.add(bocado);
  }
  sink.close();
  return (await sink.hash()).bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

/// Assina o manifesto de [setup] e devolve o envelope (o conteúdo do estavel.json), já conferido
/// com [verificarManifesto], como o IDE o conferirá.
Future<String> assinarManifesto({
  required File setup,
  required File privada,
  required String versao,
  required int build,
  required String url,
  required Map<String, String> notas,
  required int dias,
  required DateTime agora,
  required Directory raizRepositorio,
}) async {
  if (dias < 1 || Duration(days: dias) > kPrazoMaximo) {
    throw ErroAssinatura('--dias tem de ficar entre 1 e ${kPrazoMaximo.inDays}');
  }
  try {
    VersaoApp.ler('$versao+$build');
  } on FormatException {
    throw ErroAssinatura('versão mal escrita: "$versao" (quero x.y.z) ou build "$build"');
  }
  final uri = Uri.tryParse(url);
  if (uri == null || !urlPermitido(uri)) {
    throw ErroAssinatura('o URL tem de ser https://${kHostsAtualizacoes.join(' ou https://')}/…');
  }
  if (!setup.existsSync()) throw ErroAssinatura('não encontro o setup em ${setup.path}');
  if (!notas.containsKey('en')) throw ErroAssinatura('falta pelo menos a nota inglesa (--nota en=…)');
  final par = await _lerChave(privada, raizRepositorio);
  final emitido = agora.toUtc();
  final bytes = utf8.encode(jsonEncode({
    'tipo': 'dartrad-update',
    'plataforma': kPlataforma,
    'canal': kCanal,
    'versao': versao,
    'build': build,
    'url': url,
    'tamanho': setup.lengthSync(),
    'sha256': await _sha256(setup),
    'emitidoEm': emitido.toIso8601String(),
    'validoAte': emitido.add(Duration(days: dias)).toIso8601String(),
    'notas': notas,
  }));
  final assinatura = await Ed25519().sign([...utf8.encode(kPrefixoAssinatura), ...bytes], keyPair: par);
  final envelope = jsonEncode({'manifesto': base64Encode(bytes), 'assinatura': base64Encode(assinatura.bytes)});
  try {
    await verificarManifesto(envelope, (await par.extractPublicKey()).bytes,
        agora: emitido, instalada: const VersaoApp([0, 0, 0], 0));
  } on ManifestoInvalido catch (e) {
    throw ErroAssinatura('o IDE recusaria este manifesto: ${e.motivo}');
  }
  return envelope;
}

/// A linha para colar no IDE com a chave pública.
String chavePublicaEmDart(List<int> publica) => 'const kChavePublicaAtualizacoes = <int>[${publica.join(', ')}];';

Map<String, List<String>> _opcoes(List<String> args) {
  final r = <String, List<String>>{};
  for (var i = 0; i < args.length; i++) {
    final a = args[i];
    if (!a.startsWith('--')) throw ErroAssinatura('argumento inesperado: $a');
    final nome = a.substring(2);
    if (nome == 'substituir') {
      r[nome] = const ['sim'];
      continue;
    }
    if (i + 1 >= args.length) throw ErroAssinatura('falta o valor de $a');
    (r[nome] ??= []).add(args[++i]);
  }
  return r;
}

String _uma(Map<String, List<String>> o, String nome) {
  final v = o[nome];
  if (v == null || v.length != 1) throw ErroAssinatura('indica --$nome uma vez');
  return v.single;
}

Directory _raizDoProjeto() {
  final raiz = Directory(p.dirname(p.dirname(p.fromUri(Platform.script))));
  if (!File(p.join(raiz.path, 'pubspec.yaml')).existsSync()) {
    throw ErroAssinatura('corre a ferramenta a partir do projeto: dart run tool/assinar_manifesto.dart');
  }
  return raiz;
}

Future<void> _gerar(Map<String, List<String>> o) async {
  final caminho = _uma(o, 'privada');
  final publica = await gerarChaves(File(caminho), raizRepositorio: _raizDoProjeto());
  stdout
    ..writeln('Chave privada gravada em $caminho. Guarda-a fora do repositório e faz uma cópia offline.')
    ..writeln('Chave pública (base64): ${base64Encode(publica)}')
    ..writeln('Para embutir no IDE:')
    ..writeln(chavePublicaEmDart(publica));
}

Future<void> _assinar(Map<String, List<String>> o) async {
  final build = int.tryParse(_uma(o, 'build'));
  if (build == null) throw ErroAssinatura('--build tem de ser um número');
  final dias = o.containsKey('dias') ? int.tryParse(_uma(o, 'dias')) : _diasPorOmissao;
  if (dias == null) throw ErroAssinatura('--dias tem de ser um número');
  final notas = <String, String>{};
  for (final n in o['nota'] ?? const <String>[]) {
    final i = n.indexOf('=');
    if (i < 1) throw ErroAssinatura('--nota quer lingua=texto, por exemplo en="Fixes."');
    notas[n.substring(0, i)] = n.substring(i + 1);
  }
  final saida = File(_uma(o, 'saida'));
  if (saida.existsSync() && !o.containsKey('substituir')) {
    throw ErroAssinatura('${saida.path} já existe: junta --substituir para o trocar');
  }
  final envelope = await assinarManifesto(
    setup: File(_uma(o, 'setup')),
    privada: File(_uma(o, 'privada')),
    versao: _uma(o, 'versao'),
    build: build,
    url: _uma(o, 'url'),
    notas: notas,
    dias: dias,
    agora: DateTime.now().toUtc(),
    raizRepositorio: _raizDoProjeto(),
  );
  final temp = File('${saida.path}.tmp')..writeAsStringSync(envelope, flush: true);
  temp.renameSync(saida.path);
  stdout.writeln('Manifesto assinado e conferido em ${saida.path} (válido por $dias dias).');
}

Future<void> main(List<String> args) async {
  try {
    if (args.isEmpty) throw ErroAssinatura('uso: gerar-chaves --privada <f> | assinar --setup <exe> --privada <f> ...');
    final o = _opcoes(args.skip(1).toList());
    switch (args.first) {
      case 'gerar-chaves':
        await _gerar(o);
      case 'assinar':
        await _assinar(o);
      default:
        throw ErroAssinatura('comando desconhecido: ${args.first}');
    }
  } on ErroAssinatura catch (e) {
    stderr.writeln('Recusado: $e');
    exitCode = 2;
  }
}
