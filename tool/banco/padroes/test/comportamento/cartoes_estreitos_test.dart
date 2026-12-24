// Testes de COMPORTAMENTO do formulário importado de lib/screens/cartoes_estreitos.dart (a largura
// de um SizedBox numa constante). Correm no portão (tool/portao.dart), na cópia da fixture, depois
// de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem, por isso não entram
// na análise nem na suíte do DartRAD.
//
// Foram escritos antes da correção, e falhavam (o cartão com a largura toda, o botão à direita).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_narrow_cards.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/cartoes_estreitos.dart';

void main() {
  for (final (name, home) in [
    ('original', () => const NarrowCardsScreen()),
    ('formulário', () => Material(child: TFormNarrowCards().widget())),
  ]) {
    testWidgets('$name: o botão do cartão estreito fica dentro dos 115 de largura', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: home()));
      await tester.pump(const Duration(milliseconds: 50));
      final icon = tester.getRect(find.byIcon(Icons.more_vert));
      expect(icon.right, lessThanOrEqualTo(cardWidth + 1), reason: '$name: $icon');
    });
  }
}
