// Um projeto importado que pede um SDK abaixo do Dart 3 não compila o runtime do DartRAD (records,
// switch expressions): o photobooth (">=2.19.0 <3.0.0") somava centenas de erros em lib/rad/dartrad.dart.
// Ao importar, o limite inferior do SDK sobe para o mínimo do runtime e fica uma nota a rever.
import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/import_report_en.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/pubspec_sdk.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

String _pubspec(String sdk) => '''
name: app
environment:
  sdk: $sdk
  flutter: ">=3.0.0"

dependencies:
  flutter:
    sdk: flutter
''';

void main() {
  test('">=2.19.0 <3.0.0" sobe para o mínimo do runtime, com nota a rever', () {
    final r = raiseSdkFloor(_pubspec('">=2.19.0 <3.0.0"'));
    expect(r, isNotNull);
    expect(r!.text, contains("  sdk: '>=$runtimeMinDart <4.0.0'\n"));
    expect(r.text, isNot(contains('2.19.0')));
    // o resto do pubspec fica igual (o sdk: flutter das dependências também)
    expect(r.text, contains('  flutter: ">=3.0.0"\n'));
    expect(r.text, contains('  flutter:\n    sdk: flutter\n'));
    expect(r.note, startsWith('- [ ] '));
    expect(r.note, contains('`">=2.19.0 <3.0.0"`'));
    expect(r.note, contains(runtimeMinDart));
  });

  test('as outras formas abaixo de 3.0 também sobem (aspas simples, ^, só >=)', () {
    for (final sdk in ["'>=2.12.0 <3.0.0'", '^2.17.0', '">=2.7.0"', '>=2.19.0 <4.0.0']) {
      expect(raiseSdkFloor(_pubspec(sdk))?.text, contains("sdk: '>=$runtimeMinDart <4.0.0'"), reason: sdk);
    }
  });

  test('um SDK de Dart 3 fica como está', () {
    for (final sdk in ['^3.6.0', "'>=3.0.0 <4.0.0'", '">=3.2.0"', 'any']) {
      expect(raiseSdkFloor(_pubspec(sdk)), isNull, reason: sdk);
    }
    expect(raiseSdkFloor('name: sem_environment\n'), isNull);
  });

  test('uma versão maior que não cabe num int não rebenta: o pubspec fica como estava (LOW da Segurança)', () {
    expect(raiseSdkFloor(_pubspec('^99999999999999999999999.0.0')), isNull);
    expect(raiseSdkFloor(_pubspec('">=99999999999999999999999.0.0 <3.0.0"')), isNull);
  });

  test('o pubspec com CRLF mantém os fins de linha', () {
    final r = raiseSdkFloor(_pubspec('">=2.19.0 <3.0.0"').replaceAll('\n', '\r\n'));
    expect(r!.text, contains("  sdk: '>=$runtimeMinDart <4.0.0'\r\n"));
    expect(r.text.replaceAll('\r\n', ''), isNot(contains('\n')));
  });

  test('raiseProjectSdkFloor grava o pubspec da pasta e devolve a nota; sem mudança não grava', () {
    final dir = Directory.systemTemp.createTempSync('sdk_dart3_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final f = File(p.join(dir.path, 'pubspec.yaml'))..writeAsStringSync(_pubspec('">=2.19.0 <3.0.0"'));
    final note = raiseProjectSdkFloor(dir.path);
    expect(note, isNotNull);
    expect(f.readAsStringSync(), contains("sdk: '>=$runtimeMinDart <4.0.0'"));
    expect(raiseProjectSdkFloor(dir.path), isNull, reason: 'a segunda vez já está em Dart 3');
    expect(raiseProjectSdkFloor(p.join(dir.path, 'nao_existe')), isNull);
  });

  test('importar ecrãs para um projeto em Dart 2.19 sobe-lhe o SDK e põe a nota no relatório', () async {
    final root = Directory.systemTemp.createTempSync('sdk_dart3_imp_');
    addTearDown(() => root.deleteSync(recursive: true));
    final dir = (Directory(p.join(root.path, 'projeto'))..createSync()).path;
    final pubspec = File(p.join(dir, 'pubspec.yaml'))..writeAsStringSync(_pubspec('">=2.19.0 <3.0.0"'));
    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    final (proj, forms) = await io.adoptProject(dir);
    final ecra = File(p.join(root.path, 'ecra.dart'))
      ..writeAsStringSync('import \'package:flutter/material.dart\';\n'
          'class Ola extends StatelessWidget {\n'
          '  const Ola({super.key});\n'
          '  @override\n'
          '  Widget build(BuildContext context) => const Text(\'ola\');\n'
          '}\n');
    final report = await importScreensIntoProject(io, proj, forms, [ecra.path]);
    expect(pubspec.readAsStringSync(), contains("sdk: '>=$runtimeMinDart <4.0.0'"));
    expect(report, contains('O pubspec pedia o SDK `">=2.19.0 <3.0.0"`'));
  });

  test('o banco sobe o SDK da cópia e guarda a nota (como o IDE)', () {
    final banco = File('tool/banco_importacao.dart').readAsStringSync();
    expect(banco, contains("import 'package:dartrad_studio/core/pubspec_sdk.dart';"));
    expect(banco, contains('raiseProjectSdkFloor(dest)'));
  });

  test('a nota tem tradução no relatório em inglês', () {
    final note = raiseSdkFloor(_pubspec('">=2.19.0 <3.0.0"'))!.note;
    final en = translateImportReport('$note\n');
    expect(en, isNot(equals('$note\n')));
    expect(en, contains('`">=2.19.0 <3.0.0"`'));
  });
}
