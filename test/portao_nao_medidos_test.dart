// Os projetos «NÃO MEDIDO (pub get)» (DECISÃO do Líder, 10/12): o portão não os compara (nunca
// contam como piorou nem como igual), diz quais ficaram por medir e o lote não abre até se
// repetirem.
import 'package:flutter_test/flutter_test.dart';

import '../tool/portao.dart';

void main() {
  test('notMeasuredSlugs: os resultados do banco com a marca naoMedido', () {
    final results = [
      {'nome': 'a', 'naoMedido': 'pub get'},
      {'nome': 'b'},
      {'nome': 'c', 'naoMedido': 'pub get'},
    ];
    expect(notMeasuredSlugs(results), ['a', 'c']);
  });

  group('gateVerdict', () {
    test('sem piores mas com não medidos: o lote não abre (código 3) e diz quais', () {
      final v = gateVerdict(worse: const [], missing: const [], notMeasured: const ['cupertino_gallery'], mode: '--completo');
      expect(v.code, 3);
      // (o comando inteiro, com o modo e as aspas: um --so sem o modo corria 0 projetos e abria; MEDIUM 3)
      expect(v.lines.join('\n'), contains('dart run tool/portao.dart --completo --so "cupertino_gallery"'));
      expect(v.lines.join('\n'), contains('NÃO MEDIDOS'));
      expect(v.lines.join('\n'), contains('cupertino_gallery'));
      expect(v.lines.join('\n'), isNot(contains('PORTÃO ABERTO')));
    });

    test('com piores e não medidos: fecha (1) e lista também os não medidos', () {
      final v = gateVerdict(worse: const ['x piorou'], missing: const [], notMeasured: const ['p'], mode: '--rapido');
      expect(v.code, 1);
      expect(v.lines.join('\n'), contains('NÃO MEDIDOS'));
    });

    test('sem piores nem não medidos nem faltas: abre (0)', () {
      final v = gateVerdict(worse: const [], missing: const [], notMeasured: const [], mode: '--rapido');
      expect(v.code, 0);
    });

    test('os resolvidos com --offline dizem-se à parte (comparam-se, mas não entram na base)', () {
      final v = gateVerdict(worse: const [], missing: const [], notMeasured: const [], offline: const ['news'], mode: '--completo');
      expect(v.code, 0);
      expect(v.lines.join('\n'), contains('RESOLVIDOS COM --offline (1): news'));
    });
  });

  test('offlineSlugs: os resultados do banco com a marca pubGetOffline', () {
    expect(
      offlineSlugs([
        {'nome': 'a', 'pubGetOffline': true},
        {'nome': 'b'},
      ]),
      ['a'],
    );
  });

  test('baseUpdate: com --atualizar-base, os resolvidos com --offline não se gravam e os não medidos dão 3', () {
    final u = baseUpdate(
      old: {'a': {'n': 1}, 'b': {'n': 1}},
      now: {'a': {'n': 2}, 'b': {'n': 3}},
      offline: const ['b'],
      notMeasured: const ['c'],
    );
    expect(u.merged, {'a': {'n': 2}, 'b': {'n': 1}});
    expect(u.code, 3);
    expect(u.lines.join('\n'), contains('ficou como estava'));
  });

  test('um --so que não corresponde a nenhum projeto é um erro (não um portão aberto com 0 projetos)', () {
    expect(unknownOnly({'x', 'padroes'}, {'padroes', 'tenda'}), ['x']);
  });

}
