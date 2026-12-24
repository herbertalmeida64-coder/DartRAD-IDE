import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _importar(String nome, String rodape, {String alinhamento = ''}) {
  final fonte = '''
import 'package:flutter/material.dart';
class $nome extends StatefulWidget {
  const $nome({super.key});
  @override
  State<$nome> createState() => _Estado();
}
class _Estado extends State<$nome> {
  int? limite;
  final scroll = ScrollController();
  int modo = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListView(controller: scroll, children: const [Text('Corpo da tabela')]),
    $alinhamento
    persistentFooterButtons: <Widget>[$rodape],
  );
}
''';
  return importFlutterSource(fonte).screens.singleWhere((s) => s.form.name == 'Form$nome');
}

void main() {
  test('FormInfiniteTableExample mantém os contadores e os botões editáveis', () {
    final ecra = _importar('InfiniteTableExample', r"""
Text('Colunas: ${limite ?? "infinitas"}', style: const TextStyle(fontStyle: FontStyle.italic)),
FilledButton(onPressed: () { setState(() { limite = 50; }); }, child: const Text('Fixar colunas')),
const SizedBox.square(dimension: 10),
Text('Linhas: ${limite ?? "infinitas"}'),
FilledButton(onPressed: () { setState(() { limite = null; }); }, child: const Text('Libertar linhas')),
""", alinhamento: 'persistentFooterAlignment: AlignmentDirectional.center,');
    final controlos = ecra.form.descendants;
    final rodape = ecra.form.children.singleWhere((c) => c.props['Footer'] == 'ffCenter');
    expect(rodape.children.map((c) => c.type), ['TLabel', 'TButton', 'TFlowPanel', 'TLabel', 'TButton']);
    final espaco = rodape.children[2];
    expect(espaco.props['AutoSize'], false);
    expect(espaco.props['Width'], 10);
    expect(espaco.props['Height'], 10);
    expect(rodape.children.first.props['ParentFont'], true);
    final botoes = controlos.where((c) => c.type == 'TButton');
    expect(botoes.map((c) => c.props['Caption']), ['Fixar colunas', 'Libertar linhas']);
    expect(botoes.every((c) => c.events['OnClick']?.isNotEmpty == true), isTrue);
    expect(controlos.where((c) => c.type == 'TLabel'), hasLength(3));
    expect(ecra.code, contains('Colunas:'));
    expect(ecra.code, contains('Linhas:'));
    expect(controlos.where((c) => c.type == 'TWidgetHost'), isEmpty);
  });

  test('FormTableExample mantém o seletor e as três ações na ordem do rodapé', () {
    final ecra = _importar('TableExample', """
OverflowBar(alignment: MainAxisAlignment.spaceEvenly, children: [
  Column(mainAxisSize: MainAxisSize.min, children: [
    const Text('Seleção'),
    SegmentedButton<int>(
      segments: const [ButtonSegment(value: 0, label: Text('Uma')), ButtonSegment(value: 1, label: Text('Várias'))],
      selected: <int>{modo},
      onSelectionChanged: (valores) { setState(() { modo = valores.first; }); },
    ),
  ]),
  Row(mainAxisSize: MainAxisSize.min, children: [
    TextButton(onPressed: () { scroll.jumpTo(0); }, child: const Text('Início')),
    TextButton(onPressed: () { scroll.jumpTo(scroll.position.maxScrollExtent); }, child: const Text('Fim')),
    TextButton(onPressed: () { setState(() { limite = 10; }); }, child: const Text('Adicionar linhas')),
  ]),
])
""");
    final controlos = ecra.form.descendants;
    final barra = ecra.form.children.singleWhere((c) => c.props['Footer'] == 'ffEnd').children.single;
    expect(barra.props['OverflowBar'], true);
    expect(barra.children.map((c) => c.props['Direction']), ['fdColumn', 'fdRow']);
    expect(barra.children.every((c) => c.props['ContentWidth'] == true && c.props['Align'] != 'alClient'), isTrue);
    final botoes = controlos.where((c) => c.type == 'TButton');
    expect(botoes.map((c) => c.props['Caption']), ['Início', 'Fim', 'Adicionar linhas']);
    expect(botoes.every((c) => c.events['OnClick']?.isNotEmpty == true), isTrue);
    expect(controlos.where((c) => c.type == 'TSegmentedButton').single.events['OnChange'], isNotEmpty);
    expect(controlos.where((c) => c.type == 'TLabel' && c.props['Caption'] == 'Seleção'), hasLength(1));
    expect(controlos.where((c) => c.type == 'TWidgetHost'), isEmpty);
  });
}
