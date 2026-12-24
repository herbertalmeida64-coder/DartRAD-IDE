// m4-importador-1-2-31: a barreira única do texto-fonte que vai para o _updateTexts, no grau ESCOPO
// (desenho na história, lido pela Segurança a 15/12/2026). Em tabela: cada emissão (um lugar `X` numa
// fonte mínima) × cada caso. Os casos aceites não podem piorar o banco (contadores, traduções, textos
// com valores: 866 das 4803 linhas do banco têm chamadas, interpolação, o context ou índices); os
// recusados não chegam ao código gerado e deixam uma nota sem texto da origem.
@Timeout(Duration(minutes: 5))
library;

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_types.dart';
import 'package:flutter_test/flutter_test.dart';

const _campos = '''
  String nome = '';
  int conta = 0;
  List<String> lista = [];
  void _atualiza() => setState(() {});
  String _chamaAtualiza() { _atualiza(); return ''; }
''';

ImportedScreen _import(String corpo, {bool partOf = false, Set<String> escondidos = const {}}) {
  final cabeca = partOf ? "part of 'app.dart';" : "import 'dart:io';\nimport 'package:flutter/material.dart';";
  return importFlutterSource('''
$cabeca

class Ecra extends StatefulWidget {
  const Ecra({super.key, this.titulo = ''});
  final String titulo;

  @override
  State<Ecra> createState() => _EcraState();
}

class _EcraState extends State<Ecra> {
$_campos

  @override
  Widget build(BuildContext context) {
    return $corpo;
  }
}
''', resolved: ResolvedTypes(const {}, const {}, const {}, const {}, const {}, const {}, const {}, const {},
      const {}, const {}, const {}, const {}, const {}, escondidos)).screens.single;
}

/// Uma emissão: a fonte com o lugar `X` (um texto, do tipo String) e o que o código gerado leva.
typedef _Emissao = ({String nome, String corpo});

const List<_Emissao> _emissoes = [
  (nome: 'caption de um Text', corpo: "Column(children: [Text(X)])"),
  (nome: 'hint de um IconButton', corpo: "IconButton(icon: const Icon(Icons.add), tooltip: X, onPressed: () {})"),
  (nome: 'checked de um Checkbox', corpo: "Checkbox(value: (X).isEmpty, onChanged: (v) {})"),
  (nome: 'enabled de um botão', corpo: "ElevatedButton(onPressed: (X).isEmpty ? null : () {}, child: const Text('Ok'))"),
  (nome: 'itemCount de uma lista', corpo: "ListView.builder(itemCount: (X).length, itemBuilder: (c, i) => const Text('a'))"),
  (nome: 'caption de uma AppBar', corpo: "Scaffold(appBar: AppBar(title: Text(X)), body: const Text('corpo'))"),
];

/// Os casos que o ESCOPO aceita: o texto passa como está.
const _aceites = <String, String>{
  'um campo': 'nome',
  'um campo do widget': 'widget.titulo',
  'uma chamada': 'nome.toUpperCase()',
  'interpolação': r"'Olá $nome'",
  'um índice': 'lista[0]',
  'o context': 'MaterialLocalizations.of(context).okButtonLabel',
  'uma função literal (parâmetro só nela)': "lista.where((x) => x.isNotEmpty).join(',')",
  'Platform.isAndroid (só lê)': "Platform.isAndroid ? 'a' : 'b'",
  'um nome público de um import': 'kDefaultFontSize.toString()',
  'um `//` dentro de um texto': r"'http://x/$nome'",
  // (lote 64: entre duas interpolações seguidas o analisador põe um texto vazio, de comprimento 0, que
  // conta como sintético; não é um token inventado pela recuperação de erros)
  'duas interpolações seguidas': r"'Tamanho: $nome${nome.isEmpty ? ', vazio' : ''}'",
  'duas interpolações com chavetas seguidas': r"'${nome.length}${nome}'",
  // (m4-importador-1-2-32: uma atribuição a um local da própria expressão não muda o ecrã)
  'uma atribuição a um local da própria expressão': '(() { var i = 0; i++; return nome; })()',
};

