// m4-importador-1-2-23 (ElevatedButton): `ElevatedButton.icon(icon: Icon(c ? Icons.a : Icons.b), …)` ficava sem
// ícone e sem aviso (o _iconName só vê `Icons.x` e a conversão do IconButton é que mandava o ícone que depende do
// estado para o _updateTexts). No material_ui_example (AppBar 2: «shadow color») o ícone faltava e o botão saía
// 18 px mais estreito (151,3 → 133,3), com o texto 9 à esquerda. O mesmo vale para os outros botões .icon.
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

String _src(String button) =>
    '''
import 'package:flutter/material.dart';

class Botoes extends StatefulWidget {
  const Botoes({super.key});
  @override
  State<Botoes> createState() => _BotoesState();
}

class _BotoesState extends State<Botoes> {
  bool _sombra = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: $button,
      ),
    );
  }
}
''';

ImportedScreen _import(String button) => importFlutterSource(_src(button)).screens.single;

void main() {
  group('o ícone de um botão .icon que depende do estado', () {
    test('ElevatedButton.icon com Icon(c ? a : b): vai para o código e o botão tem o texto', () {
      final s = _import('''ElevatedButton.icon(
          onPressed: () => setState(() => _sombra = !_sombra),
          icon: Icon(_sombra ? Icons.visibility_off : Icons.visibility),
          label: const Text('shadow color'),
        )''');
      expect(s.code, contains('.icon = _sombra ? Icons.visibility_off : Icons.visibility;'));
      final b = s.form.descendants.firstWhere((c) => c.type == 'TButton');
      expect(b.prop('Caption'), 'shadow color');
    });

    test('FilledButton.icon, OutlinedButton.icon e TextButton.icon fazem o mesmo', () {
      for (final k in ['FilledButton', 'OutlinedButton', 'TextButton']) {
        final s = _import('''$k.icon(
          onPressed: () {},
          icon: Icon(_sombra ? Icons.visibility_off : Icons.visibility),
          label: const Text('x'),
        )''');
        expect(s.code, contains('.icon = _sombra ? Icons.visibility_off : Icons.visibility;'), reason: k);
      }
    });

    test('um ícone fixo continua a ser a propriedade Icon, sem linha no código', () {
      final s = _import('''ElevatedButton.icon(
          onPressed: () {},
          icon: const Icon(Icons.visibility),
          label: const Text('x'),
        )''');
      final b = s.form.descendants.firstWhere((c) => c.type == 'TButton');
      expect(b.prop('Icon'), 'visibility');
      expect(s.code, isNot(contains('.icon = ')));
    });

    test('um ícone que não é calculável fica sem ícone e com aviso (como no IconButton)', () {
      final s = _import('''ElevatedButton.icon(
          onPressed: () {},
          icon: buildIcon(),
          label: const Text('x'),
        )''');
      final b = s.form.descendants.firstWhere((c) => c.type == 'TButton');
      expect(b.prop('Icon') == null || b.prop('Icon') == '', isTrue);
      expect(s.todos.any((t) => t.contains('ícone')), isTrue);
    });
  });
}
