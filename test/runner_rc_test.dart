// Metadados do exe do IDE (história m1-candidata-7): o Runner.rc diz VBC SoftSuite (empresa e
// direitos), igual ao diálogo Sobre, e está em UTF-8 com o code_page certo para o © não se estragar.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/runtime_license.dart';
import 'package:flutter_test/flutter_test.dart';

/// O e-mail público da empresa, que está no LICENSE-RUNTIME.txt: com o texto da licença dentro do runtime, vai
/// para todas as apps feitas com ele (strings do binário). Só pode estar na licença (e no Sobre, se lá vier).
const _emailEmpresa = 'contact@vbcsoftsuite.com';

/// Se a linha nomeia o titular ou dá o e-mail da empresa.
bool _nomeiaTitular(String l) => l.contains('Herbert') || l.contains(_emailEmpresa);

/// A constante da licença no runtime: o corpo entre `r'''` e `'''` (DECISÃO do Líder de 14/12: a licença do
/// runtime é texto legal, igual ao LICENSE-RUNTIME.txt que o IDE escreve em cada projeto).
final _licencaNoRuntime = RegExp(r"const radRuntimeLicenseText = r'''\r?\n([\s\S]*?)''';");

/// Os problemas do nome do titular no código do runtime ([conteudo], o lib/runtime/dartrad.dart): a
/// constante da licença tem de existir e ser IGUAL, byte a byte, ao [kRuntimeLicense] (o LICENSE-RUNTIME.txt);
/// o nome só pode aparecer nela (e em comentários): qualquer outra linha com ele é um problema.
List<String> _titularNoRuntime(String conteudo) {
  final problemas = <String>[];
  var resto = conteudo;
  final m = _licencaNoRuntime.firstMatch(conteudo);
  if (m == null) {
    problemas.add('falta a constante radRuntimeLicenseText');
  } else {
    if (m[1]!.replaceAll('\r\n', '\n') != kRuntimeLicense) {
      problemas.add('a constante radRuntimeLicenseText não é igual ao LICENSE-RUNTIME.txt');
    }
    resto = conteudo.replaceRange(m.start, m.end, '');
  }
  final linhas = resto.split(RegExp(r'\r?\n'));
  for (var i = 0; i < linhas.length; i++) {
    final l = linhas[i];
    if (_nomeiaTitular(l) && !l.trimLeft().startsWith('//')) problemas.add('fora da constante: ${l.trim()}');
  }
  return problemas;
}

/// O valor de `VALUE "<key>", "<valor>" "\0"` no Runner.rc.
String? _value(String rc, String key) => RegExp('VALUE "${RegExp.escape(key)}", "([^"]*)"').firstMatch(rc)?.group(1);

