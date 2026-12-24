import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

// Exemplo próprio. O botão só existe quando a página permite acrescentar itens.
String fonteLista(String filho) => '''
import 'package:flutter/material.dart';
import 'pecas.dart';

class Lista extends StatelessWidget {
  const Lista({super.key});
  @override
  Widget build(BuildContext context) => ListScaffold(
    appBarTitle: const Text('Registos'),
    body: const Text('Conteúdo'),
    floatingActionButton: permitido
        ? FloatingActionButton(
            tooltip: 'Acrescentar',
            onPressed: () { toques++; },
            child: $filho,
          )
        : null,
  );
}
''';

ImportedScreen _pagina(String filho) =>
    importFlutterSource(fonteLista(filho), sourceImport: '../original.dart').screens.single;

void main() {
  test('o ícone do botão condicional fica editável sem retirar a condição ou a ação', () {
    final s = _pagina('Icon(Icons.add, color: Colors.white)');
    final host = s.form.descendants.singleWhere((c) => c.type == 'TWidgetHost');
    final icone = host.children.single;
    expect(icone.type, 'TIcon');
    expect(icone.prop('Icon'), 'add');
    expect(icone.prop('ParentFont'), isTrue);
    expect(host.prop('Slots'), [icone.prop('Slot')]);
    expect(s.code, contains('permitido'));
    expect(s.code, contains('FloatingActionButton('));
    expect(s.code, contains("tooltip: 'Acrescentar'"));
    expect(s.code, contains('toques++'));
    expect(s.code, isNot(contains('Icon(Icons.add,')));
    final opaco = _pagina("Icon(Icons.add, color: Colors.white, semanticLabel: 'Novo')");
    expect(s.converted, opaco.converted + 1);
    expect(s.hostedWidgets, opaco.hostedWidgets - 1);
  });

  test('um botão const não admite uma chamada no lugar do ícone', () {
    const filho = 'Icon(Icons.add, color: Colors.white)';
    final fonte = fonteLista(filho)
        .replaceFirst('FloatingActionButton(', 'const FloatingActionButton(')
        .replaceFirst('onPressed: () { toques++; }', 'onPressed: null');
    final s = importFlutterSource(fonte, sourceImport: '../original.dart').screens.single;
    expect(s.code, contains('const FloatingActionButton('));
    expect(s.code, contains(filho));
    expect(s.form.descendants.where((c) => c.type == 'TIcon'), isEmpty);
  });

  test('preserva chaves, semântica, cor calculada e tamanhos explícitos', () {
    for (final filho in [
      "Icon(Icons.add, color: Colors.white, key: ValueKey('novo'))",
      "Icon(Icons.add, color: Colors.white, semanticLabel: 'Novo')",
      'Icon(Icons.add, color: Theme.of(context).primaryColor)',
      'Icon(Icons.add, color: Colors.blue.shade100)',
      'Icon(Icons.add, color: Colors.white, size: 24)',
      'Icon(Icons.add, color: Colors.white, size: 32)',
      'Icon(permitido ? Icons.add : Icons.edit, color: Colors.white)',
    ]) {
      final s = _pagina(filho);
      expect(s.code, contains(filho));
      expect(s.form.descendants.where((c) => c.type == 'TIcon'), isEmpty);
    }
  });
}
