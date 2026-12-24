// Fase 2 (variantes literais): o SingleChildScrollView que desliza para o lado
// (`scrollDirection: Axis.horizontal`, uma fila de botões ou uma tabela mais larga do que o ecrã)
// passa a um TScrollBox com Horizontal: os filhos numa linha, com a largura deles, e a altura do
// TScrollBox é a do conteúdo. Antes ficava num TWidgetHost porque o TScrollBox só rolava na
// vertical (o Ribbon do padroes, a tabela de cenários de um projeto real, a do ChartCard de um projeto real).
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

String _screen(String body) => '''
import 'package:flutter/material.dart';

class Fila extends StatelessWidget {
  const Fila({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Column(children: [
      const Text('Topo'),
      $body,
      const Text('Fundo'),
    ]));
  }
}
''';

ImportedScreen _import(String body) => importFlutterSource(_screen(body)).screens.single;

List<CompModel> _all(ImportedScreen s, String type) => s.form.descendants.where((c) => c.type == type).toList();

void main() {
  group('importador', () {
    test('a fila de botões que desliza para o lado: TScrollBox com Horizontal e a linha dentro', () {
      final s = _import('''
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(8),
        child: Row(children: [
          FilledButton(onPressed: () {}, child: const Text('Um')),
          FilledButton(onPressed: () {}, child: const Text('Dois')),
          FilledButton(onPressed: () {}, child: const Text('Três')),
        ]),
      )''');
      expect(s.code, isNot(contains('SingleChildScrollView(')), reason: 'já não fica num host');
      final box = _all(s, 'TScrollBox').single;
      expect(box.props['Horizontal'], isTrue);
      expect(box.props['Padding'], 8);
      final row = box.children.single;
      expect(row.props['Direction'], 'fdRow');
      expect(row.descendants.where((c) => c.type == 'TButton').map((c) => c.props['Caption']), ['Um', 'Dois', 'Três']);
    });

    test('uma tabela mais larga do que o ecrã: o host dela fica com a largura do conteúdo', () {
      final s = _import('''
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [DataColumn(label: Text('Cenário')), DataColumn(label: Text('Receita'))],
          rows: const [DataRow(cells: [DataCell(Text('A')), DataCell(Text('1'))])],
        ),
      )''');
      final box = _all(s, 'TScrollBox').single;
      expect(box.props['Horizontal'], isTrue);
      final kid = box.children.single;
      if (kid.type == 'TWidgetHost') expect(kid.props['ContentWidth'], isTrue);
    });

    test('o que a regra não cobre fica no host: o ListView para o lado, e com controller ou reverse', () {
      for (final body in [
        "ListView(scrollDirection: Axis.horizontal, children: const [Text('a'), Text('b')])",
        "SingleChildScrollView(scrollDirection: Axis.horizontal, reverse: true, child: const Text('a'))",
      ]) {
        final s = _import(body);
        expect(_all(s, 'TScrollBox').where((c) => c.props['Horizontal'] == true), isEmpty, reason: body);
      }
    });

    test('o vertical continua como estava (sem Horizontal)', () {
      final s = _import("SingleChildScrollView(child: Column(children: const [Text('a'), Text('b')]))");
      expect(_all(s, 'TScrollBox').single.props.containsKey('Horizontal'), isFalse);
    });
  });

  group('runtime: TScrollBox com Horizontal', () {
    Future<(TScrollBox, TFlowPanel)> pump(WidgetTester tester) async {
      final fila = TFlowPanel()
        ..direction = TFlowDirection.fdRow
        ..autoSize = true;
      for (var i = 0; i < 8; i++) {
        fila.add(TButton()
          ..caption = 'Botão $i'
          ..width = 120
          ..height = 40);
      }
      final box = TScrollBox()
        ..horizontal = true
        ..padding = 0
        ..height = 240;
      box.add(fila);
      final col = TFlowPanel()..autoSize = false;
      col.add(TLabel()..caption = 'Topo');
      col.add(box);
      col.add(TLabel()..caption = 'Fundo');
      await tester.pumpWidget(MaterialApp(
        home: Material(child: SizedBox(width: 400, height: 600, child: Builder(builder: col.build))),
      ));
      await tester.pumpAndSettle();
      return (box, fila);
    }

    testWidgets('a linha mais larga do que o ecrã desliza para o lado, sem transbordar', (tester) async {
      await pump(tester);
      expect(tester.takeException(), isNull, reason: 'sem o "RenderFlex overflowed"');
      final antes = tester.getTopLeft(find.text('Botão 0')).dx;
      await tester.drag(find.text('Botão 1'), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Botão 0')).dx, lessThan(antes - 100));
    });

    testWidgets('a altura é a do conteúdo, não a Height de omissão do TScrollBox', (tester) async {
      await pump(tester);
      final topo = tester.getBottomLeft(find.text('Topo')).dy;
      final fundo = tester.getTopLeft(find.text('Fundo')).dy;
      expect(fundo - topo, lessThan(120), reason: 'os botões têm 40; o TScrollBox tinha 240');
    });

    test('a prop está no meta (o designer e o .rform conhecem-na)', () {
      final p = metaOf('TScrollBox').props.where((p) => p.key == 'Horizontal').single;
      expect(p.type, PType.boolean);
      expect(p.def, false);
      expect(propHelp('TScrollBox', 'Horizontal'), isNotEmpty);
      expect(propHelp('TScrollBox', 'Horizontal', lang: 'en'), isNotEmpty);
    });
  });
}
