// PaddingVertical nos contentores que fluem: a margem de cima e de baixo à parte da dos lados (o
// EdgeInsets.symmetric do Flutter). Caso de uma app real: a linha de um ListTile com
// contentPadding: EdgeInsets.zero e um subtítulo que não é só texto tem 0 dos lados e 8 em cima e
// em baixo (o minVerticalPadding do Material 3).
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um TFlowPanel com AutoSize numa coluna, com um TLabel de 20 px de altura dentro.
Future<(Rect panel, Rect label)> _measure(WidgetTester tester, void Function(TFlowPanel) setup) async {
  tester.view.physicalSize = const Size(400, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 400;
  final outer = f.add(
    TFlowPanel()
      ..padding = 0
      ..gap = 0
      ..setBounds(0, 0, 400, 400),
  );
  final row = outer.add(TFlowPanel()..setBounds(0, 0, 360, 40));
  setup(row);
  row.add(
    TLabel()
      ..caption = 'Linha'
      ..autoSize = false
      ..setBounds(0, 0, 200, 20),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      home: TFormView(form: f),
    ),
  );
  await tester.pumpAndSettle();
  final panel = tester.getRect(find.byWidgetPredicate((w) => w is RadFlow && identical(w.container, row)));
  return (panel, tester.getRect(find.text('Linha')));
}

void main() {
  testWidgets('sem PaddingVertical, o Padding vale para os quatro lados (como era)', (tester) async {
    final (panel, label) = await _measure(tester, (p) => p..padding = 12);
    expect(label.left - panel.left, 12);
    expect(label.top - panel.top, 12);
  });

  testWidgets('PaddingVertical = 8 com Padding = 0: 0 dos lados, 8 em cima e em baixo', (tester) async {
    final (panel, label) = await _measure(
      tester,
      (p) => p
        ..padding = 0
        ..paddingVertical = 8,
    );
    expect(label.left - panel.left, 0);
    expect(label.top - panel.top, 8);
    expect(panel.height, 20 + 16);
  });

  test('metadados (TFlowPanel, TScrollBox, TGridPanel, TExpander), ajuda e código gerado', () {
    for (final t in ['TFlowPanel', 'TScrollBox', 'TGridPanel', 'TExpander']) {
      expect(radMeta[t]!.prop('PaddingVertical')!.def, -1, reason: t);
    }
    expect(propHelp('TFlowPanel', 'PaddingVertical', lang: 'pt'), contains('symmetric'));
    expect(propHelp('TFlowPanel', 'PaddingVertical', lang: 'en'), contains('symmetric'));
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TFlowPanel', name: 'C1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(plain, isNot(contains('paddingVertical')));
    expect(generateFormBase(form({'PaddingVertical': -1})), plain);
    expect(generateFormBase(form({'PaddingVertical': 8})), contains('..paddingVertical = 8'));
  });

  testWidgets('PaddingTop = 20 e PaddingBottom = 4 (o Padding(only(top: 20, bottom: 4)) do FormSeries)', (
    tester,
  ) async {
    final (panel, label) = await _measure(
      tester,
      (p) => p
        ..padding = 0
        ..paddingTop = 20
        ..paddingBottom = 4,
    );
    expect(label.left - panel.left, 0);
    expect(label.top - panel.top, 20);
    expect(panel.bottom - label.bottom, 4);
    expect(panel.height, 20 + 24);
  });

  testWidgets('só um dos dois: o outro fica o do PaddingVertical (ou, sem ele, o do Padding)', (tester) async {
    var (panel, label) = await _measure(
      tester,
      (p) => p
        ..padding = 12
        ..paddingVertical = 8
        ..paddingBottom = 0,
    );
    expect(label.top - panel.top, 8);
    expect(panel.bottom - label.bottom, 0);
    (panel, label) = await _measure(
      tester,
      (p) => p
        ..padding = 12
        ..paddingTop = 2,
    );
    expect(label.top - panel.top, 2);
    expect(panel.bottom - label.bottom, 12);
    expect(label.left - panel.left, 12);
  });

  test('PaddingTop e PaddingBottom: metadados, ajuda e código gerado (igual sem eles)', () {
    for (final t in ['TFlowPanel', 'TScrollBox', 'TGridPanel', 'TExpander']) {
      expect(radMeta[t]!.prop('PaddingTop')!.def, -1, reason: t);
      expect(radMeta[t]!.prop('PaddingBottom')!.def, -1, reason: t);
    }
    expect(propHelp('TFlowPanel', 'PaddingTop', lang: 'pt'), contains('only'));
    expect(propHelp('TFlowPanel', 'PaddingBottom', lang: 'en'), contains('only'));
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TFlowPanel', name: 'C1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(generateFormBase(form({'PaddingTop': -1, 'PaddingBottom': -1})), plain);
    final on = generateFormBase(form({'PaddingTop': 20, 'PaddingBottom': 4}));
    expect(on, contains('..paddingTop = 20'));
    expect(on, contains('..paddingBottom = 4'));
  });
}
