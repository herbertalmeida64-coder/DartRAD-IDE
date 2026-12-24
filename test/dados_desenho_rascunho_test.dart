// O rascunho do dartrad_design/dados.dart que o importador escreve (m4-importador-1-1-20): só
// tipos e amostras neutras (as do exampleFor do portão), nunca valores do projeto de origem; um
// TODO com o nome de cada parâmetro que fica sem amostra.
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:dartrad_studio/core/dados_desenho.dart';
import 'package:dartrad_studio/core/dados_desenho_rascunho.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? example(String type, Set<String> imports) => switch (type) {
    'String' => "'exemplo'",
    'int' => '1',
    'Cliente' => () {
      imports.add('package:loja/modelos.dart');
      return "Cliente(nome: 'exemplo', idade: 1)";
    }(),
    // (um exampleFor que um dia copiasse um valor do projeto: o rascunho recusa-o)
    'Ligacao' => "Ligacao(url: 'https://api.loja.pt/v1')",
    'Chave' => "Chave('sk_live_123')",
    _ => null,
  };

  final draft = designDataDraft(
    params: {
      'FormCliente': [(name: 'cliente', type: 'Cliente'), (name: 'nota', type: 'String')],
      'FormPedido': [(name: 'pedido', type: 'Pedido')],
      'FormLigacao': [(name: 'ligacao', type: 'Ligacao'), (name: 'chave', type: 'Chave')],
    },
    example: example,
  );

  test('as amostras neutras do exampleFor, por formulário e parâmetro, com os imports delas', () {
    expect(draft, contains("'FormCliente.cliente': () => Cliente(nome: 'exemplo', idade: 1),"));
    expect(draft, contains("'FormCliente.nota': () => 'exemplo',"));
    expect(draft, contains("import 'package:loja/modelos.dart';"));
  });

  test('um parâmetro sem amostra fica num TODO com o nome e o tipo', () {
    expect(draft, contains("TODO(dados de desenho): 'FormPedido.pedido' (Pedido)"));
    expect(draft, isNot(contains("'FormPedido.pedido': () =>")));
  });

  test('nunca copia valores do projeto: um texto que não é neutro fica num TODO, sem o valor', () {
    expect(draft, isNot(contains('https://')));
    expect(draft, isNot(contains('sk_live')));
    expect(draft, contains("TODO(dados de desenho): 'FormLigacao.ligacao' (Ligacao)"));
    expect(draft, contains("TODO(dados de desenho): 'FormLigacao.chave' (Chave)"));
  });

  test('o rascunho é Dart válido, no formato que o readDesignData lê (envolver e amostras)', () {
    expect(parseString(content: draft, throwIfDiagnostics: false).errors, isEmpty);
    expect(draft, contains('Widget envolver(Widget app) => app;'));
    expect(draft, contains('final amostras = <String, Object? Function()>{'));
    expect(draft, startsWith(designDataTemplate().split('\n').first));
  });

  test('sem parâmetros: o modelo vazio de sempre', () {
    expect(designDataDraft(params: const {}, example: example), designDataTemplate());
  });

  test('a guarda de neutralidade: os valores do exampleFor passam; números grandes, nomes do projeto e truques não', () {
    // (os valores que o exampleFor do portão dá)
    for (final ok in [
      "'exemplo'",
      '1',
      '1.0',
      'false',
      'DateTime(2026, 1, 15)',
      '[]',
      '{}',
      '(_) {}',
      'Cor.values.first',
      'dec.Decimal.one',
      'GlobalKey<FormState>()',
      "Demo(nome: 'exemplo')",
    ]) {
      expect(designSampleIsNeutral(ok), isTrue, reason: ok);
    }
    // (o que pode trazer um valor do projeto: a revisão da m4-importador-1-1-20)
    for (final mau in [
      '123456',
      '31415.9',
      'kSegredo',
      'segredo()',
      "1; final k = 'x'",
      "'exemplo' /* fora */",
      "'exemplo' // fora",
      "Demo(nome: chave)",
    ]) {
      expect(designSampleIsNeutral(mau), isFalse, reason: mau);
    }
  });
}
