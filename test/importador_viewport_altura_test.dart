// m4-importador-1-3-38 (os convertidos que não abrem, da medição oficial de 5c38a9bd): no
// two_dimensional_scrollables, o FormMergedTableExample (table_view/merged_table.dart) não abria: «Vertical viewport
// was given unbounded height». O build é Scaffold(body: Padding(child: TableView.builder(…))): o Padding passa a um
// painel que enche a página, e o TableView fica num host com AutoSize, sem altura dada. Um viewport (TableView,
// TreeView, GridView) num host em último de uma coluna que enche tem de encher a altura que sobra, como o TScrollBox
// e as listas já enchiam (_fillStates).
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

Iterable<CompModel> _todos(CompModel c) sync* {
  yield c;
  for (final k in c.children) {
    yield* _todos(k);
  }
}

String _arvore(CompModel c) => _todos(c).map((k) => '${k.type} ${k.name} ${k.props}').join('\n');

CompModel _host(ImportedScreen ecra, String widget) {
  final hosts = _todos(ecra.form).where((c) => c.type == 'TWidgetHost' && c.name == 'Host$widget').toList();
  expect(hosts, hasLength(1), reason: _arvore(ecra.form));
  return hosts.single;
}

ImportedScreen _ecra(String corpo) => importFlutterSource('''
import 'package:flutter/material.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(body: $corpo);
}
''').screens.single;

void _enche(CompModel host, ImportedScreen ecra) {
  expect(host.props['Align'], 'alClient', reason: _arvore(ecra.form));
  expect(host.props['AutoSize'], isFalse, reason: _arvore(ecra.form));
}

