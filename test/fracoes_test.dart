// Frações e fit solto nos filhos dos contentores que fluem (1-1-16), como no Flutter:
// - Flex (> 0) e FlexFit: o Flexible (ffLoose: até essa parte) e o Expanded (ffTight: a parte toda);
// - WidthFactor e HeightFactor (> 0): o FractionallySizedBox, uma parte do espaço que o contentor dá.
// Os .rform antigos (sem estas propriedades) ficam como estavam.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uma caixa que se encontra pelo nome (o Semantics cobre o componente todo).
TPanel _caixa(String nome, {double w = 50, double h = 40}) => TPanel()
  ..name = nome
  ..semanticLabel = nome
  ..bevelOuter = TBevelCut.bvNone
  ..width = w
  ..height = h;

Finder _da(String nome) => find.byWidgetPredicate((w) => w is Semantics && w.properties.label == nome);

/// Um painel de [w] × [h] (sem margens nem espaço entre os filhos), em coluna ou em linha.
TFlowPanel _painel({bool row = false, bool wrap = false, bool autoSize = false, double w = 400, double h = 300}) =>
    TFlowPanel()
      ..direction = row ? TFlowDirection.fdRow : TFlowDirection.fdColumn
      ..wrap = wrap
      ..autoSize = autoSize
      ..padding = 0
      ..gap = 0
      ..alignItems = TFlowAlign.faStretch
      ..setBounds(0, 0, w, h);

