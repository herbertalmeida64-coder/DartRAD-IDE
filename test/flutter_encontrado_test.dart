// O Flutter que o setup encontra (1.0.2): flutter_encontrado.txt ao lado do executável, com o caminho do
// flutter.bat. Só vale um caminho absoluto, que exista e se chame flutter.bat.
import 'dart:io';

import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tmp;
  late String exe;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('dartrad_flutter_encontrado_');
    exe = p.join(tmp.path, 'app', 'dartrad_studio.exe');
    Directory(p.dirname(exe)).createSync(recursive: true);
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  String bat([String nome = 'flutter.bat']) {
    final f = File(p.join(tmp.path, 'sdk', 'bin', nome))..createSync(recursive: true);
    return f.path;
  }

  void escrever(String texto) => File(p.join(p.dirname(exe), 'flutter_encontrado.txt')).writeAsStringSync(texto);

  test('lê o caminho do flutter.bat, com espaços e fim de linha à volta', () {
    final c = bat();
    escrever('\r\n  $c  \r\n');
    expect(FlutterTool.encontradoPeloSetup(exe), c);
  });

  test('sem o ficheiro, vazio, relativo, inexistente ou que não seja flutter.bat: nada', () {
    expect(FlutterTool.encontradoPeloSetup(exe), isNull);
    escrever('');
    expect(FlutterTool.encontradoPeloSetup(exe), isNull);
    escrever(r'flutter\bin\flutter.bat');
    expect(FlutterTool.encontradoPeloSetup(exe), isNull);
    escrever(p.join(tmp.path, 'nao_existe', 'flutter.bat'));
    expect(FlutterTool.encontradoPeloSetup(exe), isNull);
    escrever(bat('calc.bat'));
    expect(FlutterTool.encontradoPeloSetup(exe), isNull);
  });

  test('um caminho de rede (UNC, com barras invertidas ou normais) é recusado', () {
    // Um UNC que existe de verdade (a partilha administrativa deste computador): sem a recusa, era aceite.
    final local = bat();
    final unc = '${r'\\localhost'}${r'\'}${local.replaceFirst(':', r'$')}';
    if (File(unc).existsSync()) {
      escrever(unc);
      expect(FlutterTool.encontradoPeloSetup(exe), isNull);
    }
    escrever(r'\\servidor\partilha\flutter\bin\flutter.bat');
    expect(FlutterTool.encontradoPeloSetup(exe), isNull);
    escrever('//servidor/partilha/flutter/bin/flutter.bat');
    expect(FlutterTool.encontradoPeloSetup(exe), isNull);
  });

  test('um ficheiro enorme ou estragado não conta', () {
    escrever('a' * 5000);
    expect(FlutterTool.encontradoPeloSetup(exe), isNull);
    File(p.join(p.dirname(exe), 'flutter_encontrado.txt')).writeAsBytesSync([0xff, 0xfe, 0x41]);
    expect(FlutterTool.encontradoPeloSetup(exe), isNull);
  });
}
