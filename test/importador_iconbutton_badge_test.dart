import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _ecran(String corpo, {String barra = ''}) => importFlutterSource('''
import 'package:flutter/material.dart';
class Caixa extends StatefulWidget {
  @override
  State<Caixa> createState() => _CaixaState();
}
class _CaixaState extends State<Caixa> {
  int porLer = 2;
  void abrir() => setState(() => porLer = 0);
  @override
  Widget build(BuildContext context) => Scaffold($barra body: $corpo);
}
''').screens.firstWhere((s) => s.className == 'Caixa');

void main() {
  test('o botão mantém o ícone, a dica e a ação ao receber o distintivo', () {
    final s = _ecran("""
IconButton(icon: const Badge(label: Text('Novo'), child: Icon(Icons.mail)),
    tooltip: 'Abrir correio', onPressed: abrir)
""");
    final b = s.form.descendants.singleWhere((c) => c.type == 'TIconButton');
    expect(b.props['Badge'], 'Novo');
    expect(b.props['Icon'], 'mail');
    expect(b.props['Hint'], 'Abrir correio');
    expect(b.events['OnClick'], isNotNull);
  });

  test('a contagem original fica guardada e o runtime trata do 999+', () {
    final s = _ecran("IconButton(icon: Badge.count(count: 1007, child: Icon(Icons.inbox)), onPressed: abrir)");
    final b = s.form.descendants.singleWhere((c) => c.type == 'TIconButton');
    expect(b.props['Badge'], '1007');
    expect(b.props['Icon'], 'inbox');
  });

  test('a ação da AppBar recebe a contagem de estado pelo _updateTexts', () {
    final s = _ecran("const Text('Correio')", barra: """
appBar: AppBar(actions: [IconButton(icon: Badge.count(count: porLer, child: Icon(Icons.mail)), onPressed: abrir)]),
""");
    final b = s.form.descendants.singleWhere((c) => c.type == 'TIconButton');
    expect(b.props['InTitleBar'], isTrue);
    expect(b.props['Icon'], 'mail');
    expect(s.code, contains(r".badge = '${porLer}';"));
  });

  test('a barreira recusa uma contagem que altera o estado ao ler', () {
    final s = _ecran("IconButton(icon: Badge.count(count: ++porLer, child: Icon(Icons.mail)), onPressed: abrir)");
    expect(s.code, isNot(contains(r".badge = '${++porLer}'")));
    expect(s.todos.join('\n'), contains('.badge'));
  });

  test('uma cor própria do distintivo e uma contagem com limite próprio conservam o botão original', () {
    for (final icon in [
      "Badge(label: Text('Novo'), backgroundColor: Colors.blueAccent, child: Icon(Icons.receipt))",
      "Badge.count(count: 22, maxCount: 9, child: Icon(Icons.inbox))",
    ]) {
      final s = _ecran("IconButton(icon: $icon, onPressed: abrir)");
      expect(s.form.descendants.where((c) => c.type == 'TWidgetHost'), isNotEmpty);
      expect(s.code, contains('Badge'));
    }
  });

  test('um botão sem distintivo conserva as propriedades anteriores', () {
    final s = _ecran("IconButton(icon: const Icon(Icons.mail), onPressed: abrir)");
    final b = s.form.descendants.singleWhere((c) => c.type == 'TIconButton');
    expect(b.props['Icon'], 'mail');
    expect(b.props.containsKey('Badge'), isFalse);
    expect(s.code, isNot(contains('.badge =')));
  });

  test('um distintivo personalizado na AppBar conserva a ação e o corpo do Scaffold', () {
    const button = "IconButton(icon: Badge(label: Text('Novo'), backgroundColor: Colors.blue, "
        "child: Icon(Icons.mail)), onPressed: abrir)";
    for (final slot in ['leading: $button', "actions: [Tooltip(message: 'Correio', child: $button)]"]) {
      final s = _ecran("const Text('Mensagens')", barra: 'appBar: AppBar($slot),');
      expect(s.form.descendants.where((c) => c.type == 'TWidgetHost'), hasLength(1));
      expect(s.code, contains('backgroundColor: Colors.blue'));
      expect(s.code, contains('onPressed: abrir'));
      expect(s.code, contains("Text('Mensagens')"));
    }
  });
}