Future<void> _show(WidgetTester tester, TFlowPanel p) async {
  tester.view.physicalSize = const Size(600, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 600
    ..height = 600;
  f.add(p);
  await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

void main() {
  group('Flex e FlexFit (Flexible e Expanded)', () {
    testWidgets('numa coluna: as partes dividem a altura como o Expanded(flex)', (tester) async {
      final p = _painel()
        ..add(_caixa('A')..flex = 1)
        ..add(_caixa('B')..flex = 2);
      await _show(tester, p);
      expect(tester.getSize(_da('A')).height, 100);
      expect(tester.getSize(_da('B')).height, 200);
    });

    testWidgets('ffLoose fica com a altura dele (até à parte); ffTight enche a parte', (tester) async {
      final p = _painel()
        ..add(_caixa('Solto', h: 50)
          ..flex = 1
          ..flexFit = TFlexFit.ffLoose)
        ..add(_caixa('Justo', h: 50)..flex = 1);
      await _show(tester, p);
      expect(tester.getSize(_da('Solto')).height, 50);
      expect(tester.getSize(_da('Justo')).height, 150);
    });

    testWidgets('numa linha: a parte é o que sobra dos outros', (tester) async {
      final p = _painel(row: true)
        ..add(_caixa('Parte')..flex = 1)
        ..add(_caixa('Fixa', w: 100));
      await _show(tester, p);
      expect(tester.getSize(_da('Parte')).width, 300);
      expect(tester.getSize(_da('Fixa')).width, 100);
    });

    testWidgets('numa linha, ffLoose fica com a largura dele', (tester) async {
      final p = _painel(row: true)
        ..add(_caixa('Solto', w: 60)
          ..flex = 1
          ..flexFit = TFlexFit.ffLoose)
        ..add(_caixa('Fixa', w: 100));
      await _show(tester, p);
      expect(tester.getSize(_da('Solto')).width, 60);
    });

    testWidgets('o Flex ganha a um texto que encolhe (o rótulo com AutoSize numa linha)', (tester) async {
      final p = _painel(row: true)
        ..add(TLabel()
          ..name = 'Rotulo'
          ..semanticLabel = 'Rotulo'
          ..caption = 'curto'
          ..flex = 1)
        ..add(_caixa('Fixa', w: 100));
      await _show(tester, p);
      expect(tester.getSize(_da('Rotulo')).width, 300);
    });

    testWidgets('numa coluna sem altura (AutoSize, dentro de algo que rola) o Flex não conta e não rebenta', (tester) async {
      final p = _painel(autoSize: true)..add(_caixa('A', h: 40)..flex = 1);
      await _show(tester, p);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(_da('A')).height, 40);
    });
  });

  group('WidthFactor e HeightFactor (FractionallySizedBox)', () {
    testWidgets('numa coluna: metade da largura, como o FractionallySizedBox(widthFactor: 0.5)', (tester) async {
      final p = _painel()..add(_caixa('Meia')..widthFactor = 0.5);
      await _show(tester, p);
      expect(tester.getSize(_da('Meia')).width, 200);
      expect(tester.getTopLeft(_da('Meia')).dx, 0, reason: 'fica no início, como o AlignItems');
    });

    testWidgets('com Flex: uma fração da parte (Flexible + FractionallySizedBox)', (tester) async {
      final p = _painel()
        ..add(_caixa('A')
          ..flex = 1
          ..heightFactor = 0.5);
      await _show(tester, p);
      expect(tester.getSize(_da('A')).height, 150);
    });

    testWidgets('num sentido sem limite a fração não conta: fica o Height', (tester) async {
      final p = _painel(autoSize: true)..add(_caixa('A', h: 40)..heightFactor = 0.5);
      await _show(tester, p);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(_da('A')).height, 40);
    });

    testWidgets('com Wrap: uma fração da largura do painel', (tester) async {
      final p = _painel(row: true, wrap: true)
        ..add(_caixa('Quarto')..widthFactor = 0.25)
        ..add(_caixa('Outro'));
      await _show(tester, p);
      expect(tester.getSize(_da('Quarto')).width, 100);
    });

    testWidgets('as mesmas medidas que o Flutter dá', (tester) async {
      // A referência: uma Column de 400 × 300 com Expanded(flex 1) e um FractionallySizedBox de 0.5.
      await tester.pumpWidget(const Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 400,
            height: 300,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: FractionallySizedBox(
                    widthFactor: 0.5,
                    alignment: AlignmentDirectional.topStart,
                    child: SizedBox(key: ValueKey('ref')),
                  ),
                ),
                SizedBox(height: 100),
              ],
            ),
          ),
        ),
      ));
      final ref = tester.getSize(find.byKey(const ValueKey('ref')));
      final p = _painel()
        ..add(_caixa('A')
          ..flex = 1
          ..widthFactor = 0.5)
        ..add(_caixa('B', h: 100));
      await _show(tester, p);
      expect(tester.getSize(_da('A')), ref);
    });
  });

  test('metadados, ajuda, código gerado e .rform antigos', () {
    for (final type in ['TPanel', 'TLabel', 'TFlowPanel', 'TButton']) {
      final m = radMeta[type]!;
      expect(m.prop('Flex')?.def, 0, reason: type);
      expect(m.prop('FlexFit')?.def, 'ffTight', reason: type);
      expect(m.prop('FlexFit')?.enumType, 'TFlexFit', reason: type);
      expect(m.prop('WidthFactor')?.def, 0, reason: type);
      expect(m.prop('HeightFactor')?.def, 0, reason: type);
    }
    for (final p in ['Flex', 'FlexFit', 'WidthFactor', 'HeightFactor']) {
      expect(propHelp('TPanel', p, lang: 'pt'), isNotEmpty, reason: p);
      expect(propHelp('TPanel', p, lang: 'en'), isNotEmpty, reason: p);
    }
    expect(runtimeEnums['TFlexFit'], TFlexFit.values);
    final c = TPanel();
    expect([c.flex, c.flexFit, c.widthFactor, c.heightFactor], [0, TFlexFit.ffTight, 0, 0]);

    final form = newFormModel('Form1');
    final antigo = CompModel(type: 'TPanel', name: 'Antigo', props: {'Width': 100});
    final novo = CompModel(
      type: 'TPanel',
      name: 'Novo',
      props: {'Flex': 2, 'FlexFit': 'ffLoose', 'WidthFactor': 0.5, 'HeightFactor': 0.25},
    );
    form.children.addAll([antigo, novo]);
    antigo.parent = form;
    novo.parent = form;
    final code = generateFormBase(form);
    final linhas = code
        .split('\n')
        .map((l) => l.trim())
        .where((l) => RegExp(r'^\.\.(flex|flexFit|widthFactor|heightFactor) =').hasMatch(l))
        .map((l) => l.replaceAll(';', ''))
        .toList();
    expect(
      linhas,
      unorderedEquals(['..flex = 2', '..flexFit = TFlexFit.ffLoose', '..widthFactor = 0.5', '..heightFactor = 0.25']),
      reason: 'só o novo: um .rform antigo gera o mesmo de antes',
    );
  });
}
