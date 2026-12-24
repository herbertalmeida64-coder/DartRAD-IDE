// LOW da Segurança na m5-ide-1-3-81: trf troca {N} numa só passagem; um argumento com «{1}» fica literal.
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/l10n/marcas.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IDE: um argumento com {1} não recebe o argumento seguinte', () {
    expect(trf('Erro da API ({0}, {1}): {2}', [401, 'tipo {2}', 'msg']), 'Erro da API (401, tipo {2}): msg');
    expect(trf('{0} e {1}', ['a {1}', 'b']), 'a {1} e b');
  });

  test('IDE: {N} sem argumento fica como está', () {
    expect(trf('{0} de {3}', ['x']), 'x de {3}');
  });

  test('um {N} com número enorme fica no texto, sem exceção (IDE, Ajuda e runtime)', () {
    const grande = '{99999999999999999999} e {0}';
    expect(trf(grande, ['a']), '{99999999999999999999} e a');
    expect(preencheMarcas(grande, ['a']), '{99999999999999999999} e a');
    expect(TTextos.trf(grande, ['a']), '{99999999999999999999} e a');
  });

  test('a referência da Ajuda usa a mesma troca numa só passagem', () {
    expect(preencheMarcas('{0} e {1}', ['a {1}', 'b']), 'a {1} e b');
  });

  test('runtime: TTextos.trf também numa só passagem', () {
    expect(TTextos.trf('{0} e {1}', ['a {1}', 'b']), 'a {1} e b');
    expect(TTextos.trf('{0} clientes', [3]), '3 clientes');
  });
}
