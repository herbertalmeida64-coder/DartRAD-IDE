// TDBGrid (m4-importador-1-1-2, peça 4): uma grelha com as linhas vindas dos dados (DataSource), as
// colunas no Columns ("campo=Título" ou "campo=Título=largura") e a cor ou o ícone de cada célula
// pelo cellStyle, posto em código.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<(TMemTable, TDBGrid)> _grid({List<String> columns = const ['nome=Nome', 'cidade=Cidade']}) async {
  final t = TMemTable()
    ..jsonData = '[{"nome": "Ana", "cidade": "Lisboa", "ativo": true},'
        ' {"nome": "Rui", "cidade": "Porto", "ativo": false},'
        ' {"nome": "Eva", "cidade": "Faro", "ativo": true}]';
  await t.open();
  final ds = TDataSource()..dataSet = t;
  final g = TDBGrid()
    ..dataSource = ds
    ..setBounds(0, 0, 400, 300);
  g.columns.assign(columns);
  return (t, g);
}

Future<void> _show(WidgetTester tester, TDBGrid g) async {
  tester.view.physicalSize = const Size(600, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..width = 600
    ..height = 400
    ..titleBar = false;
  f.add(g);
  await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

/// A cor de fundo da célula onde está [text].
Color? _cellColor(WidgetTester tester, String text) {
  final box = tester.widget<Container>(find.ancestor(of: find.text(text), matching: find.byType(Container)).first);
  return (box.decoration as BoxDecoration?)?.color;
}

void main() {
  testWidgets('uma linha por registo, com as colunas do Columns e os títulos no cabeçalho', (tester) async {
    final (_, g) = await _grid();
    await _show(tester, g);
    for (final s in ['Nome', 'Cidade', 'Ana', 'Lisboa', 'Rui', 'Porto', 'Eva', 'Faro']) {
      expect(find.text(s), findsOneWidget, reason: s);
    }
    expect(find.text('true'), findsNothing, reason: 'o campo ativo não está nas colunas');
    expect(tester.getTopLeft(find.text('Rui')).dy, greaterThan(tester.getTopLeft(find.text('Ana')).dy));
  });

  testWidgets('sem Columns, uma coluna por campo, com o nome do campo no cabeçalho', (tester) async {
    final (_, g) = await _grid(columns: const []);
    await _show(tester, g);
    for (final s in ['nome', 'cidade', 'ativo', 'Ana', 'true', 'false']) {
      expect(find.text(s), findsWidgets, reason: s);
    }
  });

  testWidgets('os dados que mudam aparecem logo (inserir e gravar)', (tester) async {
    final (t, g) = await _grid();
    await _show(tester, g);
    t.insert({'nome': 'Teresa', 'cidade': 'Braga'});
    await t.post();
    await tester.pumpAndSettle();
    expect(find.text('Teresa'), findsOneWidget);
    expect(find.text('Braga'), findsOneWidget);
  });

  testWidgets('tocar numa célula muda o registo atual e corre o OnCellClick com o campo', (tester) async {
    final (t, g) = await _grid();
    final cliques = <String>[];
    g.onCellClick = (_) => cliques.add('${t.recNo} ${g.selectedField}');
    await _show(tester, g);
    await tester.tap(find.text('Porto'));
    await tester.pumpAndSettle();
    expect(t.recNo, 2);
    expect(cliques, ['2 cidade']);
    expect(_cellColor(tester, 'Rui'), isNot(_cellColor(tester, 'Ana')), reason: 'a linha atual fica realçada');
  });

  testWidgets('o cellStyle dá a cor, a cor do texto e o ícone de cada célula', (tester) async {
    final (_, g) = await _grid(columns: const ['nome=Nome', 'cidade=Cidade', 'ativo=Ativo']);
    g.cellStyle = (field, r) => switch (field) {
          'ativo' => TCellStyle(icon: r['ativo'] == true ? Icons.check : Icons.close),
          'cidade' when r['cidade'] == 'Porto' => const TCellStyle(color: Color(0xFFFFE0E0), fontColor: Color(0xFFB00020)),
          _ => null,
        };
    await _show(tester, g);
    expect(find.byIcon(Icons.check), findsNWidgets(2));
    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(find.text('true'), findsNothing, reason: 'com ícone, o texto não aparece');
    expect(_cellColor(tester, 'Porto'), const Color(0xFFFFE0E0));
    expect(tester.widget<Text>(find.text('Porto')).style?.color, const Color(0xFFB00020));
    expect(_cellColor(tester, 'Lisboa'), isNot(const Color(0xFFFFE0E0)));
  });

  testWidgets('a largura de cada coluna: a do Columns ou o DefaultColWidth; sem cabeçalho com ShowHeader', (tester) async {
    final (_, g) = await _grid(columns: const ['nome=Nome=150', 'cidade=Cidade']);
    g.defaultColWidth = 90;
    g.showHeader = false;
    await _show(tester, g);
    expect(find.text('Nome'), findsNothing);
    final ana = find.ancestor(of: find.text('Ana'), matching: find.byType(Container)).first;
    final lisboa = find.ancestor(of: find.text('Lisboa'), matching: find.byType(Container)).first;
    expect(tester.getSize(ana).width, 150);
    expect(tester.getSize(lisboa).width, 90);
  });

  testWidgets('larguras inválidas no Columns, DefaultColWidth e RowHeight não rebentam: valem as de omissão', (
    tester,
  ) async {
    final (_, g) = await _grid(columns: const ['nome=Nome=-5', 'cidade=Cidade=0', 'ativo=Ativo=NaN']);
    g.defaultColWidth = -1;
    g.rowHeight = 0;
    await _show(tester, g);
    expect(tester.takeException(), isNull);
    final ana = find.ancestor(of: find.text('Ana'), matching: find.byType(Container)).first;
    expect(tester.getSize(ana), const Size(100, 32));
  });

  test('o Columns: espaços, título vazio, "=" no título, largura só se for número, linha sem campo', () {
    final g = TDBGrid();
    g.columns.assign([' nome = Nome ', 'cidade=', 'conta=A=B', 'valor=Valor (€)=80', '=Fantasma', '', 'id']);
    expect(g.gridColumns, [
      (field: 'nome', title: 'Nome', width: 100.0),
      (field: 'cidade', title: 'cidade', width: 100.0),
      (field: 'conta', title: 'A=B', width: 100.0),
      (field: 'valor', title: 'Valor (€)', width: 80.0),
      (field: 'id', title: 'id', width: 100.0),
    ]);
  });

  testWidgets('na linha atual, uma célula com cor própria fica com o texto normal; o leitor de ecrã lê o estilo', (
    tester,
  ) async {
    final (_, g) = await _grid(columns: const ['nome=Nome', 'ativo=Ativo']);
    g.cellStyle = (field, r) => switch (field) {
          'nome' => const TCellStyle(color: Color(0xFFFFF59D)),
          'ativo' => TCellStyle(icon: Icons.check, semanticLabel: r['ativo'] == true ? 'sim' : 'não'),
          _ => null,
        };
    final handle = tester.ensureSemantics();
    await _show(tester, g);
    expect(tester.widget<Text>(find.text('Ana')).style?.color, g.fontColor, reason: 'Ana é a linha atual');
    expect(find.bySemanticsLabel('Ativo: sim'), findsNWidgets(2));
    expect(find.bySemanticsLabel('Ativo: não'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('sem DataSource fica vazia, sem erro', (tester) async {
    final g = TDBGrid()..setBounds(0, 0, 300, 200);
    g.columns.assign(['nome=Nome']);
    await _show(tester, g);
    expect(find.text('Nome'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('metadados, ajuda, designer e código gerado', () {
    final m = radMeta['TDBGrid']!;
    expect(m.page, 'Data');
    expect(m.prop('DataSource')?.enumType, 'TDataSource');
    expect(m.events, contains('OnCellClick'));
    for (final prop in ['Columns', 'DefaultColWidth', 'RowHeight', 'ShowHeader']) {
      expect(m.prop(prop), isNotNull, reason: prop);
      expect(propHelp('TDBGrid', prop, lang: 'pt'), isNotEmpty, reason: '$prop pt');
      expect(propHelp('TDBGrid', prop, lang: 'en'), isNotEmpty, reason: '$prop en');
    }
    expect(createRuntime('TDBGrid'), isA<TDBGrid>());
    expect(radIcons['TDBGrid'], isNotNull);
    final form = newFormModel('Form1');
    final g = CompModel(type: 'TDBGrid', name: 'DbGrid1', props: {
      'Columns': ['nome=Nome', 'cidade=Cidade=120'],
    });
    form.children.add(g);
    g.parent = form;
    expect(generateFormBase(form), contains("..columns.assign(['nome=Nome', 'cidade=Cidade=120'])"));
  });
}
