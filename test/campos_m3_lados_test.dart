// ContentPadding por lado no TEdit e no TMemo com FlutterMetrics (m4-importador-1-1-2): o
// ContentPaddingLeft, Top, Right e Bottom dão o EdgeInsets.symmetric e o .only do Flutter. Cada
// lado a -1 fica com o ContentPadding (se for >= 0) ou, sem ele, com a margem que o Flutter põe
// nessa variante (sublinhado, cheio ou com moldura). Tudo a -1: como era (a do Flutter).
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Põe [control] num formulário e, por baixo, o TextField do Flutter [reference] no mesmo tema,
/// com a densidade de uma app Flutter sem tema próprio.
Future<void> _side(WidgetTester tester, TControl control, Widget reference) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 400;
  f
      .add(
        TFlowPanel()
          ..alignItems = TFlowAlign.faStart
          ..padding = 0
          ..gap = 0
          ..setBounds(0, 0, 400, 400),
      )
      .add(control);
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      home: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 400, child: TFormView(form: f)),
          Builder(
            builder: (context) => Theme(
              data: Theme.of(context)
                  .copyWith(visualDensity: VisualDensity.standard, materialTapTargetSize: MaterialTapTargetSize.padded),
              child: Material(
                child: Align(alignment: Alignment.topLeft, child: SizedBox(width: 300, child: reference)),
              ),
            ),
          ),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
}

EdgeInsetsGeometry? _padding(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField).first).decoration!.contentPadding;

TEdit _edit() => TEdit()
  ..flutterMetrics = true
  ..textHint = 'Nome'
  ..setBounds(0, 0, 300, 40);

