// m4-importador-1-1-45: a chave do fornecedor do assistente não entra com quebras de linha, espaços no meio nem
// controlos (recusa-se com uma frase fixa, que nunca leva a chave), e o redactKey tapa mais do que a chave exata:
// as suas formas escapadas ou truncadas e os formatos comuns de token («Bearer …», «x-api-key: …», sk-…).
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/openai_compat_client.dart';
import 'package:dartrad_studio/assistant/providers.dart';
import 'package:flutter_test/flutter_test.dart';

const _chave = 'sk-proj-ABCDEFGH1234567890zzzz';

void main() {
  group('providerKeyProblem', () {
    test('uma chave normal serve', () {
      expect(providerKeyProblem(_chave), isNull);
      expect(providerKeyProblem('AIzaSyA-b_c1234567890abcdefghij'), isNull);
      expect(providerKeyProblem(''), isNull, reason: 'vazia apaga a chave');
    });

    test('CR, LF, tabulação, espaço no meio, controlo e acentos recusam-se', () {
      for (final mal in ['sk-a\nsk-b', 'sk-a\r\nb', 'sk-\tabc', 'Bearer sk-abc', 'sk-abc def', 'sk-\u0000abc', 'sk-ção123', 'sk-\u007fabc']) {
        expect(providerKeyProblem(mal), isNotNull, reason: jsonEncode(mal));
      }
    });

    test('a frase é fixa: não leva a chave', () {
      final frase = providerKeyProblem('sk-SEGREDO-123\nOUTRA')!;
      expect(frase, isNot(contains('SEGREDO')));
      expect(frase, isNot(contains('OUTRA')));
    });
  });

  group('setProviderKey', () {
    late Directory dir;
    late AssistantSettings s;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('chave_forn_');
      s = AssistantSettings()..storageFile = File('${dir.path}/assistente.json');
      s.providers.add(CompatProvider(id: 'x-1', preset: 'openai', name: 'X', baseUrl: 'https://api.openai.com/v1', model: 'm'));
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('uma chave com quebra de linha não se grava e a mensagem não a mostra', () async {
      Object? erro;
      try {
        await s.setProviderKey('x-1', 'sk-SEGREDO-123\nsk-OUTRA-456');
      } on FormatException catch (e) {
        erro = e;
      }
      expect(erro, isA<FormatException>());
      expect('$erro', isNot(contains('SEGREDO')));
      expect('$erro', isNot(contains('OUTRA')));
      expect(s.compatById('x-1')!.keyEnc, isNull, reason: 'nada ficou gravado');
      expect(File('${dir.path}/assistente.json').existsSync(), isFalse);
    });

    test('a chave do Claude (setApiKey) também recusa quebras de linha, sem a mostrar nem gravar', () async {
      Object? erro;
      try {
        await s.setApiKey('sk-ant-SEGREDO-123\nsk-ant-OUTRA-456');
      } on FormatException catch (e) {
        erro = e;
      }
      expect(erro, isA<FormatException>());
      expect('$erro', isNot(contains('SEGREDO')));
      expect(s.apiKeyEnc, isNull);
      await s.setApiKey('  sk-ant-limpa-123456  ');
      expect(s.apiKeyEnc, isNotNull);
    });

    test('as pontas aparam-se e a chave limpa grava-se', () async {
      await s.setProviderKey('x-1', '  sk-limpa-123456  ');
      expect(s.compatById('x-1')!.keyEnc, isNotNull);
      expect(await s.providerKey('x-1'), 'sk-limpa-123456');
    });
  });

  group('redactKey', () {
    test('a chave exata, escapada em JSON e em URL', () {
      const k = 'abc"def/ghi+jkl=12345';
      final json = jsonEncode(k).substring(1, jsonEncode(k).length - 1);
      expect(redactKey('erro com $k no fim', k), isNot(contains('abc"def')));
      expect(redactKey('{"key":"$json"}', k), isNot(contains('def/ghi')));
      expect(redactKey('GET /v1?key=${Uri.encodeQueryComponent(k)}', k), isNot(contains('ghi%2Bjkl')));
    });

    test('o início e o fim de uma chave longa, como os servidores a mostram', () {
      final t = redactKey('Incorrect API key provided: sk-proj-...zzzz. Check it.', _chave);
      expect(t, isNot(contains('sk-proj-')));
      expect(t, isNot(contains('zzzz')));
      expect(t, contains('Check it.'));
    });

    test('Bearer e x-api-key, com o nome do campo à vista', () {
      expect(
        redactKey('Authorization: Bearer abcdef1234567890XYZ falhou', null),
        allOf(contains('Authorization: ***'), isNot(contains('abcdef12'))),
      );
      expect(
        redactKey('recusado com Bearer abcdef1234567890XYZ.', null),
        allOf(contains('Bearer ***'), isNot(contains('abcdef12'))),
      );
      final h = redactKey('x-api-key: secreto-123456 recusado', null);
      expect(h, contains('x-api-key: ***'));
      expect(h, isNot(contains('secreto')));
      expect(redactKey('api_key=ZZZ999888777 inválida', null), isNot(contains('ZZZ999')));
    });

    test('formatos comuns de chave, inteiros ou truncados pelo servidor', () {
      for (final tok in [
        'sk-abcdefghijklmnop1234',
        'sk-proj-abc_DEF-123456',
        'gsk_abcdefghijkl123456',
        'xai-abcdefghij123456',
        'AIzaSyA-b_c1234567890abcdefghij',
        'ghp_abcdefghijklmnop123456',
        'sk-...abcd',
        'sk-abc…wxyz',
      ]) {
        final t = redactKey('Chave $tok recusada', null);
        expect(t, contains('***'), reason: tok);
        expect(t, isNot(contains(tok)), reason: tok);
      }
    });

    test('o texto normal passa sem mexer e o corte a 300 mantém-se', () {
      expect(redactKey('O modelo não existe (404).', null), 'O modelo não existe (404).');
      expect(redactKey('a' * 500, null).length, 301);
      expect(redactKey('mask-trabalho-' * 2000, null).length, lessThanOrEqualTo(301));
    });

    test('um texto enorme com quase-chaves não demora (sem ReDoS)', () {
      final sw = Stopwatch()..start();
      redactKey('sk-${'a' * 3000}...${'-' * 3000} Bearer ${'x' * 3000} api_key:${' ' * 3000}', _chave);
      expect(sw.elapsedMilliseconds, lessThan(1500));
    });
  });
}
