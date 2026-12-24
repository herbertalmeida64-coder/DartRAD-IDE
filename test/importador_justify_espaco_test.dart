// m4-importador-1-2-35: Row, Column e Wrap com spaceAround e spaceEvenly passam a fjSpaceAround e
// fjSpaceEvenly do TFlowPanel (a metade do runtime é a m4-importador-1-2-28, do Produto 2). Antes
// davam a nota «não tem equivalente no Justify» e os filhos ficavam ao início: as +15 notas do
// material_ui_example e do cupertino_ui_example da exceção do lote 59.
@Timeout(Duration(minutes: 2))
library;

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _ecra(String corpo) {
  final s = importFlutterSource('''
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: $corpo);
  }
}
''').screens.single;
  expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
  return s;
}

/// O painel que tem o texto [caption] entre os filhos.
CompModel _painel(ImportedScreen s, String caption) => s.form.descendants.firstWhere(
  (c) => c.type == 'TFlowPanel' && c.children.any((k) => k.props['Caption'] == caption),
);

bool _semNotaDoJustify(ImportedScreen s) => !s.todos.any((t) => t.contains('equivalente no Justify'));

void main() {
  // (tipo, argumento, prefixo do enum)
  const casos = [
    ('Row', 'mainAxisAlignment', 'MainAxisAlignment'),
    ('Column', 'mainAxisAlignment', 'MainAxisAlignment'),
    ('Wrap', 'alignment', 'WrapAlignment'),
  ];
  const valores = {'spaceAround': 'fjSpaceAround', 'spaceEvenly': 'fjSpaceEvenly'};

  for (final (tipo, argumento, prefixo) in casos) {
    for (final MapEntry(key: valor, value: justify) in valores.entries) {
      test('$tipo com $argumento: $prefixo.$valor passa a $justify, sem nota', () {
        final s = _ecra("$tipo($argumento: $prefixo.$valor, children: const [Text('a'), Text('b')])");
        expect(_painel(s, 'a').props['Justify'], justify);
        expect(_semNotaDoJustify(s), isTrue, reason: s.todos.join('\n'));
      });
      test('$tipo com $argumento: .$valor (o atalho do ponto) passa a $justify, sem nota', () {
        final s = _ecra("$tipo($argumento: .$valor, children: const [Text('a'), Text('b')])");
        expect(_painel(s, 'a').props['Justify'], justify);
        expect(_semNotaDoJustify(s), isTrue, reason: s.todos.join('\n'));
      });
    }
  }

  test('uma Column com mainAxisSize: min fica do tamanho dos filhos: sem Justify e sem nota (como antes)', () {
    final s = _ecra(
      "Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.spaceEvenly, "
      "children: const [Text('a'), Text('b')])",
    );
    expect(_painel(s, 'a').props.containsKey('Justify'), isFalse);
    expect(_semNotaDoJustify(s), isTrue, reason: s.todos.join('\n'));
  });

  test('o runAlignment do Wrap não muda o Justify (o TFlowPanel não tem onde o pôr; fica como antes)', () {
    final s = _ecra(
      "Wrap(alignment: WrapAlignment.spaceAround, runAlignment: WrapAlignment.spaceEvenly, "
      "children: const [Text('a'), Text('b')])",
    );
    expect(_painel(s, 'a').props['Justify'], 'fjSpaceAround');
  });
}
