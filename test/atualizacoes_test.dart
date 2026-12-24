// Atualizações verificadas (m6-plataformas-1-3-2, parte 2): o manifesto vem do site, assinado com
// Ed25519 pela chave do utilizador; o IDE só aceita o que a chave pública confirma, dentro do prazo,
// para esta plataforma e este canal, sem descer de versão, e só corre um setup com o tamanho e o
// SHA-256 do manifesto. As chaves destes testes nascem e morrem em memória.
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:dartrad_studio/core/atualizacoes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

final _agora = DateTime.utc(2026, 12, 7, 15);

Map<String, Object?> _campos({String versao = '1.0.1', int build = 13}) => {
      'tipo': 'dartrad-update',
      'plataforma': 'windows-x64',
      'canal': 'estavel',
      'versao': versao,
      'build': build,
      'url': 'https://vbcsoftsuite.com/descargas/DartRAD_Studio_${versao}_setup.exe',
      'tamanho': 5,
      'sha256': 'a0cfcb7e3bf2e4a4b4bdc4b3a2b7bf2d70e4ea1fe7f0d6a9e5d1a2c0d0e7f1a2',
      'emitidoEm': '2026-12-07T10:00:00Z',
      'validoAte': '2026-12-21T10:00:00Z',
      'notas': {'pt': 'Correções.', 'en': 'Fixes.'},
    };

Future<List<int>> _assinatura(SimpleKeyPair chave, List<int> bytes, {bool comPrefixo = true}) async =>
    (await Ed25519().sign([if (comPrefixo) ...utf8.encode(kPrefixoAssinatura), ...bytes], keyPair: chave)).bytes;

String _envelope(List<int> bytes, List<int> assinatura) =>
    jsonEncode({'manifesto': base64Encode(bytes), 'assinatura': base64Encode(assinatura)});

Future<String> _assinar(SimpleKeyPair chave, Map<String, Object?> campos) async {
  final bytes = utf8.encode(jsonEncode(campos));
  return _envelope(bytes, await _assinatura(chave, bytes));
}

