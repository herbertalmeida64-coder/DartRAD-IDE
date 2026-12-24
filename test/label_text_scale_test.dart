// m4-importador-1-3-17, lado do runtime. A escala explícita só vale no seu rótulo.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/ide/registry_ui.dart' show jsonToRuntime;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';

CompModel _form(List<num?> factors) {
  final form = newFormModel('Form1');
  for (final (i, factor) in factors.indexed) {
    final label = CompModel(type: 'TLabel', name: 'Label$i')..parent = form;
    label.props['Caption'] = 'Índice $i';
    if (factor != null) label.props['TextScaleFactor'] = factor;
    form.children.add(label);
  }
  return form;
}

void main() {
  test('o inspetor distingue o campo vazio da escala explícita 1', () {
    final prop = metaOf('TLabel').prop('TextScaleFactor')!;
    expect(prop.type, PType.number);
    expect(prop.def, isNull);
    for (final lang in ['pt', 'en']) {
      expect(propHelp('TLabel', prop.key, lang: lang), contains('MediaQuery'));
      expect(propDefaultLabel(prop, lang: lang), isNot('null'));
    }
  });

  test('a omissão numérica do inspetor repõe a escala ambiente no rótulo', () {
    final prop = metaOf('TLabel').prop('TextScaleFactor')!;
    final label = TLabel();
    final inherited = jsonToRuntime(prop, prop.def);
    expect(inherited, isA<double>());
    label.setProperty(prop.dart, jsonToRuntime(prop, 1));
    expect(label.textScaleFactor, 1.0);
    label.setProperty(prop.dart, inherited);
    expect(label.textScaleFactor, isNull);
  });

  test('a escala explícita sobrevive à gravação e chega ao código gerado', () {
    final original = _form([null]);
    final code = generateFormBase(original);
    expect(code, isNot(contains('textScaleFactor')));
    expect(encodeForm(original), isNot(contains('TextScaleFactor')));
    for (final invalid in [-1, 0, 10.01, double.nan, double.infinity]) {
      expect(generateFormBase(_form([invalid])), code);
    }
    for (final factor in [0.25, 1, 1.25, 5, 10]) {
      final saved = encodeForm(_form([factor]));
      final read = decodeForm(saved);
      expect(encodeForm(read), saved);
      expect(read.children.single.props['TextScaleFactor'], factor);
      expect(generateFormBase(read), contains('..textScaleFactor = $factor'));
    }
  });

  testWidgets('a escala do índice da SliverList substitui a ambiente sem mudar o vizinho', (tester) async {
    final form = _form([5, 1, 0, 1.25, null, -2, 10, 10.01]);
    final doc = FormDoc(root: form, code: '');
    addTearDown(doc.code.dispose);
    addTearDown(doc.codeFocus.dispose);
    for (final scale in [1.0, 2.0]) {
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Column(children: [
            for (final c in form.children) Builder(builder: (doc.mirror[c]! as TLabel).build),
          ]),
        ),
      ));
      for (final (i, factor) in [5, 1, scale, 1.25, scale, scale, 10, scale].indexed) {
        final paragraph = tester.renderObject<RenderParagraph>(find.text('Índice $i'));
        expect(paragraph.textScaler.scale(14), closeTo(14 * factor, 0.01), reason: 'Índice $i');
      }
    }
  });

  test('o espelho repõe a herança ao apagar o valor e rejeita escalas fora dos limites', () {
    final label = TLabel();
    final prop = metaOf('TLabel').prop('TextScaleFactor')!;
    FormDoc.applyToMirror(label, prop, 10);
    expect(label.textScaleFactor, 10);
    for (final invalid in [null, 0, -2, 10.01, double.nan, double.infinity]) {
      label.textScaleFactor = invalid?.toDouble();
      expect(label.textScaleFactor, isNull);
      label.textScaleFactor = 1;
      FormDoc.applyToMirror(label, prop, invalid);
      expect(label.textScaleFactor, isNull);
    }
  });
}
