// O passo do ISCC do compilar_setup.ps1 (decisão B do Líder, 08/12): compila sempre numa pasta nova do
// TEMP, confere o SHA-256, copia para installer\Output, confere a cópia pelo mesmo hash e apaga só a
// pasta do TEMP que criou. Prova-se com um ISCC falso (um .ps1), sem compilar nada.
@TestOn('windows')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

final _funcoes = p.absolute('installer', 'iscc_pelo_temp.ps1');

/// Um ISCC falso: escreve "setup falso" no `.exe` de nome /F dentro da pasta de /O e sai com [codigo].
String _isccFalso(Directory dir, {int codigo = 0}) {
  final f = File(p.join(dir.path, 'iscc_falso.ps1'));
  f.writeAsStringSync('''
\$o = (\$args | Where-Object { \$_ -like '/O*' } | Select-Object -First 1).Substring(2)
\$n = (\$args | Where-Object { \$_ -like '/F*' } | Select-Object -First 1).Substring(2)
if ($codigo -eq 0) { [IO.File]::WriteAllText((Join-Path \$o "\$n.exe"), 'setup falso') }
exit $codigo
''');
  return f.path;
}

/// Corre a função com o TEMP do teste e devolve (código, saída).
Future<(int, String)> _correr(Directory raiz, String iscc, Directory destino) async {
  final temp = Directory(p.join(raiz.path, 'temp'))..createSync(recursive: true);
  final script = '''
\$ErrorActionPreference = 'Stop'
. '$_funcoes'
try {
  \$r = Invoke-IsccPeloTemp -Iscc '$iscc' -Argumentos @('/Qp', 'x.iss') -Nome 'DartRAD_Studio_9_setup' -Destino '${destino.path}'
  Write-Output "OK \$(\$r.Setup) \$(\$r.Sha256)"
} catch { Write-Output "ERRO \$(\$_.Exception.Message)"; exit 1 }
''';
  final r = await Process.run('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', script],
      environment: {'TEMP': temp.path, 'TMP': temp.path});
  return (r.exitCode, '${r.stdout}${r.stderr}');
}

void main() {
  late Directory raiz;
  setUp(() => raiz = Directory.systemTemp.createTempSync('iscc_temp_test_'));
  tearDown(() => raiz.deleteSync(recursive: true));

  test('compila no TEMP, copia para Output com o SHA-256 conferido e apaga só a pasta que criou', () async {
    final destino = Directory(p.join(raiz.path, 'Output'))..createSync();
    final outra = Directory(p.join(raiz.path, 'temp', 'de_outro'))..createSync(recursive: true);
    final (codigo, saida) = await _correr(raiz, _isccFalso(raiz), destino);
    expect(codigo, 0, reason: saida);
    final setup = File(p.join(destino.path, 'DartRAD_Studio_9_setup.exe'));
    expect(setup.readAsStringSync(), 'setup falso');
    expect(saida, contains('OK ${setup.path} '));
    expect(RegExp(r'OK \S.* [0-9a-f]{64}').hasMatch(saida), isTrue, reason: saida);
    final sobra = Directory(p.join(raiz.path, 'temp')).listSync().map((e) => p.basename(e.path)).toList();
    expect(sobra, [p.basename(outra.path)], reason: 'só a pasta que ele criou sai; a de outro fica');
  });

  test('se o ISCC falhar: erro com o código, Output intacto e a pasta do TEMP apagada', () async {
    final destino = Directory(p.join(raiz.path, 'Output'))..createSync();
    File(p.join(destino.path, 'DartRAD_Studio_9_setup.exe')).writeAsStringSync('o anterior');
    final (codigo, saida) = await _correr(raiz, _isccFalso(raiz, codigo: 2), destino);
    expect(codigo, 1);
    expect(saida, contains('ERRO'));
    expect(saida, contains('2'));
    expect(File(p.join(destino.path, 'DartRAD_Studio_9_setup.exe')).readAsStringSync(), 'o anterior');
    expect(Directory(p.join(raiz.path, 'temp')).listSync(), isEmpty);
  });
}
