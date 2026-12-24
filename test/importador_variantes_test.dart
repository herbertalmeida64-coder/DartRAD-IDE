// m4-importador-1-2-5: as variantes literais que sobraram da 1-1-33. O IndexedStack passa a um painel de estados
// (um componente por filho, só o do índice à vista) e o VerticalDivider a um divisor vertical na linha.
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _one(String fields, String body, {String? bar}) => importFlutterSource("""
import 'package:flutter/material.dart';

class Variantes extends StatefulWidget {
  const Variantes({super.key});
  @override
  State<Variantes> createState() => _VariantesState();
}

class _VariantesState extends State<Variantes> {
  $fields

  @override
  Widget build(BuildContext context) => Scaffold(body: $body${bar == null ? '' : ', bottomNavigationBar: $bar'});
}
""").screens.firstWhere((s) => s.className == 'Variantes');

String _dump(ImportedScreen s) => s.form.descendants.map((c) => '${c.type} ${c.name} ${c.props}').join('\n');

void main() {
  test('IndexedStack: um painel de estados com um filho por índice, todos criados, só o do índice à vista', () {
    final s = _one('int separador = 0;', '''IndexedStack(index: separador, children: const [
      Text('Início'),
      Text('Pesquisa'),
      Text('Perfil'),
    ])''');
    expect(s.hosted, 0, reason: _dump(s));
    final estados = s.form.descendants.where((c) => c.name.startsWith('EstadosPagina')).toList();
    expect(estados, hasLength(1), reason: _dump(s));
    expect(estados.single.children, hasLength(3));
    // (o ramo à vista calcula-se uma vez, pelo índice; um índice fora da lista não mostra nenhum)
    expect(s.code, contains('(separador) == 0'), reason: s.code);
    expect(s.code, contains('(separador) == 2'), reason: s.code);
    expect(s.todos.join('\n'), contains('O IndexedStack passou a um painel de estados'));
  });

  test('IndexedStack com os filhos de um for ou com outro alinhamento fica como estava', () {
    final s = _one('int i = 0;\n  final paginas = const [Text(\'A\'), Text(\'B\')];',
        "IndexedStack(index: i, alignment: Alignment.bottomRight, children: paginas)");
    expect(s.form.descendants.where((c) => c.name.startsWith('EstadosPagina')), isEmpty, reason: _dump(s));
  });

  test('VerticalDivider numa linha: um divisor com a largura dele, esticado na altura, com a linha ao meio', () {
    final s = _one('', '''Row(children: const [
      Text('Esquerda'),
      VerticalDivider(width: 20, thickness: 2, color: Colors.red),
      Text('Direita'),
    ])''');
    expect(s.hosted, 0, reason: _dump(s));
    final divisor = s.form.descendants.firstWhere((c) => c.name.startsWith('Divisor'), orElse: () => throw _dump(s));
    expect(divisor.props['Width'], 20);
    expect(divisor.props['AlignSelf'], 'asStretch');
    final linha = divisor.children.single;
    expect(linha.props['Width'], 2);
    expect(linha.props['AlignSelf'], 'asStretch');
  });

  test('Badge no ícone de um destino da barra: o Badge do TNavItem, escrito ou calculado', () {
    // (a NavigationBar só passa a TNavigationBar no bottomNavigationBar do Scaffold)
    final s = _one('int porLer = 3;', "Text('x')", bar: '''NavigationBar(destinations: [
        NavigationDestination(icon: Badge(label: Text('2'), child: Icon(Icons.mail)), label: 'Correio'),
        NavigationDestination(icon: Badge.count(count: 5, child: Icon(Icons.chat)), label: 'Conversas'),
        NavigationDestination(icon: Badge(label: Text('\$porLer'), child: Icon(Icons.notifications)), label: 'Avisos'),
        const NavigationDestination(icon: Icon(Icons.person), label: 'Perfil'),
      ])''');
    final itens = s.form.descendants.where((c) => c.type == 'TNavItem').toList();
    expect(itens, hasLength(4), reason: _dump(s));
    expect(itens[0].props['Badge'], '2');
    expect(itens[0].props['Icon'], 'mail');
    expect(itens[1].props['Badge'], '5');
    expect(itens[2].props.containsKey('Badge'), isFalse);
    expect(s.code, contains(".badge = '\${'\$porLer'}';"), reason: s.code);
    expect(itens[3].props.containsKey('Badge'), isFalse);
  });

  test('um Badge sem rótulo (o ponto) fica como estava: a barra não se converte', () {
    final s = _one('', "Text('x')", bar: '''NavigationBar(destinations: const [
        NavigationDestination(icon: Badge(child: Icon(Icons.mail)), label: 'Correio'),
        NavigationDestination(icon: Icon(Icons.person), label: 'Perfil'),
      ])''');
    expect(s.form.descendants.where((c) => c.type == 'TNavItem'), isEmpty, reason: _dump(s));
  });
}
