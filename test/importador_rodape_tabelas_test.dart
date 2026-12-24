import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _pagina(String rodape, {String alinhamento = ''}) => importFlutterSource('''
import 'package:flutter/material.dart';
class Pagina extends StatefulWidget {
  const Pagina({super.key});
  @override
  State<Pagina> createState() => _PaginaState();
}
class _PaginaState extends State<Pagina> {
  int? colunas;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListView(children: const [Text('Célula editável')]),
    $alinhamento
    persistentFooterButtons: <Widget>[$rodape],
  );
}
''').screens.single;

void main() {
  test('o rodapé persistente conserva o alinhamento, os contadores e a ação que muda a tabela', () {
    final pagina = _pagina(r"""
Text('Column count is ${colunas == null ? "infinite" : colunas}'),
FilledButton(onPressed: () { setState(() { colunas = 50; }); }, child: const Text('Make columns fixed')),
""", alinhamento: 'persistentFooterAlignment: AlignmentDirectional.center,');
    final rodape = pagina.form.children.singleWhere((c) => c.props['Footer'] == 'ffCenter');
    expect(rodape.children.map((c) => c.type), ['TLabel', 'TButton']);
    expect(rodape.children.last.props['Caption'], 'Make columns fixed');
    expect(rodape.children.last.events['OnClick'], isNotEmpty);
    expect(pagina.code, contains('Column count is'));
    expect(pagina.code, contains('colunas = 50'));
    expect(pagina.form.descendants.any((c) => c.type == 'TLabel' && c.props['Caption'] == 'Célula editável'), isTrue);
  });

  test('a OverflowBar do rodapé conserva a ordem dos controlos e o corpo continua editável', () {
    final pagina = _pagina("""
OverflowBar(alignment: MainAxisAlignment.spaceEvenly, children: [
  const Text('Selection'),
  TextButton(onPressed: () {}, child: const Text('Jump to Top')),
  TextButton(onPressed: () {}, child: const Text('Add 10 Rows')),
])
""");
    final barra = pagina.form.children.singleWhere((c) => c.props['Footer'] == 'ffEnd').children.single;
    expect(barra.props['OverflowBar'], true);
    expect(barra.props['Justify'], 'fjSpaceEvenly');
    expect(barra.children.map((c) => c.props['Caption']), ['Selection', 'Jump to Top', 'Add 10 Rows']);
    expect(pagina.form.descendants.any((c) => c.type == 'TScrollBox'), isTrue);
  });

  test('um rodapé que não cabe no contrato conserva o Scaffold e só converte o corpo', () {
    for (final pagina in [
      _pagina("const Text('Contagem'), if (colunas == null) const Text('Indefinida')"),
      _pagina("const Text('Contagem')", alinhamento: 'persistentFooterAlignment: Alignment.centerLeft,'),
      _pagina("const Text('Contagem'), OverflowBar(overflowDirection: VerticalDirection.up, children: const [Text('Fim')])"),
    ]) {
      expect(pagina.form.descendants.where((c) => c.props.containsKey('Footer')), isEmpty);
      final host = pagina.form.descendants.singleWhere((c) => c.type == 'TWidgetHost');
      expect(host.children.single.type, 'TScrollBox');
      expect(pagina.form.descendants.where((c) => c.type == 'TLabel'), hasLength(1));
      expect(pagina.code, contains('persistentFooterButtons'));
      expect(pagina.code, contains('Contagem'));
    }
  });
}
