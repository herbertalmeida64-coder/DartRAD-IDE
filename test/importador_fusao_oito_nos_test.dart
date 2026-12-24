import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/meta.dart' show lowerFirst;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('o título alternado dos indicadores e do slider conta como um título e conserva os dois estados', () {
    ImportedScreen importar(String titulo) => importFlutterSource('''
import 'package:material_ui/material_ui.dart';
class Pagina extends StatefulWidget {
  const Pagina({super.key});
  @override
  State<Pagina> createState() => _PaginaState();
}
class _PaginaState extends State<Pagina> {
  bool year2023 = true;
  @override
  Widget build(BuildContext context) => Scaffold(body: Column(children: [
    SwitchListTile(
      title: $titulo,
      value: year2023,
      onChanged: (bool value) { setState(() { year2023 = !year2023; }); },
    ),
  ]));
}
''').screens.single;

    final fixo = importar("const Text('Switch to latest M3 style')");
    final alternado = importar("year2023 ? const Text('Switch to latest M3 style') : const Text('Switch to year2023 M3 style')");
    expect(alternado.hosted, 0);
    expect(alternado.converted, fixo.converted);
    final linha = alternado.form.descendants.singleWhere((c) => c.type == 'TListTile');
    expect(linha.children, isEmpty);
    expect(linha.props['Control'], 'tcSwitch');
    final campo = lowerFirst(linha.name);
    expect(alternado.code, contains("$campo.caption = (year2023) ? 'Switch to latest M3 style' : 'Switch to year2023 M3 style';"));
    expect(alternado.code, contains('$campo.checked = year2023;'));
    expect(linha.events['OnChange'], isNotEmpty);
    expect(alternado.code, contains('year2023 = !year2023;'));
  });

  test('a linha vermelha e o título são duas conversões num único componente editável', () {
    final pagina = importFlutterSource('''
import 'package:material_ui/material_ui.dart';
class Pagina extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ColoredBox(color: Colors.green, child: Material(
    child: SwitchListTile(
      tileColor: Colors.red,
      title: const Text('SwitchListTile with red background'),
      value: true,
      onChanged: (bool value) {},
    ),
  ));
}
''').screens.single;
    expect(pagina.hosted, 0);
    expect(pagina.converted, 2);
    final linha = pagina.form.children.single;
    expect(linha.type, 'TListTile');
    expect(linha.children, isEmpty);
    expect(linha.props['Caption'], 'SwitchListTile with red background');
    expect(linha.props['Color'], '#F44336');
    expect(linha.props['Control'], 'tcSwitch');
    expect(linha.props['Checked'], isTrue);
    expect(linha.events['OnChange'], isNotEmpty);
    expect(pagina.code, contains('${lowerFirst(linha.name)}.checked = true;'));
  });
}
