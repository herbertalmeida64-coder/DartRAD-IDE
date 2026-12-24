// Testes de COMPORTAMENTO do formulário importado de lib/screens/barra_sliver.dart (uma
// SliverAppBar simples à cabeça da lista). Correm no portão (tool/portao.dart), na cópia da
// fixture, depois de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem, por
// isso não entram na análise nem na suíte do DartRAD.
//
// Foram escritos antes da correção, e falhavam: o título ficava 13 acima e a linha de baixo 33.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_sliver_bar.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/barra_sliver.dart';

const _texts = ['Quadro', 'Primeira linha'];

Future<Map<String, double>> _tops(WidgetTester tester, Widget home, double width) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final tops = {for (final t in _texts) t: tester.getRect(find.text(t)).top};
  await tester.pumpWidget(const SizedBox());
  return tops;
}

void main() {
  for (final width in [400.0, 1280.0]) {
    testWidgets('o título da barra e a linha de baixo ficam onde o original os põe, a ${width.round()} px', (
      tester,
    ) async {
      final original = await _tops(tester, const SliverBarScreen(), width);
      final form = await _tops(tester, Material(child: TFormSliverBar().widget()), width);
      for (final t in _texts) {
        expect(form[t]!, closeTo(original[t]!, 3), reason: '"$t": original ${original[t]}, formulário ${form[t]}');
      }
    });
  }
}
