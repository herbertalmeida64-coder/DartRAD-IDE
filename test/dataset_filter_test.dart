// TDataSet.filterText: os campos escolhidos contêm o texto, sem acentos nem maiúsculas; os registos de fora do
// filtro continuam no conjunto (gravar o FileName grava-os todos).
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter_test/flutter_test.dart';

TMemTable _tabela() => TMemTable()
  ..setRows([
    {'nome': 'Ana Sousa', 'cidade': 'Évora'},
    {'nome': 'Bruno Lima', 'cidade': 'Porto'},
    {'nome': 'ÂNGELA Costa', 'cidade': 'Lisboa'},
    {'nome': 'Carlos Évora', 'cidade': 'Faro'},
  ]);

void main() {
  test('sem filtro vê tudo; o filtro ignora maiúsculas e acentos e procura em todos os campos', () {
    final t = _tabela();
    expect(t.recordCount, 4);
    t.filterText = 'evora';
    expect(t.recordCount, 2, reason: 'Évora (cidade) e Carlos Évora (nome)');
    t.filterText = 'ANGELA';
    expect(t.recordCount, 1);
    expect(t.fieldText('nome'), 'ÂNGELA Costa');
    t.filterText = '';
    expect(t.recordCount, 4);
  });

  test('FilterFields restringe os campos', () {
    final t = _tabela()..filterFields = ['nome'];
    t.filterText = 'evora';
    expect(t.recordCount, 1);
    expect(t.fieldText('nome'), 'Carlos Évora');
    t.filterFields = ['cidade'];
    expect(t.recordCount, 1);
    expect(t.fieldText('cidade'), 'Évora');
  });

  test('um campo que não existe, ou um valor nulo ou numérico, não rebenta', () {
    final t = TMemTable()..setRows([{'a': null, 'n': 12}, {'a': 'x'}]);
    t.filterText = '12';
    expect(t.recordCount, 1);
    t.filterFields = ['nao_existe'];
    expect(t.recordCount, 0);
  });

  test('o registo atual fica, se continuar visível; senão vai ao primeiro', () {
    final t = _tabela();
    t.moveTo(3);
    t.filterText = 'carlos';
    expect(t.fieldText('nome'), 'Carlos Évora');
    t.filterText = 'ana';
    expect(t.index, 0);
    t.filterText = 'zzz';
    expect(t.recordCount, 0);
    expect(t.index, -1);
    expect(t.current, isNull);
  });

  test('mudar o filtro avisa quem ouve (os controlos ligados)', () {
    final t = _tabela();
    var avisos = 0;
    t.addListener(() => avisos++);
    t.filterText = 'ana';
    expect(avisos, greaterThan(0));
  });

  test('inserir, editar e apagar com o filtro ligado mexem no conjunto todo', () async {
    final t = _tabela()..filterText = 'ana';
    t.insert({'nome': 'Zé Fora', 'cidade': 'Beja'});
    await t.post();
    expect(t.recordCount, 1, reason: 'o novo não passa o filtro');
    t.filterText = '';
    expect(t.recordCount, 5);
    t.filterText = 'ana';
    t.edit();
    t['nome'] = 'Ana Sousa Silva';
    await t.post();
    t.filterText = '';
    expect(t.rows.map((r) => r['nome']), contains('Ana Sousa Silva'));
    expect(t.rows.map((r) => r['nome']), isNot(contains('Ana Sousa')));
    t.filterText = 'bruno';
    await t.delete();
    t.filterText = '';
    expect(t.recordCount, 4);
    expect(t.rows.map((r) => r['nome']), isNot(contains('Bruno Lima')));
  });

  test('mudar o filtro a meio de um Post ou de um Delete (a pesquisa corre durante o await) não mexe no registo errado', () async {
    final t = _Lenta()..setRows([
      {'nome': 'Ana'},
      {'nome': 'Bruno'},
      {'nome': 'Carlos'},
    ]);
    t.moveTo(2);
    t.edit();
    t['nome'] = 'Carlos Novo';
    t.durante = () => t.filterText = 'bruno';
    await t.post();
    t.durante = null;
    expect(t.rows.map((r) => r['nome']), ['Bruno'], reason: 'o filtro de agora');
    t.filterText = '';
    expect(t.rows.map((r) => r['nome']), ['Ana', 'Bruno', 'Carlos Novo']);

    t.moveTo(0);
    t.durante = () => t.filterText = 'bruno';
    await t.delete(); // apaga a Ana, que era o atual
    t.durante = null;
    t.filterText = '';
    expect(t.rows.map((r) => r['nome']), ['Bruno', 'Carlos Novo']);
  });

  test('mudar o filtro com um registo em edição NÃO deita fora a edição: grava-se no registo certo', () async {
    final t = _tabela();
    t.moveTo(1); // Bruno
    t.edit();
    t['nome'] = 'Bruno Mudado';
    t.filterText = 'carlos'; // o Bruno sai da vista
    expect(t.state, TDataSetState.dsEdit, reason: 'a edição continua');
    expect(t.fieldText('nome'), 'Bruno Mudado', reason: 'o registo em edição é o buffer');
    await t.post();
    expect(t.state, TDataSetState.dsBrowse);
    t.filterText = '';
    expect(t.rows.map((r) => r['nome']), ['Ana Sousa', 'Bruno Mudado', 'ÂNGELA Costa', 'Carlos Évora']);
  });

  test('editar, pesquisar de modo a tirar o registo da vista e apagar: apaga o registo EDITADO, não outro', () async {
    final apagados = <String>[];
    final t = _Registo(apagados)..setRows([
      {'nome': 'Ana'},
      {'nome': 'Bruno'},
      {'nome': 'Carlos'},
    ]);
    t.moveTo(1); // Bruno
    t.edit();
    t['nome'] = 'Bruno Mudado';
    t.filterText = 'carlos'; // o Bruno sai da vista; o registo atual da vista passa a ser o Carlos
    expect(t.rows.map((r) => r['nome']), ['Carlos']);
    final antes = t.index;
    await t.delete();
    expect(apagados, ['Bruno'], reason: 'o alvo é o registo que se editava');
    expect(t.index, antes.clamp(-1, 0), reason: 'a vista não mexe: o Carlos continua o atual');
    t.filterText = '';
    expect(t.rows.map((r) => r['nome']), ['Ana', 'Carlos']);
    expect(t.state, TDataSetState.dsBrowse);
  });

  test('apagar com uma edição em curso e o registo ainda na vista apaga esse registo e sai da edição', () async {
    final apagados = <String>[];
    final t = _Registo(apagados)..setRows([
      {'nome': 'Ana'},
      {'nome': 'Bruno'},
    ]);
    t.moveTo(1);
    t.edit();
    t['nome'] = 'Mudado';
    await t.delete();
    expect(apagados, ['Bruno']);
    expect(t.rows.map((r) => r['nome']), ['Ana']);
    expect(t.state, TDataSetState.dsBrowse);
  });

  test('Post e Delete (ou dois Post) ao mesmo tempo: o segundo espera pela rede e não faz nada (sem fantasmas nem duplicados)', () async {
    final apagados = <String>[];
    final t = _Registo(apagados)..setRows([
      {'nome': 'Ana'},
      {'nome': 'Daniel'},
    ]);
    t.moveTo(1);
    t.edit();
    t['nome'] = 'Daniel X';
    final post = t.post();
    await t.delete(); // durante o pedido do Post: recusa-se
    await post;
    expect(apagados, isEmpty, reason: 'o Delete concorrente não correu');
    expect(t.rows.map((r) => r['nome']), ['Ana', 'Daniel X']);

    t.insert({'nome': 'Novo'});
    final a = t.post();
    final b = t.post(); // o duplo toque em Gravar
    await Future.wait([a, b]);
    expect(t.rows.where((r) => r['nome'] == 'Novo'), hasLength(1));
  });

  test('uma inserção em curso também resiste a mudar o filtro', () async {
    final t = _tabela();
    t.insert({'nome': 'Novo', 'cidade': 'Beja'});
    t.filterText = 'carlos';
    expect(t.state, TDataSetState.dsInsert);
    await t.post();
    t.filterText = '';
    expect(t.rows.map((r) => r['nome']), contains('Novo'));
  });

  test('cancelar depois de mudar o filtro volta ao registo da vista', () {
    final t = _tabela();
    t.moveTo(3);
    t.edit();
    t['nome'] = 'Mudado';
    t.filterText = 'carlos';
    t.cancel();
    expect(t.fieldText('nome'), 'Carlos Évora');
  });

  test('setFilter muda o texto e os campos de uma vez (um só aviso)', () {
    final t = _tabela();
    var scrolls = 0;
    t.onAfterScroll = (_) => scrolls++;
    t.setFilter('evora', fields: ['nome']);
    expect(t.recordCount, 1);
    expect(scrolls, 1);
    t.setFilter('evora', fields: ['nome']);
    expect(scrolls, 1, reason: 'sem mudança não avisa');
  });

  test('close esquece também os registos de fora do filtro', () {
    final t = _tabela()..filterText = 'ana';
    t.close();
    t.filterText = '';
    expect(t.recordCount, 0);
  });

  test('saveToFile grava todos os registos, mesmo com o filtro ligado', () async {
    final dir = Directory.systemTemp.createTempSync('filtro_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final t = _tabela()
      ..fileName = '${dir.path}${Platform.pathSeparator}t.json'
      ..filterText = 'ana';
    await t.saveToFile();
    final lidos = jsonDecode(File(t.fileName).readAsStringSync()) as List;
    expect(lidos, hasLength(4));
  });
}

/// Um conjunto em que o Post e o Delete esperam (como numa rede): [durante] corre nesse intervalo.
class _Lenta extends TMemTable {
  void Function()? durante;

  @override
  Future<TRecord?> doUpdate(TRecord before, TRecord after) async {
    await Future<void>.delayed(Duration.zero);
    durante?.call();
    return after;
  }

  @override
  Future<void> doDelete(TRecord row) async {
    await Future<void>.delayed(Duration.zero);
    durante?.call();
  }
}

/// Um conjunto que diz que registos o Delete apagou (como o servidor ou o ficheiro).
class _Registo extends TMemTable {
  _Registo(this.apagados);
  final List<String> apagados;

  @override
  Future<void> doDelete(TRecord row) async {
    apagados.add('${row['nome']}');
  }
}
