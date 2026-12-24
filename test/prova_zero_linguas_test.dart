// Critério 3 da m4-importador-1-1-8: a app Clientes da prova do zero fica em pt e en sem
// lib/app/textos.dart. Os textos do desenho levam a versão inglesa no .rform ("Caption@en"), e os do
// código vêm de um TTextos da FormLista, com TTextos.tr() e TTextos.trf().
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/prova_do_zero.dart' as prova;

Iterable<CompModel> _all(CompModel c) sync* {
  yield c;
  for (final k in c.children) {
    yield* _all(k);
  }
}

void main() {
  final designs = prova.provaDesigns();
  final units = prova.provaUnits();

  test('a app não tem lib/app/textos.dart nem funções de tradução próprias', () {
    expect(prova.provaFicheirosApp().keys, isNot(contains('lib/app/textos.dart')));
    for (final e in units.entries) {
      expect(e.value, isNot(contains('textos.dart')), reason: e.key);
      // Um t(), tr(), trf() ou trfn() solto seria a tabela de antes (ou um tr de topo do runtime).
      expect(RegExp(r'(?<![\w.])(t|tr|trf|trfn)\(').hasMatch(e.value), isFalse, reason: e.key);
    }
  });

  test('cada texto do código tem tradução no TTextos inglês da FormLista', () {
    final lista = designs.firstWhere((d) => d.name == 'FormLista');
    final textos = _all(lista).where((c) => c.type == 'TTextos').toList();
    expect(textos, hasLength(1));
    expect(textos.single.props['Lang'], 'en');
    final linhas = (textos.single.props['Items'] as List).cast<String>();
    final traduzidos = {for (final l in linhas) l.substring(0, l.indexOf('='))};
    final usados = <String>{
      for (final u in units.values)
        for (final m in RegExp(r"TTextos\.trf?\(\s*'((?:[^'\\]|\\.)*)'").allMatches(u)) m.group(1)!.replaceAll(r"\'", "'"),
    };
    expect(usados, isNotEmpty);
    expect(usados.difference(traduzidos), isEmpty, reason: 'textos do código sem tradução inglesa');
    expect(traduzidos.difference(usados), isEmpty, reason: 'traduções que o código já não usa');
  });

  test('os textos fixos do desenho levam a versão inglesa no .rform', () {
    const semTraducao = {'Herbert Junior', 'Português', 'English'};
    for (final d in designs) {
      for (final c in _all(d)) {
        for (final e in c.props.entries) {
          final v = e.value;
          if (!isTranslatable(e.key) || v is! String || v.isEmpty || semTraducao.contains(v)) continue;
          // O Caption igual ao nome é o de omissão: o código põe-lhe os dados (o nome, o total…).
          if (v == c.name) continue;
          expect(c.props['${e.key}@en'], isA<String>(), reason: '${d.name}.${c.name}.${e.key} = "$v" sem @en');
        }
      }
    }
  });

  test('o codegen escreve as versões inglesas e o TTextos', () {
    final code = {for (final d in designs) d.name: generateFormBase(d)};
    expect(code['FormLista'], contains("translate('caption', 'en', 'New')"));
    expect(code['FormLista'], contains("translate('textHint', 'en', 'Search by name or city')"));
    expect(code['FormLista'], contains("translate('emptyText', 'en', 'No customers found.')"));
    expect(code['FormLista'], contains('TTextos()'));
    expect(code['FormLista'], contains('Cliente gravado.=Customer saved.'));
    expect(code['FormLista'], contains('Apagar "{0}"? Não se pode desfazer.=Delete "{0}"? This cannot be undone.'),
        reason: 'as aspas da linha passam ao código gerado sem estragar o texto');
    expect(code['FormDefinicoes'], contains("translate('caption', 'en', 'Settings')"));
    expect(code['FormSobre'], contains("translate('caption', 'en', 'Close')"));
  });
}
