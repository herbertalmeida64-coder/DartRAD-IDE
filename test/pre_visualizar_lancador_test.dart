// A pré-visualização com dados de desenho corre código do utilizador: lança-se pelo lançador seguro
// (windows_tools.startProcess, como todos os processos do IDE desde a +14) e continua SEM o ambiente
// do IDE — só o que quem chama dá, mais o do lançador (NoDefaultCurrentDirectoryInExePath).
// Lança de verdade um flutter.bat falso que escreve o que vê no ambiente.
@TestOn('windows')
library;

import 'dart:async';
import 'dart:io';

import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _bat = '@echo off\r\n'
    'echo PERFIL=[%USERPROFILE%]\r\n'
    'echo DADOS=[%DARTRAD_DADOS%]\r\n'
    'echo SEMPASTA=[%NoDefaultCurrentDirectoryInExePath%]\r\n'
    'echo ARGS=(%*)\r\n'
    'exit /b 0\r\n';

void main() {
  test('a pré-visualização não herda o ambiente do IDE e leva o do lançador', () async {
    expect(Platform.environment['USERPROFILE'], isNotNull, reason: 'o teste precisa de uma variável do pai');
    final base = Directory.systemTemp.createTempSync('pre_vis_lancador_');
    addTearDown(() => base.deleteSync(recursive: true));
    final bin = Directory(p.join(base.path, 'flutter', 'bin'))..createSync(recursive: true);
    final bat = File(p.join(bin.path, 'flutter.bat'))..writeAsStringSync(_bat);
    final proj = Directory(p.join(base.path, 'Projeto'))..createSync();

    final linhas = <String>[];
    final fim = Completer<int>();
    await FlutterTool(bat.path).startPreview(
      proj.path,
      'windows',
      'lib/main_preview.dart',
      {
        'SystemRoot': Platform.environment['SystemRoot'] ?? r'C:\Windows',
        'DARTRAD_DADOS': 'ok',
      },
      (l, _) => linhas.add(l),
      fim.complete,
    );
    final code = await fim.future.timeout(const Duration(seconds: 30));
    final texto = linhas.join('\n');
    expect(code, 0, reason: texto);
    expect(texto, contains('PERFIL=[]'), reason: 'herdou o USERPROFILE do IDE');
    expect(texto, contains('DADOS=[ok]'));
    expect(texto, contains('SEMPASTA=[1]'));
    expect(texto, contains('ARGS=(run -d windows -t lib/main_preview.dart)'));
  });
}
