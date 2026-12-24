// m5-ide-1-3-3 (atrás de m3Metrics, a opção «Medidas fiéis ao Flutter»). Medir a face de cada botão e a faixa que recebe o toque.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// O SegmentedButton dá 48 a cada TextButton e recorta o desenho pela
// borda comum. Observar o retângulo que o Flutter pinta, sem mudar a forma.
class _MeasuredBorder extends StadiumBorder {
  const _MeasuredBorder(this.onPaint, {super.side});

  final ValueChanged<Rect> onPaint;

  @override
  _MeasuredBorder copyWith({BorderSide? side}) => _MeasuredBorder(onPaint, side: side ?? this.side);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    onPaint(rect);
    super.paint(canvas, rect, textDirection: textDirection);
  }
}

Future<void> _show(WidgetTester tester, TFlowPanel panel, {ValueChanged<Rect>? onPaint}) async {
  await tester.pumpWidget(MaterialApp(
    theme: radTheme().copyWith(
      platform: TargetPlatform.android,
      segmentedButtonTheme: onPaint == null
          ? null
          : SegmentedButtonThemeData(
              style: ButtonStyle(shape: WidgetStatePropertyAll<OutlinedBorder>(_MeasuredBorder(onPaint))),
            ),
    ),
    home: Material(child: Column(children: [Builder(builder: panel.build)])),
  ));
  await tester.pumpAndSettle();
}

void main() {
  for (final row in [false, true]) {
    for (final auto in [true, false]) {
      testWidgets('Material 3 em ${row ? "linha" : "coluna"}, AutoSize=$auto, face 40 e toque 48', (tester) async {
        var clicks = 0, changes = 0;
        final button = TButton()
          ..caption = 'Abrir'
          ..flutterMetrics = true
          ..autoSize = auto
          ..width = 180
          ..onClick = (_) => clicks++;
        final bar = TSegmentedButton()
          ..items.text = 'Dia\nMês'
          ..itemIndex = 0
          ..flutterMetrics = true
          ..onChange = (_) => changes++;
        final panel = (TForm()..m3Metrics = true).add(TFlowPanel()
          ..direction = row ? TFlowDirection.fdRow : TFlowDirection.fdColumn
          ..alignItems = TFlowAlign.faStart
          ..padding = 0
          ..gap = 0);
        panel.add(button);
        panel.add(bar);
        Rect? painted;
        await _show(tester, panel, onPaint: (rect) => painted = rect);

        final elevated = find.byType(ElevatedButton);
        final segments = find.descendant(of: find.byType(SegmentedButton<int>), matching: find.byType(TextButton));
        expect(segments, findsNWidgets(2));
        final material = find.descendant(of: elevated, matching: find.byType(Material)).first;
        expect(tester.getSize(material).height, 40, reason: 'face do ElevatedButton');
        expect(painted?.height, 40, reason: 'borda pintada do SegmentedButton');
        expect(tester.getSize(elevated).height, 48, reason: 'toque do ElevatedButton');
        expect(tester.getSize(segments.first).height, 48, reason: 'toque do primeiro segmento');
        expect(tester.getSize(segments.last).height, 48, reason: 'toque do segundo segmento');
        if (!auto) expect(tester.getSize(elevated).width, 180);
        expect(tester.getSize(find.byKey(ObjectKey(button))).height, 48);
        expect(tester.getSize(find.byKey(ObjectKey(bar))).height, 48);
        for (final target in [elevated, segments.last]) {
          await tester.tapAt(tester.getRect(target).bottomCenter - const Offset(0, 2));
          await tester.pumpAndSettle();
        }
        expect(clicks, 1);
        expect(bar.itemIndex, 1);
        expect(changes, 1);
      });
    }
  }

  testWidgets('sem AutoSize, o Height dado limita a caixa e apagá-lo repõe a medida do Flutter', (tester) async {
    final button = TButton()
      ..caption = 'Abrir'
      ..flutterMetrics = true
      ..width = 180;
    final panel = (TForm()..m3Metrics = true).add(TFlowPanel()..add(button));
    final height = metaOf('TButton').prop('Height')!;
    FormDoc.applyToMirror(button, height, 25);
    await _show(tester, panel);
    final box = find.byKey(ObjectKey(button));
    expect(tester.getSize(box).height, 25);
    button.height = 64;
    await tester.pumpAndSettle();
    expect(tester.getSize(box).height, 64);
    expect(tester.getSize(find.byType(ElevatedButton)).height, 48);
    FormDoc.applyToMirror(button, height, null);
    await tester.pumpAndSettle();
    expect(tester.getSize(box).height, 48);
    button.flutterMetrics = false;
    await tester.pumpAndSettle();
    expect(tester.getSize(box).height, 25);
  });

  testWidgets('sem a opção «Medidas fiéis ao Flutter», o botão de largura fixa sem Height fica como estava (25)', (tester) async {
    final button = TButton()
      ..caption = 'Abrir'
      ..flutterMetrics = true
      ..width = 180;
    final panel = (TForm()..m3Metrics = false).add(TFlowPanel()..add(button));
    await _show(tester, panel);
    expect(tester.getSize(find.byKey(ObjectKey(button))).height, 25);
  });

  test('o .rform conserva os bytes e o gerador distingue Height 25 de uma altura ausente', () {
    final form = newFormModel('Form1');
    final child = CompModel(type: 'TButton', name: 'C1')
      ..parent = form
      ..props.addAll({'FlutterMetrics': true});
    form.children.add(child);
    for (final height in [25, 64, null]) {
      if (height == null) {
        child.props.remove('Height');
      } else {
        child.props['Height'] = height;
      }
      final bytes = encodeForm(form);
      final model = decodeForm(bytes);
      final code = generateFormBase(model, m3Metrics: true);
      expect(encodeForm(model), bytes);
      if (height == null) {
        expect(code, isNot(contains('..height = ')));
      } else {
        expect(code, contains('..height = $height'));
      }
    }
  });
}
