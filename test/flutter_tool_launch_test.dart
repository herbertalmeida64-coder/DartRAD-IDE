// O lançador do Flutter (candidata 1.0.0+14, defeito do passo 11 da 2.ª verificação na máquina
// limpa): com a instalação por omissão em `C:\VBC SoftSuite\…`, o "Novo projeto" falhava sempre com
// "'C:\VBC' não é reconhecido como um comando interno". O `flutter create` leva um argumento com
// espaço (`--description "Projeto DartRAD …"`) e o `runInShell` fazia `cmd /c "…\flutter.bat" … "…"`:
// com mais de duas aspas, o cmd tira a primeira e a última e corta o caminho no espaço.
//
// Estes testes lançam de verdade um flutter.bat falso numa pasta com espaço, a partir de uma pasta
// de projeto com espaço e acento, por todos os caminhos do FlutterTool (exec, devices, startRun).
@TestOn('windows')
library;

import 'dart:async';
import 'dart:io';

import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Um flutter.bat falso: `devices` responde com um dispositivo em JSON; o resto escreve os
/// argumentos e a pasta onde correu.
const _bat = '@echo off\r\n'
    'if "%1"=="devices" (\r\n'
    '  echo [{"id":"windows","name":"Windows","targetPlatform":"windows-x64"}]\r\n'
    '  exit /b 0\r\n'
    ')\r\n'
    'echo ARGS=(%*)\r\n'
    'echo CWD=(%CD%)\r\n'
    'exit /b 0\r\n';

void main() {
  late Directory base;
  late String flutterBat;
  late String projeto;

  setUp(() {
    base = Directory.systemTemp.createTempSync('dartrad_lancador_');
    final bin = Directory(p.join(base.path, 'VBC SoftSuite teste', 'DartRAD Studio', 'flutter', 'bin'))
      ..createSync(recursive: true);
    flutterBat = (File(p.join(bin.path, 'flutter.bat'))..writeAsStringSync(_bat)).path;
    projeto = (Directory(p.join(base.path, 'Documents', 'DartRAD Projetos', 'Olá Mundo'))
          ..createSync(recursive: true))
        .path;
  });

  tearDown(() => base.deleteSync(recursive: true));

  test('flutter create com um argumento com espaço: corre, com os argumentos e a pasta certos', () async {
    final linhas = <String>[];
    final code = await FlutterTool(flutterBat).exec(
      ['create', '--platforms=windows,android,web', '--project-name', 'ola_mundo', '--org', 'com.dartrad',
        '--description', 'Projeto DartRAD OlaMundo', '.'],
      projeto,
      (l, _) => linhas.add(l),
    );
    final texto = linhas.join('\n');
    expect(texto, isNot(contains('VBC')), reason: 'o caminho do flutter.bat não pode ser cortado no espaço');
    expect(code, 0, reason: texto);
    expect(texto, contains('ARGS=(create --platforms=windows,android,web --project-name ola_mundo'));
    expect(texto, contains('--description "Projeto DartRAD OlaMundo" .)'));
    // A pasta do projeto, com espaço (o acento sai na página de código do cmd).
    expect(texto, contains(r'Documents\DartRAD Projetos\Ol'));
  });

  test('doctor, pub get, build e analyze pelo mesmo lançador', () async {
    final tool = FlutterTool(flutterBat);
    for (final args in [
      ['doctor'],
      ['pub', 'get'],
      ['build', 'windows', '--release'],
      ['analyze', '--no-fatal-infos', '--no-fatal-warnings'],
    ]) {
      final linhas = <String>[];
      final code = await tool.exec(args, projeto, (l, _) => linhas.add(l));
      expect(code, 0, reason: '${args.join(' ')}: ${linhas.join('\n')}');
      expect(linhas.join('\n'), contains('ARGS=(${args.join(' ')})'));
    }
  });

  test('devices: lê o JSON do flutter.bat numa pasta com espaço', () async {
    final d = await FlutterTool(flutterBat).devices();
    expect(d.map((x) => x.id), ['windows']);
  });

  test('flutter run: arranca, escreve os argumentos e termina com 0', () async {
    final tool = FlutterTool(flutterBat);
    final linhas = <String>[];
    final fim = Completer<int>();
    await tool.startRun(projeto, 'windows', (l, _) => linhas.add(l), fim.complete);
    final code = await fim.future.timeout(const Duration(seconds: 30));
    expect(code, 0, reason: linhas.join('\n'));
    expect(linhas.join('\n'), contains('ARGS=(run -d windows)'));
  });

  test('um caminho guardado sem extensão (…\\flutter\\bin\\flutter) usa o flutter.bat ao lado', () async {
    final semExtensao = flutterBat.substring(0, flutterBat.length - '.bat'.length);
    final linhas = <String>[];
    final code = await FlutterTool(semExtensao).exec(['doctor'], projeto, (l, _) => linhas.add(l));
    expect(code, 0, reason: linhas.join('\n'));
    expect(linhas.join('\n'), contains('ARGS=(doctor)'));
  });

  test('um flutter.bat num caminho com & não é lançado', () async {
    final dir = Directory(p.join(base.path, 'R&D', 'flutter', 'bin'))..createSync(recursive: true);
    final bat = (File(p.join(dir.path, 'flutter.bat'))..writeAsStringSync(_bat)).path;
    final linhas = <(String, bool)>[];
    final code = await FlutterTool(bat).exec(['doctor'], projeto, (l, e) => linhas.add((l, e)));
    expect(code, isNot(0));
    expect(linhas.any((l) => l.$2 && l.$1.contains('recusado')), isTrue, reason: '$linhas');
  });

  test('um argumento que o cmd interpretaria (& | < > ^ % ! ou aspas) não é lançado', () async {
    for (final mau in ['a&calc', 'x|y', 'a>b', 'c<d', 'e^f', '%PATH%', 'g!h', 'i"j', 'k\nl']) {
      final linhas = <(String, bool)>[];
      final code = await FlutterTool(flutterBat).exec(['create', mau], projeto, (l, e) => linhas.add((l, e)));
      expect(code, isNot(0), reason: mau);
      expect(linhas.any((l) => l.$2), isTrue, reason: '$mau: diz porquê, como erro');
      expect(linhas.any((l) => l.$1.contains('ARGS=')), isFalse, reason: '$mau: o .bat não corre');
    }
  });
}
