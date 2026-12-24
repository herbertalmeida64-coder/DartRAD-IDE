// ContentWidth do TFlowPanel: um painel em coluna dentro de uma linha ou de uma Wrap fica com
// a largura do filho mais largo em vez do Width (os botões lado a lado da Música de uma app real).
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uma Wrap de 600 px com três colunas de Width 360, cada uma com um botão de 80 × 30 e um
/// texto curto.
({TForm form, List<TFlowPanel> cols}) _form({bool contentWidth = true, bool wrap = true}) {
  final f = TForm()
    ..titleBar = false
    ..width = 600
    ..height = 400;
  final row = f.add(
    TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..wrap = wrap
      ..autoSize = false
      ..padding = 0
      ..gap = 10
      ..alignItems = TFlowAlign.faStart
      ..setBounds(0, 0, 600, 400),
  );
  final cols = <TFlowPanel>[];
  for (final n in ['A', 'B', 'C']) {
    final col = row.add(
      TFlowPanel()
        ..padding = 0
        ..gap = 4
        ..contentWidth = contentWidth
        ..setBounds(0, 0, 360, 80),
    );
    col.add(
      TButton()
        ..caption = n
        ..setBounds(0, 0, 80, 30),
    );
    col.add(
      TLabel()
        ..caption = 'x$n'
        ..setBounds(0, 0, 40, 20),
    );
    cols.add(col);
  }
  return (form: f, cols: cols);
}

Future<void> _show(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(600, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'App', form: f));
  await tester.pumpAndSettle();
}

Rect _button(WidgetTester tester, String caption) =>
    tester.getRect(find.ancestor(of: find.text(caption), matching: find.byType(ElevatedButton)));

void main() {
  testWidgets('sem ContentWidth (como era): cada coluna ocupa o Width e fica uma por linha', (tester) async {
    final x = _form(contentWidth: false);
    await _show(tester, x.form);
    expect(_button(tester, 'B').top, greaterThan(_button(tester, 'A').bottom));
  });

  testWidgets('com ContentWidth numa Wrap: as colunas têm a largura do botão e ficam lado a lado', (tester) async {
    final x = _form();
    await _show(tester, x.form);
    expect(tester.takeException(), isNull);
    final a = _button(tester, 'A'), b = _button(tester, 'B'), c = _button(tester, 'C');
    expect(a.width, 80, reason: 'o botão guarda o Width dele');
    expect(b.top, a.top);
    expect(c.top, a.top);
    expect(b.left, a.left + 80 + 10);
    expect(c.left, a.left + 2 * (80 + 10));
    // O texto fica por baixo do botão, na mesma coluna.
    expect(tester.getTopLeft(find.text('xB')).dx, b.left);
    expect(tester.getTopLeft(find.text('xB')).dy, greaterThanOrEqualTo(b.bottom));
  });

  testWidgets('com ContentWidth numa linha sem Wrap: também ficam lado a lado', (tester) async {
    final x = _form(wrap: false);
    await _show(tester, x.form);
    expect(tester.takeException(), isNull);
    final a = _button(tester, 'A'), b = _button(tester, 'B');
    expect(b.top, a.top);
    expect(b.left, a.left + 80 + 10);
  });

  testWidgets('AlignItems faCenter dentro da coluna centra pelo filho mais largo', (tester) async {
    final x = _form();
    for (final c in x.cols) {
      c.alignItems = TFlowAlign.faCenter;
    }
    await _show(tester, x.form);
    final a = _button(tester, 'A');
    expect(tester.getCenter(find.text('xA')).dx, moreOrLessEquals(a.center.dx, epsilon: 1));
  });

  testWidgets('coluna dentro de uma coluna que não estica: os textos vão até ao fim do pai, não aos 360', (
    tester,
  ) async {
    const long =
        'Um subtítulo comprido que no original vai até ao fim da linha e só depois muda de linha, '
        'como o subtitle de um ListTile';
    final f = TForm()
      ..titleBar = false
      ..width = 600
      ..height = 400;
    final outer = f.add(
      TFlowPanel()
        ..padding = 0
        ..alignItems = TFlowAlign.faStart
        ..autoSize = false
        ..setBounds(0, 0, 600, 400),
    );
    final inner = outer.add(
      TFlowPanel()
        ..padding = 0
        ..setBounds(0, 0, 360, 60),
    );
    inner.add(
      TLabel()
        ..caption = long
        ..wordWrap = true
        ..setBounds(0, 0, 360, 20),
    );
    inner.add(
      TLabel()
        ..caption = 'curto'
        ..setBounds(0, 0, 360, 20),
    );
    await _show(tester, f);
    // Sem ContentWidth: a coluna de dentro tem os 360 do Width.
    expect(tester.getSize(find.text(long)).width, lessThanOrEqualTo(360));

    inner.contentWidth = true;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final w = tester.getSize(find.text(long)).width;
    expect(w, greaterThan(360));
    expect(w, lessThanOrEqualTo(600));
    expect(tester.getTopLeft(find.text('curto')).dx, 0);
  });

  test('metadados, ajuda e código gerado', () {
    final p = radMeta['TFlowPanel']!.props.firstWhere((p) => p.key == 'ContentWidth');
    expect(p.def, false);
    expect(propHelp('TFlowPanel', 'ContentWidth', lang: 'pt'), contains('coluna'));
    expect(propHelp('TFlowPanel', 'ContentWidth', lang: 'en'), contains('column'));
    // A ajuda do TWidgetHost fica a dele.
    expect(propHelp('TWidgetHost', 'ContentWidth', lang: 'pt'), contains('host'));
    final root = newFormModel('Form1');
    root.children.add(CompModel(type: 'TFlowPanel', name: 'FlowPanel1')..props['ContentWidth'] = true);
    expect(generateFormBase(root), contains('contentWidth = true'));
  });
}
