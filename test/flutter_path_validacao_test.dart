// m5-ide-1-1-1 (nota da Segurança): antes de gravar o flutter.bat (a escolha do aviso e o campo das Opções,
// ambos pelo setFlutterPath), exige-se caminho absoluto, ficheiro que exista e o nome flutter.bat; senão,
// uma linha nas Mensagens e não se grava. Vazio continua a querer dizer «procurar automaticamente».
import 'dart:io';

import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _aviso = 'Escolhe o flutter.bat da pasta bin do Flutter';

void main() {
  late Directory dir;
  late File bat;
  late StudioController ctl;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('flutter_path_');
    bat = File(p.join(dir.path, 'flutter', 'bin', 'FLUTTER.BAT'))
      ..createSync(recursive: true)
      ..writeAsStringSync('@echo off');
    ctl = StudioController(settings: StudioSettings()..flutterPath = null, runtimeSource: '');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  void recusa(String path) {
    final antes = ctl.settings.flutterPath;
    final cmd = ctl.tool.flutterCmd;
    expect(ctl.setFlutterPath(path), isFalse, reason: path);
    expect(ctl.settings.flutterPath, antes, reason: 'não grava $path');
    expect(ctl.tool.flutterCmd, cmd);
    expect(ctl.messages.last.text, _aviso);
  }

  test('caminho relativo: não grava', () => recusa(r'flutter\bin\flutter.bat'));

  test('ficheiro que não existe: não grava', () => recusa(p.join(dir.path, 'nao', 'flutter.bat')));

  test('outro nome: não grava', () {
    final outro = File(p.join(dir.path, 'outro.bat'))..writeAsStringSync('@echo off');
    recusa(outro.path);
  });

  test('o flutter.bat certo (sem distinguir maiúsculas) grava', () {
    expect(ctl.setFlutterPath(bat.path), isTrue);
    expect(ctl.settings.flutterPath, bat.path);
    expect(ctl.tool.flutterCmd, bat.path);
  });

  test('caminho de rede (UNC): não grava, nem com barras para a frente', () {
    recusa(r'\\servidor\partilha\flutter\bin\flutter.bat');
    recusa('//servidor/partilha/flutter/bin/flutter.bat');
  });

  test('com letra de unidade grava', () {
    expect(RegExp(r'^[A-Za-z]:').hasMatch(bat.path), isTrue, reason: 'a pasta temporária tem letra de unidade');
    expect(ctl.setFlutterPath(bat.path), isTrue);
  });

  test('vazio volta a procurar automaticamente', () {
    expect(ctl.setFlutterPath('  '), isTrue);
    expect(ctl.settings.flutterPath, isNull);
  });
}
