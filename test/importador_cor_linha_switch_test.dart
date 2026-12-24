import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart' show TFormView;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a linha conserva o vermelho dentro do Material da amostra switch_list_tile.snippet.0', (tester) async {
    final ecra = importFlutterSource('''
import 'package:material_ui/material_ui.dart';
class Exemplo extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.green,
    child: Material(child: SwitchListTile(
      tileColor: Colors.red,
      title: const Text('SwitchListTile with red background'),
      value: true,
      onChanged: (bool value) {},
    )),
  );
}
''').screens.single;
    final doc = FormDoc(root: ecra.form, code: ecra.code);
    addTearDown(doc.code.dispose);
    addTearDown(doc.codeFocus.dispose);
    addTearDown(tester.view.reset);
    for (final tamanho in [const Size(400, 1000), const Size(1280, 900)]) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = tamanho;
      await tester.pumpWidget(MaterialApp(home: ColoredBox(
        color: Colors.green,
        child: Material(child: SwitchListTile(
          title: const Text('SwitchListTile with red background'),
          tileColor: Colors.red, value: true, onChanged: (_) {},
        )),
      )));
      final referencia = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
      expect(referencia.tileColor?.toARGB32(), 0xfff44336);
      await tester.pumpWidget(MaterialApp(home: TFormView(form: doc.mirrorForm)));
      await tester.pump();
      final linha = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
      expect(linha.tileColor?.toARGB32(), referencia.tileColor?.toARGB32());
      expect(linha.value, referencia.value);
      expect(find.text('SwitchListTile with red background'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
