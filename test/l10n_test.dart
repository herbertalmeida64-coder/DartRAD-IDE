// Línguas do IDE: todos os tr('...') do código têm tradução inglesa, e tr/trf funcionam.
import 'dart:io';

import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:flutter_test/flutter_test.dart';

/// As chaves tr('...') e trf('...') escritas no código. Também as que o formatador partiu:
/// `tr(` seguido de mudança de linha, e literais encostados ('a' 'b'), que o Dart junta.
Set<String> trKeys() {
  final call = RegExp(r"""\btrf?\(\s*((?:'(?:[^'\\\n]|\\.)*'\s*)+)""");
  final literal = RegExp(r"""'((?:[^'\\\n]|\\.)*)'""");
  final keys = <String>{};
  for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
    for (final m in call.allMatches(f.readAsStringSync())) {
      keys.add(literal.allMatches(m.group(1)!).map((l) => l.group(1)!.replaceAll(r"\'", "'")).join());
    }
  }
  return keys;
}

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('todos os textos do IDE têm tradução inglesa', () {
    final keys = trKeys();
    expect(keys.length, greaterThan(100));
    expect(missingTranslations('en', keys), isEmpty);
  });

  test('tr, trf e a língua do sistema', () {
    expect(tr('Ficheiro'), 'Ficheiro');
    ideLanguage.value = 'en';
    expect(tr('Ficheiro'), 'File');
    expect(tr('texto sem tradução'), 'texto sem tradução', reason: 'o que falta fica em português');
    expect(resolveIdeLanguage('system', systemLocale: 'pt_PT'), 'pt');
    expect(resolveIdeLanguage('system', systemLocale: 'pt-BR'), 'pt');
    expect(resolveIdeLanguage('system', systemLocale: 'de_DE'), 'en');
    expect(resolveIdeLanguage('en'), 'en');
  });
}
