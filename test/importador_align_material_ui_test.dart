import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

// O Align que solta as restrições do corpo não é um widget do original.
// Usamos um filho opaco para distinguir este caminho da conversão nativa.
ImportedScreen _pagina(String corpo) => importFlutterSource('''
import 'package:material_ui/material_ui.dart';
import 'package:oficina/pecas.dart';

class Oficina extends StatelessWidget {
  const Oficina({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(home: Scaffold(body: $corpo));
}
''').screens.single;

void main() {
  for (final (raiz, corpo) in [
    ('PainelOpaco', 'PainelOpaco()'),
    ('Center', 'Center(child: PainelOpaco())'),
    ('SafeArea', 'SafeArea(child: PainelOpaco())'),
    ('Padding', 'Padding(padding: EdgeInsets.all(12), child: PainelOpaco())'),
    ('Column', 'Column(children: [Spacer(), PainelOpaco(), Spacer()])'),
  ]) {
    test('material_ui identifica $raiz antes de envolver o corpo em Align', () {
      final ecra = _pagina(corpo);
      final host = ecra.form.descendants.singleWhere((c) => c.type == 'TWidgetHost');
      expect(host.prop('Align'), 'alClient');
      expect(ecra.hostRoots.single.widget, raiz);
      expect(ecra.code, contains('Align(alignment: Alignment.topLeft, child: $corpo)'));
    });
  }

  test('o alinhamento explícito do filho não é o alinhamento do corpo', () {
    const corpo = 'Align(alignment: Alignment.bottomRight, child: PainelOpaco())';
    final ecra = _pagina(corpo);
    expect(ecra.hostRoots.single.widget, 'Align');
    expect(ecra.code, contains('Align(alignment: Alignment.topLeft, child: $corpo)'));
  });
}
