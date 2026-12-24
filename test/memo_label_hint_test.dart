// LabelText e TextHint no TMemo, como no TEdit (pedido do importador, m1-candidata-1): um campo de
// várias linhas com labelText ou hintText não perde o texto. Sem as propriedades fica como era.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<InputDecoration> _decoration(WidgetTester tester, TMemo m) async {
  tester.view.physicalSize = const Size(400, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 400;
  f.add(m..setBounds(8, 8, 300, 120));
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      home: TFormView(form: f),
    ),
  );
  await tester.pumpAndSettle();
  return tester.widget<TextField>(find.byType(TextField)).decoration!;
}

void main() {
  testWidgets('TMemo sem LabelText nem TextHint: sem rótulo nem dica, como antes', (tester) async {
    final d = await _decoration(tester, TMemo());
    expect(d.labelText, isNull);
    expect(d.hintText, isNull);
  });

  testWidgets('TMemo com LabelText: o rótulo aparece no campo de várias linhas', (tester) async {
    final d = await _decoration(tester, TMemo()..labelText = 'Comentários');
    expect(d.labelText, 'Comentários');
    expect(find.text('Comentários'), findsOneWidget);
  });

  testWidgets('TMemo com TextHint: a dica aparece enquanto está vazio e some ao escrever', (tester) async {
    final m = TMemo()..textHint = 'Escreve aqui';
    final d = await _decoration(tester, m);
    expect(d.hintText, 'Escreve aqui');
    expect(find.text('Escreve aqui'), findsOneWidget);
    m.text = 'Olá';
    await tester.pumpAndSettle();
    expect(find.text('Olá'), findsOneWidget);
    // A dica continua na árvore mas fica transparente (o Flutter anima-a para opacidade 0).
    final hint = find.ancestor(of: find.text('Escreve aqui'), matching: find.byType(AnimatedOpacity));
    expect(tester.widget<AnimatedOpacity>(hint.first).opacity, 0);
  });

  testWidgets('TMemo com LabelText e MaxLength: o rótulo fica e o contador continua escondido', (tester) async {
    final d = await _decoration(
      tester,
      TMemo()
        ..labelText = 'Resumo'
        ..maxLength = 200,
    );
    expect(d.labelText, 'Resumo');
    expect(d.counterText, '');
    expect(find.text('0/200'), findsNothing);
  });

  testWidgets('TMemo no estilo clássico: só a dica (como o TEdit), sem rótulo', (tester) async {
    radStyle = TRadStyle.rsClassic;
    addTearDown(() => radStyle = TRadStyle.rsMaterial);
    final d = await _decoration(
      tester,
      TMemo()
        ..labelText = 'Notas'
        ..textHint = 'Opcional',
    );
    expect(d.hintText, 'Opcional');
    expect(d.labelText, isNull);
  });

  testWidgets('TMemo com os dois: rótulo e dica juntos', (tester) async {
    final d = await _decoration(
      tester,
      TMemo()
        ..labelText = 'Notas'
        ..textHint = 'Opcional',
    );
    expect(d.labelText, 'Notas');
    expect(d.hintText, 'Opcional');
  });

  test('código gerado: sem as propriedades fica igual; com elas, uma linha cada', () {
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TMemo', name: 'M1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(generateFormBase(form({'LabelText': '', 'TextHint': ''})), plain);
    final on = generateFormBase(form({'LabelText': 'Comentários', 'TextHint': 'Escreve aqui'}));
    expect(on, contains("..labelText = 'Comentários'"));
    expect(on, contains("..textHint = 'Escreve aqui'"));
  });

  test('metadados e ajuda (pt e en)', () {
    expect(radMeta['TMemo']!.prop('LabelText')!.def, '');
    expect(radMeta['TMemo']!.prop('TextHint')!.def, '');
    expect(propHelp('TMemo', 'LabelText', lang: 'pt'), contains('rótulo'));
    expect(propHelp('TMemo', 'LabelText', lang: 'en'), contains('label'));
    expect(propHelp('TMemo', 'TextHint', lang: 'pt'), isNotEmpty);
    expect(propHelp('TMemo', 'TextHint', lang: 'en'), isNotEmpty);
  });
}
