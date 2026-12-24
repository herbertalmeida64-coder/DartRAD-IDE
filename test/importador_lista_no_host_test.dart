// m4-importador-1-3-17 (resto): os filhos de uma Row ou de um Wrap que não são uma lista fixa
// (`children: List.generate(3, …)`) vão para um TWidgetHost. O host desenhava-os sempre numa coluna
// esticada: no material_ui (FormActionChoiceExample, FormChipApp2) os três ChoiceChip do Wrap ficavam
// uns por baixo dos outros (144 px em vez de 48), e o «Choose an item» de cima subia 48 px (a coluna
// centrada ficava mais alta): «Text → TLabel, altura de linha», y −48. O host desenha-os agora como o
// pai os punha: num Wrap (com o spacing e o runSpacing escritos) ou numa Row.
@Timeout(Duration(minutes: 2))
library;

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

/// O caso real (choice_chip.0.dart do material_ui, sem o cabeçalho de licença: importa o pacote
/// material_ui e usa os atalhos `.start`/`.center`), com o [pai] dos chips no lugar do
/// `Wrap(spacing: 5.0,` do original.
String _fonte(String pai) => '''
import 'package:material_ui/material_ui.dart';

/// Flutter code sample for [ChoiceChip].

void main() => runApp(const ChipApp());

class ChipApp extends StatelessWidget {
  const ChipApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(colorSchemeSeed: const Color(0xff6750a4)),
      home: const ActionChoiceExample(),
    );
  }
}

class ActionChoiceExample extends StatefulWidget {
  const ActionChoiceExample({super.key});

  @override
  State<ActionChoiceExample> createState() => _ActionChoiceExampleState();
}

class _ActionChoiceExampleState extends State<ActionChoiceExample> {
  int? _value = 1;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('ActionChoice Sample')),
      body: Center(
        child: Column(
          crossAxisAlignment: .start,
          mainAxisAlignment: .center,
          children: <Widget>[
            Text('Choose an item', style: textTheme.labelLarge),
            const SizedBox(height: 10.0),
            $pai
              children: List<Widget>.generate(3, (int index) {
                return ChoiceChip(
                  label: Text('Item \$index'),
                  selected: _value == index,
                  onSelected: (bool selected) {
                    setState(() {
                      _value = selected ? index : null;
                    });
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
''';

/// O ecrã do exemplo (o outro é o da app, um TFormHost).
ImportedScreen _ecra(String fonte) =>
    importFlutterSource(fonte).screens.firstWhere((s) => s.form.name == 'FormActionChoiceExample');

/// O código do builder do host dos chips.
String _host(String pai) {
  final s = _ecra(_fonte(pai));
  final linha = s.code.split('\n').firstWhere((l) => l.contains('.builder = ') && l.contains('List<Widget>.generate'),
      orElse: () => fail('sem o host dos chips:\n${s.code}'));
  return linha;
}

void main() {
  test('num Wrap, os filhos calculados desenham-se num Wrap com o spacing escrito, não numa coluna', () {
    final h = _host('Wrap(spacing: 5.0, runSpacing: 4.0, ');
    expect(h, contains('Wrap(spacing: 5, runSpacing: 4, children: List<Widget>.generate('), reason: h);
    expect(h, isNot(contains('Column(')), reason: h);
  });

  test('num Wrap sem spacing, o Wrap fica sem ele (o 0 do Flutter)', () {
    final h = _host('Wrap(');
    expect(h, contains('Wrap(children: List<Widget>.generate('), reason: h);
  });

  test('numa Row, os filhos calculados desenham-se numa Row do tamanho deles', () {
    final h = _host('Row(spacing: 8, ');
    expect(h, contains('Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: List<Widget>.generate('), reason: h);
    expect(h, isNot(contains('Column(')), reason: h);
  });

  test('numa Column fica a coluna esticada de antes', () {
    final h = _host('Column(');
    expect(h, contains('Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: List<Widget>.generate('),
        reason: h);
  });
}
