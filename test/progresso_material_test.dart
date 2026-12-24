// m5-ide-1-3-19. indicadores de progresso.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_visuals.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('o círculo e a barra têm 40 e 4 px sem dimensões', (tester) async {
    final panel = (TForm()..m3Metrics = true).add(TFlowPanel()..alignItems = TFlowAlign.faStart);
    final ring = panel.add(TActivityIndicator()..position = 60);
    final bar = panel.add(TProgressBar()..position = 60);
    await tester.pumpWidget(MaterialApp(home: Material(child: Builder(builder: panel.build))));
    await tester.pumpAndSettle();
    final round = find.byType(CircularProgressIndicator);
    final line = find.byType(LinearProgressIndicator);
    expect(tester.getSize(find.byKey(ObjectKey(ring))), const Size.square(40));
    expect(tester.getSize(round), const Size.square(40));
    expect(tester.getSize(line).height, 4);
    expect(tester.widget<CircularProgressIndicator>(round).value, 0.6);
    expect(tester.widget<LinearProgressIndicator>(line).value, 0.6);
    ring.size = 36;
    bar.height = 9;
    await tester.pumpAndSettle();
    expect(tester.getSize(round), const Size.square(36));
    expect(tester.getSize(line).height, 9);
  });

  testWidgets('a caixa de TProgressBar conserva as alturas dadas e repõe a natural no inspetor', (tester) async {
    final form = TForm()..m3Metrics = true..titleBar = false;
    final control = form.add(TProgressBar()..width = 360);
    final prop = metaOf('TProgressBar').prop('Height')!;
    await tester.pumpWidget(MaterialApp(home: Material(child: RadLayout(container: form))));
    final slot = find.byWidgetPredicate((w) => w is LayoutId && w.id == control);
    for (final height in [25, 64, null]) {
      FormDoc.applyToMirror(control, prop, height);
      await tester.pumpAndSettle();
      expect(tester.getSize(slot).height, height ?? 4);
    }
  });

  test('o .rform conserva os bytes e o código distingue Height 25 da omissão', () {
    final form = newFormModel('Form1');
    final child = CompModel(type: 'TProgressBar', name: 'C1')
      ..parent = form
      ..props.addAll({'Width': 360});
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

  test('o formulário conserva Size 36, Width 75 e Height 25 explícitos', () {
    final form = newFormModel('Form1');
    form.children.add(CompModel(type: 'TActivityIndicator', name: 'Ring')
      ..parent = form
      ..props.addAll({'Size': 36, 'Width': 75, 'Height': 25}));
    final bytes = encodeForm(form);
    final copy = decodeForm(bytes);
    expect(encodeForm(copy), bytes);
    final code = generateFormBase(copy, m3Metrics: true);
    for (final prop in ['size = 36', 'width = 75', 'height = 25']) {
      expect(code, contains('..$prop'));
    }
  });
}
