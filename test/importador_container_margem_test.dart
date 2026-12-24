// m4-importador-1-2-30: a margem de um Container (`margin:`) passa ao desenho. Antes perdia-se, na
// forma por extenso e no atalho do ponto: só o Card tinha margem. Fica num painel à volta, como o
// widget Padding faz; sem margem, o Container fica como estava.
@Timeout(Duration(minutes: 2))
library;

import 'dart:convert';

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

/// A caixa do Container: o painel com a cor vermelha (Colors.red).
CompModel _caixa(ImportedScreen s) => s.form.descendants.firstWhere((c) => c.props['Color'] == '#F44336');

/// O painel que tem [filho] entre os filhos.
CompModel _pai(ImportedScreen s, CompModel filho) =>
    s.form.descendants.firstWhere((c) => c.children.any((k) => identical(k, filho)));

String _desenho(ImportedScreen s) => jsonEncode(s.form.toJson());

Iterable<CompModel> _margens(ImportedScreen s) => s.form.descendants.where((c) => c.name.startsWith('Margem'));

String _container(String margem, {String mais = ''}) =>
    "Container(margin: $margem, color: Colors.red$mais, child: const Text('a'))";

void main() {
  group('Container com margin:, numa coluna', () {
    // (margem, props do painel à volta)
    const casos = <String, Map<String, Object?>>{
      'EdgeInsets.all(8)': {'Padding': 8},
      'EdgeInsets.symmetric(horizontal: 4, vertical: 10)': {'Padding': 4, 'PaddingVertical': 10},
      'EdgeInsets.only(left: 16, right: 16, top: 4, bottom: 20)': {
        'Padding': 16,
        'PaddingTop': 4,
        'PaddingBottom': 20,
      },
      'EdgeInsets.fromLTRB(16, 8, 16, 24)': {'Padding': 16, 'PaddingTop': 8, 'PaddingBottom': 24},
    };
    for (final MapEntry(key: margem, value: esperado) in casos.entries) {
      test('$margem: um painel à volta com a margem; a caixa não a leva', () {
        final s = _ecra('Column(children: [${_container(margem)}])');
        final caixa = _caixa(s);
        final fora = _pai(s, caixa);
        expect(fora.type, 'TFlowPanel');
        expect(fora.name, startsWith('Margem'));
        expect(fora.children, hasLength(1));
        for (final MapEntry(:key, :value) in esperado.entries) {
          expect(fora.props[key], value, reason: '$key em ${fora.props}');
        }
        // (a margem fica fora da cor: a caixa não a leva como padding)
        expect(caixa.props['PaddingVertical'], isNull);
        expect(caixa.props['PaddingTop'], isNull);
      });
      test('$margem e o atalho do ponto dão o mesmo desenho', () {
        final curto = margem.replaceFirst('EdgeInsets', '');
        final longo = _ecra('Column(children: [${_container(margem)}])');
        final ponto = _ecra('Column(children: [${_container(curto)}])');
        expect(_margens(longo), hasLength(1));
        expect(_desenho(ponto), _desenho(longo));
      });
    }

    test('um Container com largura: o painel à volta tem a largura e as margens', () {
      final s = _ecra('Column(children: [${_container('const EdgeInsets.all(8)', mais: ', width: 100')}])');
      final fora = _pai(s, _caixa(s));
      expect(fora.name, startsWith('Margem'));
      expect(fora.props['Width'], 116);
      expect(_caixa(s).props['Width'], 100);
    });

    test('um Container sem filho (uma linha de cor) também leva a margem', () {
      final s = _ecra(
        "Column(children: [Container(margin: const EdgeInsets.all(8), height: 1, color: Colors.red), const Text('b')])",
      );
      final fora = _pai(s, _caixa(s));
      expect(fora.name, startsWith('Margem'));
      expect(fora.props['Padding'], 8);
    });
  });

  group('Container com margin:, numa linha', () {
    test('only(right: 3): um espaçador de 3 depois da caixa, nenhum antes', () {
      final s = _ecra("Row(children: [${_container('const EdgeInsets.only(right: 3)')}, const Text('b')])");
      final caixa = _caixa(s);
      final fora = _pai(s, caixa);
      expect(fora.props['Direction'], 'fdRow');
      expect(fora.children, hasLength(2));
      expect(identical(fora.children.first, caixa), isTrue, reason: 'sem espaçador à esquerda');
      expect(fora.children[1].props['Width'], 3);
    });
    test('all(8): uma linha que encolhe ao conteúdo, com a margem', () {
      final s = _ecra("Row(children: [${_container('const EdgeInsets.all(8)')}, const Text('b')])");
      final fora = _pai(s, _caixa(s));
      expect(fora.name, startsWith('Margem'));
      expect(fora.props['Direction'], 'fdRow');
      expect(fora.props['AutoSize'], isTrue);
      expect(fora.props['Padding'], 8);
    });
  });

  group('sem margem, como estava', () {
    test('margin: EdgeInsets.zero dá o mesmo desenho que sem margin', () {
      final sem = _ecra("Column(children: [Container(color: Colors.red, child: const Text('a'))])");
      final zero = _ecra('Column(children: [${_container('EdgeInsets.zero')}])');
      expect(_desenho(zero), _desenho(sem));
    });
    test('sem margin, nenhum painel de margem', () {
      final s = _ecra("Column(children: [Container(color: Colors.red, child: const Text('a'))])");
      expect(_margens(s), isEmpty);
    });
    test('uma margem que não é um número fica como estava (sem painel à volta)', () {
      final s = _ecra('Column(children: [${_container('EdgeInsets.all(MediaQuery.of(context).padding.top)')}])');
      expect(_margens(s), isEmpty);
    });
  });
}
