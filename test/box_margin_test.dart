// Margin nos contentores com caixa (TPanel, TFlowPanel, TGridPanel, TScrollBox, TExpander): espaço à
// volta da caixa, dentro do retângulo do componente, como a margem do Card do Flutter (4 px).
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um TFlowPanel como o Card do Material 3 numa coluna, e por baixo o Card do Flutter.
Future<TFlowPanel> _card(WidgetTester tester, {double margin = 4}) async {
  tester.view.physicalSize = const Size(400, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 300;
  final col = f.add(
    TFlowPanel()
      ..padding = 0
      ..gap = 0
      ..setBounds(0, 0, 400, 300),
  );
  final card = col.add(
    TFlowPanel()
      ..margin = margin
      ..borderRadius = 12
      ..elevation = 1
      ..color = clSurfaceContainerLow
      ..padding = 16
      ..gap = 0
      ..setBounds(0, 0, 400, 100),
  );
  card.add(
    TLabel()
      ..caption = 'Cartão'
      ..setBounds(0, 0, 100, 20),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      home: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 300, child: TFormView(form: f)),
          const Card(
            child: Padding(padding: EdgeInsets.all(16), child: Text('Cartão')),
          ),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
  return card;
}

void main() {
  testWidgets('Margin 4: o retângulo e a caixa do cartão como os do Card do Flutter', (tester) async {
    final card = await _card(tester);
    final outer = tester.getRect(find.byWidgetPredicate((w) => w.key == ObjectKey(card)));
    final flutter = tester.getRect(find.byType(Card));
    expect(outer.size, flutter.size);
    // A caixa pintada fica 4 px para dentro, como o Material do Card.
    final box = tester.getRect(
      find
          .descendant(of: find.byWidgetPredicate((w) => w.key == ObjectKey(card)), matching: find.byType(DecoratedBox))
          .first,
    );
    final material = tester.getRect(find.descendant(of: find.byType(Card), matching: find.byType(Material)).first);
    expect(box.topLeft - outer.topLeft, material.topLeft - flutter.topLeft);
    expect(box.size, material.size);
    expect(box.topLeft - outer.topLeft, const Offset(4, 4));
    // O texto fica no mesmo sítio.
    final a = tester.getTopLeft(find.text('Cartão').at(0)) - outer.topLeft;
    final b = tester.getTopLeft(find.text('Cartão').at(1)) - flutter.topLeft;
    expect(a, b);
  });

  testWidgets('sem Margin: a caixa enche o componente, como antes', (tester) async {
    final card = await _card(tester, margin: 0);
    final outer = tester.getRect(find.byWidgetPredicate((w) => w.key == ObjectKey(card)));
    final box = tester.getRect(
      find
          .descendant(of: find.byWidgetPredicate((w) => w.key == ObjectKey(card)), matching: find.byType(DecoratedBox))
          .first,
    );
    expect(box, outer);
  });

  test('código gerado: sem a propriedade fica igual; com ela, uma linha', () {
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TFlowPanel', name: 'Panel1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(generateFormBase(form({'Margin': 0})), plain);
    expect(generateFormBase(form({'Margin': 4})), contains('..margin = 4'));
  });

  test('metadados e ajuda: nos cinco contentores com caixa, omissão 0', () {
    for (final t in ['TPanel', 'TFlowPanel', 'TGridPanel', 'TScrollBox', 'TExpander']) {
      expect(radMeta[t]!.prop('Margin')?.def, 0, reason: t);
    }
    expect(propHelp('TFlowPanel', 'Margin', lang: 'pt'), contains('Card'));
    expect(propHelp('TFlowPanel', 'Margin', lang: 'en'), contains('Card'));
  });
}