void main() {
  test('merged_table (two_dimensional_scrollables): o host do TableView enche a altura da página', () {
    final fonte = File('test/fixtures/two_dimensional_scrollables/merged_table.dart.txt').readAsStringSync();
    final ecra = importFlutterSource(fonte).screens.singleWhere((s) => s.className == 'MergedTableExample');
    _enche(_host(ecra, 'TableView'), ecra);
  });

  test('um TreeView num Padding da página enche a altura', () {
    final ecra = _ecra(
      'Padding(padding: const EdgeInsets.all(8), child: TreeView<String>(tree: const <TreeViewNode<String>>[]))',
    );
    _enche(_host(ecra, 'TreeView'), ecra);
  });

  test('um GridView num Padding da página enche a altura (como o GridView que é a página toda)', () {
    final ecra = _ecra(
      'Padding(padding: const EdgeInsets.all(8), child: GridView.count(crossAxisCount: 2, children: const [Text("a")]))',
    );
    _enche(_host(ecra, 'GridView'), ecra);
  });

  test('um host que não rola (um widget sem regra) num Padding fica com a altura do conteúdo', () {
    final ecra = _ecra('Padding(padding: const EdgeInsets.all(8), child: Placeholder(color: Colors.red))');
    final host = _host(ecra, 'Placeholder');
    expect(host.props['AutoSize'], isTrue, reason: _arvore(ecra.form));
    expect(host.props['Align'], isNull, reason: _arvore(ecra.form));
  });

  // vertical_divider.1 do material_ui (FormDividerExample4): «Test failed» na medição oficial. O build é Center(child:
  // Padding(child: Row(children: [Expanded(child: Card(child: SizedBox.expand())), VerticalDivider(), …]))): no Flutter a
  // Row tem a altura toda do Center e os cartões enchem-na. O SizedBox.expand() passava a um espaçador de 8×8 e a linha,
  // que estica os filhos, ficava sem altura dentro da coluna centrada.
  test('vertical_divider.1 (material_ui): a linha com SizedBox.expand enche a altura do Center', () {
    final fonte = File('test/fixtures/material_ui/vertical_divider.1.dart.txt').readAsStringSync();
    final ecra = importFlutterSource(fonte).screens.singleWhere((s) => s.className == 'DividerExample');
    final linha = _todos(ecra.form).singleWhere((c) => c.type == 'TFlowPanel' && c.props['Direction'] == 'fdRow' && c.name.startsWith('Row'));
    expect(linha.props['Align'], 'alClient', reason: _arvore(ecra.form));
    // (o SizedBox.expand() enche o cartão: sem as medidas de 8 do espaçador)
    final espacadores = _todos(ecra.form).where((c) => c.name.startsWith('Spacer')).toList();
    expect(espacadores, hasLength(2), reason: _arvore(ecra.form));
    for (final e in espacadores) {
      expect(e.props['Height'], isNot(8.0), reason: _arvore(ecra.form));
      expect(e.props['Width'], isNot(8.0), reason: _arvore(ecra.form));
    }
  });

  // simple_tree do two_dimensional_scrollables (FormTreeExample): o body é `_getTree()`, um cartão feito em código, e o
  // TreeView fica num host com autoSize dentro dele («Vertical viewport was given unbounded height»). O cartão com um
  // viewport enche o sítio onde o põem, e o host dele enche o cartão.
  test('simple_tree (two_dimensional_scrollables): o host do TreeView no cartão enche a altura', () {
    final fonte = File('test/fixtures/two_dimensional_scrollables/simple_tree.dart.txt').readAsStringSync();
    final ecra = importFlutterSource(fonte).screens.singleWhere((s) => s.className == 'TreeExample');
    final i = ecra.code.indexOf('TControl _getTreeCard(');
    expect(i, isNonNegative, reason: ecra.code);
    final cartao = ecra.code.substring(i, ecra.code.indexOf('.builder = (context)', i));
    expect(cartao, contains('hostTreeView = TWidgetHost()'), reason: cartao);
    final host = RegExp(r'final hostTreeView = TWidgetHost\(\)[^;]*;').firstMatch(cartao)![0]!;
    expect(host, contains('..align = TAlign.alClient'), reason: cartao);
    // (o AutoSize do TWidgetHost é false por omissão: não se escreve)
    expect(host, isNot(contains('autoSize = true')), reason: cartao);
    expect(cartao, contains('..align = TAlign.alClient'), reason: cartao);
  });

  // table_explorer e tree_explorer do two_dimensional_scrollables (FormTableExplorer e FormTreeExplorer): o body é
  // `_getTable()`/`_getTree()`, um cartão com um host que escolhe entre ecrãs inteiros de outros ficheiros
  // (`switch (_currentExample) { TableType.simple => const TableExample(), … }`). Com autoSize, o Scaffold desses ecrãs
  // ficava sem tamanho («RenderCustomMultiChildLayoutBox object was given an infinite size»). Uma página tem a altura do
  // sítio: o host enche o cartão.
  for (final (ficheiro, classe, cartao) in [
    ('table_explorer', 'TableExplorer', '_getTableCard'),
    ('tree_explorer', 'TreeExplorer', '_getTreeCard'),
  ]) {
    test('$ficheiro (two_dimensional_scrollables): o host que escolhe entre ecrãs enche o cartão', () {
      final fonte = File('test/fixtures/two_dimensional_scrollables/$ficheiro.dart.txt').readAsStringSync();
      final ecra = importFlutterSource(fonte).screens.singleWhere((s) => s.className == classe);
      final i = ecra.code.indexOf('TControl $cartao(');
      expect(i, isNonNegative, reason: ecra.code);
      final codigo = ecra.code.substring(i, ecra.code.indexOf('.builder = (context)', i));
      final host = RegExp(r'final host\w* = TWidgetHost\(\)[^;]*;').firstMatch(codigo)![0]!;
      expect(host, contains('..align = TAlign.alClient'), reason: codigo);
      expect(host, isNot(contains('autoSize = true')), reason: codigo);
    });
  }

  test('um host que escolhe entre widgets com argumentos (não são ecrãs) fica com a altura do conteúdo', () {
    final ecra = _ecra(
      'Padding(padding: const EdgeInsets.all(8), child: switch (DateTime.now().second.isEven) { true => const Placeholder(color: Colors.red), false => const Placeholder(color: Colors.blue) })',
    );
    final hosts = _todos(ecra.form).where((c) => c.type == 'TWidgetHost').toList();
    expect(hosts, hasLength(1), reason: _arvore(ecra.form));
    expect(hosts.single.props['Align'], isNull, reason: _arvore(ecra.form));
  });
}
