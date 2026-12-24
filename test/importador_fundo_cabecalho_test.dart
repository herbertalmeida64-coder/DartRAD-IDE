import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _pagina(String barra) => importFlutterSource('''
import 'package:flutter/material.dart';
class Pagina extends StatelessWidget {
  const Pagina({super.key});
  final Color tom = const Color(0xff336699);
  @override
  Widget build(BuildContext context) => Scaffold(body: CustomScrollView(slivers: [$barra]));
}
''').screens.single;

CompModel _cabecalho(ImportedScreen pagina) =>
    pagina.form.descendants.singleWhere((c) => c.type == 'TScrollHeader');

void main() {
  test('o fundo de cor cria o cabeçalho mesmo sem título flexível nem altura explícita', () {
    final pagina = _pagina("""
const SliverAppBar.medium(title: Text('Agenda'), flexibleSpace: FlexibleSpaceBar(
  collapseMode: CollapseMode.pin,
  background: ColoredBox(color: Color(0xff336699), child: SizedBox.expand()),
))""");
    final header = _cabecalho(pagina);
    expect(header.props['Caption'], 'Agenda');
    expect(header.props['FlexibleTitle'], isNot(true));
    expect(header.props['Kind'], 'shMedium');
    expect(header.props['FlexibleColor'], '#FF336699');
    expect(header.props['CollapseMode'], 'cmPin');
    for (final prop in ['Height', 'Width', 'ExpandedHeight']) {
      expect(header.props.containsKey(prop), isFalse);
    }
    expect(pagina.todos.where((n) => n.contains('background')), isEmpty);
    expect(generateFormBase(pagina.form), contains('..collapseMode = TCollapseMode.cmPin'));
  });

  test('a imagem local e a remota conservam o título e o modo de recolha', () {
    for (final (origem, caminho) in [
      ("Image.asset('assets/capa.png', fit: BoxFit.cover)", 'assets/capa.png'),
      ("Image.network('https://example.org/capa.png', fit: BoxFit.cover)", 'https://example.org/capa.png'),
    ]) {
      final pagina = _pagina("""
SliverAppBar(expandedHeight: 180, flexibleSpace: FlexibleSpaceBar(
  title: const Text('Viagens'), collapseMode: CollapseMode.none, background: $origem,
))""");
      final header = _cabecalho(pagina);
      expect(header.props['FlexibleTitle'], isTrue);
      expect(header.props['Caption'], 'Viagens');
      expect(header.props['ExpandedHeight'], 180);
      expect(header.props['BackgroundPicture'], caminho);
      expect(header.props['CollapseMode'], 'cmNone');
      expect(pagina.todos.where((n) => n.contains('ficou por converter')), isEmpty);
      final bytes = encodeForm(pagina.form);
      final reaberto = decodeForm(bytes);
      expect(encodeForm(reaberto), bytes);
      expect(generateFormBase(reaberto), contains("..backgroundPicture = '$caminho'"));
    }
  });

  test('o campo Color alimenta a cor do fundo do Container', () {
    final pagina = _pagina("""
SliverAppBar(expandedHeight: 160, flexibleSpace: FlexibleSpaceBar(background: Container(color: tom)))""");
    expect(_cabecalho(pagina).props.containsKey('BackgroundPicture'), isFalse);
    expect(pagina.code, contains('.flexibleColor = tom;'));
    expect(pagina.todos.where((n) => n.contains('background')), isEmpty);
  });

  test('a decoração simples de imagem guarda o asset e o modo parallax de omissão', () {
    final pagina = _pagina("""
const SliverAppBar(flexibleSpace: FlexibleSpaceBar(background: DecoratedBox(
  decoration: BoxDecoration(image: DecorationImage(image: AssetImage('assets/mapa.png'), fit: BoxFit.cover)),
)))""");
    final header = _cabecalho(pagina);
    expect(header.props['BackgroundPicture'], 'assets/mapa.png');
    expect(header.props.containsKey('CollapseMode'), isFalse);
    expect(pagina.todos.where((n) => n.contains('background')), isEmpty);
  });

  test('uma imagem sem fit conserva o caminho e indica o ajuste que o runtime aplica', () {
    final pagina = _pagina("SliverAppBar(flexibleSpace: FlexibleSpaceBar(background: Image.asset('capa.png')))");
    expect(_cabecalho(pagina).props['BackgroundPicture'], 'capa.png');
    expect(pagina.todos.where((n) => n.contains('BoxFit.cover')), hasLength(1));
  });

  test('um tom numerado passa pela barreira e conserva a tonalidade', () {
    final pagina = _pagina('SliverAppBar(flexibleSpace: FlexibleSpaceBar(background: Container(color: Colors.blue.shade200)))');
    expect(_cabecalho(pagina).props.containsKey('FlexibleColor'), isFalse);
    expect(pagina.code, contains('.flexibleColor = Colors.blue.shade200;'));
  });

  test('um fundo composto ou com opções sem equivalente conserva o aviso e o título', () {
    for (final fundo in [
      "Container(color: Colors.blue, child: const Text('Sobreposto'))",
      "Image.asset('assets/capa.png', fit: BoxFit.contain)",
      "Image.network('https://example.org/capa.png', headers: const {'X-Exemplo': 'demo'})",
      "Image.asset(_caminhoExterno)",
      "Container(decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle))",
    ]) {
      final pagina = _pagina("""
SliverAppBar(expandedHeight: 180, flexibleSpace: FlexibleSpaceBar(title: const Text('Catálogo'), background: $fundo))""");
      final header = _cabecalho(pagina);
      expect(header.props['Caption'], 'Catálogo');
      expect(header.props.containsKey('BackgroundPicture'), isFalse);
      expect(header.props.containsKey('FlexibleColor'), isFalse);
      expect(pagina.todos.where((n) => n.contains('background')), hasLength(1));
      expect(pagina.code, isNot(contains('_caminhoExterno')));
    }
  });
}
