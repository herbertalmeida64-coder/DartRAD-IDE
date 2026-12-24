// Fila do Líder (10/12), melhoria do relatório de componentes: o TChip ganha os tipos ckChoice (o
// ChoiceChip do Flutter: escolher um de vários, com o Checked) e ckInput (o InputChip: uma entrada
// com o «x» de apagar, o evento OnDelete), e o importador converte o ChoiceChip e o InputChip
// escritos como os outros chips. Antes ficavam num TWidgetHost.
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

String _screen(String chips) => '''
import 'package:flutter/material.dart';

class Filtros extends StatefulWidget {
  const Filtros({super.key});
  @override
  State<Filtros> createState() => _FiltrosState();
}

class _FiltrosState extends State<Filtros> {
  bool grande = false;
  final tags = <String>['azul'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Wrap(children: [$chips]));
  }
}
''';

ImportedScreen _import(String chips) => importFlutterSource(_screen(chips)).screens.single;

List<CompModel> _all(ImportedScreen s, String type) => s.form.descendants.where((c) => c.type == type).toList();

void main() {
  group('importador', () {
    test('ChoiceChip: TChip ckChoice com o Checked do estado e o onSelected no OnClick', () {
      final s = _import(
        "ChoiceChip(label: const Text('Grande'), selected: grande, onSelected: (v) => setState(() => grande = v))",
      );
      expect(s.code, isNot(contains('=> ChoiceChip(')));
      final c = _all(s, 'TChip').single;
      expect(c.props['Kind'], 'ckChoice');
      final n = c.name[0].toLowerCase() + c.name.substring(1);
      expect(s.code, contains('$n.checked = grande;'));
      expect(c.events['OnClick'], isNotNull);
    });

    test('InputChip: TChip ckInput com o OnClick e o OnDelete (o «x»)', () {
      final s = _import(
        "InputChip(label: const Text('azul'), avatar: const Icon(Icons.label), onPressed: () {}, "
        "onDeleted: () => setState(() => tags.remove('azul')))",
      );
      expect(s.code, isNot(contains('=> InputChip(')));
      final c = _all(s, 'TChip').single;
      expect(c.props['Kind'], 'ckInput');
      expect(c.props['Icon'], 'label');
      expect(c.events['OnClick'], isNotNull);
      expect(c.events['OnDelete'], isNotNull);
    });

    test('o que o TChip não mostra fica no host (a cor do escolhido)', () {
      final s = _import(
        "ChoiceChip(label: const Text('A'), selected: grande, selectedColor: Colors.red, onSelected: (v) {})",
      );
      expect(s.code, contains('=> ChoiceChip('));
    });
  });

  group('runtime', () {
    test('o meta e a ajuda conhecem os tipos novos e o OnDelete', () {
      expect(radEnumNames['TChipKind'], ['ckLabel', 'ckAction', 'ckFilter', 'ckChoice', 'ckInput']);
      expect(metaOf('TChip').events, contains('OnDelete'));
      expect(eventHelp('TChip', 'OnDelete'), isNotEmpty);
      expect(eventHelp('TChip', 'OnDelete', lang: 'en'), isNotEmpty);
      expect(propHelp('TChip', 'Kind'), contains('ckChoice'));
      expect(propHelp('TChip', 'Kind', lang: 'en'), contains('ckInput'));
    });

    Future<void> pump(WidgetTester tester, TChip chip) async {
      await tester.pumpWidget(MaterialApp(home: Material(child: Center(child: Builder(builder: chip.build)))));
      await tester.pumpAndSettle();
    }

    for (final metrics in [true, false]) {
      testWidgets('ckChoice (FlutterMetrics $metrics): o ChoiceChip; tocar liga o Checked e corre o OnClick', (tester) async {
        var n = 0;
        final chip = TChip()
          ..caption = 'Grande'
          ..kind = TChipKind.ckChoice
          ..flutterMetrics = metrics;
        chip.onClick = (_) => n++;
        await pump(tester, chip);
        expect(find.byType(ChoiceChip), findsOneWidget);
        await tester.tap(find.text('Grande'));
        await tester.pumpAndSettle();
        expect(chip.checked, isTrue);
        expect(n, 1);
      });

      testWidgets('ckInput (FlutterMetrics $metrics): o InputChip; o «x» corre o OnDelete', (tester) async {
        var apagou = 0;
        final chip = TChip()
          ..caption = 'azul'
          ..kind = TChipKind.ckInput
          ..flutterMetrics = metrics;
        chip.onDelete = (_) => apagou++;
        await pump(tester, chip);
        expect(find.byType(InputChip), findsOneWidget);
        await tester.tap(find.byTooltip('Delete'));
        await tester.pumpAndSettle();
        expect(apagou, 1);
      });
    }
  });
}
