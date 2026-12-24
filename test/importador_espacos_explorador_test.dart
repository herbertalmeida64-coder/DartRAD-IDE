import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart' show TFormView, radTheme;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _pagina(String corpo) => importFlutterSource('''
import 'package:flutter/material.dart';
class Pagina extends StatelessWidget {
  const Pagina({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(body: $corpo);
}
''').screens.single;

void main() {
  testWidgets('a página inicial põe os dois botões nos mesmos sítios que a coluna com pesos 3, 1, 3', (tester) async {
    final pagina = _pagina("""
Center(child: Column(children: [
  const Spacer(flex: 3),
  FilledButton(onPressed: () {}, child: const Text('TableView Explorer')),
  const Spacer(),
  FilledButton(onPressed: () {}, child: const Text('TreeView Explorer')),
  const Spacer(flex: 3),
]))""");
    final doc = FormDoc(root: pagina.form, code: pagina.code);
    addTearDown(doc.code.dispose);
    addTearDown(doc.codeFocus.dispose);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final tamanho in [const Size(400, 1000), const Size(1280, 900)]) {
      await tester.binding.setSurfaceSize(tamanho);
      final original = Scaffold(body: Center(child: Column(children: [
        const Spacer(flex: 3),
        FilledButton(onPressed: () {}, child: const Text('TableView Explorer')),
        const Spacer(),
        FilledButton(onPressed: () {}, child: const Text('TreeView Explorer')),
        const Spacer(flex: 3),
      ])));
      final temaOriginal = ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.purple),
        appBarTheme: AppBarTheme(backgroundColor: Colors.purple[50]),
      );
      await tester.pumpWidget(MaterialApp(theme: temaOriginal, home: original));
      await tester.pumpAndSettle();
      const titulos = ['TableView Explorer', 'TreeView Explorer'];
      final posicoes = [for (final titulo in titulos) tester.getCenter(find.text(titulo)).dy];
      final botoes = find.byType(FilledButton);
      expect(botoes, findsNWidgets(titulos.length));
      final alturas = [for (var i = 0; i < titulos.length; i++) tester.getSize(botoes.at(i)).height];
      await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: doc.mirrorForm)));
      await tester.pumpAndSettle();
      for (var i = 0; i < titulos.length; i++) {
        expect(tester.getSize(botoes.at(i)).height, alturas[i]);
        expect(tester.getCenter(find.text(titulos[i])).dy, closeTo(posicoes[i], 1), reason: '$tamanho, ${titulos[i]}');
      }
    }
  });

  test('numa linha o peso explícito fica no painel e o espaço sem peso mantém a omissão', () {
    final pagina = _pagina('const Row(children: [Spacer(), Text("Árvore"), Spacer(flex: 4)])');
    final espacos = pagina.form.descendants.where((c) => c.name.startsWith('Spacer')).toList();
    expect(espacos.map((c) => c.props['Align']), ['alClient', 'alClient']);
    expect(espacos.map((c) => c.props['Flex']), [null, 4]);
  });
}