void main() {
  group('TEdit', () {
    testWidgets('symmetric (12 dos lados, 8 em cima e em baixo), do tamanho do TextField do Flutter', (tester) async {
      final e = _edit()
        ..outlined = true
        ..contentPaddingLeft = 12
        ..contentPaddingRight = 12
        ..contentPaddingTop = 8
        ..contentPaddingBottom = 8;
      await _side(
        tester,
        e,
        const TextField(
          decoration: InputDecoration(
            hintText: 'Nome',
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            border: OutlineInputBorder(),
          ),
        ),
      );
      expect(_padding(tester), const EdgeInsets.symmetric(horizontal: 12, vertical: 8));
      expect(tester.getSize(find.byType(TextField).at(0)), tester.getSize(find.byType(TextField).at(1)));
    });

    testWidgets('only(left: 24) com moldura: os outros lados ficam os do Flutter (12, 20, 12, 12)', (tester) async {
      final e = _edit()
        ..outlined = true
        ..contentPaddingLeft = 24;
      await _side(
        tester,
        e,
        const TextField(
          decoration: InputDecoration(
            hintText: 'Nome',
            contentPadding: EdgeInsets.only(left: 24),
            border: OutlineInputBorder(),
          ),
        ),
      );
      expect(_padding(tester), const EdgeInsets.fromLTRB(24, 20, 12, 12));
    });

    testWidgets('sublinhado: só o Top = 0 deixa 0 dos lados e 8 em baixo, como o Flutter', (tester) async {
      await _side(tester, _edit()..contentPaddingTop = 0, const SizedBox());
      expect(_padding(tester), const EdgeInsets.fromLTRB(0, 0, 0, 8));
    });

    testWidgets('cheio (Filled): só o Left = 20 deixa 8 em cima e em baixo e 12 à direita', (tester) async {
      await _side(
        tester,
        _edit()
          ..filled = true
          ..contentPaddingLeft = 20,
        const SizedBox(),
      );
      expect(_padding(tester), const EdgeInsets.fromLTRB(20, 8, 12, 8));
    });

    testWidgets('ContentPadding = 15 e Top = 4: o lado dado ganha, os outros ficam 15', (tester) async {
      await _side(
        tester,
        _edit()
          ..contentPadding = 15
          ..contentPaddingTop = 4,
        const SizedBox(),
      );
      expect(_padding(tester), const EdgeInsets.fromLTRB(15, 4, 15, 15));
    });

    testWidgets('tudo a -1: como era (a margem do Flutter, sem contentPadding)', (tester) async {
      await _side(tester, _edit()..outlined = true, const SizedBox());
      expect(_padding(tester), isNull);
    });

    testWidgets('sem FlutterMetrics, os lados não mudam o campo', (tester) async {
      final plain = TEdit()..setBounds(0, 0, 300, 40);
      final sided = TEdit()
        ..contentPaddingLeft = 30
        ..setBounds(0, 0, 300, 40);
      await _side(tester, plain, const SizedBox());
      final before = _padding(tester);
      await _side(tester, sided, const SizedBox());
      expect(_padding(tester), before);
    });
  });

  // As margens por omissão do Flutter postas à mão num lado têm de desenhar o campo igual ao TextField
  // sem contentPadding: prova, contra o desenho do Flutter, os números que _fieldPadding usa.
  for (final (variant, outlined, filled) in [('moldura', true, false), ('cheio', false, true), ('sublinhado', false, false)]) {
    testWidgets('$variant: um lado igual ao do Flutter desenha como o TextField sem contentPadding', (tester) async {
      final e = _edit()
        ..outlined = outlined
        ..filled = filled
        ..contentPaddingLeft = outlined || filled ? 12 : 0;
      await _side(
        tester,
        e,
        TextField(
          decoration: InputDecoration(
            hintText: 'Nome',
            filled: filled ? true : null,
            border: outlined ? const OutlineInputBorder() : null,
          ),
        ),
      );
      expect(_padding(tester), isNotNull, reason: 'com um lado dado, o padding vem do DartRAD');
      final fields = find.byType(TextField);
      expect(tester.getSize(fields.at(0)), tester.getSize(fields.at(1)));
      final hints = find.text('Nome');
      final dx0 = tester.getTopLeft(hints.at(0)) - tester.getTopLeft(fields.at(0));
      final dx1 = tester.getTopLeft(hints.at(1)) - tester.getTopLeft(fields.at(1));
      expect(dx0, dx1, reason: 'a dica fica no mesmo sítio dentro do campo');
    });
  }

  testWidgets('TMemo: os quatro lados como no TextField de várias linhas', (tester) async {
    final m = TMemo()
      ..flutterMetrics = true
      ..outlined = true
      ..maxLines = 3
      ..contentPaddingLeft = 16
      ..contentPaddingTop = 10
      ..contentPaddingRight = 16
      ..contentPaddingBottom = 10
      ..setBounds(0, 0, 300, 100);
    await _side(
      tester,
      m,
      const TextField(
        maxLines: 3,
        decoration: InputDecoration(
          contentPadding: EdgeInsets.fromLTRB(16, 10, 16, 10),
          border: OutlineInputBorder(),
        ),
      ),
    );
    expect(_padding(tester), const EdgeInsets.fromLTRB(16, 10, 16, 10));
  });

  test('código gerado: os lados a -1 não escrevem nada; dados, uma linha cada', () {
    String gen(String type, Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: type, name: 'C1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return generateFormBase(f);
    }

    const sides = ['ContentPaddingLeft', 'ContentPaddingTop', 'ContentPaddingRight', 'ContentPaddingBottom'];
    for (final type in ['TEdit', 'TMemo']) {
      expect(gen(type, {for (final s in sides) s: -1}), gen(type, {}));
      final on = gen(type, {'FlutterMetrics': true, 'ContentPaddingLeft': 12, 'ContentPaddingBottom': 8});
      expect(on, contains('..contentPaddingLeft = 12'));
      expect(on, contains('..contentPaddingBottom = 8'));
      expect(on, isNot(contains('..contentPaddingTop')));
    }
  });

  test('metadados e ajuda (pt e en) dos quatro lados', () {
    for (final type in ['TEdit', 'TMemo']) {
      for (final prop in ['ContentPaddingLeft', 'ContentPaddingTop', 'ContentPaddingRight', 'ContentPaddingBottom']) {
        expect(radMeta[type]!.prop(prop)?.def, -1, reason: '$type.$prop');
        expect(propHelp(type, prop, lang: 'pt'), contains('-1'), reason: '$type.$prop pt');
        expect(propHelp(type, prop, lang: 'en'), contains('-1'), reason: '$type.$prop en');
      }
      expect(propHelp(type, 'ContentPadding', lang: 'pt'), contains('ContentPaddingLeft'));
    }
  });
}
