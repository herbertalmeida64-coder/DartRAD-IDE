// m4-importador-1-2-24: a barra do Scaffold e o SliverAppBar ligados aos componentes que já
// existem. Os casos reduzidos vêm do material_ui_example (FormAppBarExample6 e
// FormAppBarExample7 da medição de fidelidade de 15/12/2026).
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

List<CompModel> _all(ImportedScreen s, String type) => s.form.descendants.where((c) => c.type == type).toList();

void main() {
  group('o leading num Builder que abre a gaveta (app_bar.snippet.0)', () {
    const builder = '''
Scaffold(
      drawer: const Drawer(child: Text('Drawer')),
      appBar: AppBar(
        leading: Builder(
          builder: (BuildContext context) {
            return IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () {
                Scaffold.of(context).openDrawer();
              },
              tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
            );
          },
        ),
      ),
    )''';

    test('vira a gaveta do formulário (TDrawer), que põe o botão do menu na barra', () {
      final s = _import(builder);
      expect(s.form.props['TitleBar'], isTrue);
      expect(_all(s, 'TDrawer'), hasLength(1));
      expect(s.code, isNot(contains('Scaffold.of(')));
    });

    test('em forma de seta, `(context) => IconButton(…, onPressed: () => Scaffold.of(context).openDrawer())`, também', () {
      final s = _import(builder.replaceFirst(
        RegExp(r'builder: \(BuildContext context\) \{[\s\S]*?\n          \},'),
        'builder: (context) => IconButton(icon: const Icon(Icons.menu), onPressed: () => Scaffold.of(context).openDrawer()),',
      ));
      expect(_all(s, 'TDrawer'), hasLength(1));
    });

    test('um Builder com outro ícone, ou que faz outra coisa, não é o botão da gaveta', () {
      final outroIcone = _import(builder.replaceFirst('Icons.menu', 'Icons.close'));
      expect(_all(outroIcone, 'TDrawer'), isEmpty);
      final outraCoisa = _import(builder.replaceFirst('Scaffold.of(context).openDrawer();', 'Navigator.pop(context);'));
      expect(_all(outraCoisa, 'TDrawer'), isEmpty);
    });
  });

  group('o SliverAppBar só com título e ações (app_bar.snippet.1)', () {
    const sliver = '''
Scaffold(
      body: CustomScrollView(
        primary: true,
        slivers: <Widget>[
          SliverAppBar(
            title: const Text('Hello World'),
            actions: <Widget>[
              IconButton(
                icon: const Icon(Icons.shopping_cart),
                tooltip: 'Open shopping cart',
                onPressed: () {},
              ),
            ],
          ),
        ],
      ),
    )''';

    test('é um TScrollHeader shSmall com o botão por filho (as ações perdiam-se)', () {
      final s = _import(sliver);
      final header = _all(s, 'TScrollHeader').single;
      expect(header.props['Caption'], 'Hello World');
      expect(header.props['Kind'], 'shSmall');
      expect(header.props.containsKey('Pinned'), isFalse);
      final botao = header.children.single;
      expect(botao.type, 'TIconButton');
      expect(botao.props['Icon'], 'shopping_cart');
    });

    test('sem ações (ou com a lista vazia) continua a faixa do título', () {
      for (final semAcoes in [
        sliver.replaceFirst(RegExp(r'actions: <Widget>\[[\s\S]*?\n            \],'), ''),
        sliver.replaceFirst(RegExp(r'actions: <Widget>\[[\s\S]*?\n            \],'), 'actions: const <Widget>[],'),
      ]) {
        final s = _import(semAcoes);
        expect(_all(s, 'TScrollHeader'), isEmpty);
      }
    });
  });
}
