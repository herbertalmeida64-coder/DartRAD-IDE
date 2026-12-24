// TItemGrid para os três GridView do Flutter (m7-importador-100-9): o que faltava para o importador
// os converter com as medidas deles. ItemAspectRatio é o childAspectRatio (do .builder e do .count),
// MaxItemWidth é o maxCrossAxisExtent do .extent (as colunas contam-se como no
// SliverGridDelegateWithMaxCrossAxisExtent) e RunSpacing é o mainAxisSpacing, à parte do Spacing (o
// crossAxisSpacing). Por omissão (0, 0 e -1) a grelha fica como estava.
import 'dart:math' as math;

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, TItemGrid grade) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 800;
  f.add(grade);
  await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

/// Uma grelha de [n] itens em código, sem Padding nem espaço: cada célula com o rótulo 'Item i'.
TItemGrid _codigo(int n) => TItemGrid()
  ..itemCount = n
  ..align = TAlign.alClient
  ..padding = 0
  ..spacing = 0
  ..template = (item) {
    item.add(TLabel()..name = 'L');
  }
  ..onItem = (item) {
    (item['L']! as TLabel).caption = 'Item ${item.index}';
  };

Offset _at(WidgetTester tester, String t) => tester.getTopLeft(find.text(t));

/// O mesmo que o GridView.extent do Flutter faz com [maxExtent] numa largura [w].
int _colunasDoFlutter(double w, double maxExtent, double spacing) =>
    math.max(1, (w / (maxExtent + spacing)).ceil());

class _Design implements RadDesignDelegate {
  @override
  Widget wrap(TComponent component, Widget child) => child;

  @override
  ImageProvider? resolveImage(String path) => null;

  @override
  Widget webImagePlaceholder(String url) => const SizedBox();

  @override
  void userChanged(TComponent component, String prop) {}

  @override
  void select(TComponent component) {}

  @override
  List<String> problemsOf(TComponent component) => const [];

  @override
  TComponent? createComponent(String className) =>
      radMeta.containsKey(className) ? createRuntime(className) : null;
}

