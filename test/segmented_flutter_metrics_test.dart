// TSegmentedButton.FlutterMetrics: desenha com o SegmentedButton do Flutter, com a altura que ele
// tem numa app Flutter sem tema próprio. Desligado fica a barra do DartRAD, como era.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Põe [control] num TFlowPanel e, por baixo, o widget do Flutter [reference] sem tema próprio.
Future<void> _side(WidgetTester tester, TControl control, Widget reference) async {
  tester.view.physicalSize = const Size(400, 700);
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

TSegmentedButton _seg() => TSegmentedButton()
  ..items.text = 'Sistema\nClaro\nEscuro'
  ..itemIndex = 1
  ..setBounds(0, 0, 360, 40);

final _reference = SegmentedButton<int>(
  segments: const [
    ButtonSegment(value: 0, label: Text('Sistema')),
    ButtonSegment(value: 1, label: Text('Claro')),
    ButtonSegment(value: 2, label: Text('Escuro')),
  ],
  selected: const {1},
  onSelectionChanged: _ignore,
);

void _ignore(Set<int> _) {}

void main() {
  testWidgets('com FlutterMetrics: o tamanho do SegmentedButton do Flutter (48 px com a área de toque, no telemóvel)', (
    tester,
  ) async {
    final s = _seg()..flutterMetrics = true;
    await _side(tester, s, _reference);
    final bars = find.byType(SegmentedButton<int>);
    expect(bars, findsNWidgets(2));
    expect(tester.getSize(bars.at(0)), tester.getSize(bars.at(1)));
    expect(tester.getSize(bars.at(0)).height, 48);
    // O TFlowPanel dá-lhe essa altura, não o Height de 40.
    expect(tester.getSize(find.byType(TFormView)).height, 300);
  });

  testWidgets('com FlutterMetrics: tocar escolhe e corre o OnChange; MultiSelect e ícones passam', (tester) async {
    var changes = 0;
    final s = _seg()
      ..flutterMetrics = true
      ..onChange = (_) => changes++;
    await _side(tester, s, const SizedBox());
    await tester.tap(find.text('Escuro'));
    await tester.pumpAndSettle();
    expect(s.itemIndex, 2);
    expect(changes, 1);

    final m = _seg()
      ..flutterMetrics = true
      ..multiSelect = true
      ..icons = [Icons.computer, null, null]
      ..selectedIndexes = {0};
    await _side(tester, m, const SizedBox());
    await tester.tap(find.text('Escuro'));
    await tester.pumpAndSettle();
    expect(m.selectedIndexes, {0, 2});
    await tester.tap(find.text('Sistema'));
    await tester.pumpAndSettle();
    expect(m.selectedIndexes, {2});
    expect(find.byIcon(Icons.computer), findsOneWidget);
  });

  testWidgets('sem FlutterMetrics: a barra do DartRAD com o Height, como era', (tester) async {
    await _side(tester, _seg(), const SizedBox());
    expect(find.byType(RadSegmentedBar), findsOneWidget);
    expect(find.byType(SegmentedButton<int>), findsNothing);
    expect(tester.getSize(find.byType(RadSegmentedBar)).height, 40);
  });

  test('metadados, ajuda e código gerado', () {
    expect(radMeta['TSegmentedButton']!.prop('FlutterMetrics')!.def, false);
    expect(propHelp('TSegmentedButton', 'FlutterMetrics', lang: 'pt'), contains('SegmentedButton'));
    expect(propHelp('TSegmentedButton', 'FlutterMetrics', lang: 'en'), contains('SegmentedButton'));
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TSegmentedButton', name: 'C1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(plain, isNot(contains('flutterMetrics')));
    expect(generateFormBase(form({'FlutterMetrics': false})), plain);
    expect(generateFormBase(form({'FlutterMetrics': true})), contains('..flutterMetrics = true'));
  });
}
