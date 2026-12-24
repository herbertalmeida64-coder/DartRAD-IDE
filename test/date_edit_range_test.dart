// Fila 1.3, item 11/21, intervalo opcional no TDateEdit.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _DateField extends TDateEdit {
  String get endText => getProp('endDateText', '');
}

Future<_DateField> _mount(WidgetTester tester, {bool readOnly = false}) async {
  tester.view.physicalSize = const Size(500, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()..titleBar = false;
  final d = f.add(_DateField()
    ..width = 360
    ..height = 48
    ..dateText = '2026-12-04'
    ..firstDate = '2026-12-01'
    ..lastDate = '2026-12-31'
    ..readOnly = readOnly
    ..setProperty('range', true)
    ..setProperty('endDateText', '2026-12-10'));
  await tester.pumpWidget(RadApp(title: 'T', form: f));
  await tester.pumpAndSettle();
  return d;
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.byType(InputDecorator));
  await tester.pumpAndSettle();
}

void main() {
  test('o intervalo é opcional no inspetor, na gravação e no código', () {
    final meta = metaOf('TDateEdit');
    expect(meta.prop('Range')?.def, false);
    expect(meta.prop('EndDateText')?.def, '');
    for (final lang in ['pt', 'en']) {
      for (final key in ['Range', 'EndDateText']) {
        expect(propHelp('TDateEdit', key, lang: lang), isNotEmpty);
      }
    }
    final f = newFormModel('Form1');
    final c = CompModel(type: 'TDateEdit', name: 'DateEdit1')..parent = f;
    f.children.add(c);
    c.props['DateText'] = '2026-12-04';
    final old = encodeForm(f);
    expect(encodeForm(decodeForm(old)), old);
    expect(generateFormBase(f), isNot(contains('..range')));
    expect(generateFormBase(f), isNot(contains('..endDateText')));
    c.props.addAll({'Range': true, 'EndDateText': '2026-12-10'});
    final saved = encodeForm(f);
    final read = decodeForm(saved);
    expect(encodeForm(read), saved);
    expect(generateFormBase(read), contains('..range = true'));
    expect(generateFormBase(read), contains("..endDateText = '2026-12-10'"));
  });

  testWidgets('calendário de intervalo, confirmação única e limpeza das duas datas', (tester) async {
    final d = await _mount(tester);
    final changes = <(String, Object?)>[];
    d.onChange = (_) => changes.add((d.dateText, d.endText));
    expect(find.text('12/04/2026 – 12/10/2026'), findsOneWidget);
    await _open(tester);
    final dialog = tester.widget<DateRangePickerDialog>(find.byType(DateRangePickerDialog));
    expect(dialog.firstDate, DateTime(2026, 12));
    expect(dialog.lastDate, DateTime(2026, 12, 31));
    expect(dialog.initialDateRange?.start, DateTime(2026, 12, 4));
    expect(dialog.initialDateRange?.end, DateTime(2026, 12, 10));
    for (final day in ['12', '15']) {
      await tester.tap(find.text(day));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.textContaining(RegExp('^save\$', caseSensitive: false)));
    await tester.pumpAndSettle();
    expect(changes.single, ('2026-12-12', '2026-12-15'));
    await tester.tap(find.byTooltip('Apagar'));
    await tester.pumpAndSettle();
    expect(changes, [('2026-12-12', '2026-12-15'), ('', '')]);
  });

  testWidgets('cancelar conserva os valores mesmo com o fim antes do início', (tester) async {
    final d = await _mount(tester);
    d.setProperty('endDateText', '2026-11-30');
    var count = 0;
    d.onChange = (_) => count++;
    await tester.pumpAndSettle();
    await _open(tester);
    expect(find.byType(DateRangePickerDialog), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(count, 0);
    expect(d.dateText, '2026-12-04');
    expect(d.endText, '2026-11-30');
  });

  testWidgets('só de leitura mostra o intervalo mas não permite editar nem apagar', (tester) async {
    await _mount(tester, readOnly: true);
    expect(find.text('12/04/2026 – 12/10/2026'), findsOneWidget);
    await _open(tester);
    expect(find.byType(DateRangePickerDialog), findsNothing);
    expect(find.byTooltip('Apagar'), findsNothing);
  });
}
