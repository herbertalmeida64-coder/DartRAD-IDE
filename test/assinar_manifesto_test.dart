// A ferramenta de publicar atualizações (tool/assinar_manifesto.dart): o que ela assina tem de
// passar no verificarManifesto do IDE. Só chaves geradas na hora; nenhuma chave real no repositório.
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:dartrad_studio/core/atualizacoes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/assinar_manifesto.dart';

const _bytes = [1, 2, 3, 4, 5, 6];

void main() {
  late Directory repo;
  late Directory fora;
  setUp(() {
    repo = Directory.systemTemp.createTempSync('dartrad_repo_');
    fora = Directory.systemTemp.createTempSync('dartrad_chaves_');
  });
  tearDown(() {
    for (final d in [repo, fora]) {
      if (d.existsSync()) d.deleteSync(recursive: true);
    }
  });

  final agora = DateTime.utc(2026, 12, 7, 12);
  const url = 'https://vbcsoftsuite.com/descargas/DartRAD_Studio_1.0.1_setup.exe';

  Future<(List<int>, File)> chaves() async {
    final privada = File(p.join(fora.path, 'privada.key'));
    final publica = await gerarChaves(privada, raizRepositorio: repo);
    return (publica, privada);
  }

  File setup() => File(p.join(fora.path, 'setup.exe'))..writeAsBytesSync(_bytes);

  Future<String> assinar(File privada, {int dias = 14, String u = url, String versao = '1.0.1'}) =>
      assinarManifesto(
        setup: setup(),
        privada: privada,
        versao: versao,
        build: 13,
        url: u,
        notas: const {'pt': 'Correções.', 'en': 'Fixes.'},
        dias: dias,
        agora: agora,
        raizRepositorio: repo,
      );

  test('o manifesto assinado passa no verificarManifesto do IDE', () async {
    final (publica, privada) = await chaves();
    final envelope = await assinar(privada);
    final m = await verificarManifesto(envelope, publica, agora: agora, instalada: VersaoApp.ler('1.0.0+12'));
    final sha = (await Sha256().hash(_bytes)).bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    expect(m.versao.toString(), '1.0.1+13');
    expect(m.tamanho, _bytes.length);
    expect(m.sha256, sha);
    expect(m.url.toString(), url);
    expect(m.validoAte.difference(m.emitidoEm), const Duration(days: 14));
    expect(m.notas('pt'), 'Correções.');
  });

  test('outra chave pública recusa o manifesto', () async {
    final (_, privada) = await chaves();
    final outra = await gerarChaves(File(p.join(fora.path, 'outra.key')), raizRepositorio: repo);
    final envelope = await assinar(privada);
    await expectLater(
      verificarManifesto(envelope, outra, agora: agora, instalada: VersaoApp.ler('1.0.0+12')),
      throwsA(isA<ManifestoInvalido>()),
    );
  });

  test('a chave privada fica só no caminho dado, e a ferramenta não a sobrescreve', () async {
    final (_, privada) = await chaves();
    expect(base64Decode(privada.readAsStringSync().trim()).length, 32);
    final antes = privada.readAsStringSync();
    await expectLater(gerarChaves(privada, raizRepositorio: repo), throwsA(isA<ErroAssinatura>()));
    expect(privada.readAsStringSync(), antes);
  });

  test('recusa gravar ou ler a chave privada dentro do repositório', () async {
    final dentro = File(p.join(repo.path, 'tool', 'privada.key'));
    await expectLater(gerarChaves(dentro, raizRepositorio: repo), throwsA(isA<ErroAssinatura>()));
    expect(dentro.existsSync(), isFalse);
    final (_, privada) = await chaves();
    final copia = privada.copySync(p.join(repo.path, 'copia.key'));
    await expectLater(assinar(copia), throwsA(isA<ErroAssinatura>()));
  });

  test('recusa uma junction de fora que aponta para dentro do repositório', () async {
    final ponte = Link(p.join(fora.path, 'ponte'))..createSync(repo.path);
    final privada = File(p.join(ponte.path, 'privada.key'));
    await expectLater(gerarChaves(privada, raizRepositorio: repo), throwsA(isA<ErroAssinatura>()));
    expect(File(p.join(repo.path, 'privada.key')).existsSync(), isFalse);
  });

  test('recusa uma pasta com .git acima', () async {
    Directory(p.join(fora.path, 'outro', '.git')).createSync(recursive: true);
    final privada = File(p.join(fora.path, 'outro', 'chaves', 'privada.key'));
    await expectLater(gerarChaves(privada, raizRepositorio: repo), throwsA(isA<ErroAssinatura>()));
  });

  test('recusa prazo fora de 1..30 dias, URL fora da lista e versão mal escrita', () async {
    final (_, privada) = await chaves();
    await expectLater(assinar(privada, dias: 31), throwsA(isA<ErroAssinatura>()));
    await expectLater(assinar(privada, dias: 0), throwsA(isA<ErroAssinatura>()));
    await expectLater(assinar(privada, u: 'https://evil.example/x.exe'), throwsA(isA<ErroAssinatura>()));
    await expectLater(assinar(privada, versao: '1.0'), throwsA(isA<ErroAssinatura>()));
  });

  test('uma chave privada estragada é recusada com motivo', () async {
    final ma = File(p.join(fora.path, 'ma.key'))..writeAsStringSync('nada disto é base64!');
    await expectLater(assinar(ma), throwsA(isA<ErroAssinatura>()));
  });

  test('chavePublicaEmDart dá a linha para embutir no IDE', () {
    expect(chavePublicaEmDart(List.generate(32, (i) => i)), startsWith('const kChavePublicaAtualizacoes = <int>[0, 1, 2,'));
  });
}
