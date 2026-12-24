// Testes de COMPORTAMENTO dos formulários importados de lib/screens/espacos_vazios.dart (o
// SizedBox sem filho que não ocupa lugar). Correm no portão (tool/portao.dart), na cópia da
// fixture, depois de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem,
// por isso não entram na análise nem na suíte do DartRAD.
//
// Cada teste abre o ecrã ORIGINAL e o formulário importado e compara a distância entre os dois
// textos. Foram escritos antes da correção, e falhavam (+8).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_shrink_branch.dart';
import 'package:padroes/forms/form_width_only_box.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/espacos_vazios.dart';

/// Abre [home] a 400×900 e devolve a distância do cimo de [a] ao cimo de [b].
Future<double> _gap(WidgetTester tester, Widget home, String a, String b) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final out = tester.getTopLeft(find.text(b)).dy - tester.getTopLeft(find.text(a)).dy;
  await tester.pumpWidget(const SizedBox());
  return out;
}

Widget _form(TForm form) => Material(child: form.widget());

void main() {
  testWidgets('1: o ramo à espera (SizedBox.shrink) não ocupa lugar', (tester) async {
    final original = await _gap(tester, const ShrinkBranchScreen(), 'Antes da imagem', 'Depois da imagem');
    final form = await _gap(tester, _form(TFormShrinkBranch()), 'Antes da imagem', 'Depois da imagem');
    expect(form, closeTo(original, 1));
  });

  testWidgets('2: um SizedBox só com largura numa coluna não tem altura', (tester) async {
    final original = await _gap(tester, const WidthOnlyBoxScreen(), 'Em cima', 'Em baixo');
    final form = await _gap(tester, _form(TFormWidthOnlyBox()), 'Em cima', 'Em baixo');
    expect(form, closeTo(original, 1));
  });
}
