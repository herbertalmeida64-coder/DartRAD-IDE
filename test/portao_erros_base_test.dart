// m5-ide-1-2-22: os erros do analyze do código GERADO não podem subir face à base. Sem --atualizar-base o portão já
// fecha (o `erros` é uma métrica «quanto menos melhor» e dá PORTÃO FECHADO, código 1). Com --atualizar-base só se
// escrevia «PIOROU» e a base nova ficava PIOR (foi o que escondeu os +12 erros do wonderous no lote 59). A regra:
// a base não se atualiza com mais erros, salvo uma exceção escrita à mão em `errosAceites` (limite + motivo + registo).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/portao.dart';

Map<String, Object?> _p(int erros, {bool falhou = false}) => {'erros': erros, 'falhou': falhou};

void main() {
  group('errorRises: os erros do gerado face à base', () {
    test('+1 erro num projeto sobe: a linha diz o projeto e os números', () {
      final r = errorRises(old: {'a': _p(0), 'b': _p(2)}, now: {'a': _p(0), 'b': _p(3)});
      expect(r.rises, hasLength(1));
      expect(r.rises.single, allOf(contains('b'), contains('2'), contains('3')));
      expect(r.fresh, isEmpty);
    });

    test('igual ou menos passa', () {
      final r = errorRises(old: {'a': _p(5), 'b': _p(2)}, now: {'a': _p(5), 'b': _p(0)});
      expect(r.rises, isEmpty);
    });

    test('um projeto novo, sem linha na base, não sobe mas avisa (com os erros dele)', () {
      final r = errorRises(old: {'a': _p(0)}, now: {'a': _p(0), 'novo': _p(4)});
      expect(r.rises, isEmpty);
      expect(r.fresh.single, allOf(contains('novo'), contains('4')));
    });

    test('uma subida só se aceita com a exceção escrita (limite): até ao limite passa, acima não', () {
      final accepted = {
        'b': {'limite': 5, 'motivo': 'x', 'estado': 'Docs/estado/y.md'},
      };
      expect(errorRises(old: {'b': _p(2)}, now: {'b': _p(5)}, accepted: accepted).rises, isEmpty);
      expect(errorRises(old: {'b': _p(2)}, now: {'b': _p(6)}, accepted: accepted).rises, hasLength(1));
    });

    test('uma exceção sem limite numérico não vale', () {
      final accepted = {
        'b': {'motivo': 'x'},
      };
      expect(errorRises(old: {'b': _p(2)}, now: {'b': _p(3)}, accepted: accepted).rises, hasLength(1));
    });

    test('um projeto que falhou a importar não conta (o portão já diz que falhou)', () {
      final r = errorRises(old: {'a': _p(0)}, now: {'a': _p(9, falhou: true)});
      expect(r.rises, isEmpty);
    });

    test('várias subidas: uma linha por projeto, ordenadas', () {
      final r = errorRises(old: {'z': _p(0), 'a': _p(1)}, now: {'z': _p(1), 'a': _p(2)});
      expect(r.rises.length, 2);
      expect(r.rises.first, startsWith('a'));
    });
  });

  test('o --atualizar-base usa a regra e não escreve uma base com mais erros', () {
    final text = File('tool/portao.dart').readAsStringSync();
    expect(text, contains('errorRises('));
    expect(text, contains('BASE NÃO ATUALIZADA'));
    expect(text, contains('errosAceites'));
  });
}
