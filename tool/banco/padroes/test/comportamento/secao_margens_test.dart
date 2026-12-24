// Testes de COMPORTAMENTO do formulário importado de lib/screens/secao_margens.dart (a margem de
// dentro do cartão de uma secção, com a horizontal e a vertical diferentes). Correm no portão
// (tool/portao.dart), na cópia da fixture, depois de importada: aqui o pacote `padroes` e a pasta
// lib/forms ainda não existem, por isso não entram na análise nem na suíte do DartRAD.
//
// Foram escritos antes da correção, e falhavam: no formulário o terceiro cartão descia.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_section_margins.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/secao_margens.dart';

void main() {
  for (final (name, home) in [
    ('original', () => const SectionMarginsScreen()),
    ('formulário', () => Material(child: TFormSectionMargins().widget())),
  ]) {
    testWidgets('$name: os três cartões de 115 cabem numa linha a 400 px', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: home()));
      await tester.pump(const Duration(milliseconds: 50));
      final first = tester.getRect(find.text('Primeiro'));
      final third = tester.getRect(find.text('Terceiro'));
      expect(third.top, closeTo(first.top, 1), reason: '$name: primeiro $first, terceiro $third');
    });
  }
}
