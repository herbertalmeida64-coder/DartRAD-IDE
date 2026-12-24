// Build sem caminhos de desenvolvimento (m3-lancamento-6): nenhum «C:\Projetos» nem «worktrees\» no
// código do IDE (lib/) nem nos assets do pubspec, e o installer\compilar_pasta_neutra.ps1 compila de uma
// cópia limpa fora das pastas de desenvolvimento e procura esses caminhos nos binários.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _proibidos = [r'C:\Projetos', 'C:/Projetos', r'worktrees\', 'worktrees/'];

/// Os ficheiros de lib/ e dos assets do pubspec (pastas: só o primeiro nível, como o Flutter).
List<File> _ficheirosDoIde() {
  final fs = <File>[
    for (final e in Directory('lib').listSync(recursive: true))
      if (e is File && e.path.endsWith('.dart')) e,
  ];
  final pubspec = File('pubspec.yaml').readAsLinesSync();
  final inicio = pubspec.indexWhere((l) => l.trim() == 'assets:');
  expect(inicio, greaterThan(0), reason: 'o pubspec tem de ter a lista de assets');
  for (final l in pubspec.skip(inicio + 1)) {
    final m = RegExp(r'^\s+-\s+(\S+)\s*$').firstMatch(l);
    if (m == null) break;
    final a = m.group(1)!;
    if (a.endsWith('/')) {
      fs.addAll(Directory(a).listSync().whereType<File>());
    } else {
      fs.add(File(a));
    }
  }
  return fs;
}

void main() {
  test('nenhum caminho de desenvolvimento em lib/ nem nos assets', () {
    final fs = _ficheirosDoIde();
    expect(fs.length, greaterThan(100));
    final achados = <String>[];
    for (final f in fs) {
      final String texto;
      try {
        texto = f.readAsStringSync();
      } on FileSystemException {
        continue; // um asset binário (imagem): não tem texto.
      }
      for (final x in _proibidos) {
        if (texto.contains(x)) achados.add('${p.normalize(f.path)}: $x');
      }
    }
    expect(achados, isEmpty);
  });

  test('o jarvis_biblioteca.py não tem um caminho absoluto por omissão', () {
    final py = File('tool/jarvis_biblioteca.py').readAsStringSync();
    expect(py, isNot(contains(r'Path(r"C:')));
    expect(py, contains('DARTRAD_LALA_GUI'));
  });

  test('o compilar_pasta_neutra.ps1 compila de uma cópia limpa e procura os caminhos nos binários', () {
    final ps = File(r'installer\compilar_pasta_neutra.ps1');
    expect(ps.readAsBytesSync().take(3), [0xEF, 0xBB, 0xBF], reason: 'o PowerShell 5.1 precisa do BOM');
    final t = ps.readAsStringSync();
    expect(t, contains(r"@('-C', $raiz, 'archive', '--format=tar'"));
    expect(t, contains('compilar_setup.ps1'));
    expect(t, contains(r'Test-PastaNeutra $Destino $raiz $env:USERPROFILE'));
    expect(t, contains(r'Find-CaminhosDev $release $agulhas'));
    final destino = RegExp(r"\[string\]\$Destino = '([^']+)'").firstMatch(t)!.group(1)!;
    expect(destino.toLowerCase(), isNot(anyOf(contains('projetos'), contains('worktrees'))));
    expect(t, contains("'.dartrad-pasta-neutra'"), reason: 'só apaga uma pasta que ele próprio fez');
    // Cada «rd /s /q» vem depois de conferir a marca, também no -Limpar com -SoProcurar.
    final apagar = RegExp(r'rd /s /q').allMatches(t).length;
    expect(RegExp(r'Join-Path \$Destino \$marca\)\)\) \{\s*Falha').allMatches(t).length, apagar);
    expect(t, contains('icacls.exe \$Destino /inheritance:r'), reason: 'a pasta nasce fechada a outras contas');
    expect(t, isNot(contains(r'C:\Users\')), reason: 'sem o perfil de ninguém escrito no guião');
  });
}
