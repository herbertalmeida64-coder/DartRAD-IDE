// m4-importador-1-3-18: a fidelidade do FloatingActionButton convertido no material_ui (medição de 96b1f136; o
// projeto do portão c18643d9 está igual).
//
// 1. scaffold.2 (FormScaffoldExample3): `floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked`
//    com uma BottomAppBar. O botão ia sempre para o canto de baixo à direita (x +156, y −44). Ao centro e
//    pousado na barra de baixo (80): Left = (400 − 56) / 2, Top = 800 − 80 − 56 / 2, só com akBottom (sem âncora
//    na horizontal, o runtime mantém-no ao centro quando a janela muda de largura).
// 2. floating_action_button.2 (FormFloatingActionButtonExample3): Row(spaceEvenly) com três
//    Column(mainAxisSize: min) [FloatingActionButton.large, SizedBox(20), titleBox(…)]. As colunas ficavam com
//    os 360 do Width (1080 numa linha de 360): o convertido transbordava e o «Tertiary» e dois ícones ficavam fora
//    da vista. Numa linha, uma coluna sem Expanded fica com a largura do conteúdo, como no Flutter.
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

ImportedScreen _ecra(String fixture, String form) {
  final fonte = File('test/fixtures/material_ui/$fixture.dart.txt').readAsStringSync().replaceAll('\r\n', '\n');
  return importFlutterSource(fonte).screens.firstWhere((s) => s.form.name == form);
}

String _arvore(CompModel c) => _todos(c).map((k) => '${k.type} ${k.name} ${k.props}').join('\n');

void main() {
  test('scaffold.2: o FloatingActionButton centerDocked fica ao centro, pousado na barra de baixo', () {
    final ecra = _ecra('scaffold.2', 'FormScaffoldExample');
    final fab = _todos(ecra.form).firstWhere((c) => c.type == 'TButton' && '${c.prop('Style')}'.startsWith('bsFab'));
    expect(fab.prop('Left'), 172, reason: _arvore(ecra.form));
    expect(fab.prop('Top'), 692);
    expect(fab.props['Anchors'], ['akBottom']);
  });

  test('um FloatingActionButton sem floatingActionButtonLocation continua no canto (endFloat)', () {
    final ecra = importFlutterSource('''
import 'package:flutter/material.dart';
class Exemplo extends StatelessWidget {
  const Exemplo({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: const Text('Olá'),
    floatingActionButton: FloatingActionButton(onPressed: () {}, child: const Icon(Icons.add)),
  );
}
''').screens.single;
    final fab = _todos(ecra.form).firstWhere((c) => c.type == 'TButton' && '${c.prop('Style')}'.startsWith('bsFab'));
    expect(fab.prop('Left'), 400 - 16 - 56);
    expect(fab.prop('Top'), 800 - 16 - 56);
    expect(fab.props['Anchors'], ['akRight', 'akBottom']);
  });

  test('floating_action_button.2: as colunas da linha ficam com a largura do conteúdo', () {
    final ecra = _ecra('floating_action_button.2', 'FormFloatingActionButtonExample');
    final linha = _todos(ecra.form).firstWhere((c) => c.type == 'TFlowPanel' && c.prop('Direction') == 'fdRow');
    expect(linha.children, hasLength(3), reason: _arvore(ecra.form));
    for (final coluna in linha.children) {
      expect(coluna.type, 'TFlowPanel');
      expect(coluna.prop('ContentWidth'), true, reason: '${coluna.name}: ${coluna.props}');
    }
  });

  test('numa linha, uma coluna com Expanded ou Flexible NÃO muda; a coluna solta ao lado fica com a do conteúdo', () {
    final ecra = importFlutterSource('''
import 'package:flutter/material.dart';
class Exemplo extends StatelessWidget {
  const Exemplo({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Row(
      children: [
        Expanded(child: Column(children: const [Text('Esticada'), Text('a toda a largura')])),
        Flexible(flex: 2, child: Column(children: const [Text('Flexível'), Text('com flex')])),
        Column(mainAxisSize: MainAxisSize.min, children: const [Text('Solta'), Text('do conteúdo')]),
      ],
    ),
  );
}
''').screens.single;
    final linha = _todos(ecra.form).firstWhere((c) => c.type == 'TFlowPanel' && c.prop('Direction') == 'fdRow');
    final colunas = linha.children.where((c) => c.type == 'TFlowPanel').toList();
    expect(colunas, hasLength(3), reason: _arvore(ecra.form));
    expect(colunas[0].props.containsKey('ContentWidth'), isFalse, reason: 'Expanded: ${colunas[0].props}');
    expect(colunas[1].props.containsKey('ContentWidth'), isFalse, reason: 'Flexible: ${colunas[1].props}');
    expect(colunas[2].prop('ContentWidth'), true, reason: 'solta: ${colunas[2].props}');
  });
}