/// Os casos que o ESCOPO recusa, com o pedaço do motivo na nota.
const _recusados = <String, (String, String)>{
  'um privado de outro ficheiro': ('_deFora', 'nome fora da unidade'),
  'um nome escondido pelo resolvedor': ('escondido', 'nome fora da unidade'),
  'o setState por um método do ecrã': ('_chamaAtualiza()', 'setState'),
  'um texto de várias linhas (aspas triplas)': ("'''a\nb''' + nome", 'várias linhas'),
  'uma anotação numa função literal': ("((@pragma('x') String a) => a)(nome)", 'anotação'),
  'um nome recusado (File)': ("File('x').path", 'nome recusado'),
  'um nome recusado (Process)': ('Process.pid.toString()', 'nome recusado'),
  'Platform.environment': ("Platform.environment['HOME'] ?? ''", 'nome recusado'),
  'Function.apply': ("Function.apply(() => '', []) as String", 'nome recusado'),
  // (m4-importador-1-2-32, LOW da Segurança: o _updateTexts não muda o estado do ecrã)
  'uma atribuição a um campo': ("(nome = 'x')", 'atribuição'),
  'uma atribuição composta a um campo': ("(nome += 'x')", 'atribuição'),
  'um ++ num campo': ('(conta++).toString()', 'atribuição'),
  'um -- prefixo num campo': ('(--conta).toString()', 'atribuição'),
};

