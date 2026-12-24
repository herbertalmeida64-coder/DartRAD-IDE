// m4-importador-1-2-33: a barreira de INTEGRIDADE para o texto-fonte que o importador copia para os
// procedimentos de evento (handlers), os TWidgetHost e os cartões: as regras 2, 3 e 6 da 1-2-31 (o
// texto é o que a árvore leu; sem anotações nem diretivas; sem os nomes recusados), sem o escopo de
// nomes. O que não passa fica de fora, com uma nota sem texto da origem. Mais o aviso por unidade
// (parecer (a) da Segurança), os nomes novos da regra 6 (b) e as notas sem crases (c).
@Timeout(Duration(minutes: 5))
library;

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _ecra(String corpo, {String membros = '', String topo = '', String imports = ''}) =>
    importFlutterSource('''
import 'dart:io';
import 'package:flutter/material.dart';
$imports

$topo

class Ecra extends StatefulWidget {
  const Ecra({super.key});

  @override
  State<Ecra> createState() => _EcraState();
}

class _EcraState extends State<Ecra> {
  String nome = '';
$membros

  @override
  Widget build(BuildContext context) {
    return $corpo;
  }
}
''').screens.single;

/// As notas da barreira de INTEGRIDADE.
List<String> _recusas(ImportedScreen s) => s.todos.where((t) => t.contains('não passou a barreira')).toList();

/// Um handler de um botão com o corpo [corpo].
String _botao(String corpo) => "ElevatedButton(onPressed: () { $corpo }, child: const Text('Ok'))";

/// Os casos que a INTEGRIDADE recusa num handler: o corpo e o pedaço do motivo.
const _recusados = <String, (String, String)>{
  'regra 6: File': ("File('x').writeAsStringSync(nome);", 'nome recusado: File'),
  'regra 6: Process': ("Process.run('x', []);", 'nome recusado: Process'),
  'regra 6: Platform.environment': ("nome = Platform.environment['HOME'] ?? '';", 'nome recusado: Platform'),
  'regra 6 (b): stdout': ('stdout.writeln(nome);', 'nome recusado: stdout'),
  'regra 6 (b): HttpServer': ('HttpServer.bind(InternetAddress.anyIPv4, 80);', 'nome recusado: HttpServer'),
  'regra 3: anotação': ("@pragma('x') final a = nome; print(a);", 'anotação'),
  // (como na recusaFonte da 1-2-34: o erro de sintaxe vem antes da regra 2, que só apanha o que o
  // importador reescreveu)
  'erro de sintaxe: falta um parêntese': ('print(nome;', 'erro de sintaxe'),
  'erro de sintaxe: um operador sem o segundo termo': ('print(nome + );', 'erro de sintaxe'),
};

/// Os que passam: a INTEGRIDADE não tem o escopo de nomes nem o setState.
const _aceites = <String, String>{
  'o setState': "setState(() { nome = 'x'; });",
  // (num fecho async: um await num fecho síncrono não compila, e é erro de sintaxe)
  'um await': 'Future<void>.delayed(Duration.zero).then((_) async { await Future<void>.delayed(Duration.zero); });',
  'Platform.isAndroid': "if (Platform.isAndroid) nome = 'a';",
  'um texto de várias linhas': "nome = '''a\nb''';",
  'um comentário': "// guarda\n nome = 'x';",
  // (o pedaço de texto vazio entre duas interpolações seguidas não é um token inventado: lote 64)
  'duas interpolações seguidas': r"nome = '$nome${nome.length}';",
  'duas interpolações seguidas, sem chavetas': r"nome = '${nome.length}$nome';",
  // (o nome de uma variável local que é uma palavra de diretiva: `part` no TimePicker do
  // invoiceninja, lote 65; a declaração também é um identificador)
  'uma variável local chamada part': 'final part = nome; print(part.length);',
  'a variável de um for-in chamada library': 'for (final library in [nome]) { print(library); }',
  'uma função local chamada export': 'void export() {} export();',
};

