// m5-ide-1-3-55. material_ui, progress_indicator/circular_progress_indicator.0.dart.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('os dois círculos do exemplo medem 36 px e preservam o intervalo', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Material(child: Center(child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        CircularProgressIndicator(value: 0.25),
        CircularProgressIndicator(),
      ],
    )))));
    final rings = find.byType(CircularProgressIndicator);
    final original = tester.getSize(rings.first);
    expect(original, const Size.square(36));
    final offset = tester.getTopLeft(rings.last).dy - tester.getTopLeft(rings.first).dy;
    expect(offset, 52);

    final panel = TFlowPanel()
      ..direction = TFlowDirection.fdColumn
      ..alignItems = TFlowAlign.faStart
      ..gap = 16;
    final first = panel.add(TProgressBar()
      ..setProperty('circular', true)
      ..min = 20
      ..max = 60
      ..position = 30);
    panel.add(TProgressBar()
      ..setProperty('circular', true)
      ..style = TProgressStyle.pbMarquee);
    await tester.pumpWidget(MaterialApp(home: Material(child: Builder(builder: panel.build))));
    expect(rings, findsNWidgets(2));
    expect(tester.getSize(rings.first), original);
    expect(tester.getSize(rings.last), original);
    expect(tester.getTopLeft(rings.last).dy - tester.getTopLeft(rings.first).dy, offset);
    expect(tester.widget<CircularProgressIndicator>(rings.first).value, 0.25);
    expect(tester.widget<CircularProgressIndicator>(rings.last).value, isNull);
    first.position = 90;
    await tester.pump();
    expect(tester.widget<CircularProgressIndicator>(rings.first).value, 1);
  });

  testWidgets('o inspetor respeita as medidas explícitas e repõe o tamanho natural', (tester) async {
    final bar = TProgressBar()..setProperty('circular', true);
    final meta = metaOf('TProgressBar');
    final form = TForm()..m3Metrics = true..titleBar = false;
    form.add(bar);
    await tester.pumpWidget(MaterialApp(home: Material(child: RadLayout(container: form))));
    final slot = find.byWidgetPredicate((w) => w is LayoutId && w.id == bar);
    for (final size in [const Size(75, 25), const Size(64, 48), null]) {
      FormDoc.applyToMirror(bar, meta.prop('Width')!, size?.width);
      FormDoc.applyToMirror(bar, meta.prop('Height')!, size?.height);
      await tester.pump();
      expect(tester.getSize(slot), size ?? const Size.square(36));
      expect(tester.getSize(find.byType(CircularProgressIndicator)), Size.square(size?.shortestSide ?? 36));
    }
    bar.setProperty('circular', false);
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(bar.height, 4);
  });

  test('só o modo circular muda o código e a largura 75 explícita conta', () {
    expect(metaOf('TProgressBar').prop('Circular')?.def, false);
    final form = newFormModel('Form1');
    final child = CompModel(type: 'TProgressBar', name: 'Progress1')
      ..parent = form
      ..props.addAll({'Width': 75, 'Height': 8, 'Position': 40});
    form.children.add(child);
    final bytes = encodeForm(form);
    final linear = generateFormBase(decodeForm(bytes));
    expect(encodeForm(decodeForm(bytes)), bytes);
    expect(linear, isNot(contains('..circular')));
    expect(linear, contains('..height = 8'));
    expect(linear, isNot(contains('..width = 75')));
    child.props['Circular'] = true;
    final copy = decodeForm(encodeForm(form));
    expect(encodeForm(copy), encodeForm(form));
    final code = generateFormBase(copy);
    expect(code, contains('..circular = true'));
    expect(code, contains('..width = 75'));
    expect(code, contains('..height = 8'));
    expect(code, contains('..position = 40'));
  });
}
