// TSegmentedButton que encolhe: quando os segmentos não cabem na largura do componente,
// ficam mais estreitos e o texto passa para duas linhas, em vez de transbordar.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, TForm f, {Size size = const Size(600, 400)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      home: TFormView(form: f),
    ),
  );
  await tester.pumpAndSettle();
}

TSegmentedButton _seg(TForm f, List<String> items, {double width = 520, double height = 40}) {
  final seg = f.add(TSegmentedButton()..setBounds(10, 10, width, height));
  seg.items.assign(items);
  return seg;
}

/// O texto de cada rótulo, como foi desenhado.
RenderParagraph _paragraph(WidgetTester tester, String label) =>
    tester.renderObject<RenderParagraph>(find.descendant(of: find.text(label), matching: find.byType(RichText)));

void main() {
  testWidgets('4 segmentos que não cabem em 520 px: encolhem e o texto quebra em duas linhas', (tester) async {
    final f = TForm()..titleBar = false;
    // No tipo de letra dos testes cada letra tem 14 px: "Muito alto" são 140 px numa linha.
    const items = ['Muito alto', 'Muito baixo', 'Meio termo', 'Assim assim'];
    final seg = _seg(f, items);
    var changes = 0;
    seg.onChange = (_) => changes++;
    await _show(tester, f);
    expect(tester.takeException(), isNull);

    const area = Rect.fromLTWH(10, 10, 520, 40);
    for (final label in items) {
      final r = tester.getRect(find.text(label));
      expect(r.left, greaterThanOrEqualTo(area.left), reason: '$label sai pela esquerda');
      expect(r.right, lessThanOrEqualTo(area.right), reason: '$label sai pela direita');
      expect(r.top, greaterThanOrEqualTo(area.top), reason: '$label sai por cima');
      expect(r.bottom, lessThanOrEqualTo(area.bottom), reason: '$label sai por baixo');
      final p = _paragraph(tester, label);
      expect(p.didExceedMaxLines, isFalse, reason: '$label ficou cortado com reticências');
      expect(p.size.height, greaterThan(20), reason: '$label devia ocupar duas linhas');
    }
    // Os segmentos continuam todos com a mesma largura e dentro do componente.
    final box = tester.getRect(find.byType(RadSegmentedBar));
    expect(box.width, lessThanOrEqualTo(520));
    expect(box.left, greaterThanOrEqualTo(10));

    // E continuam a funcionar.
    await tester.tap(find.text('Assim assim'));
    await tester.pumpAndSettle();
    expect(seg.itemIndex, 3);
    expect(changes, 1);
  });

  testWidgets('um rótulo comprido entre curtos: fica com a largura que sobra, os curtos não encolhem', (tester) async {
    final f = TForm()..titleBar = false;
    const items = ['Sim', 'Nao', 'Nao sei responder'];
    final seg = _seg(f, items, width: 420);
    await _show(tester, f);
    expect(tester.takeException(), isNull);
    double width(String l) => tester.getSize(find.ancestor(of: find.text(l), matching: find.byType(TextButton))).width;
    // Com segmentos iguais (140 px cada) o comprido precisava de três linhas e cortava.
    expect(_paragraph(tester, 'Nao sei responder').didExceedMaxLines, isFalse);
    expect(width('Nao sei responder'), greaterThan(width('Sim') * 2));
    expect(width('Sim'), width('Nao'));
    for (final l in ['Sim', 'Nao']) {
      expect(_paragraph(tester, l).size.height, lessThanOrEqualTo(20), reason: '$l numa linha');
      expect(_paragraph(tester, l).didExceedMaxLines, isFalse);
    }
    expect(tester.getRect(find.byType(RadSegmentedBar)).right, lessThanOrEqualTo(430.0));

    // Escolher outra opção (o ✓ muda de sítio) não mexe nas larguras.
    final before = [for (final l in items) width(l)];
    await tester.tap(find.text('Nao'));
    await tester.pumpAndSettle();
    expect(seg.itemIndex, 1);
    expect([for (final l in items) width(l)], before);
  });

  testWidgets('quando cabem, fica tudo como estava: uma linha e a largura natural', (tester) async {
    final f = TForm()..titleBar = false;
    const items = ['Um', 'Dois', 'Tres'];
    _seg(f, items, width: 520);
    await _show(tester, f);
    final box = tester.getRect(find.byType(RadSegmentedBar));
    expect(box.left, 10);
    expect(box.width, lessThan(520), reason: 'não estica: fica com a largura dos segmentos');
    for (final label in items) {
      expect(_paragraph(tester, label).size.height, lessThanOrEqualTo(20), reason: '$label numa linha');
    }
    // Três segmentos iguais: o mais largo ("Dois"/"Tres", 56 px) manda.
    final w = [
      for (final l in items) tester.getSize(find.ancestor(of: find.text(l), matching: find.byType(TextButton))),
    ];
    expect(w.map((s) => s.width).toSet().length, 1);
  });

  testWidgets('muito apertado: corta com reticências mas não transborda nem rebenta', (tester) async {
    final f = TForm()..titleBar = false;
    const items = ['Sistema operativo', 'Claro', 'Escuro'];
    _seg(f, items, width: 200, height: 36);
    await _show(tester, f);
    expect(tester.takeException(), isNull);
    for (final label in items) {
      final r = tester.getRect(find.text(label));
      expect(r.right, lessThanOrEqualTo(210.0), reason: '$label sai pela direita');
    }
    expect(_paragraph(tester, 'Sistema operativo').didExceedMaxLines, isTrue);
  });

  testWidgets('com ícones e ✓: também cabe', (tester) async {
    final f = TForm()..titleBar = false;
    const items = ['Muito alto', 'Muito baixo', 'Meio termo'];
    final seg = _seg(f, items, width: 420)..icons = [Icons.north, Icons.south, null];
    await _show(tester, f);
    expect(tester.takeException(), isNull);
    for (final label in items) {
      expect(tester.getRect(find.text(label)).right, lessThanOrEqualTo(430.0), reason: '$label sai pela direita');
      expect(_paragraph(tester, label).didExceedMaxLines, isFalse, reason: '$label cortado');
    }
    expect(find.byIcon(Icons.south), findsOneWidget);
    await tester.tap(find.text('Meio termo'));
    await tester.pumpAndSettle();
    expect(seg.itemIndex, 2);
  });

  testWidgets('num contentor que flui estreito (telemóvel) encolhe com ele', (tester) async {
    final f = TForm()..titleBar = false;
    final box = f.add(TScrollBox()..align = TAlign.alClient);
    final seg = box.add(TSegmentedButton()..height = 40);
    const items = ['Muito alto', 'Muito baixo', 'Meio termo', 'Assim assim'];
    seg.items.assign(items);
    await _show(tester, f, size: const Size(520, 700));
    expect(tester.takeException(), isNull);
    for (final label in items) {
      expect(tester.getRect(find.text(label)).right, lessThanOrEqualTo(520.0), reason: '$label sai pela direita');
    }
  });
}
