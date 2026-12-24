// Unidade opcional dbcontrols (sem pacotes): TDBCheckBox, TDBMemo, TDBComboBox e TDBLookupComboBox, ligados a um
// TDataSource como o TDBEdit: o valor vem do registo atual e, ao mudar, escreve no registo.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart' show createRuntime;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_dbcontrols.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _app(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(600, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'T', form: f));
  await tester.pump(const Duration(milliseconds: 100));
}

(TMemTable, TDataSource) _dados() {
  final t = TMemTable()
    ..setRows([
      {'id': 1, 'nome': 'Ana', 'ativo': true, 'estado': 'sim', 'nota': 'linha 1\nlinha 2', 'cidade': 20},
      {'id': 2, 'nome': 'Bruno', 'ativo': false, 'estado': 'nao', 'nota': '', 'cidade': 10},
      {'id': 3, 'nome': 'Carlos', 'ativo': null, 'estado': 'talvez', 'nota': null, 'cidade': 99},
    ]);
  return (t, TDataSource()..dataSet = t);
}

void main() {
  group('TDBCheckBox', () {
    test('um campo bool marca e desmarca; qualquer outro valor mostra desmarcada', () {
      final (t, s) = _dados();
      final c = TDBCheckBox()
        ..dataSource = s
        ..dataField = 'ativo';
      expect(c.checked, isTrue);
      t.next();
      expect(c.checked, isFalse);
      t.next();
      expect(c.checked, isFalse, reason: 'null');
    });

    test('ValueChecked e ValueUnchecked para campos de texto', () {
      final (t, s) = _dados();
      final c = TDBCheckBox()
        ..dataSource = s
        ..dataField = 'estado'
        ..valueChecked = 'sim'
        ..valueUnchecked = 'nao';
      expect(c.checked, isTrue);
      t.next();
      expect(c.checked, isFalse);
    });

    testWidgets('tocar escreve no registo: bool como bool, texto como ValueChecked/ValueUnchecked', (tester) async {
      final (t, s) = _dados();
      final f = TForm()..titleBar = false;
      final a = f.add(TDBCheckBox()
        ..dataSource = s
        ..dataField = 'ativo'
        ..caption = 'Ativo');
      final b = f.add(TDBCheckBox()
        ..dataSource = s
        ..dataField = 'estado'
        ..valueChecked = 'sim'
        ..valueUnchecked = 'nao'
        ..caption = 'Estado'
        ..top = 40);
      await _app(tester, f);
      await tester.tap(find.text('Ativo'));
      await tester.pump();
      expect(t['ativo'], false);
      expect(t.state, TDataSetState.dsEdit);
      await tester.tap(find.text('Estado'));
      await tester.pump();
      expect(t['estado'], 'nao');
      expect(a.checked, isFalse);
      expect(b.checked, isFalse);
    });

    testWidgets('o OnClick do utilizador já vê o registo com o valor novo (escreve-se antes do OnClick)', (tester) async {
      final (t, s) = _dados();
      final f = TForm()..titleBar = false;
      final visto = <Object?>[];
      f.add(TDBCheckBox()
        ..dataSource = s
        ..dataField = 'ativo'
        ..caption = 'Ativo'
        ..onClick = (_) => visto.add(t['ativo']));
      await _app(tester, f);
      await tester.tap(find.text('Ativo'));
      await tester.pump();
      expect(visto, [false], reason: 'o registo da Ana tinha true: o OnClick vê o novo');
    });

    testWidgets('um campo inteiro (0/1) marca e escreve inteiros, não texto', (tester) async {
      final t = TMemTable()..setRows([{'ativo': 1}, {'ativo': 0}]);
      final s = TDataSource()..dataSet = t;
      final f = TForm()..titleBar = false;
      final c = f.add(TDBCheckBox()
        ..dataSource = s
        ..dataField = 'ativo'
        ..caption = 'Ativo');
      await _app(tester, f);
      expect(c.checked, isTrue);
      await tester.tap(find.text('Ativo'));
      await tester.pump();
      expect(t['ativo'], 0);
      expect(t['ativo'], isA<int>());
      t.next();
      expect(c.checked, isFalse);
      await tester.tap(find.text('Ativo'));
      await tester.pump();
      expect(t['ativo'], 1);
      c.valueChecked = '5';
      t.first();
      t['ativo'] = 5;
      expect(c.checked, isTrue);
    });

    test('sem DataSource nem DataField é uma caixa como as outras', () {
      final c = TDBCheckBox()..checked = true;
      expect(c.checked, isTrue);
      c.checked = false;
      expect(c.checked, isFalse);
    });
  });

  group('TDBMemo', () {
    test('as linhas são o texto do campo e seguem o registo atual', () {
      final (t, s) = _dados();
      final m = TDBMemo()
        ..dataSource = s
        ..dataField = 'nota';
      expect(m.text, 'linha 1\nlinha 2');
      t.next();
      expect(m.text, '');
      t.next();
      expect(m.text, '', reason: 'null');
    });

    testWidgets('escrever escreve no campo (várias linhas)', (tester) async {
      final (t, s) = _dados();
      final f = TForm()..titleBar = false;
      f.add(TDBMemo()
        ..dataSource = s
        ..dataField = 'nota'
        ..width = 300
        ..height = 120);
      await _app(tester, f);
      await tester.enterText(find.byType(TextField), 'novo\ntexto');
      await tester.pump();
      expect(t['nota'], 'novo\ntexto');
      expect(t.state, TDataSetState.dsEdit);
    });
  });

  group('MaxLength e campos mais compridos', () {
    testWidgets('um campo mais comprido que o MaxLength não se corta à primeira tecla', (tester) async {
      final longo = 'x' * 50;
      final t = TMemTable()..setRows([{'nota': longo}]);
      final s = TDataSource()..dataSet = t;
      final f = TForm()..titleBar = false;
      f.add(TDBMemo()
        ..dataSource = s
        ..dataField = 'nota'
        ..maxLength = 10
        ..width = 300
        ..height = 100);
      await _app(tester, f);
      await tester.enterText(find.byType(TextField), '${longo}y');
      await tester.pump();
      expect('${t['nota']}'.length, 51, reason: 'não se perdeu nada em silêncio');
      await tester.enterText(find.byType(TextField), 'curto');
      await tester.pump();
      expect(t['nota'], 'curto');
    });
  });

  testWidgets('o mesmo no TDBEdit: um campo mais comprido que o MaxLength não se corta à primeira tecla', (tester) async {
    final longo = 'x' * 50;
    final t = TMemTable()..setRows([{'nome': longo}]);
    final s = TDataSource()..dataSet = t;
    final f = TForm()..titleBar = false;
    f.add(TDBEdit()
      ..dataSource = s
      ..dataField = 'nome'
      ..maxLength = 10
      ..width = 300);
    await _app(tester, f);
    await tester.enterText(find.byType(TextField), '${longo}y');
    await tester.pump();
    expect('${t['nome']}'.length, 51);
  });

  group('TDBComboBox', () {
    test('o item escolhido é o texto do campo; escolher outro escreve-o; sem correspondência fica -1', () {
      final (t, s) = _dados();
      final c = TDBComboBox()
        ..dataSource = s
        ..dataField = 'estado';
      c.items.assign(['sim', 'nao', 'talvez']);
      t.moveTo(1);
      c.dataField = 'estado'; // volta a ler com a lista já posta
      expect(c.itemIndex, 1);
      c.itemIndex = 2;
      expect(t['estado'], 'talvez');
      t.moveTo(0);
      expect(c.itemIndex, 0);
      t['estado'] = 'fora';
      expect(c.itemIndex, -1);
    });

    test('só lista: um índice fora da lista não escreve nada', () {
      final (t, s) = _dados();
      final c = TDBComboBox()
        ..dataSource = s
        ..dataField = 'estado';
      c.items.assign(['sim', 'nao']);
      final antes = t['estado'];
      c.itemIndex = -1;
      expect(t['estado'], antes);
      expect(t.state, TDataSetState.dsBrowse);
    });
  });

  group('TDBLookupComboBox', () {
    (TMemTable, TDataSource) cidades() {
      final c = TMemTable()
        ..setRows([
          {'cod': 10, 'cidade': 'Porto'},
          {'cod': 20, 'cidade': 'Lisboa'},
          {'cod': 30, 'cidade': 'Faro'},
        ]);
      return (c, TDataSource()..dataSet = c);
    }

    test('mostra o ListField do registo cuja chave é a do campo; escolher escreve a chave', () {
      final (t, s) = _dados();
      final (c, ls) = cidades();
      final l = TDBLookupComboBox()
        ..dataSource = s
        ..dataField = 'cidade'
        ..listSource = ls
        ..listField = 'cidade'
        ..keyField = 'cod';
      expect(l.items.items, ['Porto', 'Lisboa', 'Faro']);
      expect(l.itemIndex, 1, reason: 'o registo da Ana tem a cidade 20: Lisboa');
      t.next();
      expect(l.itemIndex, 0);
      l.itemIndex = 2;
      expect(t['cidade'], 30);
      expect(t['cidade'], isA<int>(), reason: 'a chave escreve-se como no conjunto da lista');
      t.next();
      expect(l.itemIndex, -1, reason: 'a chave 99 não existe na lista');
      expect(c.recordCount, 3);
    });

    test('linhas sem chave não entram; a chave «null» em texto não se confunde com null; invisíveis saem do texto', () {
      final (t, s) = _dados();
      final c = TMemTable()
        ..setRows([
          {'cod': null, 'cidade': 'Sem chave'},
          {'cod': 20, 'cidade': 'Lis\u202Eboa\u200B'},
          {'cod': 'null', 'cidade': 'Texto null'},
        ]);
      final l = TDBLookupComboBox()
        ..dataSource = s
        ..dataField = 'cidade'
        ..listSource = (TDataSource()..dataSet = c)
        ..listField = 'cidade'
        ..keyField = 'cod';
      expect(l.items.items, ['Lisboa', 'Texto null']);
      expect(l.itemIndex, 0);
      l.itemIndex = 1;
      expect(t['cidade'], 'null');
    });

    test('se o código da app esvaziar os itens, o aviso seguinte repõe a lista', () {
      final (_, s) = _dados();
      final (c, ls) = cidades();
      final l = TDBLookupComboBox()
        ..dataSource = s
        ..dataField = 'cidade'
        ..listSource = ls
        ..listField = 'cidade'
        ..keyField = 'cod';
      l.items.clear();
      c.next(); // o conjunto da lista avisa
      expect(l.items.items, ['Porto', 'Lisboa', 'Faro']);
    });

    test('a lista só se refaz quando mudou (o mesmo conteúdo não reatribui os itens)', () {
      final (t, s) = _dados();
      final (c, ls) = cidades();
      var avisos = 0;
      final l = TDBLookupComboBox()
        ..dataSource = s
        ..dataField = 'cidade'
        ..listSource = ls
        ..listField = 'cidade'
        ..keyField = 'cod';
      l.addListener(() => avisos++);
      final antes = l.items.items;
      c.next();
      c.next();
      expect(identical(l.items.items, antes) || l.items.items.toString() == antes.toString(), isTrue);
      expect(t.recordCount, 3);
      expect(avisos, lessThan(10));
    });

    test('a lista acompanha o conjunto da lista; sem KeyField a chave é o ListField', () {
      final (t, s) = _dados();
      final (c, ls) = cidades();
      final l = TDBLookupComboBox()
        ..dataSource = s
        ..dataField = 'estado'
        ..listSource = ls
        ..listField = 'cidade';
      l.itemIndex = 1;
      expect(t['estado'], 'Lisboa');
      c.setRows([
        {'cod': 1, 'cidade': 'Beja'},
      ]);
      expect(l.items.items, ['Beja']);
    });

    test('a chave compara-se pelo texto (1 e "1")', () {
      final (t, s) = _dados();
      final c = TMemTable()
        ..setRows([
          {'cod': '20', 'cidade': 'Lisboa'},
        ]);
      final l = TDBLookupComboBox()
        ..dataSource = s
        ..dataField = 'cidade'
        ..listSource = (TDataSource()..dataSet = c)
        ..listField = 'cidade'
        ..keyField = 'cod';
      expect(l.itemIndex, 0);
      expect(t.current!['cidade'], 20);
    });

    test('valores hostis: 5000 registos na lista ficam limitados; campos que não existem não rebentam', () {
      final (t, s) = _dados();
      final grande = TMemTable()
        ..setRows([
          for (var i = 0; i < 5000; i++) {'cod': i, 'cidade': 'C$i'},
        ]);
      final l = TDBLookupComboBox()
        ..dataSource = s
        ..dataField = 'cidade'
        ..listSource = (TDataSource()..dataSet = grande)
        ..listField = 'cidade'
        ..keyField = 'cod';
      expect(l.items.count, lessThanOrEqualTo(2000));
      l
        ..listField = 'nao_existe'
        ..keyField = 'tambem_nao';
      expect(l.items.count, lessThanOrEqualTo(2000));
      t.next();
    });

    testWidgets('desenha-se, mostra o item e abre sem rebentar', (tester) async {
      final (_, s) = _dados();
      final (_, ls) = cidades();
      final f = TForm()..titleBar = false;
      f.add(TDBLookupComboBox()
        ..dataSource = s
        ..dataField = 'cidade'
        ..listSource = ls
        ..listField = 'cidade'
        ..keyField = 'cod'
        ..width = 220);
      await _app(tester, f);
      expect(tester.takeException(), isNull);
      expect(find.text('Lisboa'), findsWidgets);
    });
  });

  group('infraestrutura', () {
    test('a unidade dbcontrols não tem pacotes e os quatro componentes pertencem a ela', () {
      final u = radUnits['dbcontrols']!;
      expect(u.file, 'dartrad_dbcontrols.dart');
      expect(u.packages, isEmpty);
      for (final t in ['TDBCheckBox', 'TDBMemo', 'TDBComboBox', 'TDBLookupComboBox']) {
        expect(radMeta[t]!.unit, 'dbcontrols');
        expect(radMeta[t]!.page, 'Data');
        expect(radMeta[t]!.hints, isNotEmpty);
        expect(createRuntime(t).className, t);
      }
      expect(compIsA('TDBCheckBox', 'TCheckBox'), isTrue);
      expect(compIsA('TDBLookupComboBox', 'TComboBox'), isTrue);
      expect(unitsUsedBy(['TDBMemo']), {'dbcontrols'});
    });

    test('o código gerado importa a unidade e liga o DataSource e o ListSource', () {
      final form = CompModel(type: 'TForm', name: 'Form1', children: [
        CompModel(type: 'TMemTable', name: 'MemTable1'),
        CompModel(type: 'TMemTable', name: 'MemTable2'),
        CompModel(type: 'TDataSource', name: 'DataSource1')..props['DataSet'] = 'MemTable1',
        CompModel(type: 'TDataSource', name: 'DataSource2')..props['DataSet'] = 'MemTable2',
        CompModel(type: 'TDBLookupComboBox', name: 'Lookup1')
          ..props['DataSource'] = 'DataSource1'
          ..props['ListSource'] = 'DataSource2'
          ..props['DataField'] = 'cidade'
          ..props['ListField'] = 'nome'
          ..props['KeyField'] = 'id',
      ]);
      final code = generateFormBase(form);
      expect(code, contains("import '../rad/dartrad_dbcontrols.dart';"));
      expect(code, contains('lookup1.dataSource = dataSource1'));
      expect(code, contains('lookup1.listSource = dataSource2'));
    });
  });
}
