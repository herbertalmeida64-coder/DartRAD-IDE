// Testes de COMPORTAMENTO do formulário importado de lib/screens/cartao_sem_margem.dart (um Card
// sem margem por dentro). Correm no portão (tool/portao.dart), na cópia da fixture, depois de
// importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem, por isso não entram
// na análise nem na suíte do DartRAD.
//
// Foram escritos antes da correção, e falhavam: o texto de dentro descia 12 e o de baixo 24.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_card_no_inset.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/cartao_sem_margem.dart';

Future<Map<String, double>> _tops(WidgetTester tester, Widget home, double width) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final tops = {for (final t in ['Primeiro', 'Depois do cartão']) t: tester.getRect(find.text(t)).top};
  await tester.pumpWidget(const SizedBox());
  return tops;
}

void main() {
  for (final width in [400.0, 1280.0]) {
    testWidgets('o texto dentro e depois do cartão fica onde o original o põe, a ${width.round()} px', (
      tester,
    ) async {
      final original = await _tops(tester, const CardNoInsetScreen(), width);
      final form = await _tops(tester, Material(child: TFormCardNoInset().widget()), width);
      for (final t in original.keys) {
        expect(form[t]!, closeTo(original[t]!, 1.5), reason: '"$t": original ${original[t]}, formulário ${form[t]}');
      }
    });
  }
}
