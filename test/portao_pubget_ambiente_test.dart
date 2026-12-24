import 'dart:io';

import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/banco_importacao.dart';
import '../tool/portao.dart';

void main() {
  test('lê os tipos da base e não confunde as falhas habituais com perdas de tipos', () {
    expect(hadTypes(null), isFalse);
    expect(hadTypes({'falhou': true}), isFalse);
    expect(hadTypes({'falhou': false}), isTrue);
    expect(hadTypes({'falhou': true, 'tiposResolvidos': true}), isTrue);
    expect(hadTypes({'falhou': false, 'tiposResolvidos': false}), isFalse);
  });

  test('sem 60 segundos livres não lança um segundo processo', () async {
    var calls = 0;
    final r = await gatePubGet((args) async => ProcessResult(++calls, 1, '', 'falhou'),
        const ['pub', 'get'], offline: false, waitForIdle: () async => false);
    expect(calls, 1);
    expect(r.result.exitCode, 1);
  });

  test('o projeto já falhado na base continua a converter sem tipos e sem a marca de ambiente', () async {
    final dir = Directory.systemTemp.createTempSync('pubget_falhado_');
    addTearDown(() => dir.deleteSync(recursive: true));
    Directory('${dir.path}/origem/lib').createSync(recursive: true);
    File('${dir.path}/origem/pubspec.yaml').writeAsStringSync('name: exemplo\nenvironment:\n  sdk: ^3.13.0\n');
    var calls = 0;
    final result = await runProject(
      ProjectIO(FlutterTool('flutter'), '// runtime'),
      '${dir.path}/origem',
      '${dir.path}/copia',
      'exemplo',
      false,
      gateTypes: hadTypes({'falhou': true}),
      waitForIdle: () async => true,
      getPackages: (_) async => ProcessResult(++calls, 1, '', 'Failed to update packages.'),
    );
    expect(calls, 2);
    expect(result['tiposResolvidos'], isFalse);
    expect(result['ecras'], isNotNull);
    expect(result['naoMedido'], isNull);
  });

  test('duas falhas sem tipos deixam o portão por repetir e todas as bases intactas', () async {
    final dir = Directory.systemTemp.createTempSync('pubget_ambiente_');
    addTearDown(() => dir.deleteSync(recursive: true));
    Directory('${dir.path}/origem/lib').createSync(recursive: true);
    File('${dir.path}/origem/pubspec.yaml').writeAsStringSync('name: exemplo\nenvironment:\n  sdk: ^3.13.0\n');
    var calls = 0;
    final result = await runProject(
      ProjectIO(FlutterTool('flutter'), '// runtime'),
      '${dir.path}/origem',
      '${dir.path}/copia',
      'date_planner',
      false,
      gateTypes: true,
      waitForIdle: () async => true,
      getPackages: (_) async => ProcessResult(++calls, 1, '', 'Failed to update packages.'),
    );
    expect(calls, 2);
    expect(result['naoMedido'], 'AMBIENTE: sem tipos resolvidos');
    expect(result['ecras'], isNull);
    expect(notMeasuredSlugs([result]), isEmpty);
    final summary = buildSummary([result], flutterClasses: const {});
    expect(renderMarkdown(summary), contains('AMBIENTE: sem tipos resolvidos'));
    final base = File('${dir.path}/base.json')..writeAsStringSync('anterior');
    for (final update in [false, true]) {
      final v = gateVerdict(
        worse: const [],
        missing: const [],
        notMeasured: const [],
        environment: environmentSlugs([result]),
        updateBases: update ? () {
          base.writeAsStringSync('nova');
          return 0;
        } : null,
      );
      final text = v.lines.join('\n');
      expect(v.code, 3);
      expect(text, contains('ABERTO por ambiente'));
      expect(text, contains('date_planner'));
      expect(text, isNot(contains('PORTÃO ABERTO:')));
      if (update) expect(text, contains('BASE NÃO ATUALIZADA'));
      expect(base.readAsStringSync(), 'anterior');
    }
  });
}
