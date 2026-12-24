// Línguas do IDE: nos ficheiros de interface já passados a tr(), nenhum texto em português
// fica de fora. Um literal conta como texto de interface se tiver acentos, duas palavras
// seguidas ou for uma palavra com maiúscula inicial ('Fechar'). O que é mesmo fixo (nomes
// próprios, texto que vai para um modelo ou para um ficheiro, chaves) leva `// sem-tr` na linha.
import 'dart:io';

import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/modelos.dart';
import 'package:dartrad_studio/l10n/ide_en.dart';
import 'package:flutter_test/flutter_test.dart';

/// Os ficheiros vigiados. Acrescenta-se um quando fica todo em tr().
const _files = <String>[
  'lib/ui/assistant_options.dart',
  'lib/ui/assistant_panel.dart',
  'lib/ui/assistant_providers_tab.dart',
  'lib/ui/menu_designer.dart',
  'lib/ui/help_view.dart',
  'lib/ui/designer.dart',
  'lib/ide/controller.dart',
];

final _trCall = RegExp(r"""\btrf?\(\s*((?:'(?:[^'\\\n]|\\.)*'\s*)+)""");
final _literal = RegExp(r"""(?<![A-Za-z0-9_])(r?)('(?:[^'\\\n]|\\.)*'|"(?:[^"\\\n]|\\.)*")""");
final _interpolation = RegExp(r'\$\{[^}]*\}|\$[A-Za-z_][A-Za-z0-9_]*');
final _accent = RegExp('[áàâãéêíóôõúçÁÀÂÃÉÊÍÓÔÕÚÇ]');
final _twoWords = RegExp(r'[A-Za-zÀ-ÿ]+[,.:;]? [A-Za-zÀ-ÿ]+');
final _capitalized = RegExp(r'^[A-ZÀ-Ý][a-zà-ÿ]{2,}\b');

/// Teclas de atalho ('Ctrl+X', 'Del', 'F9'): iguais em todas as línguas.
final _shortcut = RegExp(r'^((Ctrl|Shift|Alt)\+)*([A-Z]|F\d+|Del|Esc|Enter|Tab)$');

/// Nomes de componentes, propriedades e eventos ('Caption', 'Width', 'OnClick'): são do
/// produto, iguais em todas as línguas.
final _identifiers = <String>{
  'Form',
  for (final m in [...radComponents, formMeta]) ...[
    m.type,
    m.baseName,
    ...m.events,
    for (final p in m.props) ...[p.key, p.label, if (p.group.isNotEmpty) p.group],
  ],
};

/// Os literais de [source] que parecem texto de interface e não estão em tr()/trf().
List<String> untranslatedLiterals(String source) {
  final found = <String>[];
  // Os textos já em tr() saem primeiro (podem ocupar várias linhas).
  final rest = source.replaceAllMapped(_trCall, (m) => 'tr(${'\n' * '\n'.allMatches(m.group(0)!).length}');
  final lines = rest.split('\n');
  for (var i = 0; i < lines.length; i++) {
    var line = lines[i];
    final trimmed = line.trimLeft();
    if (trimmed.startsWith('//') || trimmed.startsWith('import ') || trimmed.startsWith('export ')) continue;
    if (line.contains('// sem-tr')) continue;
    for (final m in _literal.allMatches(line)) {
      if (m.group(1) == 'r') continue; // expressões regulares
      final raw = m.group(2)!;
      final text = raw.substring(1, raw.length - 1).replaceAll(_interpolation, '').trim();
      if (text.isEmpty || _identifiers.contains(text) || _shortcut.hasMatch(text)) continue;
      if (_accent.hasMatch(text) || _twoWords.hasMatch(text) || _capitalized.hasMatch(text)) {
        found.add('${i + 1}: $raw');
      }
    }
  }
  return found;
}

void main() {
  test('o detetor apanha o texto de interface e deixa o resto', () {
    expect(untranslatedLiterals("Text('Fechar')"), hasLength(1));
    expect(untranslatedLiterals("Text('Não há nada')"), hasLength(1));
    expect(untranslatedLiterals("Text('a ler as bibliotecas')"), hasLength(1));
    expect(untranslatedLiterals("Text(tr('Fechar'))"), isEmpty);
    expect(untranslatedLiterals("Text(trf(\n  'Agente {0}'\n  ' ligado', [a]))"), isEmpty);
    expect(untranslatedLiterals("s.provider == 'jarvis' ? 'http://127.0.0.1:8765' : '\${a.name}'"), isEmpty);
    expect(untranslatedLiterals("RegExp(r'^[A-Za-z0-9_-]{1,40}\$')"), isEmpty);
    expect(untranslatedLiterals("Tab(text: 'Jarvis'), // sem-tr"), isEmpty);
    expect(untranslatedLiterals("// 'Um comentário não conta'"), isEmpty);
    expect(untranslatedLiterals("m.props['Caption'] = c.prop('ActivePageIndex')"), isEmpty);
    expect(untranslatedLiterals("hint: 'Ctrl+Shift+N', other: 'Del'"), isEmpty);
  });

  for (final path in _files) {
    test('$path: todo o texto de interface passa por tr()', () {
      expect(
        untranslatedLiterals(File(path).readAsStringSync()),
        isEmpty,
        reason: 'literais fora de tr() em $path (linha: texto); se for mesmo fixo, // sem-tr na linha',
      );
    });
  }

  // Textos que vivem em dados (core/modelos.dart) e só passam pelo tr() ao serem mostrados: um
  // literal destes não aparece num ficheiro vigiado, por isso confere-se a tabela diretamente.
  test('os nomes propostos dos modelos de projeto têm tradução em inglês', () {
    final missing = [
      for (final t in projectTemplates)
        if (!ideStringsEn.containsKey(t.defaultName)) t.defaultName,
    ];
    expect(missing, isEmpty, reason: 'defaultName sem entrada em ide_en.dart');
  });
}
