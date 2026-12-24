// Os ícones próprios da paleta (m6-plataformas-1-3-3, fatia 1): pictogramas nossos, desenhados com
// traços numa grelha de 24 × 24 em duas cores (o traço e o realce do tema), para os componentes das
// páginas Standard e Data. Um tipo sem pictograma usa o ícone do Material de antes (o radIcons).
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/ide/component_icons.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('todos os componentes têm pictograma próprio (fatia 1: Standard e Data; fatia 2: o resto)', () {
    final semGlifo = [
      for (final m in radComponents)
        if (!hasRadGlyph(m.type)) m.type,
    ];
    expect(semGlifo, isEmpty);
    expect(hasRadGlyph('TForm'), isTrue, reason: 'o formulário também (o inspetor mostra-o)');
    expect(hasRadGlyph('TItemGrid'), isTrue, reason: 'a grelha com modelo de item (m7-importador-100-9)');
  });

  test('só há pictogramas de componentes que existem', () {
    for (final t in radGlyphTypes) {
      expect(radMeta.containsKey(t) || t == 'TForm', isTrue, reason: t);
    }
  });

  testWidgets('com pictograma: desenha-o no tamanho pedido, sem o ícone do Material', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Center(child: RadComponentIcon('TButton', size: 24))));
    expect(find.byType(CustomPaint), findsWidgets);
    expect(find.byIcon(radIcons['TButton']!), findsNothing);
    expect(tester.getSize(find.byType(RadComponentIcon)), const Size(24, 24));
    expect(tester.takeException(), isNull);
  });

  testWidgets('um tipo sem pictograma (um componente de fora): um ícone do Material de reserva', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Center(child: RadComponentIcon('TNaoExiste', size: 18))));
    expect(find.byIcon(Icons.widgets_outlined), findsOneWidget);
  });

  testWidgets('desenha-se em todos os tamanhos, com as cores dadas, sem erros', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Wrap(children: [
        for (final t in radGlyphTypes)
          for (final s in [16.0, 18.0, 32.0]) RadComponentIcon(t, size: s, color: Colors.black, accent: Colors.blue),
      ]),
    ));
    expect(tester.takeException(), isNull);
    expect(find.byType(RadComponentIcon), findsNWidgets(radGlyphTypes.length * 3));
  });
}
