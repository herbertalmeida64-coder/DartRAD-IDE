// Testes de COMPORTAMENTO do formulário importado de lib/screens/estilo_variavel.dart (o estilo do
// texto numa variável local do build). Correm no portão (tool/portao.dart), na cópia da fixture,
// depois de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem, por isso não
// entram na análise nem na suíte do DartRAD.
//
// Foram escritos antes da correção, e falhavam: o título ficava com a letra de omissão.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_style_var.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/estilo_variavel.dart';

Future<(Rect, double)> _measure(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final title = tester.getRect(find.text('Jantar'));
  final below = tester.getRect(find.text('7 de dezembro')).top;
  await tester.pumpWidget(const SizedBox());
  return (title, below);
}

void main() {
  testWidgets('o título tem a letra da variável e a linha de baixo fica no sítio', (tester) async {
    final original = await _measure(tester, const StyleVarScreen());
    final form = await _measure(tester, Material(child: TFormStyleVar().widget()));
    expect(form.$1.height, closeTo(original.$1.height, 2), reason: 'o título: ${form.$1} contra ${original.$1}');
    expect(form.$2, closeTo(original.$2, 3), reason: 'a linha de baixo: ${form.$2} contra ${original.$2}');
  });
}
