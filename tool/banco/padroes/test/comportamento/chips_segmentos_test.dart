// Testes de COMPORTAMENTO do formulário importado de lib/screens/chips_segmentos.dart (uma fila
// de chips e um SegmentedButton, cada um com um texto por baixo). Correm no portão
// (tool/portao.dart), na cópia da fixture, depois de importada: aqui o pacote `padroes` e a pasta
// lib/forms ainda não existem, por isso não entram na análise nem na suíte do DartRAD.
//
// Foram escritos antes da correção, e falhavam: com os 25 do TChip o texto de baixo subia.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_chips_segments.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/chips_segmentos.dart';

/// Onde começam, na vertical, os dois textos de baixo.
Future<(double, double)> _measure(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final out = (
    tester.getTopLeft(find.text('Depois dos chips')).dy,
    tester.getTopLeft(find.text('Depois dos segmentos')).dy,
  );
  await tester.pumpWidget(const SizedBox());
  return out;
}

void main() {
  testWidgets('os textos depois dos chips e dos segmentos ficam onde ficam no original', (tester) async {
    final original = await _measure(tester, const ChipsSegmentsScreen());
    final form = await _measure(tester, Material(child: TFormChipsSegments().widget()));
    expect(form.$1, closeTo(original.$1, 2), reason: 'depois dos chips: ${form.$1} contra ${original.$1}');
    expect(form.$2, closeTo(original.$2, 2), reason: 'depois dos segmentos: ${form.$2} contra ${original.$2}');
  });
}
