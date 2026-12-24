import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _pagina(String origem, {String cor = ''}) => importFlutterSource('''
import '$origem';
class Indicador extends StatelessWidget {
  const Indicador({super.key});
  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    $cor
    navigationBar: const CupertinoNavigationBar(middle: Text('CupertinoActivityIndicator Sample')),
    child: const Center(child: CupertinoActivityIndicator()),
  );
}
''').screens.single;

void main() {
  for (final origem in ['package:cupertino_ui/cupertino_ui.dart', 'package:flutter/cupertino.dart']) {
    test('a página isolada lê o fundo do tema de $origem', () {
      for (final argumento in ['', 'backgroundColor: null,']) {
        final ecra = _pagina(origem, cor: argumento);
        expect(ecra.form.props['PageStyle'], 'psCupertino');
        expect(ecra.form.props.containsKey('Color'), isFalse);
        expect(ecra.code, contains("import '$origem' as radCupertinoOrigem;"));
        expect(ecra.code, contains('radCupertinoOrigem.CupertinoTheme.of(context).scaffoldBackgroundColor'));
        expect(ecra.code, contains('copyWith(scaffoldBackgroundColor: fundo)'));
        expect(ecra.hostRoots.any((h) => h.widget == 'CupertinoPageScaffold'), isFalse);
      }
    });
  }

  test('a cor explícita do formulário e o fundo Material continuam editáveis', () {
    final ecra = _pagina('package:flutter/cupertino.dart', cor: 'backgroundColor: const Color(0xff191970),');
    expect(ecra.form.props['Color'], '#FF191970');
    expect(ecra.code, isNot(contains('radCupertinoOrigem')));
    final material = importFlutterSource('''
import 'package:flutter/material.dart';
class Pagina extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('Página'));
}
''').screens.single;
    expect(material.form.props['Color'], 'clSurface');
    expect(material.code, isNot(contains('radCupertinoOrigem')));
  });
}
