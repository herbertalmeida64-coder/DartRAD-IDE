// Chave de reserva nas atualizações (m6-plataformas-1-3-5): o IDE aceita uma lista de chaves
// públicas (K0 atual, K1 de reserva). Basta uma conferir; outra chave, uma assinatura errada ou uma
// versão abaixo da já aceite são recusadas. As chaves destes testes nascem e morrem em memória; a K1
// verdadeira é gerada pelo Líder, offline, e só a pública entra em kChavesReservaAtualizacoes.
import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:dartrad_studio/core/atualizacoes.dart';
import 'package:dartrad_studio/ide/procurar_atualizacoes.dart';
import 'package:flutter_test/flutter_test.dart';

final _agora = DateTime.utc(2026, 12, 8);
final _instalada = VersaoApp.ler('1.0.0+12');

Future<String> _envelope(SimpleKeyPair chave, {String versao = '1.0.1', int build = 13}) async {
  final bytes = utf8.encode(jsonEncode({
    'tipo': 'dartrad-update',
    'plataforma': 'windows-x64',
    'canal': 'estavel',
    'versao': versao,
    'build': build,
    'url': 'https://vbcsoftsuite.com/descargas/DartRAD_Studio_${versao}_setup.exe',
    'tamanho': 5,
    'sha256': 'a' * 64,
    'emitidoEm': '2026-12-07T10:00:00Z',
    'validoAte': '2026-12-21T10:00:00Z',
    'notas': {'pt': 'Correções.', 'en': 'Fixes.'},
  }));
  final assinatura = await Ed25519().sign([...utf8.encode(kPrefixoAssinatura), ...bytes], keyPair: chave);
  return jsonEncode({'manifesto': base64Encode(bytes), 'assinatura': base64Encode(assinatura.bytes)});
}

Future<List<int>> _publica(SimpleKeyPair k) async => (await k.extractPublicKey()).bytes;

void main() {
  late SimpleKeyPair k0;
  late SimpleKeyPair k1;
  late SimpleKeyPair outra;
  late List<List<int>> chaves;
  final recusado = throwsA(isA<ManifestoInvalido>());

  setUp(() async {
    k0 = await Ed25519().newKeyPair();
    k1 = await Ed25519().newKeyPair();
    outra = await Ed25519().newKeyPair();
    chaves = [await _publica(k0), await _publica(k1)];
  });

  Future<Manifesto> verificar(String env, {VersaoApp? maiorAceite}) =>
      verificarManifestoComChaves(env, chaves, agora: _agora, instalada: _instalada, maiorAceite: maiorAceite);

  test('um manifesto assinado com a K0 é aceite', () async {
    expect((await verificar(await _envelope(k0))).versao.toString(), '1.0.1+13');
  });

  test('um manifesto assinado com a K1 de reserva é aceite', () async {
    expect((await verificar(await _envelope(k1))).versao.toString(), '1.0.1+13');
  });

  test('um manifesto assinado com outra chave é recusado', () async {
    await expectLater(verificar(await _envelope(outra)), recusado);
  });

  test('uma assinatura errada é recusada com as duas chaves', () async {
    final env = jsonDecode(await _envelope(k1)) as Map<String, Object?>;
    final sig = base64Decode(env['assinatura']! as String)..[0] ^= 1;
    env['assinatura'] = base64Encode(sig);
    await expectLater(verificar(jsonEncode(env)), recusado);
  });

  test('um manifesto da K1 abaixo da versão já aceite é recusado (rollback)', () async {
    await expectLater(verificar(await _envelope(k1), maiorAceite: VersaoApp.ler('1.0.2+14')), recusado);
  });

  test('lista vazia ou com uma chave estragada é recusada', () async {
    final env = await _envelope(k0);
    await expectLater(verificarManifestoComChaves(env, const [], agora: _agora, instalada: _instalada), recusado);
    await expectLater(
      verificarManifestoComChaves(env, [chaves[0], List.filled(31, 1)], agora: _agora, instalada: _instalada),
      recusado,
    );
  });

  test('o verificarManifesto de uma só chave continua a aceitar os manifestos atuais', () async {
    final m = await verificarManifesto(await _envelope(k0), chaves[0], agora: _agora, instalada: _instalada);
    expect(m.versao.toString(), '1.0.1+13');
    await expectLater(
      verificarManifesto(await _envelope(k1), chaves[0], agora: _agora, instalada: _instalada),
      recusado,
    );
  });

  test('a procura aceita a K1 passada como reserva', () async {
    final env = await _envelope(k1);
    final r = await procurarAtualizacao(
      instalada: _instalada,
      agora: _agora,
      chave: chaves[0],
      reservas: [chaves[1]],
      obter: (_) async => env,
    );
    expect(r, isA<HaVersaoNova>());
  });

  test('as reservas embutidas só levam chaves de 32 bytes, nenhuma igual à K0', () {
    for (final c in kChavesReservaAtualizacoes) {
      expect(c, hasLength(32));
      expect(c, isNot(kChavePublicaAtualizacoes));
    }
  });

  test('a K1 embutida bate com o base64 do Líder e a lista é K0 primeiro, K1 a seguir', () {
    const k1Base64 = '0O9hF8i/noNp8q0aQwu7eQ9pwNMD2YMx7zEWOszqGE8=';
    expect(kChavesReservaAtualizacoes, hasLength(1));
    expect(kChavesReservaAtualizacoes.single, base64Decode(k1Base64));
    final lista = [kChavePublicaAtualizacoes, ...kChavesReservaAtualizacoes];
    expect(lista[0], base64Decode('1+8xMTWRk3P6crT4RXn7Ol9NWxaICbfIovXkmEbbyK4='));
    expect(lista[1], base64Decode(k1Base64));
  });
}
