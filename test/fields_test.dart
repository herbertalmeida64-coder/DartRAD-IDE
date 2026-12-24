// Campos para formulários (admin): ErrorText/HelperText, TDateEdit, TTimeEdit e confirmDlg.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _app(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(500, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'T', form: f));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('ErrorText e HelperText por baixo do campo; num fluxo o campo cresce', (tester) async {
    final f = TForm()..titleBar = false;
    final col = f.add(TScrollBox()..align = TAlign.alClient);
    final title = col.add(TEdit()
      ..helperText = 'Até 80 caracteres'
      ..maxLength = 80);
    col.add(TLabel()..caption = 'Depois do campo');
    await _app(tester, f);
    expect(find.text('Até 80 caracteres'), findsOneWidget);
    final before = tester.getRect(find.text('Depois do campo')).top;

    title.errorText = 'O título é obrigatório.';
    await tester.pumpAndSettle();
    expect(find.text('O título é obrigatório.'), findsOneWidget);
    expect(find.text('Até 80 caracteres'), findsNothing, reason: 'o erro substitui a ajuda');
    expect(tester.getRect(find.text('Depois do campo')).top, greaterThanOrEqualTo(before));
    title.errorText = '';
    await tester.pumpAndSettle();
    expect(find.text('O título é obrigatório.'), findsNothing);
  });

  testWidgets('TDateEdit: mostra a data, escolhe no calendário, apaga', (tester) async {
    final f = TForm()..titleBar = false;
    final d = f.add(TDateEdit()
      ..dateText = '2026-12-04'
      ..width = 300
      ..height = 40);
    final changes = <DateTime?>[];
    d.onChange = (s) => changes.add((s as TDateEdit).date);
    await _app(tester, f);
    expect(find.text('12/04/2026'), findsOneWidget, reason: 'formato compacto da língua (inglês no teste), com o ano');

    await tester.tap(find.byType(InputDecorator));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(d.dateText, '2026-12-15');
    expect(changes.single, DateTime(2026, 12, 15));

    await tester.tap(find.byTooltip('Apagar'));
    await tester.pumpAndSettle();
    expect(d.date, isNull);
    expect(changes.last, isNull);
  });

  testWidgets('TTimeEdit: hora em texto e no relógio', (tester) async {
    final f = TForm()..titleBar = false;
    final t = f.add(TTimeEdit()
      ..timeText = '19:30'
      ..width = 200
      ..height = 40);
    await _app(tester, f);
    expect(t.time, const TimeOfDay(hour: 19, minute: 30));
    expect(find.text('7:30 PM'), findsOneWidget);
    await tester.tap(find.byType(InputDecorator));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(t.timeText, '19:30');
    t.timeText = '25:00';
    expect(t.time, isNull, reason: 'hora inválida');
  });

  testWidgets('confirmDlg com botão destrutivo', (tester) async {
    final f = TForm()..titleBar = false;
    bool? answer;
    f.add(TButton()
      ..caption = 'Apagar'
      ..width = 120
      ..onClick = (_) async => answer = await confirmDlg('Apagar o aviso?', 'Não dá para desfazer.', confirm: 'Apagar', destructive: true));
    await _app(tester, f);
    await tester.tap(find.text('Apagar'));
    await tester.pumpAndSettle();
    expect(find.text('Não dá para desfazer.'), findsOneWidget);
    final btn = tester.widget<FilledButton>(find.ancestor(of: find.text('Apagar').last, matching: find.byType(FilledButton)));
    expect(btn.style, isNotNull, reason: 'estilo de erro');
    await tester.tap(find.text('Apagar').last);
    await tester.pumpAndSettle();
    expect(answer, isTrue);
  });

  test('código gerado das datas e horas', () {
    final g = generateFormBase(CompModel.fromJson({
      'type': 'TForm',
      'name': 'Form1',
      'children': [
        {'type': 'TDateEdit', 'name': 'DatePublish', 'props': {'DateText': '2026-12-25', 'FirstDate': '2026-01-01'}},
        {'type': 'TTimeEdit', 'name': 'TimePublish', 'props': {'TimeText': '09:00'}},
        {'type': 'TEdit', 'name': 'EditTitle', 'props': {'HelperText': 'Obrigatório'}},
      ],
    }));
    expect(g, contains("..dateText = '2026-12-25'"));
    expect(g, contains("..firstDate = '2026-01-01'"));
    expect(g, contains("..timeText = '09:00'"));
    expect(g, contains("..helperText = 'Obrigatório'"));
  });
}
