// Testes de COMPORTAMENTO do formulário importado de lib/screens/centro_texto.dart (um texto
// comprido em `Center(Padding(32, Text(…)))`). Correm no portão (tool/portao.dart), na cópia da
// fixture, depois de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem, por
// isso não entram na análise nem na suíte do DartRAD.
//
// Foram escritos antes da correção, e falhavam: o texto partia em mais linhas (o painel do
// Padding ficava com 360).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_center_text.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/centro_texto.dart';

/// A largura e a altura do texto (a altura diz quantas linhas tem).
Future<Size> _measure(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final size = tester.getSize(find.textContaining('Start changing'));
  await tester.pumpWidget(const SizedBox());
  return size;
}

void main() {
  testWidgets('a 1280 px o texto ao centro parte nas mesmas linhas que o original', (tester) async {
    final original = await _measure(tester, const CenterTextScreen());
    final form = await _measure(tester, Material(child: TFormCenterText().widget()));
    expect(form.height, closeTo(original.height, 2), reason: 'altura do texto: $form contra $original');
    expect(form.width, closeTo(original.width, 12), reason: 'largura do texto: $form contra $original');
  });
}