void main() {
  group('ItemAspectRatio (o childAspectRatio)', () {
    testWidgets('por omissão (0): quadradas, como sempre', (tester) async {
      final g = _codigo(4)..columns = 2;
      expect(g.itemAspectRatio, 0);
      await _show(tester, g);
      expect(_at(tester, 'Item 2').dy - _at(tester, 'Item 0').dy, 200);
    });

    testWidgets('2: a célula tem metade da altura da largura (200 de largura, 100 de altura)', (tester) async {
      await _show(tester, _codigo(4)
        ..columns = 2
        ..itemAspectRatio = 2);
      expect(_at(tester, 'Item 2').dy - _at(tester, 'Item 0').dy, 100);
    });

    testWidgets('o ItemHeight, se escrito, continua a mandar', (tester) async {
      await _show(tester, _codigo(4)
        ..columns = 2
        ..itemAspectRatio = 2
        ..itemHeight = 60);
      expect(_at(tester, 'Item 2').dy - _at(tester, 'Item 0').dy, 60);
    });
  });

  group('MaxItemWidth (o maxCrossAxisExtent do .extent)', () {
    testWidgets('as colunas contam-se como no GridView.extent: 400 com 150 dão 3', (tester) async {
      final g = _codigo(6)..maxItemWidth = 150;
      expect(TItemGrid().maxItemWidth, 0);
      await _show(tester, g);
      expect(_colunasDoFlutter(400, 150, 0), 3);
      expect(_at(tester, 'Item 2').dy, _at(tester, 'Item 0').dy, reason: '3 na 1.ª linha');
      expect(_at(tester, 'Item 3').dy, greaterThan(_at(tester, 'Item 0').dy));
      // Cada célula com 400 / 3 de largura (e quadrada).
      expect(_at(tester, 'Item 1').dx - _at(tester, 'Item 0').dx, closeTo(400 / 3, 1));
    });

    testWidgets('com espaço: 400 com 120 e Spacing 10 dão ⌈400 / 130⌉ = 4', (tester) async {
      await _show(tester, _codigo(8)
        ..maxItemWidth = 120
        ..spacing = 10);
      expect(_colunasDoFlutter(400, 120, 10), 4);
      expect(_at(tester, 'Item 3').dy, _at(tester, 'Item 0').dy);
      expect(_at(tester, 'Item 4').dy, greaterThan(_at(tester, 'Item 0').dy));
    });

    testWidgets('ganha às Columns e ao MinItemWidth', (tester) async {
      await _show(tester, _codigo(6)
        ..columns = 5
        ..minItemWidth = 50
        ..maxItemWidth = 200);
      // 400 / 200 = 2 colunas.
      expect(_at(tester, 'Item 1').dy, _at(tester, 'Item 0').dy);
      expect(_at(tester, 'Item 2').dy, greaterThan(_at(tester, 'Item 0').dy));
    });
  });

  group('RunSpacing (o mainAxisSpacing)', () {
    testWidgets('por omissão (-1): o Spacing também entre as linhas, como sempre', (tester) async {
      final g = _codigo(4)
        ..columns = 2
        ..itemHeight = 100
        ..spacing = 10;
      expect(g.runSpacing, -1);
      await _show(tester, g);
      expect(_at(tester, 'Item 2').dy - _at(tester, 'Item 0').dy, 110);
    });

    testWidgets('escrito: entre as linhas o RunSpacing, na linha o Spacing', (tester) async {
      await _show(tester, _codigo(4)
        ..columns = 2
        ..itemHeight = 100
        ..spacing = 10
        ..runSpacing = 30);
      expect(_at(tester, 'Item 2').dy - _at(tester, 'Item 0').dy, 130);
      expect(_at(tester, 'Item 1').dx - _at(tester, 'Item 0').dx, 205, reason: '(400 - 10) / 2 + 10');
    });
  });

  testWidgets('no designer, o modelo e as cópias com as mesmas medidas da app', (tester) async {
    final f = TForm()..name = 'Form1';
    final grade = f.add(TItemGrid()
      ..name = 'Grade'
      ..padding = 0
      ..spacing = 0
      ..runSpacing = 20
      ..maxItemWidth = 150
      ..itemAspectRatio = 2
      ..designCount = 3);
    grade.add(TLabel()
      ..name = 'Nome'
      ..caption = '{nome}');
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RadDesign(
          delegate: _Design(),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 400, height: 500, child: Builder(builder: grade.build)),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final textos = find.text('{nome}');
    expect(textos, findsNWidgets(4), reason: 'o modelo e 3 cópias');
    final p = [for (var i = 0; i < 4; i++) tester.getTopLeft(textos.at(i))];
    // 3 colunas de 133 (400 / 3), células de 66 de altura (o aspeto 2), 20 entre as linhas.
    expect(p[2].dy, p[0].dy, reason: '3 na 1.ª linha, como na app');
    expect(p[1].dx - p[0].dx, closeTo(400 / 3, 1.5));
    expect(p[3].dy - p[0].dy, closeTo(400 / 3 / 2 + 20, 1.5));
  });

  testWidgets('no designer, várias linhas com um aspeto fino: a altura não se afasta da app (sem o arredondar)',
      (tester) async {
    // 3 colunas em 400: 133,33 de largura; aspeto 0,25 → 533,33 de altura por linha (não 532).
    final f = TForm()..name = 'Form1';
    final grade = f.add(TItemGrid()
      ..name = 'Grade'
      ..padding = 0
      ..spacing = 0
      ..columns = 3
      ..itemAspectRatio = 0.25
      ..designCount = 6);
    grade.add(TLabel()
      ..name = 'Nome'
      ..caption = '{nome}');
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RadDesign(
          delegate: _Design(),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 400, height: 2000, child: Builder(builder: grade.build)),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final textos = find.text('{nome}');
    final p0 = tester.getTopLeft(textos.at(0));
    final p6 = tester.getTopLeft(textos.at(6));
    expect(p6.dy - p0.dy, closeTo(2 * 400 / 3 / 0.25, 0.5), reason: 'duas linhas abaixo, como na app');
  });

  testWidgets('valores negativos escritos no inspetor não rebentam (tratados como 0)', (tester) async {
    await _show(tester, _codigo(4)
      ..maxItemWidth = 10
      ..spacing = -10
      ..runSpacing = -5
      ..itemAspectRatio = 1e-9);
    expect(tester.takeException(), isNull);
    expect(find.text('Item 0'), findsOneWidget);
  });

  testWidgets('numa secção ssList de um TScrollBox, as propriedades novas também contam', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final f = TForm()
      ..titleBar = false
      ..width = 400
      ..height = 800;
    final sb = f.add(TScrollBox()..align = TAlign.alClient);
    final sec = sb.add(TScrollSection()
      ..kind = TSectionKind.ssList
      ..padding = 0
      ..gap = 0);
    sec.add(_codigo(6)
      ..align = TAlign.alNone
      ..maxItemWidth = 150
      ..itemAspectRatio = 2);
    await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
    await tester.pumpAndSettle();
    expect(_at(tester, 'Item 2').dy, _at(tester, 'Item 0').dy, reason: '3 colunas');
    // (o TScrollBox tem a margem dele: a célula mede-se, e a altura é metade da largura)
    final largura = _at(tester, 'Item 1').dx - _at(tester, 'Item 0').dx;
    expect(_at(tester, 'Item 3').dy - _at(tester, 'Item 0').dy, closeTo(largura / 2, 0.5));
  });

  group('IDE', () {
    test('no registo, com ajuda nas duas línguas', () {
      final m = radMeta['TItemGrid']!;
      expect(m.prop('ItemAspectRatio')!.def, 0);
      expect(m.prop('MaxItemWidth')!.def, 0);
      expect(m.prop('RunSpacing')!.def, -1);
      for (final p in ['ItemAspectRatio', 'MaxItemWidth', 'RunSpacing']) {
        expect(m.prop(p)!.type, PType.number, reason: p);
        expect(propHelp('TItemGrid', p, lang: 'pt'), isNotEmpty, reason: p);
        expect(propHelp('TItemGrid', p, lang: 'en'), isNotEmpty, reason: p);
      }
      expect(runtimeEnums, isNotEmpty);
    });

    test('só gravadas fora da omissão: o código gerado de antes fica igual', () {
      CompModel form(Map<String, Object?> props) {
        final f = newFormModel('Form1');
        final c = CompModel(type: 'TItemGrid', name: 'Grade')..props.addAll(props);
        f.children.add(c);
        c.parent = f;
        return f;
      }

      final antes = generateFormBase(form({}));
      expect(antes, isNot(contains('itemAspectRatio')));
      expect(generateFormBase(form({'ItemAspectRatio': 0, 'MaxItemWidth': 0, 'RunSpacing': -1})), antes);
      final com = generateFormBase(form({'ItemAspectRatio': 1.5, 'MaxItemWidth': 180, 'RunSpacing': 4}));
      expect(com, contains('..itemAspectRatio = 1.5'));
      expect(com, contains('..maxItemWidth = 180'));
      expect(com, contains('..runSpacing = 4'));
    });
  });
}
