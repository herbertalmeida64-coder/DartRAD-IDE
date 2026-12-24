// m4-importador-1-2-23 (2.ª metade): o SegmentedButton do material_ui_example (FormSegmentedButtons) ficava 42 px
// acima do original porque o `padding: const .only(top: 50)` (atalho do ponto do Dart 3.10) não era lido e o
// ecrã ficava com a margem de omissão. Com os atalhos lidos (m4-importador-1-2-29), o SegmentedButton tem de
// dar o MESMO desenho com o atalho e com a forma por extenso, e o desvio de 50 tem de chegar ao desenho.
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

String _src(String padding) =>
    '''
import 'package:flutter/material.dart';

enum Calendar { day, week, month }

class Segmentos extends StatefulWidget {
  const Segmentos({super.key});

  @override
  State<Segmentos> createState() => _SegmentosState();
}

class _SegmentosState extends State<Segmentos> {
  Calendar view = Calendar.day;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: $padding,
          child: SegmentedButton<Calendar>(
            segments: const <ButtonSegment<Calendar>>[
              ButtonSegment<Calendar>(value: Calendar.day, label: Text('Day')),
              ButtonSegment<Calendar>(value: Calendar.week, label: Text('Week')),
              ButtonSegment<Calendar>(value: Calendar.month, label: Text('Month')),
            ],
            selected: <Calendar>{view},
            onSelectionChanged: (Set<Calendar> s) => setState(() => view = s.first),
          ),
        ),
      ),
    );
  }
}
''';

List<CompModel> _comps(String padding) => importFlutterSource(_src(padding)).screens.single.form.descendants.toList();

void main() {
  test('SegmentedButton sob Padding: o atalho .only(top: 50) dá o mesmo desenho que a forma por extenso', () {
    final extenso = _comps('const EdgeInsets.only(top: 50)');
    final atalho = _comps('const .only(top: 50)');
    expect(extenso.any((c) => c.type == 'TSegmentedButton'), isTrue, reason: 'o SegmentedButton é convertido, não é host');
    expect([for (final c in atalho) '${c.type} ${c.name} ${c.props}'], [for (final c in extenso) '${c.type} ${c.name} ${c.props}']);
  });

  test('o desvio de 50 chega ao desenho (não fica o 8 de omissão)', () {
    final numeros = {
      for (final c in _comps('const .only(top: 50)'))
        for (final v in c.props.values)
          if (v is num) v,
    };
    expect(numeros, contains(50));
  });
}
