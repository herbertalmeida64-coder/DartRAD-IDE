// O TEditableRows (m4-importador-1-1-43): linhas editáveis ligadas a um conjunto de dados, com validação e
// gravação por linha.
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_dbcontrols.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<(TMemTable, TEditableRows)> _tabela() async {
  final t = TMemTable()..jsonData = '[{"nome": "Ana", "idade": 30, "ativo": true}, {"nome": "Rui", "idade": 41, "ativo": false}]';
  await t.open();
  final e = TEditableRows()..dataSource = (TDataSource()..dataSet = t);
  return (t, e);
}

Future<void> _show(WidgetTester tester, TEditableRows e) async {
  tester.view.physicalSize = const Size(500, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 500
    ..height = 400;
  f.add(e..setBounds(10, 10, 460, 300));
  await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

void main() {
  group('as colunas', () {
    test('campo ou campo=Título; as linhas vazias saltam-se; vazio = todos os campos', () async {
      final (_, e) = await _tabela();
      expect(e.columnList.map((c) => c.$1), ['nome', 'idade', 'ativo'], reason: 'sem colunas, os campos do conjunto');
      e.columns.assign(['nome=Nome da pessoa', '', '  idade  ', '=sem campo']);
      expect(e.columnList, [('nome', 'Nome da pessoa'), ('idade', 'idade')]);
    });
  });

  group('gravar uma linha', () {
    test('muda o registo mantendo o tipo, e corre o OnValidateRow e o OnCommit', () async {
      final (t, e) = await _tabela();
      final visto = <String>[];
      e.onValidateRow = (_) => visto.add('${e.rowIndex}:${e.rowValues['nome']}:${e.rowValues['idade']}');
      var gravadas = 0;
      e.onCommit = (_) => gravadas++;
      expect(await e.commitRow(1, {'nome': 'Rui Silva', 'idade': '42', 'ativo': 'true'}), isTrue);
      expect(visto, ['1:Rui Silva:42']);
      expect(gravadas, 1);
      final r = t.rows[1];
      expect(r['nome'], 'Rui Silva');
      expect(r['idade'], 42, reason: 'o número continua número');
      expect(r['ativo'], true, reason: 'o booleano continua booleano');
      expect(t.rows[0]['nome'], 'Ana', reason: 'a outra linha não mudou');
    });

    test('uma razão em rowError recusa a linha: nada se grava', () async {
      final (t, e) = await _tabela();
      e.onValidateRow = (_) {
        if ((e.rowValues['nome'] ?? '').trim().isEmpty) e.rowError = 'O nome é obrigatório';
      };
      var gravadas = 0;
      e.onCommit = (_) => gravadas++;
      expect(await e.commitRow(0, {'nome': '  ', 'idade': '30', 'ativo': 'true'}), isFalse);
      expect(gravadas, 0);
      expect(t.rows[0]['nome'], 'Ana');
      expect(t.state, TDataSetState.dsBrowse);
    });

    test('só os campos que mudaram entram: um NULL, um número e um objeto não se tocam', () async {
      final t = TMemTable()..jsonData = '[{"nome": "Ana", "nota": null, "idade": 30, "extra": {"a": 1}, "tags": [1, 2]}]';
      await t.open();
      final e = TEditableRows()..dataSource = (TDataSource()..dataSet = t);
      final vistos = <Map<String, String>>[];
      e.onValidateRow = (_) => vistos.add(Map.of(e.rowValues));
      // O que a interface manda: todas as células, com o texto de cada uma.
      expect(await e.commitRow(0, {'nome': 'Ana Maria', 'nota': '', 'idade': '30', 'extra': '{a: 1}', 'tags': '[1, 2]'}), isTrue);
      expect(vistos, [
        {'nome': 'Ana Maria'},
      ]);
      final r = t.rows[0];
      expect(r['nome'], 'Ana Maria');
      expect(r['nota'], isNull, reason: 'o NULL não passa a texto vazio');
      expect(r['idade'], 30);
      expect(r['extra'], {'a': 1}, reason: 'o objeto não vira texto');
      expect(r['tags'], [1, 2]);
    });

    test('sem nada a mudar não grava, não valida e devolve true', () async {
      final (t, e) = await _tabela();
      var corridas = 0;
      e.onValidateRow = (_) => corridas++;
      e.onCommit = (_) => corridas++;
      expect(await e.commitRow(0, {'nome': 'Ana', 'idade': '30', 'ativo': 'true'}), isTrue);
      expect(corridas, 0);
      expect(t.rows[0]['nome'], 'Ana');
    });

    test('ReadOnly, linha que não existe e sem DataSource não gravam', () async {
      final (t, e) = await _tabela();
      e.readOnly = true;
      expect(await e.commitRow(0, {'nome': 'X'}), isFalse);
      e.readOnly = false;
      expect(await e.commitRow(9, {'nome': 'X'}), isFalse);
      expect(await e.commitRow(-1, {'nome': 'X'}), isFalse);
      expect(await TEditableRows().commitRow(0, {'nome': 'X'}), isFalse);
      expect(t.rows[0]['nome'], 'Ana');
    });
  });

  group('o componente', () {
    testWidgets('uma caixa por célula; ✓ e ✗ só aparecem quando a linha muda', (tester) async {
      final (_, e) = await _tabela();
      e.columns.assign(['nome', 'idade']);
      await _show(tester, e);
      expect(find.byType(TextField), findsNWidgets(4));
      expect(find.byTooltip('Gravar a linha'), findsNothing);
      await tester.enterText(find.widgetWithText(TextField, 'Ana'), 'Ana Maria');
      await tester.pump();
      expect(find.byTooltip('Gravar a linha'), findsOneWidget);
      expect(find.byTooltip('Desfazer a linha'), findsOneWidget);
    });

    testWidgets('✓ grava a linha no conjunto de dados', (tester) async {
      final (t, e) = await _tabela();
      e.columns.assign(['nome', 'idade']);
      await _show(tester, e);
      await tester.enterText(find.widgetWithText(TextField, 'Ana'), 'Ana Maria');
      await tester.pump();
      await tester.tap(find.byTooltip('Gravar a linha'));
      await tester.pumpAndSettle();
      expect(t.rows[0]['nome'], 'Ana Maria');
      expect(find.byTooltip('Gravar a linha'), findsNothing);
    });

    testWidgets('mudar só o nome não mexe nas outras células (NULL e objeto)', (tester) async {
      final t = TMemTable()..jsonData = '[{"nome": "Ana", "nota": null, "extra": {"a": 1}}]';
      await t.open();
      final e = TEditableRows()..dataSource = (TDataSource()..dataSet = t);
      await _show(tester, e);
      await tester.enterText(find.widgetWithText(TextField, 'Ana'), 'Ana Maria');
      await tester.pump();
      await tester.tap(find.byTooltip('Gravar a linha'));
      await tester.pumpAndSettle();
      expect(t.rows[0]['nome'], 'Ana Maria');
      expect(t.rows[0]['nota'], isNull);
      expect(t.rows[0]['extra'], {'a': 1});
    });

    testWidgets('✗ desfaz o que se escreveu', (tester) async {
      final (t, e) = await _tabela();
      e.columns.assign(['nome']);
      await _show(tester, e);
      await tester.enterText(find.widgetWithText(TextField, 'Ana'), 'Outro');
      await tester.pump();
      await tester.tap(find.byTooltip('Desfazer a linha'));
      await tester.pump();
      expect(find.widgetWithText(TextField, 'Ana'), findsOneWidget);
      expect(t.rows[0]['nome'], 'Ana');
    });

    testWidgets('uma linha recusada mostra a razão por baixo e não grava', (tester) async {
      final (t, e) = await _tabela();
      e.columns.assign(['nome']);
      e.onValidateRow = (_) => e.rowError = 'Não serve';
      await _show(tester, e);
      await tester.enterText(find.widgetWithText(TextField, 'Ana'), 'Nova');
      await tester.pump();
      await tester.tap(find.byTooltip('Gravar a linha'));
      await tester.pumpAndSettle();
      expect(find.text('Não serve'), findsOneWidget);
      expect(t.rows[0]['nome'], 'Ana');
    });

    testWidgets('ReadOnly mostra as linhas sem botões', (tester) async {
      final (_, e) = await _tabela();
      e
        ..columns.assign(['nome'])
        ..readOnly = true;
      await _show(tester, e);
      await tester.enterText(find.widgetWithText(TextField, 'Ana'), 'X');
      await tester.pump();
      expect(find.byTooltip('Gravar a linha'), findsNothing);
    });

    testWidgets('sem DataSource mostra o aviso e não rebenta', (tester) async {
      await _show(tester, TEditableRows());
      expect(find.textContaining('DataSource'), findsOneWidget);
    });
  });

  test('o inspetor tem o componente, as propriedades e a ajuda em pt e en', () {
    final m = radMeta['TEditableRows']!;
    expect(m.unit, 'dbcontrols');
    expect(m.props.map((p) => p.key), containsAll(['DataSource', 'Columns', 'ReadOnly']));
    expect(m.events, ['OnValidateRow', 'OnCommit']);
    for (final lang in ['pt', 'en']) {
      for (final p in m.props.where((p) => !p.designOnly)) {
        expect(propHelp('TEditableRows', p.key, lang: lang), isNotNull, reason: '${p.key} $lang');
      }
      for (final e in m.events) {
        expect(eventHelp('TEditableRows', e, lang: lang), isNotNull, reason: '$e $lang');
      }
    }
  });
}
