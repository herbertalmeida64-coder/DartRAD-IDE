// Relatório do importador em inglês (1.0.1): as linhas com modelo saem em inglês, com as partes que
// variam no sítio; as que não têm modelo ficam em português, sem perder nada.
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/import_report_en.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('o relatório inglês explica a escala de texto recusada e a dinâmica', () {
    expect(
      translateImportLine('LabelA: TextScaleFactor aceita valores maiores que 0 e até 10. Ficou com a escala do ambiente.'),
      'LabelA uses the ambient text scale because TextScaleFactor must be greater than 0 and at most 10.',
    );
    expect(
      translateImportLine('- Host1 mostra o código original (a escala do texto depende do widget original): `Text(x)`.'),
      '- Host1 shows the original code (the text scale depends on the original widget): `Text(x)`.',
    );
  });

  test('o resumo de um ecrã sai em inglês com os números no sítio', () {
    expect(
      translateImportLine(
        '- Componentes DartRAD: 29; TWidgetHost (código original): 1, com cerca de 8 widgets dentro (43% convertido).',
      ),
      '- DartRAD components: 29; TWidgetHost (original code): 1, with about 8 widgets inside (43% converted).',
    );
  });

  test('um ponto a rever mantém a caixa e o nome do widget', () {
    expect(
      translateImportLine('  - [ ] O widget `Form` à volta foi retirado (atravessado): confirma que não fazia falta.'),
      '  - [ ] The surrounding `Form` widget was removed (passed through): check that it was not needed.',
    );
  });

  test('títulos e avisos traduzem o prefixo e o texto', () {
    expect(translateImportLine('## O que foi gravado no projeto'), '## What was saved in the project');
    expect(translateImportLine('- Aviso: Nada a rever.'), '- Warning: Nothing to review.');
  });

  test('uma linha sem modelo fica em português, inteira', () {
    const line = '  - [ ] Uma frase que nenhum modelo conhece.';
    expect(translateImportLine(line), line);
  });

  test('o relatório inteiro mantém as linhas vazias e a ordem', () {
    const pt = '# Importação de ecrãs Flutter para o DartRAD\n\nOrigem: `a.dart`\n';
    expect(translateImportReport(pt), '# Import of Flutter screens into DartRAD\n\nSource: `a.dart`\n');
  });

  test('os avisos com variantes escolhem o modelo certo', () {
    expect(
      translateImportLine('  - [ ] O `FutureBuilder` virou `_load()` (chamado no OnCreate), com `_a`, `_b` e `_c`; '
          'para voltar a carregar (por ex. num botão "Tentar de novo"), chama `_load()`.'),
      '  - [ ] The `FutureBuilder` became `_load()` (called in OnCreate), with `_a`, `_b` and `_c`; '
      'to load again (e.g. in a "Try again" button), call `_load()`.',
    );
    expect(
      translateImportLine('- O widget `Card` virou um TFlowPanel: confirma o espaçamento e o que ele fazia além de pôr '
          'os filhos em coluna.'),
      '- The `Card` widget became a TFlowPanel: check the spacing and what it did besides stacking the children in a column.',
    );
    expect(
      translateImportLine('- Host1 mostra o código original (sem nome): `Foo()`.'),
      '- Host1 shows the original code (sem nome): `Foo()`.',
    );
  });

  test('um grupo com "{1}" escrito não é trocado outra vez', () {
    expect(
      translateImportLine('- O controller `_c{1}` passou a ser o EditA: no código copiado, `_c.text` virou `editA.text`.'),
      '- The controller `_c{1}` became EditA: in the copied code, `_c.text` became `editA.text`.',
    );
  });

  // Se uma frase do flutter_import mudar sem o modelo mudar com ela, esta prova falha em vez de a
  // linha passar a sair em português sem ninguém dar por isso.
  test('as linhas "- [ ]" do importador a sério saem traduzidas', () {
    const src = '''
import 'package:flutter/material.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  List<Widget> acoes() => [];

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('A'), actions: acoes()));
}
''';
    final report = importFlutterSource(src, sourceImport: '../ecra.dart').report('ecra.dart');
    final todos = report.split('\n').where((l) => l.trimLeft().startsWith('- [ ] ')).toList();
    expect(todos, isNotEmpty, reason: report);
    for (final l in todos) {
      expect(translateImportLine(l), isNot(l), reason: 'sem modelo em inglês: $l');
    }
  });

  test('a linha dos tipos e o porquê de um TWidgetHost, do importador a sério, saem em inglês', () {
    const src = '''
import 'package:flutter/material.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SegmentedButton<int>(segments: const [ButtonSegment(value: 1, label: Text('a'))], onSelectionChanged: (_) {}),
  );
}
''';
    final en = translateImportReport(importFlutterSource(src, sourceImport: '../ecra.dart').report('ecra.dart'));
    expect(en, contains('- Types: inferred by the importer (the Dart analyzer did not resolve them).'));
    expect(en, contains('shows the original code (SegmentedButton without `selected:`)'), reason: en);
    expect(en, isNot(contains('Tipos:')));
  });

  test('os avisos do projeto de origem saem em inglês', () {
    expect(
      translateImportLine(foreignPackageWarning('ecra.dart', 'igreja')),
      '- Warning: `ecra.dart` belongs to the `igreja` package, which this project does not depend on: it was '
      'copied to lib/importado/ and its relative imports may not resolve. Add `igreja` to the pubspec.yaml '
      'dependencies (e.g. with path:) and import again to use it as package:igreja/….',
    );
    expect(
      translateImportLine(noPackageConfigWarning(r'C:\app')),
      r'- Warning: the source project (`C:\app`) has no `.dart_tool/package_config.json`, so the types were not '
      'resolved and are inferred (more `dynamic`). Run `flutter pub get` in that folder and import again.',
    );
  });

  test('um ecrã importado outra vez: a linha e a lista do que mudou saem em inglês', () {
    expect(
      translateImportLine('- `FormLogin` ATUALIZADO (já vinha de `lib/login.dart`): componentes novos `Btn1`; a unidade '
          'mudou (ou tinha código escrito à mão). A versão anterior ficou em `importacao_anterior/form_login.dart.txt` e `.rform`.'),
      '- `FormLogin` UPDATED (it already came from `lib/login.dart`): new components `Btn1`; the unit changed (or had '
      'hand-written code). The previous version was kept in `importacao_anterior/form_login.dart.txt` and `.rform`.',
    );
  });

  test('cada porquê tem as mesmas marcas em português e em inglês', () {
    final marks = RegExp(r'\{\d+\}');
    for (final e in importReasonsEn.entries) {
      expect(marks.allMatches(e.value).map((m) => m[0]).toSet(), marks.allMatches(e.key).map((m) => m[0]).toSet(),
          reason: e.key);
    }
  });

  test('as marcas de cada modelo vão de {0} a {n-1}, sem saltos', () {
    final marks = RegExp(r'\{(\d+)\}');
    for (final k in importReportEn.keys) {
      final got = marks.allMatches(k).map((m) => int.parse(m[1]!)).toList();
      expect(got, List.generate(got.length, (i) => i), reason: k);
    }
  });

  test('cada modelo tem as mesmas marcas em português e em inglês', () {
    final marks = RegExp(r'\{\d+\}');
    for (final e in importReportEn.entries) {
      final pt = marks.allMatches(e.key).map((m) => m[0]).toSet();
      final en = marks.allMatches(e.value).map((m) => m[0]).toSet();
      expect(en, pt, reason: e.key);
    }
  });
}
