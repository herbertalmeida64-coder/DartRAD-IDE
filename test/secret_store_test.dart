// O SecretStore com o DPAPI verdadeiro, por FFI: cifra e decifra, não lança processos e lê o que as
// versões anteriores (por PowerShell) gravaram. Os outros testes usam o cofre falso do
// flutter_test_config; este tira-o de propósito.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/secret_store.dart';
import 'package:dartrad_studio/core/windows_tools.dart';
import 'package:flutter_test/flutter_test.dart';

/// Os ids dos processos filhos deste processo, tirando o próprio PowerShell que pergunta e o conhost.
Future<Set<String>> _filhos() async {
  final r = await Process.run(systemTool('powershell'), [
    '-NoProfile',
    '-NonInteractive',
    '-Command',
    'Get-CimInstance Win32_Process -Filter "ParentProcessId=$pid" | '
        r'Where-Object { $_.ProcessId -ne $PID -and $_.Name -ne "conhost.exe" } | ForEach-Object { $_.ProcessId }',
  ]).timeout(const Duration(seconds: 60));
  expect(r.exitCode, 0, reason: '${r.stderr}');
  return const LineSplitter().convert('${r.stdout}').map((l) => l.trim()).where((l) => l.isNotEmpty).toSet();
}

/// O DPAPI como as versões anteriores o faziam (PowerShell), só para provar que os valores gravados
/// continuam legíveis. Com limite de tempo e morto se o passar.
Future<String> _powershell(String metodo, String base64Entrada) async {
  final p = await Process.start(systemTool('powershell'), [
    '-NoProfile',
    '-NonInteractive',
    '-Command',
    'Add-Type -AssemblyName System.Security; '
        r'$e = [Convert]::FromBase64String([Console]::In.ReadToEnd().Trim()); '
        '[Convert]::ToBase64String([Security.Cryptography.ProtectedData]::$metodo('
        r'$e, $null, [Security.Cryptography.DataProtectionScope]::CurrentUser))',
  ]);
  var acabou = false;
  try {
    final saidas = Future.wait([p.stdout.transform(utf8.decoder).join(), p.stderr.transform(utf8.decoder).join()]);
    p.stdin.write(base64Entrada);
    await p.stdin.close();
    final r = await saidas.timeout(const Duration(seconds: 60));
    expect(await p.exitCode.timeout(const Duration(seconds: 10)), 0, reason: r[1]);
    acabou = true;
    return r[0].trim();
  } finally {
    if (!acabou) p.kill();
  }
}

void main() {
  final saltar = Platform.isWindows ? false : 'só no Windows';
  const limite = Timeout(Duration(minutes: 3));
  Future<String> Function(bool, String)? antes;

  setUp(() {
    antes = SecretStore.cofreDeTestes;
    SecretStore.cofreDeTestes = null;
  });
  tearDown(() => SecretStore.cofreDeTestes = antes);

  test('cifra e decifra sem deixar processos', () async {
    final antesDe = await _filhos();
    for (final claro in ['sk-ção-😀', '', 'a' * 20000]) {
      final cifrado = await SecretStore.protect(claro);
      expect(cifrado, startsWith('dpapi:'));
      expect(cifrado.length, greaterThan(40));
      expect(await SecretStore.unprotect(cifrado), claro);
    }
    expect((await _filhos()).difference(antesDe), isEmpty, reason: 'ficou um processo lançado pelo SecretStore');
    // E nenhum se lança: um que acabasse depressa não aparecia na lista acima.
    for (final f in ['lib/assistant/secret_store.dart', 'lib/core/windows_dpapi.dart']) {
      expect(File(f).readAsStringSync(), isNot(matches(RegExp('startProcess|runProcess|Process[.]'))), reason: f);
    }
  }, timeout: limite, skip: saltar);

  test('vários pedidos ao mesmo tempo, cada um com o seu valor', () async {
    final claros = List.generate(30, (i) => 'chave-$i');
    final cifrados = await Future.wait(claros.map(SecretStore.protect));
    expect(await Future.wait(cifrados.map(SecretStore.unprotect)), claros);
  }, timeout: limite, skip: saltar);

  test('lê o que o PowerShell gravou, e o PowerShell lê o que o FFI grava', () async {
    const claro = 'sk-antiga-çã';
    final emBase64 = base64Encode(utf8.encode(claro));
    expect(await SecretStore.unprotect('dpapi:${await _powershell('Protect', emBase64)}'), claro);
    final novo = await SecretStore.protect(claro);
    expect(await _powershell('Unprotect', novo.substring(6)), emBase64);
  }, timeout: limite, skip: saltar);

  test('um valor estragado dá null, e o seguinte continua a funcionar', () async {
    final cifrado = await SecretStore.protect('abc');
    final bytes = base64Decode(cifrado.substring(6));
    bytes[bytes.length - 1] ^= 0xff;
    for (final mau in ['dpapi:${base64Encode(bytes)}', 'dpapi:', 'dpapi:isto não é base64', 'dpapi:AAAA']) {
      expect(await SecretStore.unprotect(mau), isNull, reason: mau);
    }
    expect(await SecretStore.unprotect(cifrado), 'abc');
  }, timeout: limite, skip: saltar);
}
