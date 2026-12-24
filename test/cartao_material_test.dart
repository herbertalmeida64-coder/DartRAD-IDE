// m5-ide-1-3-16. Card.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('cartão Material, margem, elevação e cantos, também com zeros dados', (tester) async {
    final panel = TFlowPanel()..setProperty('materialCard', true);
    for (final zero in [false, true]) {
      if (zero) {
        panel.margin = 0;
        panel.elevation = 0;
        panel.borderRadius = 0;
      }
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(useMaterial3: true, platform: TargetPlatform.android, visualDensity: VisualDensity.standard),
        home: Material(child: Center(child: SizedBox(width: 240, height: 100, child: Builder(builder: panel.build)))),
      ));
      await tester.pumpAndSettle();
      final card = find.byType(Card);
      final face = find.descendant(of: card, matching: find.byType(Material)).first;
      final material = tester.widget<Material>(face);
      expect(tester.getSize(face), zero ? const Size(240, 100) : const Size(232, 92));
      expect(material.elevation, zero ? 0 : 1);
      expect((material.shape as RoundedRectangleBorder).borderRadius, BorderRadius.circular(zero ? 0 : 12));
      expect(panel.padding, 0);
    }
  });

  test('o painel habitual e o formulário antigo ficam inalterados', () {
    final panel = TFlowPanel();
    expect([panel.margin, panel.elevation, panel.borderRadius, panel.padding], [0, 0, 0, 8]);
    final form = newFormModel('Form1');
    final box = CompModel(type: 'TFlowPanel', name: 'Box')..parent = form;
    form.children.add(box);
    final old = encodeForm(form);
    expect(encodeForm(decodeForm(old)), old);
    expect(generateFormBase(form), isNot(contains('..materialCard')));
    expect(metaOf('TFlowPanel').prop('MaterialCard')!.def, false);
    box.props.addAll({'MaterialCard': true, 'Margin': 0, 'BorderRadius': 0, 'Elevation': 0, 'Padding': 8});
    final code = generateFormBase(decodeForm(encodeForm(form)));
    for (final prop in ['materialCard = true', 'margin = 0', 'borderRadius = 0', 'elevation = 0', 'padding = 8']) {
      expect(code, contains('..$prop'));
    }
  });
}
