// TFlowPanel.MinHeight: a altura mínima de um painel que flui. Caso das Integrações de uma app real: a linha
// de uma execução (um ListTile com subtítulo que não é só texto, convertido num TFlowPanel em
// linha) tem de ter os 72 px do ListTile do Material 3, com o conteúdo ao centro.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um painel com AutoSize numa coluna, com um TLabel de 20 px dentro; devolve o painel e o rótulo.
Future<(Rect panel, Rect label)> _measure(WidgetTester tester, TFlowPanel row) async {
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
  outer.add(row..setBounds(0, 0, 360, 40));
  row.add(
    TLabel()
      ..caption = 'sync_calendar'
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
  return (panel, tester.getRect(find.text('sync_calendar')));
}

void main() {
  testWidgets('numa linha com MinHeight = 72: o painel tem 72 e o conteúdo fica ao centro', (tester) async {
    final (panel, label) = await _measure(
      tester,
      TFlowPanel()
        ..direction = TFlowDirection.fdRow
        ..padding = 0
        ..minHeight = 72,
    );
    expect(panel.height, 72);
    expect(label.top - panel.top, (72 - 20) / 2);
  });

  testWidgets('numa coluna com MinHeight: a altura mínima, com o conteúdo em cima', (tester) async {
    final (panel, label) = await _measure(
      tester,
      TFlowPanel()
        ..padding = 0
        ..minHeight = 72,
    );
    expect(panel.height, 72);
    expect(label.top, panel.top);
  });

  testWidgets('conteúdo mais alto do que o MinHeight: fica a altura do conteúdo; sem MinHeight, como era', (
    tester,
  ) async {
    var (panel, _) = await _measure(
      tester,
      TFlowPanel()
        ..padding = 30
        ..minHeight = 72,
    );
    expect(panel.height, 80);
    (panel, _) = await _measure(tester, TFlowPanel()..padding = 8);
    expect(panel.height, 36);
  });

  testWidgets('numa linha com Wrap: o conteúdo também fica ao centro da altura mínima', (tester) async {
    final (panel, label) = await _measure(
      tester,
      TFlowPanel()
        ..direction = TFlowDirection.fdRow
        ..wrap = true
        ..padding = 0
        ..minHeight = 72,
    );
    expect(panel.height, 72);
    expect(label.top - panel.top, (72 - 20) / 2);
  });

  testWidgets('com MaxContentWidth: a altura mínima continua (dentro da largura máxima)', (tester) async {
    final (panel, label) = await _measure(
      tester,
      TFlowPanel()
        ..direction = TFlowDirection.fdRow
        ..padding = 0
        ..maxContentWidth = 300
        ..minHeight = 72,
    );
    expect(panel.height, 72);
    expect(label.top - panel.top, (72 - 20) / 2);
  });

  testWidgets('linha com AutoSize numa linha: com MinHeight continua com a largura do conteúdo', (tester) async {
    tester.view.physicalSize = const Size(400, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final f = TForm()
      ..titleBar = false
      ..width = 400
      ..height = 400;
    final outer = f.add(
      TFlowPanel()
        ..direction = TFlowDirection.fdRow
        ..alignItems = TFlowAlign.faStart
        ..padding = 0
        ..gap = 0
        ..setBounds(0, 0, 400, 400),
    );
    final pill = outer.add(
      TFlowPanel()
        ..direction = TFlowDirection.fdRow
        ..autoSize = true
        ..padding = 0
        ..minHeight = 40
        ..setBounds(0, 0, 300, 40),
    );
    pill.add(
      TLabel()
        ..caption = 'Ativa'
        ..autoSize = false
        ..setBounds(0, 0, 60, 20),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: radTheme(),
        home: TFormView(form: f),
      ),
    );
    await tester.pumpAndSettle();
    final r = tester.getRect(find.byWidgetPredicate((w) => w is RadFlow && identical(w.container, pill)));
    expect(r.width, 60, reason: 'encolhe ao conteúdo, como sem MinHeight');
    expect(r.height, 40);
    expect(tester.getRect(find.text('Ativa')).top - r.top, 10);
  });

  testWidgets('linha alClient (altura dada pelo pai): ocupa essa altura, não mais', (tester) async {
    tester.view.physicalSize = const Size(400, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final f = TForm()
      ..titleBar = false
      ..width = 400
      ..height = 400;
    final row = f.add(
      TFlowPanel()
        ..direction = TFlowDirection.fdRow
        ..align = TAlign.alClient
        ..padding = 0
        ..minHeight = 72,
    );
    row.add(
      TLabel()
        ..caption = 'x'
        ..autoSize = false
        ..setBounds(0, 0, 60, 20),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: radTheme(),
        home: TFormView(form: f),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final r = tester.getRect(find.byWidgetPredicate((w) => w is RadFlow && identical(w.container, row)));
    expect(r.height, 400);
  });

  test('um MinHeight infinito ou negativo fica 0 (não rebenta o BoxConstraints)', () {
    expect((TFlowPanel()..minHeight = double.infinity).minHeight, 0);
    expect((TFlowPanel()..minHeight = -5).minHeight, 0);
    expect((TFlowPanel()..minHeight = 72).minHeight, 72);
  });

  test('metadados, ajuda e código gerado (igual sem a propriedade)', () {
    expect(radMeta['TFlowPanel']!.prop('MinHeight')!.def, 0);
    expect(propHelp('TFlowPanel', 'MinHeight', lang: 'pt'), contains('72'));
    expect(propHelp('TFlowPanel', 'MinHeight', lang: 'en'), contains('72'));
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TFlowPanel', name: 'C1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(generateFormBase(form({'MinHeight': 0})), plain);
    expect(generateFormBase(form({'MinHeight': 72})), contains('..minHeight = 72'));
  });
}
