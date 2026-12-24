// m5-ide-1-3-53. O modo de intervalo é opcional.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget page(TTrackBar bar) => MaterialApp(home: Material(child: Center(child: SizedBox(
    width: 400,
    child: Builder(builder: bar.build),
  ))));

  testWidgets('o cursor simples conserva o valor e o intervalo atualiza os dois extremos antes do evento', (tester) async {
    final bar = TTrackBar()..position = 2;
    await tester.pumpWidget(page(bar));
    expect(tester.widget<Slider>(find.byType(Slider)).value, 2);
    expect(find.byType(RangeSlider), findsNothing);
    final events = <RangeValues>[];
    bar
      ..setProperty('rangeMode', true)
      ..setProperty('endPosition', 8)
      ..onChange = (_) {
        events.add(RangeValues(bar.position, bar.endPosition));
      };
    await tester.pumpAndSettle();
    final finder = find.byType(RangeSlider);
    final slider = tester.widget<RangeSlider>(finder);
    expect(slider.values, const RangeValues(2, 8));
    expect(slider.divisions, 10);
    slider.onChanged!(const RangeValues(3, 7));
    await tester.pumpAndSettle();
    expect(events, [const RangeValues(3, 7)]);
    expect(tester.widget<RangeSlider>(finder).values, events.single);
    bar.setProperty('rangeMode', false);
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(find.byType(Slider)).value, 3);
  });

  testWidgets('cada pega responde ao arrasto sem cruzar a outra', (tester) async {
    final bar = TTrackBar()
      ..rangeMode = true
      ..position = 0
      ..endPosition = 10;
    await tester.pumpWidget(page(bar));
    final rect = tester.getRect(find.byType(RangeSlider));
    await tester.dragFrom(rect.centerLeft + const Offset(24, 0), const Offset(90, 0));
    await tester.pumpAndSettle();
    expect(bar.position, greaterThan(0));
    expect(bar.endPosition, 10);
    final first = bar.position;
    await tester.dragFrom(rect.centerRight - const Offset(24, 0), const Offset(-90, 0));
    await tester.pumpAndSettle();
    expect(bar.position, first);
    expect(bar.endPosition, inExclusiveRange(first, 10));
  });

  testWidgets('limites invertidos e posições fora da escala não provocam exceções', (tester) async {
    final bar = TTrackBar()
      ..setProperty('rangeMode', true)
      ..position = 12
      ..setProperty('endPosition', -3);
    await tester.pumpWidget(page(bar));
    RangeSlider range() => tester.widget<RangeSlider>(find.byType(RangeSlider));
    expect(range().values, const RangeValues(0, 10));
    bar.min = 14;
    await tester.pumpAndSettle();
    expect(range().values, const RangeValues(14, 14));
    expect(range().onChanged, isNull);
    bar
      ..max = 2000
      ..enabled = false;
    await tester.pumpAndSettle();
    expect(range().divisions, isNull);
    expect(range().onChanged, isNull);
    expect(tester.takeException(), isNull);
  });

  test('o formulário antigo mantém os bytes e só o novo escreve o intervalo', () {
    final form = newFormModel('Form1');
    final bar = CompModel(type: 'TTrackBar', name: 'Bar1')
      ..parent = form
      ..props['Position'] = 1;
    form.children.add(bar);
    final bytes = encodeForm(form);
    final model = decodeForm(bytes);
    expect(encodeForm(model), bytes);
    final code = generateFormBase(model);
    expect(code, isNot(contains('..rangeMode')));
    expect(code, isNot(contains('..endPosition')));
    expect(metaOf('TTrackBar').prop('RangeMode')?.def, false);
    bar.props.addAll({'RangeMode': true, 'EndPosition': 7.5});
    final updated = generateFormBase(decodeForm(encodeForm(form)));
    expect(updated, contains('..rangeMode = true'));
    expect(updated, contains('..endPosition = 7.5'));
  });
}
