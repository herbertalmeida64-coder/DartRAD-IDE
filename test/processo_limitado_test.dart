// PROTOCOLO 5.1 nos guiões do installer (installer\processo_limitado.ps1): limite de tempo com a árvore
// parada, PID guardado, stdin fechado, TEMP/TMP próprio da corrida e nenhuma espera pelos descendentes.
// Prova-se com guiões .ps1 falsos, sem compilar nada.
@TestOn('windows')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

final _funcoes = p.absolute('installer', 'processo_limitado.ps1');

String _ps1(Directory dir, String nome, String corpo) {
  final f = File(p.join(dir.path, nome))..writeAsStringSync(corpo);
  return f.path;
}

/// Corre [corpo] depois de carregar as funções, com o TEMP/TMP do teste; devolve (código, saída).
Future<(int, String)> _correr(Directory dir, String corpo) async {
  final temp = Directory(p.join(dir.path, 'temp'))..createSync();
  final script = "\$ErrorActionPreference = 'Stop'\n. '$_funcoes'\n$corpo";
  final r = await Process.run('powershell.exe', ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-Command', script],
      environment: {'TEMP': temp.path, 'TMP': temp.path}).timeout(const Duration(minutes: 2));
  return (r.exitCode, '${r.stdout}${r.stderr}');
}