void main() {
  group('INTEGRIDADE, handler', () {
    for (final MapEntry(key: caso, value: (corpo, motivo)) in _recusados.entries) {
      test('recusa $caso', () {
        final s = _ecra(_botao(corpo));
        final primeira = corpo.split(';').first;
        expect(s.code, isNot(contains(primeira)), reason: 'o corpo não chega ao código gerado');
        final notas = _recusas(s);
        expect(notas.any((t) => t.contains(motivo)), isTrue, reason: s.todos.join('\n'));
        expect(notas.any((t) => t.contains('`')), isFalse, reason: 'a nota não cita a origem');
        // (o procedimento fica, vazio: o botão continua ligado)
        expect(s.code, contains('void btnOkClick(TComponent sender) {\n  }'));
      });
    }
    for (final MapEntry(key: caso, value: corpo) in _aceites.entries) {
      test('aceita $caso', () {
        final s = _ecra(_botao(corpo));
        expect(_recusas(s), isEmpty, reason: s.todos.join('\n'));
      });
    }
    test('um tear-off com um nome recusado (onPressed: exit) é recusado', () {
      final s = _ecra("ElevatedButton(onPressed: () => exit(0), child: const Text('Ok'))");
      expect(_recusas(s).any((t) => t.contains('nome recusado: exit')), isTrue, reason: s.todos.join('\n'));
    });
    test('o prefixo de um import do dart:html é recusado', () {
      final s = _ecra(_botao('html.window.alert(nome);'), imports: "import 'dart:html' as html;");
      expect(_recusas(s).any((t) => t.contains('prefixo de html')), isTrue, reason: s.todos.join('\n'));
    });
  });

  group('INTEGRIDADE, TWidgetHost', () {
    test('um host com um nome recusado fica vazio, com a nota', () {
      final s = _ecra("Column(children: [PacoteDesconhecido(valor: File('x').path)])");
      expect(s.code, isNot(contains("PacoteDesconhecido(valor: File('x').path)")));
      expect(_recusas(s).any((t) => t.contains('nome recusado: File')), isTrue, reason: s.todos.join('\n'));
      expect(s.todos.where((t) => t.contains('mostra o código original')), isEmpty);
    });
    test('um host sem nomes recusados fica como estava', () {
      final s = _ecra('Column(children: [PacoteDesconhecido(valor: nome)])');
      expect(s.code, contains('PacoteDesconhecido(valor: nome)'));
      expect(_recusas(s), isEmpty, reason: s.todos.join('\n'));
    });
  });

  group('INTEGRIDADE, cartão', () {
    const cartao = 'class _Linha extends StatelessWidget {\n'
        '  const _Linha({required this.texto});\n'
        '  final String texto;\n'
        '  @override\n'
        "  Widget build(BuildContext context) => ListTile(title: Text(texto), onTap: () { CORPO });\n"
        '}\n';
    test('o handler de um cartão com um nome recusado fica vazio, com a nota', () {
      final s = _ecra('ListView(children: [_Linha(texto: nome)])',
          topo: cartao.replaceFirst('CORPO', "Process.run('x', []);"));
      expect(s.code, isNot(contains('Process.run')));
      expect(_recusas(s).any((t) => t.contains('nome recusado: Process')), isTrue, reason: s.todos.join('\n'));
    });
    test('um campo estático de um cartão com um nome recusado: sem cartão, com a nota e o aviso', () {
      final s = _ecra('ListView(children: [_Linha(texto: nome)])',
          topo: cartao
              .replaceFirst('CORPO', '')
              .replaceFirst('  final String texto;\n', "  final String texto;\n  static final pasta = Directory('x');\n"));
      // (sem cartão, o widget fica numa moldura ou num host, que levam a classe original toda, como a
      // unidade: o aviso por unidade diz que o nome lá está)
      expect(s.code, isNot(contains('_cardLinha(')));
      expect(_recusas(s).any((t) => t.contains('nome recusado: Directory')), isTrue, reason: s.todos.join('\n'));
      expect(s.todos.any((t) => t.startsWith('O código do ecrã usa Directory')), isTrue, reason: s.todos.join('\n'));
    });
  });

  group('aviso por unidade (parecer (a))', () {
    test('o código gerado com um nome da regra 6 leva o aviso, uma vez', () {
      final s = _ecra("ElevatedButton(onPressed: _grava, child: const Text('Ok'))",
          membros: "  void _grava() { File('x').writeAsStringSync(nome); }\n"
              "  void _apaga() { File('y').deleteSync(); }\n");
      final avisos = s.todos.where((t) => t.startsWith('O código do ecrã usa ')).toList();
      expect(avisos, hasLength(1), reason: s.todos.join('\n'));
      expect(avisos.single, contains('File'));
      expect(avisos.single, isNot(contains('`')));
    });
    test('num part of, o aviso diz que os nomes da biblioteca não foram verificados', () {
      final s = importFlutterSource('''
part of 'app.dart';

class Ecra extends StatefulWidget {
  const Ecra({super.key});
  @override
  State<Ecra> createState() => _EcraState();
}

class _EcraState extends State<Ecra> {
  void _grava() { File('x').writeAsStringSync(''); }

  @override
  Widget build(BuildContext context) => ElevatedButton(onPressed: _grava, child: const Text('Ok'));
}
''').screens.single;
      final aviso = s.todos.singleWhere((t) => t.startsWith('O código do ecrã usa '));
      expect(aviso, endsWith('Os nomes da biblioteca não foram verificados.'));
      final fora = _ecra("ElevatedButton(onPressed: _grava, child: const Text('Ok'))",
          membros: "  void _grava() { File('x').writeAsStringSync(nome); }\n");
      expect(fora.todos.singleWhere((t) => t.startsWith('O código do ecrã usa ')), isNot(contains('biblioteca')));
    });
    // (o menu_drawer do invoiceninja, lote 65: Platform.pathSeparator só lê uma constante)
    test('Platform.pathSeparator só lê: o método fica no código, sem aviso', () {
      final s = _ecra(
        _botao('nome = _caminho();'),
        membros: "  String _caminho() => 'docs' + Platform.pathSeparator + 'invoiceninja';",
      );
      expect(s.code, contains('Platform.pathSeparator'), reason: 'o método vai com o ecrã');
      expect(s.todos.where((t) => t.startsWith('O código do ecrã usa ')), isEmpty, reason: s.todos.join('\n'));
    });
    test('sem nomes da regra 6 (Platform.isAndroid só lê), sem aviso', () {
      final s = _ecra("Text(Platform.isAndroid ? 'a' : nome)");
      expect(s.todos.where((t) => t.startsWith('O código do ecrã usa ')), isEmpty, reason: s.todos.join('\n'));
    });
  });

  group('notas sem crases (parecer (c))', () {
    test('a nota de um host não cita a origem entre crases', () {
      final s = _ecra('Column(children: [PacoteDesconhecido(valor: nome)])');
      final nota = s.todos.firstWhere((t) => t.contains('mostra o código original'));
      // (a causa pode ter o nome do widget entre crases; o trecho da origem, depois do `): `, não)
      expect(nota.substring(nota.lastIndexOf('): ')), isNot(contains('`')), reason: nota);
    });
    test('a nota dos filhos gerados em código não cita a origem entre crases', () {
      final s = _ecra("Column(children: [for (final x in nome.split(',')) Text(x)])");
      final notas = s.todos.where((t) => t.contains('gerados em código') || t.contains('lista fixa')).toList();
      expect(notas.where((t) => t.contains('`')), isEmpty, reason: notas.join('\n'));
    });
  });
}
