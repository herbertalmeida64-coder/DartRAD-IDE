// O registo do primeiro pub get do banco, o de antes da importação (DECISÃO do Líder, 10/12): sem
// ele não se sabia porque é que, na corrida f390725, o primeiro pub get do finamp falhou.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/banco_importacao.dart';

void main() {
  test('uma tentativa: o código de saída, a saída e os erros', () {
    final t = pubGet0Text([ProcessResult(1, 0, 'Got dependencies!', '')]);
    expect(t, contains('== tentativa 1 (código 0)'));
    expect(t, contains('Got dependencies!'));
  });

  test('várias tentativas (o pubspec sintetizado sem um pacote): todas, por ordem', () {
    final t = pubGet0Text([
      ProcessResult(1, 1, '', 'could not find package menubar at https://pub.dev'),
      ProcessResult(2, 0, 'Got dependencies!', ''),
    ]);
    expect(t.indexOf('== tentativa 1 (código 1)'), lessThan(t.indexOf('== tentativa 2 (código 0)')));
    expect(t, contains('could not find package menubar'));
  });

  test('uma saída que não é texto (o processo morto por tempo) não falha', () {
    expect(pubGet0Text([ProcessResult(1, -1, null, null)]), contains('== tentativa 1 (código -1)'));
  });
}
