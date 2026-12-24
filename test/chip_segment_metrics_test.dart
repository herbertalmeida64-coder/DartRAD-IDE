// As medidas dos chips (TChip) e dos botões segmentados (TSegmentedButton com FlutterMetrics)
// num contentor que flui: as do Flutter (Material 3), com a área de toque que o tema dá na
// plataforma. Antes, o TChip tinha a altura do componente (25) e as linhas seguintes subiam.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Abre [controls] num TFlowPanel em coluna (encostado ao início).
Future<void> _inFlow(WidgetTester tester, List<TControl> controls) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 800
    ..height = 600;
  final p = f.add(
    TFlowPanel()
      ..alignItems = TFlowAlign.faStart
      ..padding = 0
      ..gap = 0
      ..setBounds(0, 0, 800, 600),
  );
  for (final c in controls) {
    p.add(c);
  }
  await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

/// Abre o widget do Flutter [w] encostado em cima à esquerda, no tema do DartRAD sem densidade nem
/// área de toque dadas (em teste, as de Android: padrão e 48 px), como numa app Flutter sem tema
/// próprio.
Future<void> _flutter(WidgetTester tester, Widget w) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme().copyWith(
        visualDensity: VisualDensity.standard,
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      home: Material(child: Align(alignment: Alignment.topLeft, child: w)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('TChip ckAction: a altura do ActionChip do Flutter, com a área de toque', (tester) async {
    await _flutter(tester, ActionChip(label: const Text('Assist'), onPressed: () {}));
    final want = tester.getSize(find.byType(ActionChip)).height;
    await _inFlow(tester, [
      TChip()
        ..kind = TChipKind.ckAction
        ..flutterMetrics = true
        ..caption = 'Assist',
    ]);
    expect(tester.getSize(find.byType(ActionChip)).height, want);
  });

  testWidgets('TChip ckFilter: a altura do FilterChip do Flutter', (tester) async {
    await _flutter(tester, FilterChip(label: const Text('Filter'), selected: true, onSelected: (_) {}));
    final want = tester.getSize(find.byType(FilterChip)).height;
    await _inFlow(tester, [
      TChip()
        ..kind = TChipKind.ckFilter
        ..flutterMetrics = true
        ..checked = true
        ..caption = 'Filter',
    ]);
    expect(tester.getSize(find.byType(FilterChip)).height, want);
  });

  testWidgets('a letra mudada no componente passa ao chip; sem mudar, a do tema do chip', (tester) async {
    await _inFlow(tester, [
      TChip()
        ..kind = TChipKind.ckAction
        ..flutterMetrics = true
        ..caption = 'Assist',
    ]);
    expect(tester.widget<Text>(find.text('Assist')).style, isNull);
    await _inFlow(tester, [
      TChip()
        ..kind = TChipKind.ckAction
        ..flutterMetrics = true
        ..fontBold = true
        ..caption = 'Assist',
    ]);
    final style = tester.widget<Text>(find.text('Assist')).style!;
    expect(style.fontWeight, FontWeight.bold);
    expect(style.fontSize, isNull, reason: 'o tamanho fica o do chip');
  });

  testWidgets('a etiqueta (ckLabel) com FlutterMetrics fica a do DartRAD', (tester) async {
    await _inFlow(tester, [
      TChip()
        ..kind = TChipKind.ckLabel
        ..flutterMetrics = true
        ..caption = 'Etiqueta',
    ]);
    expect(find.byType(ActionChip), findsNothing);
    expect(find.text('Etiqueta'), findsOneWidget);
  });

  testWidgets('o que vem depois do chip começa onde começa no Flutter', (tester) async {
    await _flutter(
      tester,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [ActionChip(label: const Text('Assist'), onPressed: () {}), const Text('Depois')],
      ),
    );
    final want = tester.getTopLeft(find.text('Depois')).dy;
    await _inFlow(tester, [
      TChip()
        ..kind = TChipKind.ckAction
        ..flutterMetrics = true
        ..caption = 'Assist',
      TLabel()
        ..caption = 'Depois'
        ..autoSize = true,
    ]);
    expect(tester.getTopLeft(find.text('Depois')).dy, closeTo(want, 1));
  });

  testWidgets('TSegmentedButton com FlutterMetrics: a altura do SegmentedButton do Flutter', (tester) async {
    await _flutter(
      tester,
      SegmentedButton<int>(
        segments: const [
          ButtonSegment(value: 0, label: Text('Day'), icon: Icon(Icons.calendar_view_day)),
          ButtonSegment(value: 1, label: Text('Week'), icon: Icon(Icons.calendar_view_week)),
        ],
        selected: const {0},
        onSelectionChanged: (_) {},
      ),
    );
    final want = tester.getSize(find.byType(SegmentedButton<int>)).height;
    final seg = TSegmentedButton()
      ..flutterMetrics = true
      ..icons = const [Icons.calendar_view_day, Icons.calendar_view_week];
    seg.items.text = 'Day\nWeek';
    await _inFlow(tester, [seg]);
    expect(tester.getSize(find.byWidgetPredicate((w) => w is SegmentedButton)).height, want);
  });
}
