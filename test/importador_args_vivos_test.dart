// Caso reduzido pedido pelo Líder (13/12, parecer da Consultora sobre o TChart): quando o pai muda os
// argumentos de um widget convertido, o filho volta a mostrar os dados novos? No Flutter o pai faz
// setState, o filho recebe o didUpdateWidget e o build corre outra vez. No DartRAD o filho é um cartão
// ou uma moldura posta pelo _put do pai, que só se refaz quando a chave (os argumentos, por identidade
// ou ==) muda.
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

const _fonte = """
import 'package:flutter/material.dart';

class Contador {
  int n = 0;
}

class Mostra extends StatelessWidget {
  const Mostra({super.key, required this.c});
  final Contador c;

  @override
  Widget build(BuildContext context) => Text('Vai em \${c.n}');
}

class PaiScreen extends StatefulWidget {
  const PaiScreen({super.key});

  @override
  State<PaiScreen> createState() => _PaiScreenState();
}

class _PaiScreenState extends State<PaiScreen> {
  final c = Contador();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(children: [
      Mostra(c: c),
      Mostra(c: c),
      ElevatedButton(onPressed: () => setState(() => c.n++), child: const Text('Mais')),
    ]),
  );
}
""";

ImportedScreen _pai(String fonte) =>
    importFlutterSource(fonte).screens.firstWhere((x) => x.className == '_PaiScreenState' || x.className == 'PaiScreen');

/// As chamadas do _put no código, com a chave e se refrescam.
List<(String, bool)> _puts(String code) => [
  for (final m in RegExp(r'_put\(\w+, (.+?), \(\)(.*?)\);$', multiLine: true).allMatches(code))
    (m[1]!, m[2]!.contains('refresh: true')),
];

void main() {
  test('a) o objeto mudado no lugar: o cartão não se refaz, refresca os textos (updateCard)', () {
    final s = _pai(_fonte);
    final puts = _puts(s.code);
    expect(puts, isNotEmpty, reason: s.code);
    // (a chave continua [c]: não se refaz, e o que estiver escrito num campo dele fica)
    expect(puts.every((x) => x.$1 == '[c]' && x.$2), isTrue, reason: '$puts\n${s.code}');
    expect(s.code, contains('void updateCard() {'), reason: s.code);
    expect(RegExp(r'_refreshers\[\w+\] = updateCard;').hasMatch(s.code), isTrue, reason: s.code);
  });

  test('b) uma moldura (filho com estado) refresca-se pelo parentChanged e não é recriada', () {
    final s = importFlutterSource(_fonteMoldura);
    final pai = s.screens.firstWhere((x) => x.className == '_PaiScreenState' || x.className == 'PaiScreen');
    expect(pai.code, contains('_refreshers[f] = f.parentChanged'), reason: pai.code);
    expect(_puts(pai.code).every((x) => x.$1 == '[c]' && x.$2), isTrue, reason: pai.code);
    final moldura = s.screens.map((x) => x.code).where((c) => c.contains('void parentChanged() => _updateTexts();'));
    expect(moldura, isNotEmpty, reason: 'a classe da moldura tem o parentChanged');
  });

  test('c) com argumentos imutáveis, nada se refresca: a chave decide como antes', () {
    final s = _pai(_fonte.replaceAll('Mostra(c: c)', "Mostra(c: c, rotulo: 'x', n: 3)").replaceAll(
      'final Contador c;',
      'final Contador c;\n  final String rotulo;\n  final int n;',
    ));
    expect(_puts(s.code), isNotEmpty);
    final soImutaveis = _pai(_fonteImutavel);
    expect(_puts(soImutaveis.code).any((x) => x.$2), isFalse, reason: soImutaveis.code);
  });
}

const _fonteImutavel = r'''
import 'package:flutter/material.dart';

class Etiqueta extends StatelessWidget {
  const Etiqueta({super.key, required this.texto, required this.n});
  final String texto;
  final int n;

  @override
  Widget build(BuildContext context) => Text('$texto $n');
}

class PaiScreen extends StatefulWidget {
  const PaiScreen({super.key});

  @override
  State<PaiScreen> createState() => _PaiScreenState();
}

class _PaiScreenState extends State<PaiScreen> {
  int vezes = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(children: [
      const Etiqueta(texto: 'fixo', n: 1),
      Etiqueta(texto: 'conta', n: 2),
      ElevatedButton(onPressed: () => setState(() => vezes++), child: Text('Vezes $vezes')),
    ]),
  );
}
''';

const _fonteMoldura = r'''
import 'package:flutter/material.dart';

class Contador {
  int n = 0;
}

class Campo extends StatefulWidget {
  const Campo({super.key, required this.c});
  final Contador c;

  @override
  State<Campo> createState() => _CampoState();
}

class _CampoState extends State<Campo> {
  final _nome = TextEditingController();

  @override
  Widget build(BuildContext context) => Column(children: [
    Text('Vai em ${widget.c.n}'),
    TextField(controller: _nome),
  ]);
}

class PaiScreen extends StatefulWidget {
  const PaiScreen({super.key});

  @override
  State<PaiScreen> createState() => _PaiScreenState();
}

class _PaiScreenState extends State<PaiScreen> {
  final c = Contador();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(children: [
      Campo(c: c),
      Campo(c: c),
      ElevatedButton(onPressed: () => setState(() => c.n++), child: const Text('Mais')),
    ]),
  );
}
''';
