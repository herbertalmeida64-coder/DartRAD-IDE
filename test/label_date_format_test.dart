// A propriedade DateFormat do TLabel e do TDBText: vazia (a omissão) mostra o texto como sempre; com um
// padrão do formatDate ou um dos nomes dateLong, dateWithWeekday e dateShort, um texto que seja uma data
// (como 2026-12-10) sai formatado na língua da aplicação; o que não for uma data fica como está.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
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
  tearDown(() => Application.locale = null);

  group('TLabel', () {
    testWidgets('sem DateFormat mostra o texto como sempre', (tester) async {
      final f = TForm()..titleBar = false;
      f.add(TLabel()..caption = '2026-12-10');
      await _app(tester, f);
      expect(find.text('2026-12-10'), findsOneWidget);
    });

    testWidgets('com os nomes dos atalhos, em português', (tester) async {
      final f = TForm()..titleBar = false;
      f.add(TLabel()
        ..caption = '2026-12-09'
        ..dateFormat = 'dateLong');
      f.add(TLabel()
        ..caption = '2026-12-09'
        ..dateFormat = 'dateWithWeekday');
      f.add(TLabel()
        ..caption = '2026-12-09'
        ..dateFormat = 'dateShort');
      await _app(tester, f);
      expect(find.text('9 de dezembro de 2026'), findsOneWidget);
      expect(find.text('Quarta-feira, 9 de dezembro'), findsOneWidget);
      expect(find.text('9 DEZ'), findsOneWidget);
    });

    testWidgets('com um padrão, na língua da aplicação', (tester) async {
      Application.locale = const Locale('en');
      final f = TForm()..titleBar = false;
      f.add(TLabel()
        ..caption = '2026-12-09T10:30:00'
        ..dateFormat = 'EEEE, MMMM d HH:mm');
      await _app(tester, f);
      expect(find.text('Wednesday, December 9 10:30'), findsOneWidget);
    });

    testWidgets('um texto que não é uma data fica como está', (tester) async {
      final f = TForm()..titleBar = false;
      f.add(TLabel()
        ..caption = 'Sem data'
        ..dateFormat = 'dateLong');
      await _app(tester, f);
      expect(find.text('Sem data'), findsOneWidget);
    });

    testWidgets('o fuso escrito não muda o dia: mostra-se o que está escrito', (tester) async {
      final f = TForm()..titleBar = false;
      f.add(TLabel()
        ..caption = '2026-12-09T23:30:00-03:00'
        ..dateFormat = 'dateShort');
      f.add(TLabel()
        ..caption = '2026-12-09T01:00:00Z'
        ..dateFormat = 'dateShort');
      f.add(TLabel()
        ..caption = '2026-12-09 22:15'
        ..dateFormat = 'HH:mm');
      await _app(tester, f);
      expect(find.text('9 DEZ'), findsNWidgets(2));
      expect(find.text('22:15'), findsOneWidget);
    });

    testWidgets('datas impossíveis ficam como estão', (tester) async {
      final f = TForm()..titleBar = false;
      f.add(TLabel()
        ..caption = '2026-02-30'
        ..dateFormat = 'dateLong');
      f.add(TLabel()
        ..caption = '2026-13-01'
        ..dateFormat = 'dateLong');
      f.add(TLabel()
        ..caption = '2026-12-09T25:00:00'
        ..dateFormat = 'dateLong');
      await _app(tester, f);
      expect(find.text('2026-02-30'), findsOneWidget);
      expect(find.text('2026-13-01'), findsOneWidget);
      expect(find.text('2026-12-09T25:00:00'), findsOneWidget);
    });

    test('o texto do Caption não muda: só o que se mostra', () {
      final l = TLabel()
        ..caption = '2026-12-09'
        ..dateFormat = 'dateLong';
      expect(l.caption, '2026-12-09');
      expect(l.dateFormat, 'dateLong');
      expect(TLabel().dateFormat, '');
    });
  });

  group('TDBText', () {
    testWidgets('o campo de data do registo sai formatado', (tester) async {
      final t = TMemTable()
        ..name = 'MemTable1'
        ..jsonData = '[{"quando": "2026-11-08", "titulo": "Culto"}]';
      await t.open();
      final ds = TDataSource()..dataSet = t;
      final f = TForm()..titleBar = false;
      f.add(TDBText()
        ..dataSource = ds
        ..dataField = 'quando'
        ..dateFormat = 'dateLong');
      f.add(TDBText()
        ..dataSource = ds
        ..dataField = 'titulo'
        ..dateFormat = 'dateLong');
      await _app(tester, f);
      expect(find.text('8 de novembro de 2026'), findsOneWidget);
      expect(find.text('Culto'), findsOneWidget, reason: 'um campo que não é data fica como está');
    });

    testWidgets('um campo vazio ou em falta não rebenta', (tester) async {
      final t = TMemTable()
        ..name = 'MemTable1'
        ..jsonData = '[{"quando": null, "titulo": "Culto"}]';
      await t.open();
      final ds = TDataSource()..dataSet = t;
      final f = TForm()..titleBar = false;
      f.add(TDBText()
        ..dataSource = ds
        ..dataField = 'quando'
        ..dateFormat = 'dateLong');
      f.add(TDBText()
        ..dataSource = ds
        ..dataField = 'nao_existe'
        ..dateFormat = 'dateLong');
      f.add(TDBText()
        ..dataSource = ds
        ..dataField = 'titulo');
      await _app(tester, f);
      expect(tester.takeException(), isNull);
      expect(find.text('Culto'), findsOneWidget);
    });
  });

  group('o modelo e o código gerado', () {
    test('o DateFormat existe no TLabel e no TDBText, vazio por omissão', () {
      for (final type in ['TLabel', 'TDBText']) {
        final p = metaOf(type).prop('DateFormat');
        expect(p, isNotNull, reason: type);
        expect(p!.type, PType.string);
        expect(p.def, '');
      }
    });

    test('só vai para o código quando preenchido', () {
      CompModel form(Map<String, Object?> props) {
        final f = newFormModel('Form1');
        f.children.add(CompModel(type: 'TLabel', name: 'Label1', props: props));
        f.children.first.parent = f;
        return f;
      }

      expect(generateFormBase(form({})), isNot(contains('dateFormat')));
      expect(generateFormBase(form({'DateFormat': 'dateLong'})), contains("..dateFormat = 'dateLong'"));
      expect(generateFormBase(form({'DateFormat': "d 'de' MMMM"})), contains(r"..dateFormat = 'd \'de\' MMMM'"));
    });
  });
}
