// FlutterMetrics e LabelText: o TEdit com as medidas dos widgets do Flutter (Material 3), para
// os ecrãs convertidos ficarem do tamanho do original. Desligado (o habitual) fica como era.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Põe [control] num TFlowPanel e, ao lado, o widget do Flutter [reference] no mesmo tema.
Future<void> _side(WidgetTester tester, TControl control, Widget reference) async {
  tester.view.physicalSize = const Size(400, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 300;
  f
      .add(
        TFlowPanel()
          ..alignItems = TFlowAlign.faStart
          ..padding = 0
          ..gap = 0
          ..setBounds(0, 0, 400, 300),
      )
      .add(control);
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      home: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 300, child: TFormView(form: f)),
          // O widget do Flutter com o tema sem densidade nem área de toque dadas (em teste, as de
          // Android: padrão e 48 px), como numa app Flutter sem tema próprio.
          Builder(
            builder: (context) => Theme(
              data: Theme.of(context)
                  .copyWith(visualDensity: VisualDensity.standard, materialTapTargetSize: MaterialTapTargetSize.padded),
              child: Material(
                child: Align(alignment: Alignment.topLeft, child: reference),
              ),
            ),
          ),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('TEdit sem FlutterMetrics: o campo denso de sempre, mais baixo do que o do Flutter', (tester) async {
    final e = TEdit()
      ..textHint = 'Email'
      ..setBounds(0, 0, 300, 40);
    await _side(
      tester,
      e,
      const SizedBox(
        width: 300,
        child: TextField(decoration: InputDecoration(hintText: 'Email')),
      ),
    );
    expect(
      tester.getSize(find.byType(TextField).at(0)).height,
      lessThan(tester.getSize(find.byType(TextField).at(1)).height),
    );
  });

  testWidgets('TEdit com FlutterMetrics: o tamanho do TextField do Flutter com a mesma decoração', (tester) async {
    final e = TEdit()
      ..textHint = 'Email'
      ..flutterMetrics = true
      ..setBounds(0, 0, 300, 40);
    await _side(
      tester,
      e,
      const SizedBox(
        width: 300,
        child: TextField(decoration: InputDecoration(hintText: 'Email')),
      ),
    );
    expect(tester.getSize(find.byType(TextField).at(0)), tester.getSize(find.byType(TextField).at(1)));
  });

  testWidgets('TEdit com FlutterMetrics e LabelText: o rótulo que sobe, com os 56 px do Flutter', (tester) async {
    final e = TEdit()
      ..labelText = 'Email'
      ..flutterMetrics = true
      ..setBounds(0, 0, 300, 40);
    await _side(
      tester,
      e,
      const SizedBox(
        width: 300,
        child: TextField(decoration: InputDecoration(labelText: 'Email')),
      ),
    );
    final ours = tester.getSize(find.byType(TextField).at(0));
    expect(ours, tester.getSize(find.byType(TextField).at(1)));
    expect(ours.height, 56);
    expect(find.text('Email'), findsNWidgets(2));
  });

  testWidgets('TEdit com LabelText sem FlutterMetrics: o rótulo aparece no campo denso', (tester) async {
    final e = TEdit()
      ..labelText = 'Nome'
      ..setBounds(0, 0, 300, 40);
    await _side(tester, e, const SizedBox());
    expect(find.text('Nome'), findsOneWidget);
  });

  test('código gerado: sem a propriedade fica igual; com ela, uma linha', () {
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TEdit', name: 'C1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(generateFormBase(form({'FlutterMetrics': false, 'LabelText': ''})), plain);
    final on = generateFormBase(form({'FlutterMetrics': true, 'LabelText': 'Email'}));
    expect(on, contains('..flutterMetrics = true'));
    expect(on, contains("..labelText = 'Email'"));
  });

  test('metadados e ajuda', () {
    expect(radMeta['TEdit']!.prop('FlutterMetrics')!.def, false);
    expect(radMeta['TEdit']!.prop('LabelText')!.def, '');
    expect(propHelp('TEdit', 'FlutterMetrics', lang: 'pt'), contains('Flutter'));
    expect(propHelp('TEdit', 'FlutterMetrics', lang: 'en'), contains('Flutter'));
    expect(propHelp('TEdit', 'LabelText', lang: 'pt'), contains('rótulo'));
    expect(propHelp('TEdit', 'LabelText', lang: 'en'), contains('label'));
  });
}
