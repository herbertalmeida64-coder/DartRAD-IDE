// Font.Weight: o peso da letra (100 a 900), para os estilos do Material 3 que não são normais nem
// negrito (titleMedium, titleSmall e label* são 500). 0, a omissão, deixa o Font.Bold mandar.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, List<TControl> controls) async {
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 400;
  var top = 0;
  for (final c in controls) {
    f.add(c..setBounds(0, top += 50, 300, 40));
  }
  await tester.pumpWidget(RadApp(title: 'App', form: f));
  await tester.pumpAndSettle();
}

FontWeight? _weight(WidgetTester tester, String text) {
  final rich = tester.widget<RichText>(find.descendant(of: find.text(text), matching: find.byType(RichText)).first);
  return rich.text.style?.fontWeight;
}

void main() {
  testWidgets('omissão: o Font.Bold manda, como antes', (tester) async {
    final a = TLabel()..caption = 'normal';
    final b = TLabel()
      ..caption = 'negrito'
      ..fontBold = true;
    await _show(tester, [a, b]);
    expect(a.fontWeight, 0);
    expect(_weight(tester, 'normal'), FontWeight.normal);
    expect(_weight(tester, 'negrito'), FontWeight.bold);
  });

  testWidgets('Font.Weight 500 e 600 no TLabel; ganha ao Font.Bold', (tester) async {
    await _show(tester, [
      TLabel()
        ..caption = 'medio'
        ..fontWeight = 500,
      TLabel()
        ..caption = 'semi'
        ..fontWeight = 600
        ..fontBold = true,
    ]);
    expect(_weight(tester, 'medio'), FontWeight.w500);
    expect(_weight(tester, 'semi'), FontWeight.w600);
  });

  testWidgets('no TButton (com e sem FlutterMetrics) e no TEdit', (tester) async {
    await _show(tester, [
      TButton()
        ..caption = 'compacto'
        ..fontWeight = 600,
      TButton()
        ..caption = 'flutter'
        ..flutterMetrics = true
        ..fontWeight = 700,
      TEdit()
        ..text = 'campo'
        ..flutterMetrics = true
        ..fontWeight = 500,
    ]);
    expect(_weight(tester, 'compacto'), FontWeight.w600);
    expect(_weight(tester, 'flutter'), FontWeight.w700);
    final edit = tester.widget<TextField>(find.byType(TextField));
    expect(edit.style?.fontWeight, FontWeight.w500);
  });

  test('código gerado: sem a propriedade fica igual; com ela, uma linha', () {
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TLabel', name: 'Label1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(generateFormBase(form({'Font.Weight': 0})), plain);
    expect(generateFormBase(form({'Font.Weight': 500})), contains('..fontWeight = 500'));
  });

  test('metadados e ajuda: em todos os componentes com letra, omissão 0', () {
    for (final m in radComponents) {
      if (m.prop('Font.Bold') == null) continue;
      expect(m.prop('Font.Weight')?.def, 0, reason: m.type);
    }
    expect(propHelp('TLabel', 'Font.Weight', lang: 'pt'), contains('500'));
    expect(propHelp('TLabel', 'Font.Weight', lang: 'en'), contains('500'));
  });
}
