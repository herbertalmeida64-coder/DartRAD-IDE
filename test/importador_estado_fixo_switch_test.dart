import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final valor in [true, false]) {
    test('a linha com value: $valor conserva o valor e propõe ${!valor} ao callback', () {
      final ecra = importFlutterSource('''
import 'package:material_ui/material_ui.dart';
class Pagina extends StatelessWidget {
  void registar(bool proposto) {}
  @override
  Widget build(BuildContext context) => SwitchListTile(
    title: const Text('Interruptor'), value: $valor, onChanged: registar,
  );
}
''').screens.single;
      final tile = ecra.form.descendants.singleWhere((c) => c.type == 'TListTile');
      expect(tile.props['Checked'] == true, valor);
      final nome = tile.name[0].toLowerCase() + tile.name.substring(1);
      final evento = tile.events['OnChange']!;
      final corpo = ecra.code.split('void $evento(').last.split('}').first;
      expect(corpo, contains('$nome.checked = $valor;'));
      expect(corpo, contains('registar(${!valor});'));
    });
  }
}
