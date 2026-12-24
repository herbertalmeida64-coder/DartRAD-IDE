import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

// Host do lote 51: material_ui, bottom_sheet/show_bottom_sheet.0.dart:54.
const _registos = "const opcoes = [(Etapa.ensaio, 'Ensaiar'), (Etapa.revisao, 'Conferir')];";
const _map = r'''opcoes.map<ButtonSegment<Etapa>>(((Etapa, String) linha) {
  return ButtonSegment<Etapa>(value: linha.$1, label: Text(linha.$2));
}).toList()''';

ImportedScreen _importar(String segmentos, {String dados = _registos, String antes = '', String estilo = ''}) =>
    importFlutterSource('''
import 'package:material_ui/material_ui.dart';
enum Etapa { ensaio, revisao }
$dados
class Bancada extends StatefulWidget {
  const Bancada({super.key});
  @override
  State<Bancada> createState() => _BancadaState();
}
class _BancadaState extends State<Bancada> {
  Set<Etapa> marcados = {Etapa.revisao};
  @override
  Widget build(BuildContext context) {
    $antes
    return SegmentedButton<Etapa>(
      segments: $segmentos, selected: marcados, $estilo
      onSelectionChanged: (novos) => setState(() { marcados = novos; }),
    );
  }
}
''').screens.single;

void main() {
  test('o map da lista constante conserva a ordem dos textos e o valor da seleção', () {
    final ecra = _importar(_map);
    final controlo = ecra.form.descendants.singleWhere((c) => c.type == 'TSegmentedButton');
    expect(controlo.props['Items'], ['Ensaiar', 'Conferir']);
    expect(controlo.events['OnChange'], isNotEmpty);
    expect(ecra.code, contains('Etapa.ensaio, Etapa.revisao'));
    expect(ecra.code, contains('marcados'));
    expect(ecra.hostRoots, isEmpty);
  });

  test('um enum local fornece os nomes e os valores por ordem de declaração', () {
    final ecra = _importar('Etapa.values.map((e) => ButtonSegment(value: e, label: Text(e.name))).toList()');
    final controlo = ecra.form.descendants.singleWhere((c) => c.type == 'TSegmentedButton');
    expect(controlo.props['Items'], ['ensaio', 'revisao']);
    expect(ecra.code, contains('Etapa.values.indexOf('));
  });

  test('a barreira verifica também o valor que vem de uma constante fora do map', () {
    final ecra = _importar(_map, dados: '''
class Link { static const Etapa ensaio = Etapa.ensaio; }
const opcoes = [(Link.ensaio, 'Ensaiar'), (Etapa.revisao, 'Conferir')];
''');
    expect(ecra.hostRoots.single.widget, 'SegmentedButton');
    expect(ecra.form.descendants.any((c) => c.type == 'TSegmentedButton'), isFalse);
  });

  test('listas mutáveis, nomes tapados e funções com trabalho adicional ficam em host', () {
    for (final ecra in [
      _importar(_map, dados: _registos.replaceFirst('const', 'final')),
      _importar(_map, antes: 'final opcoes = [(Etapa.revisao, "Local")];'),
      _importar(_map.replaceFirst('return ButtonSegment', 'debugPrint("abriu"); return ButtonSegment')),
      _importar(_map.replaceFirst('label: Text(', 'enabled: false, label: Text(')),
      _importar(_map, estilo: 'style: const ButtonStyle(),'),
      _importar(_map.replaceFirst('opcoes.map', 'opcoes.reversed.map')),
    ]) {
      expect(ecra.hostRoots.single.widget, 'SegmentedButton');
      expect(ecra.hostRoots.single.cause, isNotEmpty);
    }
  });

  test('uma função do projeto que desativa os segmentos não é tratada como construtor', () {
    final ecra = importFlutterSource('''
import 'package:flutter/material.dart';
import 'package:flutter/material.dart' as sdk;
sdk.ButtonSegment<int> ButtonSegment({required int value, required Widget label}) =>
    sdk.ButtonSegment<int>(value: value, label: label, enabled: false);
const opcoes = [(1, 'Primeiro'), (2, 'Segundo')];
class Painel extends StatelessWidget {
  const Painel({super.key});
  @override
  Widget build(BuildContext context) => SegmentedButton<int>(
    selected: const {1}, onSelectionChanged: (_) {},
    segments: opcoes.map((r) => ButtonSegment(value: r.\$1, label: Text(r.\$2))).toList(),
  );
}
''').screens.single;
    expect(ecra.hostRoots.single.widget, 'SegmentedButton');
  });
}
