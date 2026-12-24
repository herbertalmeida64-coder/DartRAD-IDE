import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _pagina(String corpo) => importFlutterSource('''
import 'package:flutter/material.dart';
class Pagina extends StatelessWidget {
  const Pagina({super.key});
  final String detalhe = 'Aberto';
  @override
  Widget build(BuildContext context) => Scaffold(body: $corpo);
}
''').screens.single;

void main() {
  test('as linhas Material deixam o runtime medir a altura pelo conteúdo e densidade', () {
    final pagina = _pagina("""
Column(children: [
  const ListTile(title: Text('Uma')),
  ListTile(title: const Text('Duas'), subtitle: Text(detalhe), dense: true),
  const ListTile(title: Text('Três'), subtitle: Text('Detalhe'), isThreeLine: true),
])""");
    final linhas = pagina.form.descendants.where((c) => c.type == 'TListTile').toList();
    expect(linhas, hasLength(3));
    for (final linha in linhas) {
      expect(linha.props.containsKey('Height'), isFalse);
      expect(linha.props.containsKey('Width'), isFalse);
      expect(linha.props['Align'], 'alTop');
    }
    expect(linhas[1].props['Dense'], isTrue);
    expect(pagina.code, contains('.subtitle = detalhe;'));
    expect(linhas[2].props['ThreeLine'], isTrue);
    expect(linhas[2].props['Subtitle'], 'Detalhe');
  });

  test('o ListTile sozinho ocupa a largura disponível com a altura do conteúdo', () {
    final pagina = _pagina("const ListTile(title: Text('Uma'), leading: Icon(Icons.info))");
    final linha = pagina.form.descendants.singleWhere((c) => c.type == 'TListTile');
    expect(linha.props.containsKey('Height'), isFalse);
    expect(linha.props.containsKey('Width'), isFalse);
    expect(linha.props['Align'], isNot('alClient'));
    expect(linha.props['Align'] == 'alTop' || linha.parent?.props['AlignItems'] == 'faStretch', isTrue);
  });

  test('uma caixa, um interruptor e uma opção em ListTile também têm altura natural', () {
    final pagina = _pagina("""
ListView(children: [
  CheckboxListTile(value: true, onChanged: (v) {}, title: const Text('Caixa')),
  SwitchListTile(value: true, onChanged: (v) {}, title: const Text('Interruptor')),
  RadioListTile<String>(value: 'Aberto', groupValue: detalhe, onChanged: (v) {}, title: const Text('Opção')),
])""");
    final linhas = pagina.form.descendants.where((c) => c.type == 'TListTile').toList();
    expect(linhas.map((c) => c.props['Control']), ['tcCheckBox', 'tcSwitch', 'tcRadio']);
    for (final linha in linhas) {
      expect(linha.props.containsKey('Height'), isFalse);
      expect(linha.props.containsKey('Width'), isFalse);
    }
  });

  test('o SizedBox explícito de largura 360 e altura 25 conserva as medidas ao gravar', () {
    final pagina = _pagina("""
Column(children: [const SizedBox(width: 360, height: 25, child: ListTile(title: Text('Fixa')))])""");
    final bytes = encodeForm(pagina.form);
    final reaberto = decodeForm(bytes);
    final linha = reaberto.descendants.singleWhere((c) => c.type == 'TListTile');
    expect(linha.props['Height'], 25);
    expect(linha.props['Width'], 360);
    expect(linha.props['Align'], isNot('alTop'));
    expect(linha.props['AutoSize'], isFalse);
    expect(encodeForm(reaberto), bytes);
    expect(generateFormBase(reaberto), contains('..height = 25'));
  });
}