void main() {
  for (final em in _emissoes) {
    group('ESCOPO, ${em.nome}', () {
      for (final MapEntry(key: caso, value: x) in _aceites.entries) {
        test('aceita $caso', () {
          final s = _import(em.corpo.replaceAll('X', x));
          // (o `widget.x` passa a um campo do formulário: o importador escreve-o `x`)
          expect(s.code, contains(x.replaceFirst('widget.', '')), reason: 'o texto chega ao código gerado');
          expect(s.todos.where((t) => t.contains('não passou')), isEmpty);
          // (condição da Segurança à regra 2: nada do que se emite deixa um `//` aberto na linha)
          final x1 = x.replaceFirst('widget.', '');
          for (final linha in s.code.split('\n').where((l) => l.contains(x1))) {
            final depois = linha.substring(linha.indexOf(x1) + x1.length);
            final fecho = depois.indexOf(';');
            final comentario = depois.indexOf('//');
            expect(comentario == -1 || (fecho != -1 && fecho < comentario), isTrue, reason: linha);
          }
        });
      }
      for (final MapEntry(key: caso, value: (x, motivo)) in _recusados.entries) {
        test('recusa $caso', () {
          final s = _import(em.corpo.replaceAll('X', x), escondidos: const {'escondido'});
          expect(s.code, isNot(contains(x)), reason: 'o texto não chega ao código gerado');
          final notas = s.todos.where((t) => t.contains('não passou')).toList();
          expect(notas, isNotEmpty);
          expect(notas.any((t) => t.contains(motivo)), isTrue, reason: notas.join('\n'));
          expect(notas.any((t) => t.contains('`')), isFalse, reason: 'a nota não cita a origem entre crases');
        });
      }
      test('num ficheiro part of, recusa um nome que não é do ecrã', () {
        final s = _import(em.corpo.replaceAll('X', 'kDefaultFontSize.toString()'), partOf: true);
        expect(s.code, isNot(contains('kDefaultFontSize')));
      });
    });
  }

  // As exceções da regra 6, fechadas pela Segurança a 15/12/2026: um teste por exceção.
  group('regra 6, as exceções', () {
    void passa(String x) {
      final s = _import("Column(children: [Text(X)])".replaceAll('X', x));
      expect(s.code, contains(x));
    }

    void recusa(String x) {
      final s = _import("Column(children: [Text(X)])".replaceAll('X', x));
      expect(s.code, isNot(contains(x)));
      expect(s.todos.any((t) => t.contains('nome recusado')), isTrue);
    }

    test('Platform.isIOS passa', () => passa("Platform.isIOS ? 'iOS' : 'outro'"));
    test("Platform.environment['X'] recusa", () => recusa("Platform.environment['X'] ?? ''"));
    // (decisão da Segurança, 15/12: pathSeparator entra na lista fechada; é uma String constante,
    // '/' ou '\\', sem I/O nem dado do utilizador. Nada além dele)
    test('Platform.pathSeparator passa', () => passa("'a' + Platform.pathSeparator + 'b'"));
    test('Platform.localHostname continua recusado', () => recusa('Platform.localHostname'));
    test('Platform.numberOfProcessors continua recusado', () => recusa("'\${Platform.numberOfProcessors}'"));
    test('Platform.executable recusa', () => recusa('Platform.executable'));
    test('Platform sozinho (como valor) recusa', () => recusa("[Platform].join(',')"));
    test('Link(uri: …) passa', () {
      final s = _import("ListView(children: [Link(uri: Uri.parse(nome), builder: (c, f) => Text(nome))])");
      expect(s.todos.any((t) => t.contains('nome recusado')), isFalse);
    });
    test("Link('x') recusa", () => recusa("Link('x', 'y').path"));
    test('Link.fromFile recusa', () => recusa('Link.fromFile(nome).path'));
    test('um nome recusado dentro de uma função literal também', () => recusa("lista.map((x) => File(x).path).join()"));
    // (parecer da Segurança à regra 5, 15/12: casos 1 e 2)
    test('o prefixo de um import do dart:io recusa (io.Process e io.stdout)', () {
      for (final x in ['io.Process.pid.toString()', 'io.stdout.toString()']) {
        final s = importFlutterSource('''
import 'dart:io' as io;
import 'package:flutter/material.dart';

class Ecra extends StatefulWidget {
  const Ecra({super.key});
  @override
  State<Ecra> createState() => _EcraState();
}

class _EcraState extends State<Ecra> {
  @override
  Widget build(BuildContext context) => Column(children: [Text($x)]);
}
''').screens.single;
        expect(s.code, isNot(contains(x)), reason: x);
        expect(s.todos.any((t) => t.contains('nome recusado')), isTrue, reason: x);
      }
    });
    test('um tear-off de Process na expressão recusa', () => recusa('[Process.run].length.toString()'));
    test('o nome dentro de um texto não recusa', () => passa(r"'File e Process $nome'"));
  });

  // Condições da Segurança à regra 2 (15/12/2026): o que se emite é a reconstrução pelos tokens, sem
  // comentários e numa só linha (lote 61: recusar os comentários dava notas a mais nos gráficos).
  for (final (caso, x) in [
    ('/* */', 'nome + /* x */ nome'),
    ('//', 'nome + // x\n        nome'),
    ('///', 'nome + /// x\n        nome'),
  ]) {
    test('um comentário $caso no meio sai sem o comentário e numa só linha', () {
      final s = _import('Column(children: [Text($x)])');
      expect(s.code, contains('= nome + nome;'));
      expect(s.code, isNot(contains(' x\n')));
      expect(s.code.contains('/* x */') || s.code.contains('// x'), isFalse);
    });
  }

  test('num ficheiro part of, os nomes do próprio ecrã passam', () {
    final s = _import('Column(children: [Text(nome)])', partOf: true);
    expect(s.code, contains('= nome;'));
  });

  test('uma expressão em várias linhas sai numa só linha', () {
    final s = _import("Column(children: [Text(nome +\n        nome.toUpperCase())])");
    expect(s.code, contains('= nome + nome.toUpperCase();'));
  });

  test('o `await` que o analisador salta continua recusado', () {
    final s = _import("Column(children: [Text(await nome)])");
    expect(s.code, isNot(contains('await nome')));
  });

  test('um nome da classe do ecrã passa mesmo que o resolvedor o marque (o hidden só estreita o resto)', () {
    final s = _import("Column(children: [Text(nome)])", escondidos: const {'nome'});
    expect(s.code, contains('= nome;'));
  });

  // Lote 61 (f2d746ad, +8 notas): linhas válidas que a barreira recusava.
  test('um enum privado do próprio ficheiro passa (o _TableSelection)', () {
    final s = importFlutterSource('''
import 'package:flutter/material.dart';

enum _Modo { um, dois }

class Ecra extends StatefulWidget {
  const Ecra({super.key});
  @override
  State<Ecra> createState() => _EcraState();
}

class _EcraState extends State<Ecra> {
  _Modo modo = _Modo.um;

  @override
  Widget build(BuildContext context) => Column(children: [Text(modo == _Modo.um ? 'um' : 'dois')]);
}
''').screens.single;
    expect(s.todos.where((t) => t.contains('não passou')), isEmpty);
    expect(s.code, contains('_Modo.um'));
  });

  // Os callbacks (parecer da Segurança a 8740d3de): só a função literal que é o valor de um argumento com
  // nome de callback (`on…`, `…builder`, `…callback`) não corre ao avaliar; a que vai para um método
  // que a corre logo (forEach, map, where, then…) continua a ser vista.
  test('onChanged: (v) => setState(…) num argumento de cartão: passa', () {
    final s = _import("Column(children: [Text(lista.where((x) => x.isNotEmpty).join())])");
    expect(s.todos.where((t) => t.contains('não passou')), isEmpty);
    final c = _import("Column(children: [Checkbox(value: nome.isEmpty, onChanged: (v) => setState(() {}))])");
    expect(c.todos.where((t) => t.contains('setState')), isEmpty);
  });

  // Lote 61 (1023b773): o argumento do cartão é a própria função literal (a expressão que passa pela
  // barreira é o `(v) { setState(…); }` inteiro); sendo o valor de `onChanged:`, não corre ao avaliar.
  ImportedScreen cartao(String arg) => importFlutterSource('''
import 'package:flutter/material.dart';

class _Linha extends StatelessWidget {
  const _Linha({required this.ativo, required this.$arg});
  final bool ativo;
  final ValueChanged<bool?> $arg;
  @override
  Widget build(BuildContext context) => Checkbox(value: ativo, onChanged: $arg);
}

class Ecra extends StatefulWidget {
  const Ecra({super.key});
  @override
  State<Ecra> createState() => _EcraState();
}

class _EcraState extends State<Ecra> {
  bool ativo = false;

  @override
  Widget build(BuildContext context) => Column(children: [
        _Linha(ativo: ativo, $arg: (v) { setState(() { ativo = v ?? false; }); }),
      ]);
}
''').screens.single;

  test('um cartão com onChanged: (v) { setState(…); } passa', () {
    final s = cartao('onChanged');
    expect(s.todos.where((t) => t.contains('não passou')), isEmpty);
  });

  test('um cartão com um argumento de nome que não é de callback e um setState é recusado', () {
    final s = cartao('transforma');
    expect(s.todos.any((t) => t.contains('setState')), isTrue);
  });

  test('x.forEach((e) { setState(…); }) é recusado', () {
    final s = _import("Column(children: [Text((() { lista.forEach((e) { setState(() {}); }); return nome; })())])");
    expect(s.todos.any((t) => t.contains('setState')), isTrue);
    final m = _import("Column(children: [Text(lista.map((e) { setState(() {}); return e; }).join())])");
    expect(m.todos.any((t) => t.contains('setState')), isTrue);
  });

  test('x.map((e) async { await y; }) é recusado', () {
    final s = _import("Column(children: [Text(lista.map((e) async { await Future<void>.value(); return e; }).length.toString())])");
    expect(s.todos.any((t) => t.contains('await')), isTrue);
  });

  test('um setState numa função literal chamada logo continua recusado', () {
    final s = _import("Column(children: [Text((() { setState(() {}); return nome; })())])");
    expect(s.todos.any((t) => t.contains('setState')), isTrue);
  });

  test('a palavra `part` como nome legal (um campo chamado part) passa', () {
    final s = importFlutterSource('''
import 'package:flutter/material.dart';

class Ecra extends StatefulWidget {
  const Ecra({super.key});
  @override
  State<Ecra> createState() => _EcraState();
}

class _EcraState extends State<Ecra> {
  String part = '';

  @override
  Widget build(BuildContext context) => Column(children: [Text(part)]);
}
''').screens.single;
    expect(s.code, contains('= part;'));
  });

  test('«import» dentro de um texto não recusa', () {
    final s = _import(r"Column(children: [Text('import $nome')])");
    expect(s.code, contains(r"'import $nome'"));
  });

  // m4-importador-1-2-32 (1): a nota da navegação copiada só leva o nome da chamada, uma vez por nome
  // (lote 61: o animations_example tinha duas notas para a mesma navegação, com trechos diferentes).
  test('a nota da navegação só cita o nome da chamada, uma vez', () {
    final s = _import("Column(children: [TextButton(onPressed: () => Navigator.push(context, "
        "MaterialPageRoute(builder: (c) => const Text('um'))), child: const Text('a')), "
        "TextButton(onPressed: () => Navigator.push(context,\n MaterialPageRoute(builder: (c) => const Text('dois'))), "
        "child: const Text('b'))])");
    final notas = s.todos.where((t) => t.startsWith('Navegação copiada')).toList();
    expect(notas, hasLength(1), reason: notas.join('\n'));
    expect(notas.single, startsWith('Navegação copiada tal e qual: Navigator.push. '));
    expect(notas.single, isNot(contains('MaterialPageRoute')));
  });

  // m4-importador-1-2-32 (2): a lista fechada dos nomes de callbacks do Flutter que não seguem o
  // padrão on…/…builder/…callback (aceite pela Segurança: confirmDismiss, validator, selector…).
  for (final nome in ['confirmDismiss', 'validator', 'selector']) {
    test('um cartão com $nome: (v) { setState(…); } passa (callback da lista fechada)', () {
      final s = cartao(nome);
      expect(s.todos.where((t) => t.contains('não passou')), isEmpty);
    });
  }

  test('delete, fieldValue e updateRTL continuam a não ser callbacks', () {
    for (final nome in ['delete', 'fieldValue', 'updateRTL']) {
      final s = cartao(nome);
      expect(s.todos.any((t) => t.contains('setState')), isTrue, reason: nome);
    }
  });

  test('uma atribuição a um campo dentro de um callback passa', () {
    final s = cartao('onChanged');
    expect(s.todos.where((t) => t.contains('atribuição')), isEmpty);
  });

  // m4-importador-1-2-32 (3): a nota do ícone do botão .icon trocado por uma espera não cita a origem
  // entre crases.
  test('a nota do ícone .icon trocado por uma espera não leva crases', () {
    final s = _import("FilledButton.icon(onPressed: () {}, icon: nome.isEmpty ? const SizedBox(width: 18, "
        "child: CircularProgressIndicator()) : const Icon(Icons.send), label: const Text('Enviar'))");
    final nota = s.todos.singleWhere((t) => t.contains('trocado por uma espera'));
    expect(nota, isNot(contains('`')));
  });

  // m4-importador-1-2-34 (parecer da Segurança a 15/12): um trecho com um erro de sintaxe não passa. A
  // recuperação de erros do analisador inventa tokens (o `)` que falta) com o lexema certo: o toSource
  // e os lexemas coincidiam, as regras de árvore corriam sobre a árvore recuperada, e o texto copiado
  // da origem era outro (sem o `)`).
  group('erro de sintaxe no trecho', () {
    // (o corpo e o começo do trecho com o erro; o `nome.padLeft(2, )` de antes é válido: vírgula final)
    const casos = <String, (String, String)>{
      'falta um parêntese': ('Column(children: [Text(nome.substring(0, 1)), Text(nome.padLeft(2)]))', 'nome.padLeft'),
      'duas vírgulas seguidas': ('Column(children: [Text(nome.padLeft(2, )), Text(nome.padRight(3 ,, ))])', 'nome.padRight'),
      'um operador sem o segundo termo': ('Column(children: [Text(nome + )])', 'nome +'),
    };
    for (final MapEntry(key: caso, value: (corpo, trecho)) in casos.entries) {
      test('recusa: $caso', () {
        final s = _import(corpo);
        final linhas = s.code.split('\n').where((l) => l.contains(trecho)).toList();
        expect(linhas, isEmpty, reason: 'o trecho com o erro não chega ao código gerado:\n${linhas.join('\n')}');
        final notas = s.todos.where((t) => t.contains('não passou')).toList();
        expect(notas.any((t) => t.contains('erro de sintaxe')), isTrue, reason: s.todos.join('\n'));
      });
    }
    test('o trecho sem erro, no mesmo ecrã, continua a passar', () {
      final s = _import('Column(children: [Text(nome.substring(0, 1)), Text(nome.padLeft(2)]))');
      expect(s.code, contains('nome.substring(0, 1)'));
    });
  });
}
