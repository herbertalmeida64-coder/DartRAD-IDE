// Testes de COMPORTAMENTO do formulário importado do SectionRowsScreen (lib/screens/
// abrir_com_dados.dart): o cabeçalho e as linhas de uma CupertinoListSection. Correm no portão
// (tool/portao.dart), na cópia da fixture, depois de importada: aqui o pacote `padroes` e a pasta
// lib/forms ainda não existem, por isso não entram na análise nem na suíte do DartRAD.
//
// Foram escritos antes da correção, e falhavam: o cabeçalho ficava encostado ao texto de cima (20
// acima) e as linhas da secção desciam 12 cada uma (o espaço de omissão entre filhos).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_section_rows.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/abrir_com_dados.dart';

const _texts = ['Jantar de sábado', 'Tarefas', 'Comprar o pão', 'Editar'];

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
    testWidgets('o cabeçalho e as linhas da secção ficam onde o original os põe, a ${width.round()} px', (
      tester,
    ) async {
      final original = await _tops(tester, const SectionRowsScreen(), width);
      final form = await _tops(tester, Material(child: TFormSectionRows().widget()), width);
      for (final t in _texts) {
        // (5 px: a fasquia da fidelidade; o cabeçalho tem a letra do Cupertino no original)
        expect(form[t]!, closeTo(original[t]!, 5), reason: '"$t": original ${original[t]}, formulário ${form[t]}');
      }
    });
  }
}
