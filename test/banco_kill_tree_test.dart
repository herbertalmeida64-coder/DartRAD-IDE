// O fim de um processo do banco que passou do limite (achado da Segurança, 09/12): primeiro a árvore,
// depois o processo de cima, e este morre mesmo que matar a árvore lance (o taskkill que falta, um erro
// do ps).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/banco_importacao.dart';

void main() {
  test('o processo de cima morre mesmo que matar a árvore lance', () {
    final sinais = <ProcessSignal>[];
    expect(
      () => killTreeThenProcess(
        4242,
        (s) {
          sinais.add(s);
          return true;
        },
        killTree: (_) => throw const ProcessException('taskkill', ['/F', '/T', '/PID', '4242']),
      ),
      throwsA(isA<ProcessException>()),
    );
    expect(sinais, [ProcessSignal.sigkill]);
  });

  test('primeiro a árvore, depois o processo de cima', () {
    final ordem = <String>[];
    killTreeThenProcess(
      7,
      (s) {
        ordem.add('kill $s');
        return true;
      },
      killTree: (pid) => ordem.add('árvore $pid'),
    );
    expect(ordem, ['árvore 7', 'kill ${ProcessSignal.sigkill}']);
  });
}