bool _vivo(int pid) {
  final r = Process.runSync('tasklist.exe', ['/FI', 'PID eq $pid', '/NH']);
  return '${r.stdout}'.contains(' $pid ');
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('processo_limitado_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('os argumentos chegam iguais (espaços, aspas e barra no fim) e devolve o código de saída', () async {
    final saida = p.join(dir.path, 'args.txt');
    final eco = _ps1(dir, 'eco.ps1', "[IO.File]::WriteAllLines('$saida', [string[]]\$args)\nexit 7\n");
    final (codigo, texto) = await _correr(dir, r'''
$c = Invoke-Limitado -Exe '%ECO%' -Argumentos @('simples', 'com espaço', 'aspas "dentro"', 'C:\pasta com espaço\') -Minutos 1
Write-Output "CODIGO $c"
'''.replaceAll('%ECO%', eco));
    expect(codigo, 0, reason: texto);
    expect(texto, contains('CODIGO 7'));
    expect(File(saida).readAsLinesSync(), ['simples', 'com espaço', 'aspas "dentro"', r'C:\pasta com espaço\']);
  });

  test('um .cmd com & | ^ < > % num argumento é recusado antes de correr (o cmd interpretá-los-ia)', () async {
    final marca = p.join(dir.path, 'correu.txt');
    final cmd = File(p.join(dir.path, 'x.cmd'))..writeAsStringSync('@echo sim> "$marca"\r\n');
    final (codigo, texto) = await _correr(dir, '''
try { Invoke-Limitado -Exe '${cmd.path}' -Argumentos @('a & del x') -Minutos 0.5 | Out-Null; Write-Output 'SEM ERRO' }
catch { Write-Output "ERRO \$(\$_.Exception.Message)" }
''');
    expect(codigo, 0, reason: texto);
    expect(texto, contains('ERRO x.cmd: o argumento'));
    expect(File(marca).existsSync(), isFalse);
  });

  test('o stdin chega fechado: quem lê uma resposta não fica à espera', () async {
    final le = _ps1(dir, 'le.ps1', "\$r = [Console]::In.ReadLine()\nif (\$null -eq \$r) { exit 0 } else { exit 3 }\n");
    final (codigo, texto) = await _correr(dir, "Write-Output \"CODIGO \$(Invoke-Limitado -Exe '$le' -Minutos 0.5)\"");
    expect(codigo, 0, reason: texto);
    expect(texto, contains('CODIGO 0'));
  });

  test('passado o limite, para a árvore e lança um erro com o PID', () async {
    final pidFilho = p.join(dir.path, 'filho.txt');
    final lento = _ps1(dir, 'lento.ps1', '''
\$f = Start-Process powershell.exe -ArgumentList '-NoProfile', '-Command', 'Start-Sleep 300' -PassThru -WindowStyle Hidden
[IO.File]::WriteAllText('$pidFilho', "\$(\$f.Id)")
Start-Sleep 300
''');
    final inicio = DateTime.now();
    final (codigo, texto) = await _correr(dir, '''
try { Invoke-Limitado -Exe '$lento' -Minutos 0.1 -Nome 'lento' | Out-Null; Write-Output 'SEM ERRO' }
catch { Write-Output "ERRO \$(\$_.Exception.Message)" }
''');
    expect(codigo, 0, reason: texto);
    expect(texto, contains('ERRO lento passou do limite'));
    expect(DateTime.now().difference(inicio), lessThan(const Duration(seconds: 60)));
    final filho = int.parse(File(pidFilho).readAsStringSync().trim());
    expect(_vivo(filho), isFalse, reason: 'o filho do processo parado também sai (taskkill /T)');
  });

  test('não espera pelos descendentes: sai logo e para os que ficaram vivos', () async {
    final pidFilho = p.join(dir.path, 'neto.txt');
    final pai = _ps1(dir, 'pai.ps1', '''
\$f = Start-Process powershell.exe -ArgumentList '-NoProfile', '-Command', 'Start-Sleep 300' -PassThru -WindowStyle Hidden
[IO.File]::WriteAllText('$pidFilho', "\$(\$f.Id)")
exit 0
''');
    final inicio = DateTime.now();
    final (codigo, texto) = await _correr(dir, "Write-Output \"CODIGO \$(Invoke-Limitado -Exe '$pai' -Minutos 1)\"");
    expect(codigo, 0, reason: texto);
    expect(texto, contains('CODIGO 0'));
    expect(texto, contains('AVISO'));
    expect(DateTime.now().difference(inicio), lessThan(const Duration(seconds: 45)));
    expect(_vivo(int.parse(File(pidFilho).readAsStringSync().trim())), isFalse);
  });

  test('a corrida tem TEMP/TMP próprio, guarda os PID e no fim repõe o TEMP e apaga só a sua pasta', () async {
    final mostra = _ps1(dir, 'mostra.ps1', "[IO.File]::WriteAllText('${p.join(dir.path, 'temp_filho.txt')}', \$env:TEMP + '|' + \$env:TMP)\n");
    final (codigo, texto) = await _correr(dir, '''
\$antes = \$env:TEMP
\$c = Start-CorridaTemp
Invoke-Limitado -Exe '$mostra' -Minutos 0.5 | Out-Null
\$pids = [IO.File]::ReadAllText(\$c.Pids)
Stop-CorridaTemp
Write-Output "CORRIDA \$(\$c.Pasta)"
Write-Output "PIDS \$pids"
Write-Output "REPOSTO \$(\$env:TEMP -eq \$antes) \$(Test-Path -LiteralPath \$c.Pasta)"
''');
    expect(codigo, 0, reason: texto);
    final corrida = RegExp(r'CORRIDA (\S+)').firstMatch(texto)!.group(1)!;
    expect(p.basename(corrida), startsWith('dartrad_corrida_'));
    expect(File(p.join(dir.path, 'temp_filho.txt')).readAsStringSync(), '${p.join(corrida, 'tmp')}|${p.join(corrida, 'tmp')}');
    expect(RegExp(r'PIDS \d+ mostra\.ps1 \d{4}-').hasMatch(texto), isTrue, reason: texto);
    expect(texto, contains('REPOSTO True False'));
  });

  test('uma corrida dentro de outra herda a pasta dela (TEMP curto) e só a de fora a apaga', () async {
    final filho = _ps1(dir, 'filho.ps1', '''
\$ErrorActionPreference = 'Stop'
. '$_funcoes'
\$c = Start-CorridaTemp
[IO.File]::WriteAllText('${p.join(dir.path, 'filho.txt')}', "\$(\$c.Herdada)|\$env:TEMP")
Stop-CorridaTemp
''');
    final (codigo, texto) = await _correr(dir, '''
\$c = Start-CorridaTemp
Invoke-Limitado -Exe '$filho' -Minutos 0.5 | Out-Null
Write-Output "DEPOIS_DO_FILHO \$(Test-Path -LiteralPath \$c.Pasta)"
Stop-CorridaTemp
Write-Output "CORRIDA \$(\$c.Pasta) \$(Test-Path -LiteralPath \$c.Pasta) [\$env:DARTRAD_CORRIDA]"
''');
    expect(codigo, 0, reason: texto);
    final corrida = RegExp(r'CORRIDA (\S+) ').firstMatch(texto)!.group(1)!;
    expect(p.basename(corrida), matches(RegExp(r'^dartrad_corrida_[0-9a-f]{8}$')));
    expect(File(p.join(dir.path, 'filho.txt')).readAsStringSync(), 'True|${p.join(corrida, 'tmp')}');
    expect(texto, contains('DEPOIS_DO_FILHO True'), reason: 'a herdada não apaga a pasta da mãe');
    expect(texto, contains('$corrida False []'), reason: 'a de fora apaga-a e tira a DARTRAD_CORRIDA');
  });

  test('uma mãe que morreu sem limpar não é herdada: a corrida faz a sua e não toca na dela', () async {
    final morta = Directory(p.join(dir.path, 'dartrad_corrida_00000000', 'tmp'))..createSync(recursive: true);
    File(p.join(morta.parent.path, 'dono.txt')).writeAsStringSync('999999');
    final (codigo, texto) = await _correr(dir, '''
\$env:DARTRAD_CORRIDA = '${morta.parent.path}'
\$c = Start-CorridaTemp
Write-Output "HERDADA \$(\$c.Herdada) \$(\$c.Pasta -eq '${morta.parent.path}')"
Stop-CorridaTemp
''');
    expect(codigo, 0, reason: texto);
    expect(texto, contains('HERDADA False False'));
    expect(morta.existsSync(), isTrue, reason: 'a pasta da mãe morta fica (não é desta corrida)');
  });

  test('os guiões do installer lançam os processos só pelo Invoke-Limitado', () {
    for (final nome in ['compilar_setup.ps1', 'compilar_pasta_neutra.ps1', 'iscc_pelo_temp.ps1']) {
      final t = File(p.join('installer', nome)).readAsStringSync();
      expect(t, contains('processo_limitado.ps1'), reason: nome);
      for (final proibido in [r'& $flutterBat', '& powershell', 'Start-Process', '& robocopy', '& tar.exe', r'& $Iscc', 'archive --format']) {
        expect(t, isNot(contains(proibido)), reason: '$nome: $proibido');
      }
    }
    final setup = File(p.join('installer', 'compilar_setup.ps1')).readAsStringSync();
    expect(setup, contains(r'$null = Start-CorridaTemp'));
    expect(RegExp(r'Stop-CorridaTemp\s+exit 1').hasMatch(setup), isTrue, reason: 'a Falha também limpa a corrida');
    expect(setup, isNot(contains(r'C:\Users\')), reason: 'o -Flutter por omissão vem do perfil, sem nome de conta');
  });
}
