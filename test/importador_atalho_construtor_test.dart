// m4-importador-1-2-29: os atalhos do ponto do Dart 3.10 com chamada (`const .only(top: 50)`,
// `.symmetric(…)`, `.circular(12)`) e o `.zero` contam como a forma longa (`EdgeInsets.only(…)`,
// `BorderRadius.circular(…)`). Liam-se como nada: o FormPopupMenuApp3 do material_ui ficava com 8
// em vez de 50 por cima (y −42, 9 ecrãs) e os CustomListItem* sem as margens das linhas.
@Timeout(Duration(minutes: 3))
library;

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _import(String body) {
  final s = importFlutterSource('''
import 'package:flutter/material.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    return $body;
  }
}
''').screens.single;
  final errors = parseString(content: s.code, throwIfDiagnostics: false).errors;
  expect(errors, isEmpty, reason: 'a unidade de ${s.form.name} tem erros de sintaxe');
  return s;
}

String _arvore(ImportedScreen s) => s.form.descendants.map((c) => '${c.type} ${c.props}').join('\n');

void main() {
  test('o FormPopupMenuApp3: `Padding(padding: const .only(top: 50), …)` dá os 50 por cima', () {
    final s = _import('''
Column(children: [
      Padding(padding: const .only(top: 50), child: const Text('Menu')),
    ])''');
    expect(_arvore(s), contains('50'));
    final longa = _import('''
Column(children: [
      Padding(padding: const EdgeInsets.only(top: 50), child: const Text('Menu')),
    ])''');
    expect(_arvore(s), _arvore(longa));
  });

  // (forma longa, forma curta): o mesmo desenho, componente a componente
  const pares = <(String, String)>[
    (
      "Padding(padding: const EdgeInsets.all(12), child: const Text('A'))",
      "Padding(padding: const .all(12), child: const Text('A'))",
    ),
    (
      "Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4), child: const Text('A'))",
      "Padding(padding: .symmetric(horizontal: 16, vertical: 4), child: const Text('A'))",
    ),
    (
      "Padding(padding: const EdgeInsets.fromLTRB(4, 8, 12, 16), child: const Text('A'))",
      "Padding(padding: const .fromLTRB(4, 8, 12, 16), child: const Text('A'))",
    ),
    (
      "Padding(padding: EdgeInsets.zero, child: const Text('A'))",
      "Padding(padding: .zero, child: const Text('A'))",
    ),
    (
      "Container(padding: const EdgeInsets.symmetric(vertical: 6), color: Colors.red, child: const Text('A'))",
      "Container(padding: const .symmetric(vertical: 6), color: Colors.red, child: const Text('A'))",
    ),
    (
      "Container(decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(12)), child: const Text('A'))",
      "Container(decoration: BoxDecoration(color: Colors.red, borderRadius: .circular(12)), child: const Text('A'))",
    ),
    (
      "Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), child: const Text('A'))",
      "Card(shape: RoundedRectangleBorder(borderRadius: .circular(16)), child: const Text('A'))",
    ),
    (
      "Card(margin: const EdgeInsets.only(bottom: 10), child: const Text('A'))",
      "Card(margin: const .only(bottom: 10), child: const Text('A'))",
    ),
  ];

  for (final (longa, curta) in pares) {
    test('a forma curta dá o mesmo que a longa: $curta', () {
      final sLonga = _import('Column(children: [$longa])');
      final sCurta = _import('Column(children: [$curta])');
      expect(_arvore(sCurta), _arvore(sLonga));
    });
  }

  test('o número que se lê do atalho é o do argumento, nunca texto da origem no código', () {
    final s = _import("Column(children: [Padding(padding: const .all(12), child: const Text('A'))])");
    expect(s.code, isNot(contains('.all(12)')));
  });
}
