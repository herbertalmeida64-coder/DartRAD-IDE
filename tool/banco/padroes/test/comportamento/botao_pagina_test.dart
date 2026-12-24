// Testes de COMPORTAMENTO do formulário importado do PickScreen de lib/screens/erros_banco.dart
// (`Scaffold(body: TextButton(…))`: um botão como corpo inteiro da página). Correm no portão
// (tool/portao.dart), na cópia da fixture, depois de importada: aqui o pacote `padroes` e a pasta
// lib/forms ainda não existem, por isso não entram na análise nem na suíte do DartRAD.
//
// Foram escritos antes da correção, e falhavam: o botão enchia a página e o texto ficava ao meio.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_pick.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/erros_banco.dart';

/// O meio do texto do botão.
Future<Offset> _measure(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final center = tester.getCenter(find.textContaining('Escolhido'));
  await tester.pumpWidget(const SizedBox());
  return center;
}

void main() {
  testWidgets('o botão que é o corpo da página fica no canto, com o tamanho dele', (tester) async {
    final original = await _measure(tester, const PickScreen());
    final form = await _measure(tester, Material(child: TFormPick().widget()));
    // (no original, em cima à esquerda: longe do meio da página, que é 400 × 300)
    expect(original.dx, lessThan(200));
    expect(original.dy, lessThan(100));
    expect(form.dx, closeTo(original.dx, 12), reason: 'x do texto: ${form.dx} contra ${original.dx}');
    expect(form.dy, closeTo(original.dy, 5), reason: 'y do texto: ${form.dy} contra ${original.dy}');
  });
}
