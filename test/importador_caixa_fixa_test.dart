// m4-importador-1-2-21, grupo B: um Container com largura e altura (o de 64×64 ao lado do texto em
// cada linha do ReorderableExample4 do material_ui) tem esse tamanho, como no Flutter. O TFlowPanel
// tem AutoSize ligado por omissão, que fazia a altura dada não valer: cada linha ficava com os 20
// do texto em vez de 64 (−44 por linha).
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
    return $body;
  }
}
''').screens.single;
  final errors = parseString(content: s.code, throwIfDiagnostics: false).errors;
  expect(errors, isEmpty, reason: 'a unidade de ${s.form.name} tem erros de sintaxe');
  return s;
}

CompModel _caixa(ImportedScreen s) =>
    s.form.descendants.firstWhere((c) => c.type == 'TFlowPanel' && c.props['Width'] == 64);

void main() {
  test('Container(width: 64, height: 64) com um filho numa linha: a caixa fica com 64×64 (AutoSize desligado)', () {
    final s = _import('''
Column(children: [
      Row(children: <Widget>[
        Container(width: 64, height: 64, padding: const EdgeInsets.all(8), child: const Card(elevation: 2)),
        const Text('Item 0'),
      ]),
    ])''');
    final caixa = _caixa(s);
    expect(caixa.props['Height'], 64);
    expect(caixa.props['AutoSize'], isFalse);
  });

  test('também com o atalho do ponto no padding e outro filho (um Text)', () {
    final s = _import('''
Column(children: [
      Container(width: 64, height: 64, padding: const .all(8), child: const Text('A')),
    ])''');
    expect(_caixa(s).props['AutoSize'], isFalse);
  });

  test('só com a altura, ou só com a largura, a caixa fica como estava (AutoSize de omissão)', () {
    final soAltura = _import('''
Column(children: [
      Container(height: 40, color: Colors.red, child: const Text('Faixa')),
    ])''');
    final faixa = soAltura.form.descendants.firstWhere(
      (c) => c.type == 'TFlowPanel' && c.children.any((k) => k.props['Caption'] == 'Faixa'),
    );
    expect(faixa.props.containsKey('AutoSize'), isFalse);
    final soLargura = _import('''
Column(children: [
      Container(width: 64, color: Colors.red, child: const Text('Coluna')),
    ])''');
    expect(_caixa(soLargura).props.containsKey('AutoSize'), isFalse);
  });
}
