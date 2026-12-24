import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart' show TFormView, TListTile, radTheme;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final largura in <double?>[null, 260]) {
    testWidgets('a caixa centrada do material_ui respeita a largura ${largura ?? "disponível"}', (tester) async {
      // Corpo de checkbox_list_tile.0.dart. O controlo secundário e a caixa
      // disputavam a largura de omissão da linha nos dois formulários da amostra.
      const linha = """
CheckboxListTile(
  title: const Text('Animate Slowly'),
  value: timeDilation != 1.0,
  onChanged: (bool? value) { setState(() { timeDilation = value! ? 10.0 : 1.0; }); },
  secondary: const Icon(Icons.hourglass_empty),
)""";
      final filho = largura == null ? linha : 'SizedBox(width: $largura, child: $linha)';
      final ecra = importFlutterSource('''
import 'package:flutter/scheduler.dart' show timeDilation;
import 'package:material_ui/material_ui.dart';
class Pagina extends StatefulWidget {
  const Pagina({super.key});
  @override
  State<Pagina> createState() => _PaginaState();
}
class _PaginaState extends State<Pagina> {
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: $filho));
}
''').screens.single;
      final modelo = ecra.form.descendants.singleWhere((c) => c.type == 'TListTile');
      final doc = FormDoc(root: ecra.form, code: ecra.code);
      addTearDown(doc.code.dispose);
      addTearDown(doc.codeFocus.dispose);
      addTearDown(tester.view.reset);
      final controlo = doc.mirror[modelo]! as TListTile;
      final original = CheckboxListTile(
        title: const Text('Animate Slowly'),
        value: false,
        onChanged: (_) {},
        secondary: const Icon(Icons.hourglass_empty),
      );
      final caixa = find.byType(CheckboxListTile);
      for (final tamanho in [const Size(400, 1000), const Size(1280, 900)]) {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = tamanho;
        await tester.pumpWidget(MaterialApp(home: Scaffold(
          body: Center(child: largura == null ? original : SizedBox(width: largura, child: original)),
        )));
        await tester.pumpAndSettle();
        final esperado = tester.getRect(caixa);
        expect(esperado.width, largura ?? tamanho.width);
        await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: doc.mirrorForm)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(tester.getRect(caixa), esperado);
        final marcado = controlo.checked;
        await tester.tap(find.text('Animate Slowly'));
        await tester.pumpAndSettle();
        expect(controlo.checked, !marcado);
      }
    });
  }
}
