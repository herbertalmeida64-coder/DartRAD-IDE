// O Android em depuração da 1-3-1: a descarga 1 B (DECISÃO do Líder) só dos dois artefactos de
// depuração do motor cf636b1 (io.flutter:flutter_embedding_debug e io.flutter:x86_64_debug), de
// download.flutter.io, para um repositório Maven local que o Gradle lê sem rede. Tudo sem rede: os
// endereços, a lista fechada, o registo (nome, tamanho e SHA-256) e o ambiente do gradlew.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/plataformas/comum.dart';
import '../tool/plataformas/depuracao.dart';

const _motor = 'cf636b1dfb818dd6a3ff16e390e93b1a036969c8';

/// Um repositório local como o da descarga: os quatro ficheiros (com conteúdo de mentira) e o registo.
Future<void> _repoFeito(String repo) async {
  final linhas = <String>[];
  for (final x in artefactosDepuracao(_motor)) {
    final f = File(p.join(repo, x.caminho))..createSync(recursive: true);
    f.writeAsStringSync(x.nome);
    linhas.add(await linhaRegisto(x.nome, f.readAsBytesSync()));
  }
  File(p.join(repo, ficheiroRegisto)).writeAsStringSync('${linhas.join('\n')}\n');
}

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('depuracao_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  group('o motor', () {
    test('lê o motor do Flutter (bin/internal/engine.version) e o realm (vazio sem o ficheiro)', () {
      final raiz = tmp.path;
      File(p.join(raiz, 'bin', 'internal', 'engine.version'))
        ..createSync(recursive: true)
        ..writeAsStringSync('$_motor\n');
      expect(motorDoFlutter(raiz), _motor);
      expect(realmDoFlutter(raiz), '');
      File(p.join(raiz, 'bin', 'cache', 'engine.realm'))
        ..createSync(recursive: true)
        ..writeAsStringSync('flutter_archives_v2\n');
      expect(realmDoFlutter(raiz), 'flutter_archives_v2');
    });

    test('o motor é o do engine.stamp (o que o plugin do Gradle usa); se divergir do engine.version, pára', () {
      final raiz = tmp.path;
      File(p.join(raiz, 'bin', 'internal', 'engine.version'))
        ..createSync(recursive: true)
        ..writeAsStringSync('$_motor\n');
      final stamp = File(p.join(raiz, 'bin', 'cache', 'engine.stamp'))..createSync(recursive: true);
      stamp.writeAsStringSync('$_motor\n');
      expect(motorDoFlutter(raiz), _motor);
      stamp.writeAsStringSync('1111111111111111111111111111111111111111\n');
      expect(() => motorDoFlutter(raiz), throwsA(isA<PediriaDescarga>()), reason: 'falta o flutter precache');
    });

    test('a decisão 1 B é só para o motor cf636b1 e sem realm: outro motor ou um realm param', () {
      expect(motorAutorizado, _motor);
      expect(() => exigirAutorizado(_motor, ''), returnsNormally);
      expect(() => exigirAutorizado('0000000000000000000000000000000000000000', ''),
          throwsA(isA<PediriaDescarga>()));
      expect(() => exigirAutorizado(_motor, 'flutter_archives_v2'), throwsA(isA<PediriaDescarga>()));
    });
  });

  group('os artefactos', () {
    test('só os dois de depuração, cada um com o jar e o pom, de download.flutter.io', () {
      final a = artefactosDepuracao(_motor);
      expect(a.map((x) => x.nome), [
        'flutter_embedding_debug-1.0.0-$_motor.pom',
        'flutter_embedding_debug-1.0.0-$_motor.jar',
        'x86_64_debug-1.0.0-$_motor.pom',
        'x86_64_debug-1.0.0-$_motor.jar',
      ]);
      expect(
        a.first.url,
        'https://storage.googleapis.com/download.flutter.io/io/flutter/flutter_embedding_debug/'
        '1.0.0-$_motor/flutter_embedding_debug-1.0.0-$_motor.pom',
      );
      for (final x in a) {
        expect(Uri.parse(x.url).host, 'storage.googleapis.com');
        expect(Uri.parse(x.url).path, startsWith('/download.flutter.io/io/flutter/'));
      }
    });

    test('o caminho no repositório local é o do Maven, por baixo de download.flutter.io', () {
      final x = artefactosDepuracao(_motor).last;
      expect(
        p.split(x.caminho),
        ['download.flutter.io', 'io', 'flutter', 'x86_64_debug', '1.0.0-$_motor', 'x86_64_debug-1.0.0-$_motor.jar'],
      );
    });

    test('a lista é fechada: um endereço fora dela não se descarrega', () {
      final a = artefactosDepuracao(_motor);
      for (final x in a) {
        expect(urlAutorizada(x.url, _motor), isTrue, reason: x.nome);
      }
      expect(urlAutorizada('https://storage.googleapis.com/download.flutter.io/io/flutter/arm64_v8a_debug/'
          '1.0.0-$_motor/arm64_v8a_debug-1.0.0-$_motor.jar', _motor), isFalse);
      expect(urlAutorizada('https://example.com/x86_64_debug-1.0.0-$_motor.jar', _motor), isFalse);
      expect(urlAutorizada(a.first.url.replaceFirst('https:', 'http:'), _motor), isFalse);
    });
  });

  group('o registo e o repositório', () {
    test('cada linha do registo tem o nome, o tamanho e o SHA-256', () async {
      final linha = await linhaRegisto('a.jar', utf8.encode('abc'));
      expect(linha, 'a.jar\t3\tba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad');
    });

    test('pronto só com os quatro ficheiros e o registo com os quatro', () async {
      final repo = p.join(tmp.path, 'repo');
      expect(repositorioPronto(repo, _motor), isFalse);
      final linhas = <String>[];
      for (final x in artefactosDepuracao(_motor)) {
        final f = File(p.join(repo, x.caminho))..createSync(recursive: true);
        f.writeAsStringSync(x.nome);
        linhas.add(await linhaRegisto(x.nome, f.readAsBytesSync()));
        if (linhas.length == 3) {
          File(p.join(repo, ficheiroRegisto)).writeAsStringSync('${linhas.join('\n')}\n');
          expect(repositorioPronto(repo, _motor), isFalse, reason: 'falta um no registo');
        }
      }
      File(p.join(repo, ficheiroRegisto)).writeAsStringSync('${linhas.join('\n')}\n');
      expect(repositorioPronto(repo, _motor), isTrue);
      expect(await repositorioConfere(repo, _motor), isTrue);
      // Um ficheiro mexido depois da descarga já não bate com o SHA-256 registado.
      File(p.join(repo, artefactosDepuracao(_motor).first.caminho)).writeAsStringSync('outro');
      expect(await repositorioConfere(repo, _motor), isFalse);
    });

    test('a compilação: em release, o ambiente de sempre; em depuração, o repositório que confere ou pára', () async {
      final repo = p.join(tmp.path, 'repo');
      expect(await ambienteDaCompilacao(release: true, repo: repo, motor: _motor), isNull);
      await expectLater(
        ambienteDaCompilacao(release: false, repo: repo, motor: _motor),
        throwsA(isA<PediriaDescarga>().having((e) => e.motivo, 'motivo', contains('descarregar-depuracao'))),
      );
      await _repoFeito(repo);
      expect(await ambienteDaCompilacao(release: false, repo: repo, motor: _motor), ambienteGradleDepuracao(repo));
      // Um jar mexido (ou cortado) depois da descarga não entra no APK.
      File(p.join(repo, artefactosDepuracao(_motor).last.caminho)).writeAsBytesSync(const []);
      await expectLater(
        ambienteDaCompilacao(release: false, repo: repo, motor: _motor),
        throwsA(isA<PediriaDescarga>().having((e) => e.motivo, 'motivo', contains('não confere'))),
      );
    });

    test('voltar a descarregar não aceita um ficheiro mexido: só fica o que bate com o registo', () async {
      final repo = p.join(tmp.path, 'repo');
      await _repoFeito(repo);
      final reg = lerRegisto(repo);
      final x = artefactosDepuracao(_motor).first;
      expect(await linhaGuardada(repo, x, reg), isNotNull, reason: 'confere: não se descarrega outra vez');
      File(p.join(repo, x.caminho)).writeAsStringSync('mexido');
      expect(await linhaGuardada(repo, x, reg), isNull, reason: 'não confere: descarrega-se de novo');
      expect(await linhaGuardada(repo, x, const {}), isNull, reason: 'sem registo: descarrega-se');
    });

    test('um corpo vazio ou com um tamanho diferente do anunciado não se aceita', () {
      expect(() => validarCorpo('a.jar', 0, -1), throwsA(isA<FalhaPasso>()));
      expect(() => validarCorpo('a.jar', 10, 12), throwsA(isA<FalhaPasso>()));
      expect(() => validarCorpo('a.jar', 12, 12), returnsNormally);
      expect(() => validarCorpo('a.jar', 12, -1), returnsNormally, reason: 'sem Content-Length');
    });

    test('o ambiente do gradlew aponta o repositório do motor para a pasta local (sem barra no fim)', () {
      final repo = p.join(tmp.path, 'repo');
      final amb = ambienteGradleDepuracao(repo);
      final base = amb['FLUTTER_STORAGE_BASE_URL']!;
      expect(base, startsWith('file:///'));
      expect(base.endsWith('/'), isFalse, reason: 'o plugin junta "/download.flutter.io"');
      expect(Uri.parse('$base/download.flutter.io').toFilePath(), p.join(repo, 'download.flutter.io'));
    });
  });
}
