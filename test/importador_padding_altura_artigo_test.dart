import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart' show TFormView;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (nome, insets, exterior, altura) in [
    ('margem simétrica exterior', 'const .symmetric(vertical: 10)', true, 120.0),
    ('margem exterior desigual', 'const EdgeInsets.only(top: 3, bottom: 11)', true, 114.0),
    ('margem interior', 'const EdgeInsets.symmetric(vertical: 10)', false, 100.0),
  ]) {
    testWidgets('a altura do artigo inclui a $nome no sítio certo', (tester) async {
      String artigo(String titulo) {
        final linha = "Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.book), Text('$titulo')])";
        return exterior
            ? 'Padding(padding: $insets, child: SizedBox(height: 100, child: $linha))'
            : 'SizedBox(height: 100, child: Padding(padding: $insets, child: $linha))';
      }

      final pagina = importFlutterSource('''
import 'package:flutter/material.dart';
class Pagina extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(body: ListView(
    children: [${artigo('Primeiro')}, ${artigo('Segundo')}],
  ));
}
''').screens.single;
      final doc = FormDoc(root: pagina.form, code: pagina.code);
      addTearDown(doc.code.dispose);
      addTearDown(doc.codeFocus.dispose);
      await tester.pumpWidget(MaterialApp(home: TFormView(form: doc.mirrorForm)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final primeiro = tester.getTopLeft(find.text('Primeiro')).dy;
      final segundo = tester.getTopLeft(find.text('Segundo')).dy;
      expect(segundo - primeiro, closeTo(altura, 0.01));
    });
  }
}
