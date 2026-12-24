// Atrito 12 de uma app real: um TIconButton ou um TChip sem altura dada, num contentor que flui, tem o tamanho
// natural (o botão de 48, a pílula do chip), em vez de ficar cortado nos 25 de omissão. Com a altura
// dada, continua a valer a dada.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<TFlowPanel> _linha(WidgetTester tester, void Function(TFlowPanel row) fill) async {
  tester.view.physicalSize = const Size(400, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 600;
  final row = f.add(TFlowPanel()
    ..name = 'Linha'
    ..direction = TFlowDirection.fdRow
    ..width = 380
    ..height = 200
    ..gap = 8);
  fill(row);
  await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
  await tester.pumpAndSettle();
  return row;
}

/// O widget do chip de cada tipo (o ckLabel é a pílula do DartRAD, um Container com decoração).
Finder _chip(TChipKind kind) => switch (kind) {
  TChipKind.ckAction => find.byType(ActionChip),
  TChipKind.ckFilter => find.byType(FilterChip),
  TChipKind.ckChoice => find.byType(ChoiceChip),
  TChipKind.ckInput => find.byType(InputChip),
  TChipKind.ckLabel => find.byWidgetPredicate((w) => w is Container && w.decoration is BoxDecoration),
};

void main() {
  testWidgets('um TIconButton sem Height tem a altura natural do botão (48)', (tester) async {
    await _linha(tester, (r) => r.add(TIconButton()..icon = Icons.add));
    expect(tester.getSize(find.byType(IconButton)).height, 48);
  });

  testWidgets('um TChip sem Height mostra a pílula inteira, em todos os tipos', (tester) async {
    for (final kind in TChipKind.values) {
      await _linha(tester, (r) => r.add(TChip()
        ..caption = 'Novo'
        ..kind = kind));
      final chip = tester.getSize(_chip(kind).first).height;
      final texto = tester.getSize(find.text('Novo')).height;
      expect(chip, greaterThanOrEqualTo(texto + 8), reason: '$kind cortado: chip $chip, texto $texto');
    }
  });

  testWidgets('com a altura dada, vale a dada (como sempre)', (tester) async {
    await _linha(tester, (r) => r.add(TIconButton()
      ..icon = Icons.add
      ..height = 30));
    expect(tester.getSize(find.byType(IconButton)).height, 30);
  });
}
