// m4-importador-1-4-20 (Exceção 5 do lote 95): uma cor condicional (`cond ? corA : corB`) com as duas cores
// resolvíveis (do ColorScheme, `Colors.x`, constantes) passa a dar-se em código, com a mesma condição, no updateCard do
// cartão (ou no _updateTexts do formulário), em vez de ficar a do tema com a nota «Cor … não convertida». O caso é o
// _SegmentedTabs do FormBibleHome de uma app real: o ícone e o rótulo do separador escolhido mudam de cor. Uma cor
// condicional que não se resolve fica como hoje, com a nota.
@Timeout(Duration(minutes: 2))
library;

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

String _ecra(String iconColor, String textColor) => '''
import 'package:flutter/material.dart';

Color corDaApp() => const Color(0xFF123456);

class Inicio extends StatefulWidget {
  const Inicio({super.key});

  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [
        _SegmentedTabs(
          index: _tab,
          labels: const ['Ler', 'Procurar'],
          icons: const [Icons.menu_book_outlined, Icons.search],
          onSelect: (i) => setState(() => _tab = i),
        ),
      ]),
    );
  }
}

class _SegmentedTabs extends StatelessWidget {
  const _SegmentedTabs({required this.index, required this.labels, required this.icons, required this.onSelect});

  final int index;
  final List<String> labels;
  final List<IconData> icons;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(children: [
      for (var i = 0; i < labels.length; i++)
        InkWell(
          onTap: () => onSelect(i),
          child: Row(children: [
            Icon(icons[i], size: 18, color: $iconColor),
            Text(labels[i], style: TextStyle(color: $textColor)),
          ]),
        ),
    ]);
  }
}
''';

ImportedScreen _import(String iconColor, String textColor) =>
    importFlutterSource(_ecra(iconColor, textColor)).screens.firstWhere((s) => s.className == 'Inicio');

void main() {
  test('o caso do FormBibleHome: o ícone e o rótulo do separador escolhido mudam de cor, em código', () {
    final s = _import(
      'i == index ? scheme.primary : scheme.onSurfaceVariant',
      'i == index ? scheme.onSurface : scheme.onSurfaceVariant',
    );
    expect(s.code, matches(RegExp(r'\.iconColor = \(i == index\) \? clPrimary : clOnSurfaceVariant;')), reason: s.code);
    expect(s.code, matches(RegExp(r'\.fontColor = \(i == index\) \? clOnSurface : clOnSurfaceVariant;')), reason: s.code);
    expect(s.todos.where((t) => t.contains('Cor `i == index')), isEmpty, reason: s.todos.join('\n'));
  });

  test('uma cor escrita (Colors.x) de um dos lados também: o código leva a Color', () {
    final s = _import('i == index ? Colors.red : scheme.onSurfaceVariant', 'scheme.onSurface');
    expect(s.code, matches(RegExp(r'\.iconColor = \(i == index\) \? const Color\(0x[0-9A-F]{8}\) : clOnSurfaceVariant;')),
        reason: s.code);
  });

  test('uma cor condicional que não se resolve fica como hoje: com a nota e sem código', () {
    final s = _import('i == index ? corDaApp() : scheme.onSurfaceVariant', 'scheme.onSurface');
    expect(s.code, isNot(contains('.iconColor = (i == index)')), reason: s.code);
    expect(s.todos.where((t) => t.contains('Cor `i == index ? corDaApp()')), isNotEmpty, reason: s.todos.join('\n'));
  });
}
