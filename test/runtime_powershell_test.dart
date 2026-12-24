// Seguimento da +14 (lista do M4): o runtime das apps chamava o powershell só pelo nome (o passo
// `resize` da automação). O Windows procura um programa também na pasta atual antes do System32,
// e a pasta atual de uma app pode ser a de um projeto de fora: um powershell.exe lá corria. Passa a
// caminho completo do %SystemRoot%\System32. O runtime_dart36_test cobre a sintaxe em Dart 3.6.
import 'dart:io';

import 'package:dartrad_studio/runtime/dartrad.dart' show radWindowsPowerShell;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('o powershell do runtime é o do System32, pelo caminho completo', () {
    final ps = radWindowsPowerShell();
    if (!Platform.isWindows) {
      expect(ps, 'powershell');
      return;
    }
    final sistema = Platform.environment['SystemRoot'] ?? r'C:\Windows';
    expect(p.isAbsolute(ps), isTrue);
    expect(p.equals(ps, p.join(sistema, 'System32', 'WindowsPowerShell', 'v1.0', 'powershell.exe')), isTrue,
        reason: ps);
    expect(File(ps).existsSync(), isTrue);
  });

  test('o runtime não chama nenhum programa do Windows só pelo nome', () {
    final pelaNome = RegExp(
        r'''Process\.(?:start|run|runSync)\(\s*['"](?:where|powershell|pwsh|taskkill|cmd|explorer)(?:\.exe)?['"]''');
    final achados = <String>[];
    for (final f in Directory('lib/runtime').listSync().whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      for (final m in pelaNome.allMatches(f.readAsStringSync())) {
        achados.add('${p.basename(f.path)}: ${m[0]}');
      }
    }
    expect(achados, isEmpty);
  });
}
