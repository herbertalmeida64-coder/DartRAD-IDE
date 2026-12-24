// Testes de COMPORTAMENTO do formulário importado de lib/screens/material_cartao.dart (um Material
// que é um cartão, entre dois Padding). Correm no portão (tool/portao.dart), na cópia da fixture,
// depois de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem, por isso não
// entram na análise nem na suíte do DartRAD.
//
// Foram escritos antes da correção, e falhavam: no formulário os textos subiam 8.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_material_card.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/material_cartao.dart';

Future<Map<String, double>> _tops(WidgetTester tester, Widget home, double width) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final tops = {for (final t in ['Nível 1', '1 dp']) t: tester.getRect(find.text(t)).top};
  await tester.pumpWidget(const SizedBox());
  return tops;
}

void main() {
  for (final width in [400.0, 1280.0]) {
    testWidgets('os textos do cartão ficam onde o original os põe, a ${width.round()} px', (tester) async {
      final original = await _tops(tester, const MaterialCardScreen(), width);
      final form = await _tops(tester, Material(child: TFormMaterialCard().widget()), width);
      for (final t in original.keys) {
        expect(form[t]!, closeTo(original[t]!, 1.5), reason: '"$t": original ${original[t]}, formulário ${form[t]}');
      }
    });
  }
}
