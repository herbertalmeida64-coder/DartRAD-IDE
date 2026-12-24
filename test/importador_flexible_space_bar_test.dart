import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _pagina(String barra) => importFlutterSource('''
import 'package:flutter/material.dart';

class Pagina extends StatelessWidget {
  const Pagina({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: CustomScrollView(slivers: <Widget>[$barra]),
  );
}
''').screens.single;

CompModel _cabecalho(ImportedScreen pagina) =>
    pagina.form.descendants.singleWhere((c) => c.type == 'TScrollHeader');

void main() {
  test('o exemplo do Material conserva o título flexível e a altura, com uma nota sobre o fundo', () {
    final pagina = _pagina("""
      SliverAppBar(
        expandedHeight: 160.0,
        flexibleSpace: const FlexibleSpaceBar(title: Text('SliverAppBar'), background: FlutterLogo()),
      )
    """);
    final header = _cabecalho(pagina);
    expect(header.props['Caption'], 'SliverAppBar');
    expect(header.props['FlexibleTitle'], isTrue);
    expect(header.props['ExpandedHeight'], 160);
    expect(pagina.todos.where((n) => n.contains('background')), hasLength(1));
    expect(generateFormBase(pagina.form), contains('.flexibleTitle = true'));
  });

  test('um título flexível também cria o cabeçalho sem expandedHeight nem ações', () {
    final pagina = _pagina("const SliverAppBar(flexibleSpace: FlexibleSpaceBar(title: Text('Agenda')))");
    final header = _cabecalho(pagina);
    expect(header.props['Caption'], 'Agenda');
    expect(header.props['FlexibleTitle'], isTrue);
    expect(header.props.containsKey('ExpandedHeight'), isFalse);
    expect(pagina.todos.where((n) => n.contains('background')), isEmpty);
  });

  test('o texto do contexto alimenta o Caption do cabeçalho flexível', () {
    final pagina = _pagina('''
      SliverAppBar.medium(
        pinned: true,
        flexibleSpace: FlexibleSpaceBar(title: Text(MaterialLocalizations.of(context).okButtonLabel)),
      )
    ''');
    final header = _cabecalho(pagina);
    expect(header.props['FlexibleTitle'], isTrue);
    expect(header.props['Kind'], 'shMedium');
    expect(header.props['Pinned'], isTrue);
    expect(pagina.code, contains('.caption = MaterialLocalizations.of(context).okButtonLabel;'));
  });

  test('a barreira regista o título fora de escopo e impede a atribuição ao Caption', () {
    final pagina = _pagina('SliverAppBar(expandedHeight: 180, flexibleSpace: FlexibleSpaceBar(title: Text(_deFora)))');
    expect(_cabecalho(pagina).props['Caption'], '');
    expect(pagina.code, isNot(contains('.caption = _deFora')));
    expect(pagina.todos.join('\n'), contains('nome fora da unidade'));
  });

  test('um FlexibleSpaceBar só com fundo conserva o título habitual da barra', () {
    final pagina = _pagina("""
      SliverAppBar(
        expandedHeight: 180,
        title: const Text('Catálogo'),
        flexibleSpace: const FlexibleSpaceBar(background: FlutterLogo()),
      )
    """);
    final header = _cabecalho(pagina);
    expect(header.props['Caption'], 'Catálogo');
    expect(header.props['FlexibleTitle'], isNot(true));
    expect(pagina.todos.where((n) => n.contains('background')), hasLength(1));
  });
}
