// Candidata 1.3.0 (Coordenador, 18/12): o compilar_setup.ps1 aceita sem -Teste só a definição
// «LaLaSrc=<pasta>» (o pacote antigo do LaLa numa pasta de build), valida-a e regista-a. Confere-se o texto.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

String _ler(String rel) {
  final bytes = File(rel).readAsBytesSync();
  final semBom = bytes.length >= 3 && bytes[0] == 0xEF && bytes[1] == 0xBB && bytes[2] == 0xBF
      ? bytes.sublist(3)
      : bytes;
  return utf8.decode(semBom).replaceAll('\r\n', '\n');
}

void main() {
  final s = _ler(p.join('installer', 'compilar_setup.ps1'));

  test('sem -Teste só passa um único LaLaSrc=; qualquer outra definição continua a exigir -Teste', () {
    expect(s, contains(r"$soLaLaSrc = ($Definir.Count -eq 1) -and ($Definir[0] -like 'LaLaSrc=*')"));
    expect(s, contains(r'if (-not $Teste -and ($SemCompilarExe -or ($Definir.Count -and -not $soLaLaSrc) -or $Sufixo)) {'));
    expect(s, isNot(contains(r'if (-not $Teste -and ($SemCompilarExe -or $Definir.Count -or $Sufixo)) {')),
        reason: 'a guarda antiga sai');
  });

  test('o LaLaSrc dado é absoluto e local, e fica no log com o SHA-256 do Instalar.ps1', () {
    final i = s.indexOf(r'if ($soLaLaSrc) {');
    expect(i, greaterThan(0));
    final bloco = s.substring(i, s.indexOf('\n}', i));
    expect(bloco, contains(r'[IO.Path]::IsPathRooted($lalaSrc)'));
    expect(bloco, contains(r"$lalaSrc.StartsWith('\\')"), reason: 'nada de \\\\servidor');
    expect(bloco, contains(r"$lalaSrc -notmatch '^[A-Za-z]:\\'"));
    expect(i, lessThan(s.indexOf(r"if (-not (Test-Path (Join-Path $lalaSrc '*')))")), reason: 'valida antes de usar');
    expect(s, contains(r'Write-Host "  LaLaSrc usado ..................... $lalaSrc"'));
    expect(s, contains(r"(Get-FileHash $instalarLaLa -Algorithm SHA256).Hash.ToLower()"));
    expect(s, contains(r'Write-Host "  Instalar.ps1 do LaLa (SHA-256) .... $shaInstalar"'));
  });

  test('o /D continua a passar as definições ao ISCC', () {
    expect(s, contains(r'foreach ($d in $Definir) { $argumentos += "/D$d" }'));
  });
}