void main() {
  final bytes = File('windows/runner/Runner.rc').readAsBytesSync();

  test('o Runner.rc está em UTF-8 (sem BOM) e diz ao compilador de recursos que é UTF-8', () {
    final rc = utf8.decode(bytes); // lança se não for UTF-8 válido
    expect(bytes.take(3).toList(), isNot([0xEF, 0xBB, 0xBF]));
    expect(rc, contains('#pragma code_page(65001)'));
    // O pragma tem de vir antes do primeiro carácter que não é ASCII (o ©).
    expect(rc.indexOf('#pragma code_page(65001)'), lessThan(rc.indexOf('©')));
  });

  test('empresa VBC SoftSuite (nome comercial) e direitos do titular, Herbert Junior (já não pt.dartrad)', () {
    final rc = utf8.decode(bytes);
    expect(_value(rc, 'CompanyName'), 'VBC SoftSuite');
    expect(_value(rc, 'LegalCopyright'), '© 2026 Herbert Junior (VBC SoftSuite)');
    expect(rc, isNot(contains('pt.dartrad')));
    expect(_value(rc, 'ProductName'), 'DartRAD IDE');
  });

  test('igual ao Sobre: o mesmo titular no texto legal (pt e en) e a empresa no cabeçalho', () {
    final dialogs = File('lib/ui/dialogs.dart').readAsStringSync();
    expect(dialogs, contains("applicationLegalese: tr('© 2026 Herbert Junior (VBC SoftSuite)."));
    expect(dialogs, contains('· VBC SoftSuite'));
    expect(
      File('lib/l10n/ide_en.dart').readAsStringSync(),
      contains("'© 2026 Herbert Junior (VBC SoftSuite). Flutter"),
    );
  });

  test('o nome do titular só aparece no texto legal do Sobre (em nenhum outro ecrã nem texto)', () {
    final bad = <String>[];
    final files = [
      ...Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')),
      ...Directory('Docs/ajuda').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.md')),
      File('README.md'),
      File('README.pt.md'),
    ];
    // O texto da licença do runtime (LICENSE-RUNTIME.txt, que o IDE escreve nos projetos) tem de nomear
    // o titular: é um documento legal, não um ecrã.
    files.removeWhere((f) => f.path.replaceAll('\\', '/').endsWith('lib/core/runtime_license.dart'));
    // O runtime: só a constante da licença, igual ao LICENSE-RUNTIME.txt, pode nomear o titular.
    final runtime = files.firstWhere((f) => f.path.replaceAll('\\', '/').endsWith('lib/runtime/dartrad.dart'));
    files.remove(runtime);
    bad.addAll([for (final p in _titularNoRuntime(runtime.readAsStringSync())) '${runtime.path}: $p']);
    for (final f in files) {
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final l = lines[i];
        if (!_nomeiaTitular(l) || l.trimLeft().startsWith('//')) continue;
        // A linha do texto legal (dialogs.dart) e a tradução dela (a chave e o valor em ide_en.dart).
        if (l.contains('© 2026 Herbert Junior (VBC SoftSuite).')) continue;
        bad.add('${f.path}:${i + 1}: ${l.trim()}');
      }
    }
    expect(bad, isEmpty);
  });

  group('a exceção do titular no runtime é exata', () {
    // (os fins de linha do checkout variam, CRLF ou LF: o teste trabalha sempre com LF)
    final runtime = File('lib/runtime/dartrad.dart').readAsStringSync().replaceAll('\r\n', '\n');

    test('o runtime de hoje cumpre: só a constante da licença, igual ao LICENSE-RUNTIME.txt, nomeia o titular', () {
      expect(_titularNoRuntime(runtime), isEmpty);
    });

    test('o nome do titular noutra constante do runtime falha', () {
      expect(
        _titularNoRuntime("$runtime\nconst outraConstante = 'Herbert Junior';\n"),
        contains(startsWith('fora da constante:')),
      );
    });

    test('o e-mail da empresa noutra constante do runtime falha (só pode estar na licença)', () {
      expect(
        _titularNoRuntime("$runtime\nconst outroContacto = 'contact@vbcsoftsuite.com';\n"),
        contains(startsWith('fora da constante:')),
      );
    });

    test('o e-mail da empresa só está na licença do runtime e na sua fonte no IDE', () {
      final onde = <String>[];
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
        if (f.readAsStringSync().contains(_emailEmpresa)) onde.add(f.path.replaceAll('\\', '/'));
      }
      expect(onde..sort(), ['lib/core/runtime_license.dart', 'lib/runtime/dartrad.dart']);
    });

    test('uma linha da licença mudada (já não igual ao LICENSE-RUNTIME.txt) falha', () {
      final mexido = runtime.replaceFirst('SPDX-License-Identifier: MIT\n\nCopyright', 'SPDX-License-Identifier: LicenseRef-Outra\n\nCopyright');
      expect(mexido, isNot(runtime));
      expect(_titularNoRuntime(mexido), contains('a constante radRuntimeLicenseText não é igual ao LICENSE-RUNTIME.txt'));
    });

    test('sem a constante da licença falha', () {
      expect(_titularNoRuntime(runtime.replaceAll('const radRuntimeLicenseText', 'const outroNome')), contains('falta a constante radRuntimeLicenseText'));
    });
  });
}
