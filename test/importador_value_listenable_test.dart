// Fase 3: o ValueListenableBuilder não tinha regra nenhuma e ficava sempre num host. Passa pela do
// ListenableBuilder: o formulário ouve o `valueListenable` e o builder vira componentes; o parâmetro
// do valor passa a `X.value` (no _updateTexts), só quando o nome dele não aparece mais nenhures no
// ficheiro (a troca vale para o código todo do formulário).
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

String _screen(String body) => '''
import 'package:flutter/material.dart';

class Contador extends StatefulWidget {
  const Contador({super.key});
  @override
  State<Contador> createState() => _ContadorState();
}

class _ContadorState extends State<Contador> {
  final contagem = ValueNotifier<int>(0);

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Column(children: [
      $body,
    ]));
  }
}
''';

ImportedScreen _import(String body) => importFlutterSource(_screen(body)).screens.single;

List<CompModel> _all(ImportedScreen s, String type) => s.form.descendants.where((c) => c.type == type).toList();

void main() {
  test('o valor só em literais: componentes, o formulário ouve o notifier e o texto lê .value', () {
    final s = _import(
      'ValueListenableBuilder<int>(valueListenable: contagem, builder: (context, valor, child) => Column(children: [\n'
      "        const Text('Contador'),\n"
      "        Text('Vai em \$valor'),\n"
      '      ]))',
    );
    expect(s.code, isNot(contains('=> ValueListenableBuilder')), reason: 'já não fica num host');
    expect(_all(s, 'TLabel').map((c) => c.props['Caption']), contains('Contador'));
    expect(s.code, contains(r"'Vai em ${contagem.value}'"));
    expect(s.code, contains('_listenTo('));
  });

  test('o child pré-construído devolvido inteiro também passa; usado dentro de outro widget fica no host', () {
    final dentro = _import(
      'ValueListenableBuilder<int>(valueListenable: contagem, child: const Text(\'fixo\'), '
      "builder: (context, valor, child) => Row(children: [child!, Text('\$valor')]))",
    );
    expect(dentro.code, contains('=> ValueListenableBuilder'));
  });

  test('um builder que acaba no host não deixa a troca do valor no código (o HIGH da Segurança)', () {
    final s = _import(
      'ValueListenableBuilder<int>(valueListenable: contagem, child: const Text(\'fixo\'), '
      "builder: (context, numero, child) => Row(children: [child!, Text('\$numero')]))",
    );
    expect(s.code, contains('=> ValueListenableBuilder'));
    expect(s.code, isNot(contains('contagem.value')), reason: 'o host mantém o `numero` do original');
  });

  test('fica no host: o valor comparado com null, e o nome `value` (o código gerado também o usa)', () {
    expect(
      _import("ValueListenableBuilder<int>(valueListenable: contagem, builder: (context, n, _) => Text(n == null ? '-' : '\$n'))")
          .code,
      contains('=> ValueListenableBuilder'),
    );
    expect(
      _import("ValueListenableBuilder<int>(valueListenable: contagem, builder: (context, value, _) => Text('\$value'))").code,
      contains('=> ValueListenableBuilder'),
    );
  });

  test('convertido numa tentativa de lista que se abandona, não deixa a troca do valor (condição do Líder)', () {
    // (o item da lista tem um Builder, que o deixa num cartão em código; lá o ValueListenableBuilder fica
    // no host e tem de manter o `valor` do original: a troca da tentativa abandonada tem de sair)
    final s = _import(
      'Expanded(child: ListView.builder(itemCount: 3, itemBuilder: (context, i) => Column(children: [\n'
      "        ValueListenableBuilder<int>(valueListenable: contagem, builder: (context, valor, _) => Text('Vai em \$valor')),\n"
      "        Builder(builder: (_) => const Text('x')),\n"
      '      ])))',
    );
    expect(s.code, isNot(contains(r"'Vai em ${contagem.value}'")), reason: 'a troca da tentativa abandonada ficou');
  });

  test('o nome do valor usado noutro sítio do ficheiro deixa-o no host (a troca é global)', () {
    final s = _import(
      "ValueListenableBuilder<int>(valueListenable: contagem, builder: (context, contagem2, _) => Text('\$contagem2')),\n"
      "      Text('contagem2')",
    );
    expect(s.code, contains('=> ValueListenableBuilder'));
  });

  test('num ficheiro `part of` (sem imports seus) o builder fica no host, como antes', () {
    // (portão 6b33da4d, wonderous _collapsing_pull_quote_image: a unidade não tem os imports da
    // biblioteca e o código convertido nomeava Listenable, VoidCallback e as extensões da app: +8 erros)
    final src = _screen(
      'ValueListenableBuilder<int>(valueListenable: contagem, builder: (context, valor, child) => '
      "const Text('Contador'))",
    ).replaceFirst("import 'package:flutter/material.dart';", "part of '../ecra.dart';");
    final s = importFlutterSource(src).screens.single;
    expect(s.code, isNot(contains('_listenTo(')));
    expect(s.code, contains('=> ValueListenableBuilder'));
  });
}
