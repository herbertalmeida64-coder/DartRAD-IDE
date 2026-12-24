// Ajuda ▸ Procurar atualizações… (m6-plataformas-1-3-2): a procura sem chave não vai ao site; com
// chave, o envelope do site dá versão nova, em dia ou uma falha com o motivo; a maior versão aceite
// guarda-se em atualizacoes.json e só sobe. As chaves nascem e morrem em memória; não há rede.
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:dartrad_studio/core/atualizacoes.dart';
import 'package:dartrad_studio/ide/procurar_atualizacoes.dart';
import 'package:dartrad_studio/ui/atualizacoes_menu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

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

void main() {
  late SimpleKeyPair chave;
  late List<int> publica;

  setUp(() async {
    chave = await Ed25519().newKeyPair();
    publica = (await chave.extractPublicKey()).bytes;
  });

  group('procurarAtualizacao', () {
    test('sem chave pública: as atualizações não estão ligadas e não se vai ao site', () async {
      var pedidos = 0;
      final r = await procurarAtualizacao(
        instalada: _instalada,
        agora: _agora,
        chave: const [],
        obter: (_) async {
          pedidos++;
          return '';
        },
      );
      expect(r, isA<SemChave>());
      expect(pedidos, 0);
    });

    test('a chave do IDE são os 32 bytes da chave pública publicada (base64)', () {
      expect(kChavePublicaAtualizacoes, hasLength(32));
      expect(kChavePublicaAtualizacoes, base64Decode('1+8xMTWRk3P6crT4RXn7Ol9NWxaICbfIovXkmEbbyK4='));
    });

    test('com a chave do IDE, um manifesto assinado por outra chave é recusado', () async {
      final env = await _envelope(chave);
      final r = await procurarAtualizacao(instalada: _instalada, agora: _agora, obter: (_) async => env);
      expect(r, isA<ProcuraFalhou>());
    });

    test('vai ao endereço do canal estável e dá a versão nova', () async {
      Uri? pedido;
      final env = await _envelope(chave);
      final r = await procurarAtualizacao(
        instalada: _instalada,
        agora: _agora,
        chave: publica,
        obter: (u) async {
          pedido = u;
          return env;
        },
      );
      expect(pedido, Uri.parse('https://vbcsoftsuite.com/atualizacoes/estavel.json'));
      expect(r, isA<HaVersaoNova>());
      expect((r as HaVersaoNova).manifesto.versao, VersaoApp.ler('1.0.1+13'));
    });

    test('o site com a versão instalada ou uma anterior: em dia, não uma falha', () async {
      for (final (versao, build) in [('1.0.0', 12), ('0.9.0', 5)]) {
        final env = await _envelope(chave, versao: versao, build: build);
        final r = await procurarAtualizacao(instalada: _instalada, agora: _agora, chave: publica, obter: (_) async => env);
        expect(r, isA<EmDia>(), reason: '$versao+$build');
      }
    });

    test('assinado por outra chave: falha, com o motivo', () async {
      final outra = await Ed25519().newKeyPair();
      final env = await _envelope(outra);
      final r = await procurarAtualizacao(instalada: _instalada, agora: _agora, chave: publica, obter: (_) async => env);
      expect(r, isA<ProcuraFalhou>());
      expect((r as ProcuraFalhou).motivo, contains('assinatura'));
    });

    test('uma versão abaixo da maior já aceite: falha (manifesto antigo repetido)', () async {
      final env = await _envelope(chave);
      final r = await procurarAtualizacao(
        instalada: _instalada,
        agora: _agora,
        chave: publica,
        maiorAceite: VersaoApp.ler('1.0.2+14'),
        obter: (_) async => env,
      );
      expect(r, isA<ProcuraFalhou>());
    });

    test('sem ligação ou com HTTP de erro: falha, com o motivo', () async {
      final semRede = await procurarAtualizacao(
        instalada: _instalada,
        agora: _agora,
        chave: publica,
        obter: (_) async => throw const SocketException('sem rede'),
      );
      expect(semRede, isA<ProcuraFalhou>());
      final http = await procurarAtualizacao(
        instalada: _instalada,
        agora: _agora,
        chave: publica,
        obter: (u) async => throw HttpException('o servidor respondeu HTTP 404', uri: u),
      );
      expect((http as ProcuraFalhou).motivo, contains('404'));
    });

    test('obterEnvelope recusa um endereço fora da lista, sem ir à rede', () async {
      await expectLater(obterEnvelope(Uri.parse('https://exemplo.com/estavel.json')), throwsA(isA<HttpException>()));
      await expectLater(obterEnvelope(Uri.parse('http://vbcsoftsuite.com/x.json')), throwsA(isA<HttpException>()));
    });
  });

  group('EstadoAtualizacoes (atualizacoes.json)', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('dartrad_atualizacoes'));
    tearDown(() => tmp.deleteSync(recursive: true));

    test('sem ficheiro não há versão aceite; aceitar grava e volta a ler-se', () {
      final f = File(p.join(tmp.path, 'DartRAD', 'atualizacoes.json'));
      final e = EstadoAtualizacoes.ler(de: f);
      expect(e.maiorAceite, isNull);
      expect(e.aceitar(VersaoApp.ler('1.0.1+13')), isTrue);
      expect(EstadoAtualizacoes.ler(de: f).maiorAceite, VersaoApp.ler('1.0.1+13'));
    });

    test('a versão aceite só sobe', () {
      final f = File(p.join(tmp.path, 'atualizacoes.json'));
      final e = EstadoAtualizacoes.ler(de: f)..aceitar(VersaoApp.ler('1.0.2+14'));
      e.aceitar(VersaoApp.ler('1.0.1+13'));
      expect(EstadoAtualizacoes.ler(de: f).maiorAceite, VersaoApp.ler('1.0.2+14'));
    });

    test('um ficheiro estragado conta como vazio', () {
      final f = File(p.join(tmp.path, 'atualizacoes.json'))..writeAsStringSync('{não é json');
      expect(EstadoAtualizacoes.ler(de: f).maiorAceite, isNull);
      f.writeAsStringSync('{"maiorAceite": "versão"}');
      expect(EstadoAtualizacoes.ler(de: f).maiorAceite, isNull);
    });
  });

  test('a versão instalada do IDE é a do pubspec (versão e build)', () {
    final linha = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(kIdeInstalada, VersaoApp.ler(linha.substring('version:'.length).trim()));
  });
}
