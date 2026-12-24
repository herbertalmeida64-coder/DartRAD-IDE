// Testes de COMPORTAMENTO dos formulários importados de lib/screens/detalhe_moldura.dart (o
// Detalhe do aviso de uma app real: título grande e botão de partilhar, também dentro de uma moldura).
// Correm no portão (tool/portao.dart), na cópia da fixture, depois de importada: aqui o pacote
// `padroes` e a pasta lib/forms ainda não existem, por isso não entram na análise nem na suíte do
// DartRAD.
//
// Cada teste abre o ecrã ORIGINAL e o formulário importado, a 400 e a 1280 px, e compara onde
// ficam o título grande, o botão de partilhar e a primeira linha. Foram escritos antes da regra,
// e falhavam.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_actions_page.dart';
import 'package:padroes/forms/form_framed_detail.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/detalhe_moldura.dart';

Widget _form(TForm form) => Material(child: form.widget());

/// O cimo do título grande "Avisos" (o de letra maior: o da barra fica transparente até
/// deslizar), o retângulo do botão de partilhar e o cimo da primeira linha.
Future<(double, Rect?, double)> _measure(WidgetTester tester, Widget home, double width) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  final titles = [
    for (final e in find.text('Avisos').evaluate())
      if (e.renderObject case final RenderBox box) box.localToGlobal(Offset.zero) & box.size,
  ]..sort((a, b) => b.height.compareTo(a.height));
  final share = find.byIcon(Icons.share);
  final out = (
    titles.first.top,
    share.evaluate().isEmpty ? null : tester.getRect(share),
    tester.getRect(find.text('Primeira linha')).top,
  );
  await tester.pumpWidget(const SizedBox());
  return out;
}

void main() {
  for (final width in const [400.0, 1280.0]) {
    for (final (name, original, form) in [
      ('1: no formulário', () => const ActionsPageScreen(), () => _form(TFormActionsPage())),
      ('2: dentro de uma moldura', () => const FramedDetailScreen(), () => _form(TFormFramedDetail())),
    ]) {
      testWidgets('$name: título grande e botão na barra, a ${width.toInt()} px', (tester) async {
        final o = await _measure(tester, original(), width);
        final f = await _measure(tester, form(), width);
        expect(f.$1, closeTo(o.$1, 5), reason: 'cimo do título grande: $f contra $o');
        expect(o.$2, isNotNull);
        expect(f.$2, isNotNull, reason: 'o botão de partilhar está na barra');
        expect(f.$2!.top, closeTo(o.$2!.top, 5), reason: 'cimo do botão: $f contra $o');
        expect(f.$2!.right, closeTo(o.$2!.right, 5), reason: 'direita do botão: $f contra $o');
        expect(f.$3, closeTo(o.$3, 5), reason: 'primeira linha: $f contra $o');
      });
    }
  }
}