void main() {
  late SimpleKeyPair chave;
  late List<int> publica;

  setUp(() async {
    chave = await Ed25519().newKeyPair();
    publica = (await chave.extractPublicKey()).bytes;
  });

  Future<Manifesto> verificar(String env, {List<int>? chavePublica, DateTime? agora, VersaoApp? maiorAceite, String instalada = '1.0.0+12'}) =>
      verificarManifesto(env, chavePublica ?? publica,
          agora: agora ?? _agora, instalada: VersaoApp.ler(instalada), maiorAceite: maiorAceite);
  Matcher recusado = throwsA(isA<ManifestoInvalido>());

  group('o manifesto assinado', () {
    test('com a chave certa dá o manifesto, com todos os campos', () async {
      final m = await verificar(await _assinar(chave, _campos()));
      expect(m.versao, VersaoApp.ler('1.0.1+13'));
      expect(m.url.host, 'vbcsoftsuite.com');
      expect(m.tamanho, 5);
      expect(m.sha256, hasLength(64));
      expect(m.notas('pt'), 'Correções.');
      expect(m.notas('en'), 'Fixes.');
      expect(m.notas('fr'), 'Fixes.', reason: 'outra língua: o inglês');
      expect(m.nomeFicheiro, 'DartRAD_IDE_1.0.1_13_setup.exe', reason: 'de um molde fixo, nunca do URL');
    });

    test('assinado por outra chave é recusado', () async {
      final outra = await Ed25519().newKeyPair();
      await expectLater(verificar(await _assinar(outra, _campos())), recusado);
    });

    test('assinado sem o prefixo (a chave usada para outra coisa) é recusado', () async {
      final bytes = utf8.encode(jsonEncode(_campos()));
      await expectLater(verificar(_envelope(bytes, await _assinatura(chave, bytes, comPrefixo: false))), recusado);
    });

    test('alterado depois de assinado é recusado', () async {
      final env = jsonDecode(await _assinar(chave, _campos())) as Map<String, Object?>;
      env['manifesto'] = base64Encode(utf8.encode(jsonEncode(_campos()..['sha256'] = 'b' * 64)));
      await expectLater(verificar(jsonEncode(env)), recusado);
    });

    test('com um bit trocado na assinatura é recusado', () async {
      final bytes = utf8.encode(jsonEncode(_campos()));
      final a = [...await _assinatura(chave, bytes)];
      a[10] ^= 1;
      await expectLater(verificar(_envelope(bytes, a)), recusado);
    });

    for (final (nome, chavePublica) in [('vazia', <int>[]), ('com 31 bytes', List.filled(31, 1)), ('com 33 bytes', List.filled(33, 1))]) {
      test('com a chave pública $nome nada é aceite', () async {
        await expectLater(verificar(await _assinar(chave, _campos()), chavePublica: chavePublica), recusado);
      });
    }

    for (final (nome, assinatura) in [
      ('vazia', <int>[]),
      ('com 63 bytes', List.filled(63, 7)),
      ('com 65 bytes', List.filled(65, 7)),
      ('só de zeros', List.filled(64, 0)),
    ]) {
      test('assinatura $nome é recusada', () async {
        await expectLater(verificar(_envelope(utf8.encode(jsonEncode(_campos())), assinatura)), recusado);
      });
    }

    for (final (nome, texto) in [
      ('não é JSON', 'isto não é json'),
      ('sem assinatura', jsonEncode({'manifesto': base64Encode(utf8.encode('{}'))})),
      ('base64 estragado', jsonEncode({'manifesto': '%%%', 'assinatura': '%%%'})),
      ('grande demais', jsonEncode({'manifesto': 'A' * 70000, 'assinatura': ''})),
    ]) {
      test('envelope $nome é recusado', () async {
        await expectLater(verificar(texto), recusado);
      });
    }

    test('bem assinado mas sem UTF-8 válido, ou com uma lista em vez de objeto, é recusado', () async {
      for (final bytes in [
        [0xff, 0xfe, 0x00],
        utf8.encode('[1,2,3]'),
      ]) {
        await expectLater(verificar(_envelope(bytes, await _assinatura(chave, bytes))), recusado);
      }
    });

    for (final (nome, mexer) in <(String, void Function(Map<String, Object?>))>[
      ('sem tipo', (c) => c.remove('tipo')),
      ('de outra plataforma', (c) => c['plataforma'] = 'macos-arm64'),
      ('de outro canal', (c) => c['canal'] = 'beta'),
      ('sem versão', (c) => c.remove('versao')),
      ('versão mal formada', (c) => c['versao'] = '1.0'),
      ('build negativo', (c) => c['build'] = -1),
      ('build em texto', (c) => c['build'] = '13'),
      ('build enorme', (c) => c['build'] = 1 << 40),
      ('URL em http', (c) => c['url'] = 'http://vbcsoftsuite.com/setup.exe'),
      ('URL noutro domínio', (c) => c['url'] = 'https://evil.example/setup.exe'),
      ('URL num domínio parecido', (c) => c['url'] = 'https://vbcsoftsuite.com.evil.example/setup.exe'),
      ('URL com credenciais', (c) => c['url'] = 'https://u:p@vbcsoftsuite.com/setup.exe'),
      ('URL com outra porta', (c) => c['url'] = 'https://vbcsoftsuite.com:8443/setup.exe'),
      ('URL num subdomínio fora da lista', (c) => c['url'] = 'https://x.vbcsoftsuite.com/setup.exe'),
      ('prazo de mais de 30 dias', (c) => c['validoAte'] = '2027-01-06T10:00:01Z'),
      ('tamanho zero', (c) => c['tamanho'] = 0),
      ('tamanho acima de 1 GB', (c) => c['tamanho'] = 2 * 1024 * 1024 * 1024),
      ('tamanho decimal', (c) => c['tamanho'] = 5.5),
      ('SHA-256 curto', (c) => c['sha256'] = 'abc'),
      ('sem datas', (c) => c.remove('validoAte')),
      ('datas sem UTC', (c) => c['emitidoEm'] = '2026-12-07T10:00:00'),
      ('prazo antes da emissão', (c) => c['validoAte'] = '2026-12-01T10:00:00Z'),
      ('sem notas', (c) => c.remove('notas')),
      ('notas que não são objeto', (c) => c['notas'] = 'texto'),
      ('nota numa língua mal escrita', (c) => c['notas'] = {'português': 'x'}),
      ('nota longa demais', (c) => c['notas'] = {'pt': 'x' * 5000}),
    ]) {
      test('bem assinado mas $nome é recusado', () async {
        final c = _campos();
        mexer(c);
        await expectLater(verificar(await _assinar(chave, c)), recusado);
      });
    }
  });

  group('prazo e versões repetidas', () {
    test('uma versão igual ou abaixo da instalada é recusada na própria verificação', () async {
      final env = await _assinar(chave, _campos());
      await expectLater(verificar(env, instalada: '1.0.1+13'), recusado);
      await expectLater(verificar(env, instalada: '1.0.1+14'), recusado);
      await expectLater(verificar(env, instalada: '1.0.1+12'), completes);
    });

    test('"em dia" tem tipo próprio (ManifestoSemNovidade), que continua a ser ManifestoInvalido', () async {
      final env = await _assinar(chave, _campos());
      await expectLater(verificar(env, instalada: '1.0.1+13'), throwsA(isA<ManifestoSemNovidade>()));
      await expectLater(verificar(env, instalada: '2.0.0+1'), throwsA(isA<ManifestoSemNovidade>()));
      await expectLater(verificar(env, instalada: '1.0.0+12', maiorAceite: VersaoApp.ler('1.0.2+1')),
          throwsA(isNot(isA<ManifestoSemNovidade>())));
      await expectLater(verificar(env, chavePublica: List.filled(32, 7), instalada: '1.0.1+13'),
          throwsA(isNot(isA<ManifestoSemNovidade>())), reason: 'sem assinatura válida nunca diz "em dia"');
    });

    test('um manifesto expirado da versão instalada diz "em dia" (ManifestoSemNovidade)', () async {
      final env = await _assinar(chave, _campos());
      await expectLater(verificar(env, agora: DateTime.utc(2026, 12, 23), instalada: '1.0.1+13'),
          throwsA(isA<ManifestoSemNovidade>()));
    });

    test('um manifesto expirado de uma versão nova continua recusado como fora do prazo', () async {
      final env = await _assinar(chave, _campos());
      await expectLater(verificar(env, agora: DateTime.utc(2026, 12, 23), instalada: '1.0.0+12'),
          throwsA(allOf(isA<ManifestoInvalido>(), isNot(isA<ManifestoSemNovidade>()),
              predicate((e) => e.toString().contains('fora do prazo')))));
    });

    test('assinatura errada com a versão instalada continua recusada e não diz "em dia"', () async {
      final env = await _assinar(chave, _campos());
      await expectLater(
          verificar(env, chavePublica: List.filled(32, 7), agora: DateTime.utc(2026, 12, 23), instalada: '1.0.1+13'),
          throwsA(allOf(isA<ManifestoInvalido>(), isNot(isA<ManifestoSemNovidade>()))));
    });

    test('um manifesto expirado de versão maior mas abaixo da já aceite continua recusado', () async {
      final env = await _assinar(chave, _campos());
      await expectLater(
          verificar(env, agora: DateTime.utc(2026, 12, 23), instalada: '1.0.0+12', maiorAceite: VersaoApp.ler('1.0.2+14')),
          throwsA(allOf(isA<ManifestoInvalido>(), isNot(isA<ManifestoSemNovidade>()))));
    });

    test('o setup pode vir de dartrad.vbcsoftsuite.com', () async {
      final c = _campos()..['url'] = 'https://dartrad.vbcsoftsuite.com/DartRAD_Studio_1.0.1_setup.exe';
      await expectLater(verificar(await _assinar(chave, c)), completes);
    });

    test('um prazo de exatamente 30 dias passa', () async {
      final c = _campos()..['validoAte'] = '2027-01-06T10:00:00Z';
      await expectLater(verificar(await _assinar(chave, c)), completes);
    });

    test('fora do prazo é recusado; dentro da folga do relógio passa', () async {
      final env = await _assinar(chave, _campos());
      await expectLater(verificar(env, agora: DateTime.utc(2026, 12, 23)), recusado);
      await expectLater(verificar(env, agora: DateTime.utc(2026, 12, 21, 20)), completes);
    });

    test('emitido no futuro é recusado; dentro da folga do relógio passa', () async {
      final env = await _assinar(chave, _campos());
      await expectLater(verificar(env, agora: DateTime.utc(2026, 12, 6)), recusado);
      await expectLater(verificar(env, agora: DateTime.utc(2026, 12, 7, 0)), completes);
    });

    test('um manifesto abaixo da maior versão já aceite é recusado (repetição de um antigo)', () async {
      final env = await _assinar(chave, _campos());
      await expectLater(verificar(env, maiorAceite: VersaoApp.ler('1.0.2+14')), recusado);
      await expectLater(verificar(env, maiorAceite: VersaoApp.ler('1.0.1+13')), completes);
    });
  });

  group('versões', () {
    test('compara a versão e depois o build', () {
      expect(VersaoApp.ler('1.0.0+12') < VersaoApp.ler('1.0.1+1'), isTrue);
      expect(VersaoApp.ler('1.0.0+12') < VersaoApp.ler('1.0.0+13'), isTrue);
      expect(VersaoApp.ler('1.10.0+1') > VersaoApp.ler('1.9.9+99'), isTrue);
      expect(VersaoApp.ler('1.0.0'), VersaoApp.ler('1.0.0+0'));
    });

    test('só é atualização o que for mais novo do que a versão instalada', () async {
      final novo = await verificar(await _assinar(chave, _campos()));
      expect(novo.eAtualizacaoDe(VersaoApp.ler('1.0.0+12')), isTrue);
      expect(novo.eAtualizacaoDe(VersaoApp.ler('1.0.1+13')), isFalse);
      expect(novo.eAtualizacaoDe(VersaoApp.ler('1.0.1+14')), isFalse, reason: 'um build mais alto instalado não desce');
    });

    test('versão mal escrita dá FormatException', () {
      expect(() => VersaoApp.ler('um.dois'), throwsFormatException);
      expect(() => VersaoApp.ler('1.0.0+12+1'), throwsFormatException);
    });
  });

  group('o setup descarregado', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('dartrad_atualizacao_'));
    tearDown(() => tmp.deleteSync(recursive: true));

    Future<Manifesto> manifestoDe(List<int> bytes) async {
      final sha = (await Sha256().hash(bytes)).bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      return verificar(await _assinar(chave, _campos()..['tamanho'] = bytes.length..['sha256'] = sha));
    }

    File gravar(List<int> bytes) => File(p.join(tmp.path, 'setup.exe'))..writeAsBytesSync(bytes);

    test('com o tamanho e o SHA-256 do manifesto dá um SetupVerificado', () async {
      final m = await manifestoDe([1, 2, 3, 4, 5]);
      final (ok, motivo) = await conferirSetup(gravar([1, 2, 3, 4, 5]), m);
      expect(motivo, isNull);
      expect(ok?.manifesto, same(m));
    });

    test('com outro tamanho é recusado, e diz porquê', () async {
      final m = await manifestoDe([1, 2, 3, 4, 5]);
      final (ok, motivo) = await conferirSetup(gravar([1, 2, 3, 4]), m);
      expect(ok, isNull);
      expect(motivo, contains('tamanho'));
    });

    test('com o mesmo tamanho mas outro conteúdo é recusado, e diz porquê', () async {
      final m = await manifestoDe([1, 2, 3, 4, 5]);
      final (ok, motivo) = await conferirSetup(gravar([1, 2, 3, 4, 6]), m);
      expect(ok, isNull);
      expect(motivo, contains('SHA-256'));
    });

    test('sem ficheiro é recusado', () async {
      final m = await manifestoDe([1, 2, 3, 4, 5]);
      final (ok, motivo) = await conferirSetup(File(p.join(tmp.path, 'nao_existe.exe')), m);
      expect(ok, isNull);
      expect(motivo, isNotNull);
    });
  });

  group('quando procurar', () {
    test('nunca com a opção desligada', () {
      expect(deveProcurar(ligado: false, ultima: null, agora: _agora), isFalse);
    });

    test('a primeira vez, e depois no máximo uma vez por dia', () {
      expect(deveProcurar(ligado: true, ultima: null, agora: _agora), isTrue);
      expect(deveProcurar(ligado: true, ultima: _agora.subtract(const Duration(hours: 23)), agora: _agora), isFalse);
      expect(deveProcurar(ligado: true, ultima: _agora.subtract(const Duration(hours: 24)), agora: _agora), isTrue);
    });

    test('um relógio que andou para trás não impede de procurar para sempre', () {
      expect(deveProcurar(ligado: true, ultima: _agora.add(const Duration(days: 3)), agora: _agora), isTrue);
    });
  });
}
