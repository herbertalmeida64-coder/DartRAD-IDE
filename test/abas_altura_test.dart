// m5-ide-1-3-14. TPageControl.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (top, height, expected) in [
    (false, null, 48), (true, null, 72), (false, 28, 28), (false, 46, 46), (true, 84, 84),
  ]) {
    testWidgets('faixa Material, ícone por cima=$top, TabBarHeight=$height', (tester) async {
      final pc = (TForm()..m3Metrics = true).add(TPageControl())
        ..tabsOnly = true
        ..tabsFill = true;
      if (height != null) pc.tabBarHeight = height;
      if (top) pc.tabIconPosition = TTabIconPosition.tipTop;
      final page = pc.add(TTabSheet()..caption = 'Início');
      if (top) page.icon = Icons.home;
      await tester.pumpWidget(MaterialApp(home: Material(child: Builder(builder: pc.build))));
      final target = find.ancestor(of: find.text('Início'), matching: find.byType(GestureDetector)).first;
      expect(tester.getSize(target).height, expected);
      expect(pc.tabStripHeight, expected);
    });
  }

  test('o modelo acompanha a faixa e conserva as alturas antigas ao gerar', () {
    final form = newFormModel('Form1');
    final pc = CompModel(type: 'TPageControl', name: 'Pages')..parent = form;
    form.children.add(pc);
    expect(metaOf('TPageControl').prop('TabBarHeight')!.def, 28);
    form.material3Layout = true;
    expect(pc.prop('TabBarHeight'), 48);
    pc.props['TabBarHeight'] = 28;
    final bytes = encodeForm(form);
    final copy = decodeForm(bytes);
    expect(encodeForm(copy), bytes);
    expect(generateFormBase(copy, m3Metrics: true), contains('..tabBarHeight = 28'));
    expect(generateFormBase(copy), isNot(contains('..tabBarHeight = 28')));
  });
}
