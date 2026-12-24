// m4-importador-1-2-21, grupo A: os valores escritos com o atalho do ponto do Dart 3.10
// (`mainAxisAlignment: .center`, `crossAxisAlignment: .start`) contam como a forma longa
// (`MainAxisAlignment.center`). O material_ui escreve-os assim: o conjunto centrado na página
// ficava no topo (ChipApp2 −433, ToggleButtons −341…) e os filhos ao centro em vez de à esquerda.
@Timeout(Duration(minutes: 3))
library;

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _import(String body) {
  final s = importFlutterSource('''
import 'package:flutter/material.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Titulo')),
      body: $body,
    );
  }
}
''').screens.single;
  final errors = parseString(content: s.code, throwIfDiagnostics: false).errors;
  expect(errors, isEmpty, reason: 'a unidade de ${s.form.name} tem erros de sintaxe');
  return s;
}

CompModel _column(ImportedScreen s) =>
    s.form.descendants.firstWhere((c) => c.type == 'TFlowPanel' && c.props['Direction'] == 'fdColumn');

void main() {
  const longa = '''
Center(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: const <Widget>[Text('Choose an item'), Text('Item 0')],
        ),
      )''';

  test('a forma longa (a de hoje): a coluna centra na vertical e encosta à esquerda', () {
    final col = _column(_import(longa));
    expect(col.props['Justify'], 'fjCenter');
    expect(col.props['AlignItems'], 'faStart');
  });

  test('o atalho do ponto (o choice_chip.0 do material_ui) dá o mesmo que a forma longa', () {
    final curta = longa
        .replaceFirst('CrossAxisAlignment.start', '.start')
        .replaceFirst('MainAxisAlignment.center', '.center');
    final sLonga = _import(longa), sCurta = _import(curta);
    final col = _column(sCurta);
    expect(col.props['Justify'], 'fjCenter');
    expect(col.props['AlignItems'], 'faStart');
    // (o desenho todo igual ao da forma longa)
    String arvore(ImportedScreen s) => s.form.descendants.map((c) => '${c.type} ${c.props}').join('\n');
    expect(arvore(sCurta), arvore(sLonga));
  });

  test('noutros sítios do _enumValue também: o overflow do Text (`overflow: .ellipsis`)', () {
    final s = _import("const Text('Um texto comprido', maxLines: 1, overflow: .ellipsis)");
    final l = s.form.descendants.firstWhere((c) => c.type == 'TLabel' && c.props['Caption'] == 'Um texto comprido');
    expect(l.props['MaxLines'], 1);
  });
}
