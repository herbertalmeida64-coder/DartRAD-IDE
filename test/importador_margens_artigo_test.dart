import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart' show TFormView;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (esquerda, direita) in [(20, 2), (2, 20), (10, 10)]) {
    testWidgets('a coluna do artigo conserva as margens $esquerda e $direita', (tester) async {
      final titulo = List.filled(90, 'artigo').join(' ');
      final painel = '''
Padding(padding: const EdgeInsets.fromLTRB($esquerda, 0, $direita, 0),
  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Text('$titulo', maxLines: 2, overflow: TextOverflow.ellipsis),
  ]),
)''';
      final flexivel = esquerda < direita;
      final expandido = flexivel ? 'Flexible(fit: FlexFit.tight, child: ($painel))' : 'Expanded(child: $painel)';
      final pagina = importFlutterSource('''
import 'package:flutter/material.dart';
class Pagina extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(body: Row(children: [
    Container(width: 100, height: 100, color: Colors.pink),
    $expandido,
  ]));
}
''').screens.single;
      final doc = FormDoc(root: pagina.form, code: pagina.code);
      addTearDown(doc.code.dispose);
      addTearDown(doc.codeFocus.dispose);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final tamanho in [const Size(400, 1000), const Size(1280, 900)]) {
        await tester.binding.setSurfaceSize(tamanho);
        final painelOriginal = Padding(
          padding: EdgeInsets.fromLTRB(esquerda.toDouble(), 0, direita.toDouble(), 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(titulo, maxLines: 2, overflow: TextOverflow.ellipsis),
          ]),
        );
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: Row(children: [
          Container(width: 100, height: 100, color: Colors.pink),
          if (flexivel) Flexible(fit: FlexFit.tight, child: painelOriginal) else Expanded(child: painelOriginal),
        ]))));
        final original = tester.getRect(find.text(titulo));
        expect(original.left, 100 + esquerda);
        expect(original.right, tamanho.width - direita);
        await tester.pumpWidget(MaterialApp(home: TFormView(form: doc.mirrorForm)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final copia = tester.getRect(find.text(titulo));
        expect(copia.left, closeTo(original.left, 0.01));
        expect(copia.right, closeTo(original.right, 0.01));
      }
    });
  }
}
