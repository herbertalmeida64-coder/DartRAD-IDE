import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _pagina(String argumentos) => importFlutterSource('''
import 'package:flutter/material.dart';

class Pagina extends StatelessWidget {
  const Pagina({super.key, this.gaveta});
  final Widget? gaveta;

  @override
  Widget build(BuildContext context) => Scaffold($argumentos);
}
''').screens.single;

List<CompModel> _gavetas(ImportedScreen pagina) =>
    pagina.form.children.where((c) => c.type == 'TDrawer').toList();

void main() {
  test('endDrawer conserva o texto e a largura da gaveta no lado do fim', () {
    final pagina = _pagina("""
      appBar: AppBar(title: const Text('Correio')),
      body: const Text('Mensagens'),
      endDrawer: const Drawer(width: 312, child: Text('Filtros')),
    """);
    final gaveta = _gavetas(pagina).single;
    expect(gaveta.props['Side'], 'dsEnd');
    expect(gaveta.props['Width'], 312);
    expect(gaveta.descendants.map((c) => c.props['Caption']), contains('Filtros'));
    expect(pagina.form.children.where((c) => c.type == 'TIconButton'), isEmpty);
  });

  test('uma AppBar sem body recebe a gaveta vazia no fim, como no MySecondPage', () {
    final pagina = _pagina("appBar: AppBar(title: const Text('Segunda')), endDrawer: const Drawer()");
    final gaveta = _gavetas(pagina).single;
    expect(gaveta.props['Side'], 'dsEnd');
    expect(gaveta.children, isEmpty);
  });

  test('as duas gavetas têm nomes, lados e conteúdos independentes, com e sem barra', () {
    for (final barra in ['', "appBar: AppBar(title: const Text('Opções')),"]) {
      final pagina = _pagina("""
        $barra
        drawer: const Drawer(child: Text('Pastas')),
        endDrawer: const Drawer(child: Text('Pesquisa')),
        body: const Text('Conteúdo'),
      """);
      final gavetas = _gavetas(pagina);
      expect(gavetas.map((g) => g.name).toSet(), hasLength(2));
      final inicio = gavetas.singleWhere((g) => !g.props.containsKey('Side'));
      final fim = gavetas.singleWhere((g) => g.props['Side'] == 'dsEnd');
      expect(inicio.descendants.map((c) => c.props['Caption']), contains('Pastas'));
      expect(fim.descendants.map((c) => c.props['Caption']), contains('Pesquisa'));
    }
  });

  test('um NavigationDrawer no fim conserva os destinos no widget original', () {
    final pagina = _pagina("""
      endDrawer: NavigationDrawer(children: const [
        NavigationDrawerDestination(icon: Icon(Icons.mail), label: Text('Correio')),
      ]),
      body: const Text('Conteúdo'),
    """);
    final gaveta = _gavetas(pagina).single;
    expect(gaveta.props['Side'], 'dsEnd');
    expect(gaveta.children.single.type, 'TWidgetHost');
    expect(pagina.code, contains('NavigationDrawerDestination'));
    expect(pagina.code, contains("Text('Correio')"));
  });

  test('sem um valor conhecido, a nota identifica o endDrawer em falta', () {
    final pagina = _pagina('endDrawer: gaveta, body: const SizedBox()');
    expect(_gavetas(pagina), isEmpty);
    expect(pagina.todos.join('\n'), contains('endDrawer'));
  });

  test('o drawer existente conserva o lado inicial por omissão', () {
    final pagina = _pagina("drawer: const Drawer(child: Text('Menu')), endDrawer: null, body: const SizedBox()");
    expect(_gavetas(pagina).single.props.containsKey('Side'), isFalse);
    expect(pagina.todos.where((t) => t.contains('endDrawer')), isEmpty);
  });

  test(
    'o .g.dart usa TDrawerSide.dsEnd apenas para a gaveta do fim',
    () {
      final pagina = _pagina('drawer: const Drawer(), endDrawer: const Drawer(), body: const SizedBox()');
      final codigo = generateFormBase(pagina.form);
      expect('.side = TDrawerSide.dsEnd'.allMatches(codigo), hasLength(1));
      expect(codigo, isNot(contains('.side = TDrawerSide.dsStart')));
    },
    skip: metaOf('TDrawer').prop('Side') == null ? 'Requer o runtime do lote 65b.' : false,
  );
}
