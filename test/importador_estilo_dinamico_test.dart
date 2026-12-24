// m4-importador-1-2-21, grupo D: o estilo de um Text que só se sabe ao correr (o TypographyExample
// do material_ui: `style: emphasized ? emphasizedStyle : baseline`, com os estilos do textTheme
// numa lista de registos) passa ao TLabel em código. Ficava com a letra de omissão (20 px de
// altura em vez de 64, 52, 44…) e tudo o que vinha por baixo subia.
@Timeout(Duration(minutes: 3))
library;

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

/// [semErros]: falso só no caso do `await`, que num build() síncrono já é um erro de sintaxe na
/// origem (e a unidade gerada leva-o noutro sítio); aí só conta que o estilo não se copia.
ImportedScreen _import(String fields, String body, {bool semErros = true}) {
  final s = importFlutterSource('''
import 'package:flutter/material.dart';

class Ecra extends StatefulWidget {
  const Ecra({super.key});

  @override
  State<Ecra> createState() => _EcraState();
}

class _EcraState extends State<Ecra> {
  $fields

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = TextTheme.of(context);
    return $body;
  }
}
''').screens.single;
  final errors = parseString(content: s.code, throwIfDiagnostics: false).errors;
  if (semErros) expect(errors, isEmpty, reason: 'a unidade de ${s.form.name} tem erros de sintaxe');
  return s;
}

CompModel _label(ImportedScreen s, String caption) =>
    s.form.descendants.firstWhere((c) => c.type == 'TLabel' && c.props['Caption'] == caption);

