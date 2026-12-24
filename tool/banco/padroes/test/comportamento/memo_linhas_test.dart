// Testes de COMPORTAMENTO do formulário importado de lib/screens/memo_linhas.dart (um TextField
// com maxLines: 5 e sem minLines). Correm no portão (tool/portao.dart), na cópia da fixture, depois
// de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem, por isso não entram
// na análise nem na suíte do DartRAD.
//
// Foram escritos antes da correção, e falhavam: o campo tinha 3 linhas e o texto de baixo subia.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_memo_lines.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/memo_linhas.dart';

/// Quantas linhas o campo mostra logo ao abrir (o minLines efetivo: sem ele, o do Flutter é o
/// maxLines).
Future<int?> _lines(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final field = tester.widget<TextField>(find.byType(TextField));
  await tester.pumpWidget(const SizedBox());
  return field.minLines ?? field.maxLines;
}

void main() {
  // (a altura de cada linha é a do TMemo do runtime, com letra 14 e moldura densa: essa diferença
  // é do runtime e está nas exceções; aqui conta o número de linhas, que é do importador)
  testWidgets('o campo com maxLines: 5 mostra logo as 5 linhas, como no original', (tester) async {
    final original = await _lines(tester, const MemoLinesScreen());
    final form = await _lines(tester, Material(child: TFormMemoLines().widget()));
    expect(original, 5);
    expect(form, original);
  });
}
