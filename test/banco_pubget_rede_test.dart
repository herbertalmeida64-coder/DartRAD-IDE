// O pub get do banco sem rede (DECISÃO do Líder, 10/12, depois do portão 7c3ecabc: o primeiro pub
// get da cupertino_gallery, do platform_design e do platform_channels falhou por um erro de rede ao
// pub.dev e os números desceram sem mudança no código). (1) o pub get normal; (2) se falhar por rede
// (código 69 ou socket error), outra tentativa 30 s depois; (3) depois `pub get --offline`; (4) se
// ainda falhar, o projeto fica «NÃO MEDIDO (pub get)». Um erro que não é de rede não se repete.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/banco_importacao.dart';

const _rede = 'Got socket error trying to find package meta at https://pub.dev.\nFailed to update packages.';

void main() {
  group('isNetworkFailure', () {
    test('o código 69 ou o socket error são rede', () {
      expect(isNetworkFailure(ProcessResult(1, 69, '', 'OS Error: connection timed out')), isTrue);
      expect(isNetworkFailure(ProcessResult(1, -1, '', '')), isTrue, reason: 'o pub get pendurado (passou o limite)');
      expect(isNetworkFailure(ProcessResult(1, 1, '', _rede)), isTrue);
      expect(isNetworkFailure(ProcessResult(1, 1, 'Failed host lookup: pub.dev', '')), isTrue);
    });

    test('um conflito de versões ou um pacote que não existe não são rede', () {
      expect(isNetworkFailure(ProcessResult(1, 1, '', 'version solving failed')), isFalse);
      // (o pub sai com 69 também quando o pacote não existe, num erro de git ou num HTTP 4xx: HIGH 1)
      expect(isNetworkFailure(ProcessResult(1, 69, '', 'could not find package menubar at https://pub.dev')), isFalse);
      expect(isNetworkFailure(ProcessResult(1, 69, '', 'Git error. Command: `git clone`')), isFalse);
      expect(isNetworkFailure(ProcessResult(1, 69, '', 'got HTTP status 403 from https://pub.dev')), isFalse);
      expect(isNetworkFailure(ProcessResult(1, 69, '', '')), isFalse, reason: 'o 69 sozinho não diz que é rede');
      expect(isNetworkFailure(ProcessResult(1, 0, 'Got dependencies!', '')), isFalse);
    });
  });

  group('offlineOnlyPubGet: o caminho oficial do portão nunca vai à rede', () {
    test('uma só chamada, com --offline, sem espera nem segunda tentativa', () async {
      final calls = <List<String>>[];
      final out = await offlineOnlyPubGet((args) async {
        calls.add(args);
        return ProcessResult(1, 0, 'Got dependencies!', '');
      }, const ['pub', 'get']);
      expect(calls, [
        ['pub', 'get', '--offline'],
      ]);
      expect(out.notMeasured, isFalse);
      expect(out.offline, isTrue);
    });

    test('faltar um pacote na cache recusa (não medido) e não tenta a rede', () async {
      final calls = <List<String>>[];
      final out = await offlineOnlyPubGet((args) async {
        calls.add(args);
        return ProcessResult(1, 69, '', 'Failed host lookup: pub.dev');
      }, const ['pub', 'get', '--no-precompile']);
      expect(calls, [
        ['pub', 'get', '--no-precompile', '--offline'],
      ]);
      expect(out.notMeasured, isTrue);
      expect(out.attempts.length, 1);
    });
  });

  group('resilientPubGet', () {
    Future<({PubGetOutcome out, List<List<String>> calls, List<Duration> waits})> run(List<ProcessResult> answers) async {
      final calls = <List<String>>[], waits = <Duration>[];
      var i = 0;
      final out = await resilientPubGet(
        (args) async {
          calls.add(args);
          return answers[i++];
        },
        const ['pub', 'get'],
        sleep: (d) async => waits.add(d),
      );
      return (out: out, calls: calls, waits: waits);
    }

    test('à primeira: uma só chamada, sem espera', () async {
      final r = await run([ProcessResult(1, 0, 'Got dependencies!', '')]);
      expect(r.calls, [
        ['pub', 'get'],
      ]);
      expect(r.waits, isEmpty);
      expect(r.out.result.exitCode, 0);
      expect(r.out.notMeasured, isFalse);
    });

    test('rede, 30 s, de novo: à segunda', () async {
      final r = await run([ProcessResult(1, 69, '', _rede), ProcessResult(2, 0, 'Got dependencies!', '')]);
      expect(r.calls, hasLength(2));
      expect(r.waits, [const Duration(seconds: 30)]);
      expect(r.out.result.exitCode, 0);
      expect(r.out.attempts, hasLength(2));
    });

    test('rede duas vezes: o --offline (da cache) resolve', () async {
      final r = await run([
        ProcessResult(1, 69, '', _rede),
        ProcessResult(2, 69, '', _rede),
        ProcessResult(3, 0, 'Got dependencies!', ''),
      ]);
      expect(r.calls, [
        ['pub', 'get'],
        ['pub', 'get'],
        ['pub', 'get', '--offline'],
      ]);
      expect(r.out.result.exitCode, 0);
      expect(r.out.offline, isTrue);
      expect(r.out.notMeasured, isFalse);
    });

    test('nem o --offline: NÃO MEDIDO', () async {
      final r = await run([
        ProcessResult(1, 69, '', _rede),
        ProcessResult(2, 69, '', _rede),
        ProcessResult(3, 1, '', 'could not find package meta in cache'),
      ]);
      expect(r.out.result.exitCode, isNot(0));
      expect(r.out.notMeasured, isTrue);
    });

    test('o pacote que não existe (o menubar, 69) não vai ao --offline: volta logo para o ciclo de o tirar', () async {
      final r = await run([ProcessResult(1, 69, '', 'could not find package menubar at https://pub.dev')]);
      expect(r.calls, hasLength(1));
      expect(r.out.notMeasured, isFalse);
    });

    test('um erro que não é de rede não se repete (nem fica NÃO MEDIDO: é uma falha do projeto)', () async {
      final r = await run([ProcessResult(1, 1, '', 'version solving failed')]);
      expect(r.calls, hasLength(1));
      expect(r.waits, isEmpty);
      expect(r.out.notMeasured, isFalse);
    });
  });
}