void main() {
  test('um estilo escolhido ao correr (`cond ? a : b`) vai para o TLabel em código, com o tamanho, o peso e a linha', () {
    final s = _import('bool grande = true;\n  TextStyle? a;\n  TextStyle? b;', '''
Column(children: [
      Text('Titulo', style: grande ? a : b),
    ])''');
    final l = _label(s, 'Titulo');
    expect(l.props.keys.where((k) => k.startsWith('Font.')), isEmpty);
    final nome = l.name[0].toLowerCase() + l.name.substring(1);
    expect(s.code, contains('final TextStyle? estilo${l.name} = grande ? a : b;'));
    for (final campo in ['fontSize', 'fontWeight', 'fontLineHeight', 'fontLetterSpacing', 'fontColor', 'fontItalic']) {
      expect(s.code, contains('$nome.$campo ='), reason: campo);
    }
  });

  test('o TypographyExample: o estilo do registo do for chega a cada cartão', () {
    final s = _import('bool emphasized = false;', '''
ListView(children: [
      for (final (String name, TextStyle? baseline, TextStyle? emph) in <(String, TextStyle?, TextStyle?)>[
        ('Display Medium', textTheme.displayMedium, textTheme.displayMediumEmphasized),
        ('Title Large', textTheme.titleLarge, textTheme.titleLargeEmphasized),
      ])
        Card(child: Text(name, style: emphasized ? emph : baseline)),
    ])''');
    expect(s.code, contains('= emphasized ? emph : baseline;'));
    expect(s.code, contains('.fontSize ='));
  });

  test('um estilo que já se lê ao converter (textTheme.x, TextStyle(…), copyWith) fica como estava: sem código', () {
    final s = _import('', '''
Column(children: [
      Text('Grande', style: textTheme.displayMedium),
      Text('Escrito', style: const TextStyle(fontSize: 18)),
      Text('Copia', style: textTheme.labelSmall?.copyWith(color: Colors.red)),
    ])''');
    expect(_label(s, 'Grande').props['Font.Size'], 45);
    expect(_label(s, 'Escrito').props['Font.Size'], 18);
    expect(s.code, isNot(contains('final TextStyle? estilo')));
  });

  test('um estilo calculado por uma chamada (`Theme.of(context)…`, `_estilo()`) não se copia: pode precisar do contexto', () {
    final s = _import('TextStyle _estilo() => const TextStyle();', '''
Column(children: [
      Text('Chamada', style: _estilo()),
      Text('Contexto', style: DefaultTextStyle.of(context).style),
    ])''');
    expect(s.code, isNot(contains('final TextStyle? estilo')));
  });

  // A condição do Líder (15/12/2026) para o código que vai para o _updateTexts: só nomes, campos e
  // `?:` do formulário. Um teste por caso que a forma estrita recusa.
  group('a forma estrita recusa cada caso, sozinho', () {
    const campos = "bool grande = true;\n  TextStyle? a;\n  TextStyle? b;\n  String nome = '';\n  String x = '';";
    void recusa(String estilo, {bool semErros = true}) {
      final s = _import(campos, "Column(children: [Text('Caso', style: $estilo)])", semErros: semErros);
      expect(_label(s, 'Caso').props.keys.where((k) => k.startsWith('Font.')), isEmpty);
      expect(s.code, isNot(contains('final TextStyle? estilo')), reason: estilo);
    }

    test('uma chamada sozinha (sem o context)', () => recusa('grande ? a : _escolhe(b)'));
    test('o context sozinho, sem chamada (um campo dele)', () => recusa('grande ? context.estilo : b'));
    test('o context como valor', () => recusa('grande ? context : b'));
    test('interpolação de texto da origem na condição', () => recusa("'a\$nome' == x ? a : b"));
    // (o portão do lote 59: um `await` num build() síncrono é um erro de sintaxe na própria origem;
    // o caso fica para provar que, mesmo assim, o estilo não se copia)
    test('um await', () => recusa('grande ? await a : b', semErros: false));
    test('uma cascata', () => recusa('grande ? (a?..hashCode) : b'));
    test('um índice', () => recusa('[a, b][grande ? 0 : 1]'));
    test('um cast e o `!`', () {
      recusa('grande ? (a as TextStyle) : b');
      recusa('grande ? a! : b');
    });
    test('uma função literal', () => recusa('grande ? (() => a)() : b'));
  });

  // O portão do lote 59 (wonderous, +12 erros no gerado): `style: $styles.text.callout`, uma
  // variável de topo da app, num ficheiro `part of`. Os nomes têm de ser do PRÓPRIO formulário
  // (campos, getters, parâmetros, locais e variáveis de ciclo da classe), e um `part of` não tem
  // os imports (nem o TextStyle) na unidade.
  group('só nomes do próprio formulário', () {
    ImportedScreen comTopo(String topo, String estilo) {
      final s = importFlutterSource('''
import 'package:flutter/material.dart';

$topo

class Ecra extends StatefulWidget {
  const Ecra({super.key});

  @override
  State<Ecra> createState() => _EcraState();
}

class _EcraState extends State<Ecra> {
  bool grande = true;
  TextStyle? b;

  @override
  Widget build(BuildContext context) {
    return Column(children: [Text('Caso', style: $estilo)]);
  }
}
''').screens.single;
      return s;
    }

    test('uma variável de topo da app (`\$styles.text.callout`) não se copia', () {
      final s = comTopo('final estilos = Estilos();\nclass Estilos { final TextStyle? callout = null; }', 'grande ? estilos.callout : b');
      expect(s.code, isNot(contains('final TextStyle? estilo')));
    });

    test('um estático de outra classe (`Estilos.titulo`) não se copia', () {
      final s = comTopo('class Estilos { static const TextStyle titulo = TextStyle(); }', 'grande ? Estilos.titulo : b');
      expect(s.code, isNot(contains('final TextStyle? estilo')));
    });

    test('os campos do próprio formulário continuam a copiar-se', () {
      final s = comTopo('', 'grande ? b : null');
      expect(s.code, contains('final TextStyle? estilo'));
    });

    test('num ficheiro `part of` não se copia (a unidade não tem os imports, nem o TextStyle)', () {
      final s = importFlutterSource('''
part of 'app.dart';

class Ecra extends StatefulWidget {
  const Ecra({super.key});

  @override
  State<Ecra> createState() => _EcraState();
}

class _EcraState extends State<Ecra> {
  bool grande = true;
  TextStyle? a;
  TextStyle? b;

  @override
  Widget build(BuildContext context) {
    return Column(children: [Text('Caso', style: grande ? a : b)]);
  }
}
''').screens.single;
      expect(s.code, isNot(contains('final TextStyle? estilo')));
    });
  });
}
