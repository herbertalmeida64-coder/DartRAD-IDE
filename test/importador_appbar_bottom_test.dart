// m4-importador-1-3-40: no two_dimensional_scrollables, o FormTableExplorer e o FormTreeExplorer abrem (-38) mas não
// passam: «texto em falta» (Simple, Merged, Infinite; Simple, Custom) e «altura de linha» (o título 14,8 abaixo e o
// conteúdo 64,8 acima). O AppBar tem `bottom: PreferredSize(preferredSize: Size.fromHeight(50), child: Padding(…,
// child: _getRadioRow()))`; o conversor só tratava um `bottom` que fosse uma TabBar e deitava o resto fora, sem nota.
// O filho do PreferredSize passa a ficar por baixo da barra (alTop), com a altura do preferredSize.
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

/// O componente por baixo da barra: um filho direto do formulário com Align alTop e a altura dada.
CompModel _debaixoDaBarra(ImportedScreen ecra, num altura) {
  final cs = ecra.form.children.where((c) => c.props['Align'] == 'alTop' && c.props['Height'] == altura).toList();
  expect(cs, hasLength(1), reason: _arvore(ecra.form));
  return cs.single;
}

/// Os textos que [c] mostra: os Caption dos componentes de dentro, o código dos cartões lá dentro e o dos hosts (de
/// `host.builder = (context) =>` até ao `;` do fim da linha seguinte que fecha a instrução). Só o de dentro de [c]: o
/// `_getTitle()` do ecrã também tem «Simple», «Merged» e «Infinite», e não conta.
String _textos(CompModel c, ImportedScreen ecra) {
  final out = StringBuffer();
  for (final k in _todos(c)) {
    out.write(' ${k.props['Caption'] ?? ''}');
    out.write(' ${_codigoDoCartao(k, ecra)}');
    if (k.type != 'TWidgetHost') continue;
    final ref = '${k.name[0].toLowerCase()}${k.name.substring(1)}.builder = (context) =>';
    final i = ecra.code.indexOf(ref);
    if (i < 0) continue;
    final fim = ecra.code.indexOf(RegExp(r'\);\s*\n\s*(\w+\.|[}])'), i);
    out.write(' ${ecra.code.substring(i, fim < 0 ? ecra.code.length : fim)}');
  }
  return out.toString();
}

/// O código que enche [k] quando é um cartão feito em código (`_put(cartaoX, …, () => [_xCard()])`): o corpo do
/// método `TControl _xCard() { … }`. Vazio para os outros componentes.
String _codigoDoCartao(CompModel k, ImportedScreen ecra) {
  final nome = '${k.name[0].toLowerCase()}${k.name.substring(1)}';
  final put = RegExp('_put\\(${RegExp.escape(nome)},[^\\n]*\\(\\) => \\[(_\\w+Card)\\(\\)\\]').firstMatch(ecra.code);
  if (put == null) return '';
  final i = ecra.code.indexOf('TControl ${put.group(1)}() {');
  if (i < 0) return '';
  final fim = ecra.code.indexOf('\n  }\n', i);
  return ecra.code.substring(i, fim < 0 ? ecra.code.length : fim);
}

void main() {
  for (final (ficheiro, classe, textos) in [
    ('table_explorer', 'TableExplorer', ['Simple', 'Merged', 'Infinite']),
    ('tree_explorer', 'TreeExplorer', ['Simple', 'Custom']),
  ]) {
    test('$ficheiro (two_dimensional_scrollables): o PreferredSize do AppBar.bottom fica por baixo da barra, com 50', () {
      final fonte = File('test/fixtures/two_dimensional_scrollables/$ficheiro.dart.txt').readAsStringSync();
      final ecra = importFlutterSource(fonte).screens.singleWhere((s) => s.className == classe);
      final barra = _debaixoDaBarra(ecra, 50);
      final ts = _textos(barra, ecra);
      for (final t in textos) {
        expect(ts, contains(t), reason: _arvore(barra));
      }
    });
  }

  test('um AppBar.bottom PreferredSize sem altura escrita (um número) fica como estava', () {
    final ecra = importFlutterSource('''
import 'package:flutter/material.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key, required this.h});
  final double h;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('T'),
      bottom: PreferredSize(preferredSize: Size.fromHeight(h), child: const Text('Linha')),
    ),
    body: const Text('Corpo'),
  );
}
''').screens.single;
    expect(ecra.form.children.where((c) => c.props['Align'] == 'alTop'), isEmpty, reason: _arvore(ecra.form));
  });
}
