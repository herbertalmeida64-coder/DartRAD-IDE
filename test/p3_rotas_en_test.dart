// P3 da 1.3 (rotas): os erros do mapa de rotas vêm do core já preenchidos; o trLinha traduz-os pelo
// modelo, com as partes de dentro.
import 'package:dartrad_studio/core/route_map.dart';
import 'package:dartrad_studio/l10n/ide_en_linhas_core.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('em português o texto fica como veio', () {
    expect(trLinha('o caminho "x" não começa por /'), 'o caminho "x" não começa por /');
  });

  test('em inglês os erros do validateRouteMap saem em inglês', () {
    final erros = validateRouteMap(const [RadRoute(path: 'x', form: 'Form2')], {'Form1'});
    expect(erros, ['o caminho "x" não começa por /', 'a rota x abre o Form2, que não está no projeto']);
    ideLanguage.value = 'en';
    expect(erros.map(trLinha), ['the path "x" does not start with /', 'the route x opens Form2, which is not in the project']);
  });

  test('o aviso da gravação traduz também o erro de dentro', () {
    ideLanguage.value = 'en';
    expect(trLinha('Mapa de rotas (rotas.json): o caminho /a repete-se'), 'Route map (rotas.json): the path /a is repeated');
  });

  test('um texto sem modelo fica como veio (ou pelo tr)', () {
    ideLanguage.value = 'en';
    expect(trLinha('nada disto'), 'nada disto');
  });

  test('cada modelo em inglês tem as mesmas marcas que o português', () {
    final marca = RegExp(r'\{\d+\}');
    for (final e in ideLinhasEnCore.entries) {
      expect(marca.allMatches(e.value).map((m) => m[0]).toSet(), marca.allMatches(e.key).map((m) => m[0]).toSet(), reason: e.key);
    }
  });

  test('uma linha enorme (rotas.json hostil) não congela: passa pelo tr, em menos de 1 s', () {
    ideLanguage.value = 'en';
    // A entrada que a Segurança mediu: o prefixo de um modelo de duas marcas, repetido sem o sufixo.
    final longa = 'o caminho ?{ nunca casa: o }' * 10000;
    final sw = Stopwatch()..start();
    expect(trLinha(longa), longa);
    expect(sw.elapsed, lessThan(const Duration(seconds: 1)));
  });
}
