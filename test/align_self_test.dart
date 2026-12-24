// AlignSelf (m4-importador-1-1-2): o alinhamento de um filho dentro de uma linha ou coluna, à parte
// do AlignItems do contentor (o alignSelf do CSS, o Align de um filho de Row/Column no Flutter).
// asAuto (a omissão) segue o AlignItems.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TPanel _caixa(String texto, {double w = 100, double h = 30, TAlignSelf self = TAlignSelf.asAuto}) => TPanel()
  ..caption = texto
  ..bevelOuter = TBevelCut.bvNone
  ..width = w
  ..height = h
  ..alignSelf = self;

/// Um formulário de 300 de largura com uma coluna que o enche, sem margens nem Gap.
(TForm, TFlowPanel) _coluna({TFlowAlign items = TFlowAlign.faStretch}) {
  final f = TForm()
    ..width = 300
    ..height = 600
    ..titleBar = false;
  final col = f.add(TFlowPanel()
    ..align = TAlign.alClient
    ..padding = 0
    ..gap = 0
    ..alignItems = items);
  return (f, col);
}

Future<void> _show(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(300, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

Offset _centro(WidgetTester tester, String texto) => tester.getCenter(find.text(texto));

void main() {
  testWidgets('numa coluna que estica, cada filho com AlignSelf fica à esquerda, ao meio ou à direita', (
    tester,
  ) async {
    final (f, col) = _coluna();
    col
      ..add(_caixa('A', self: TAlignSelf.asStart))
      ..add(_caixa('B', self: TAlignSelf.asCenter))
      ..add(_caixa('C', self: TAlignSelf.asEnd))
      ..add(_caixa('D'));
    await _show(tester, f);
    expect(_centro(tester, 'A').dx, 50);
    expect(_centro(tester, 'B').dx, 150);
    expect(_centro(tester, 'C').dx, 250);
    expect(_centro(tester, 'D').dx, 150, reason: 'asAuto segue o AlignItems (faStretch: a largura toda)');
    expect(_centro(tester, 'B').dy - _centro(tester, 'A').dy, 30, reason: 'as faixas não ganham altura');
  });

  testWidgets('numa coluna à esquerda, asStretch enche a largura e os outros ficam onde estavam', (tester) async {
    final (f, col) = _coluna(items: TFlowAlign.faStart);
    col
      ..add(_caixa('A'))
      ..add(_caixa('Largo', self: TAlignSelf.asStretch));
    await _show(tester, f);
    expect(_centro(tester, 'A').dx, 50);
    expect(_centro(tester, 'Largo').dx, 150);
  });

  testWidgets('numa linha com AutoSize, a altura é a do mais alto e cada filho alinha-se nela', (tester) async {
    final (f, col) = _coluna();
    final linha = col.add(TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..padding = 0
      ..gap = 0);
    linha
      ..add(_caixa('Alto', w: 50, h: 60))
      ..add(_caixa('S', w: 50, h: 20, self: TAlignSelf.asStart))
      ..add(_caixa('M', w: 50, h: 20, self: TAlignSelf.asCenter))
      ..add(_caixa('E', w: 50, h: 20, self: TAlignSelf.asEnd));
    await _show(tester, f);
    expect(_centro(tester, 'Alto').dy, 30);
    expect(_centro(tester, 'S').dy, 10);
    expect(_centro(tester, 'M').dy, 30);
    expect(_centro(tester, 'E').dy, 50);
    expect(tester.takeException(), isNull);
  });

  testWidgets('numa linha de altura fixa, asEnd vai ao fundo dela e asAuto segue o AlignItems', (tester) async {
    final (f, col) = _coluna();
    final linha = col.add(TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..padding = 0
      ..gap = 0
      ..autoSize = false
      ..height = 100);
    linha
      ..add(_caixa('S', w: 50, h: 20, self: TAlignSelf.asStart))
      ..add(_caixa('Auto', w: 50, h: 20))
      ..add(_caixa('E', w: 50, h: 20, self: TAlignSelf.asEnd));
    await _show(tester, f);
    expect(_centro(tester, 'S').dy, 10);
    expect(_centro(tester, 'Auto').dy, 50, reason: 'faStretch numa linha fica ao centro');
    expect(_centro(tester, 'E').dy, 90);
  });

  testWidgets('numa linha com AutoSize, filhos com LayoutBuilder (TCheckBox, TMemo) não rebentam', (tester) async {
    final (f, col) = _coluna();
    final linha = col.add(TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..padding = 0
      ..gap = 0);
    linha
      ..add(TMemo()
        ..width = 100
        ..height = 80)
      ..add(TCheckBox()
        ..caption = 'Ativo'
        ..width = 100
        ..height = 30
        ..alignSelf = TAlignSelf.asEnd)
      ..add(_caixa('Cima', w: 80, h: 20, self: TAlignSelf.asStart));
    await _show(tester, f);
    expect(tester.takeException(), isNull);
    expect(_centro(tester, 'Cima').dy, 10);
    expect(tester.getBottomLeft(find.text('Ativo')).dy, lessThanOrEqualTo(80));
    expect(tester.getTopLeft(find.text('Ativo')).dy, greaterThan(40), reason: 'asEnd: em baixo da linha de 80');
  });

  testWidgets('numa linha com AutoSize, um filho esticado que cresce depois faz crescer a linha', (tester) async {
    final (f, col) = _coluna();
    final linha = col.add(TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..padding = 0
      ..gap = 0);
    linha.add(_caixa('Base', w: 50, h: 20));
    final texto = linha.add(TLabel()
      ..caption = 'curto'
      ..wordWrap = true
      ..width = 100
      ..alignSelf = TAlignSelf.asStretch);
    col.add(_caixa('Depois', w: 50, h: 20));
    await _show(tester, f);
    final antes = _centro(tester, 'Depois').dy;
    texto.caption = List.filled(12, 'palavra').join(' ');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(_centro(tester, 'Depois').dy, greaterThan(antes), reason: 'a linha cresceu com o texto');
  });

  testWidgets('um alClient numa linha com AlignSelf enche a largura que sobra', (tester) async {
    final (f, col) = _coluna();
    final linha = col.add(TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..padding = 0
      ..gap = 0);
    linha
      ..add(_caixa('Fixo', w: 100, h: 40))
      ..add(_caixa('Resto', w: 10, h: 20, self: TAlignSelf.asStart)..align = TAlign.alClient);
    await _show(tester, f);
    expect(_centro(tester, 'Resto').dx, 200, reason: 'enche de 100 a 300');
    expect(_centro(tester, 'Resto').dy, 10);
  });

  testWidgets('um TWidgetHost com ContentWidth numa linha ignora o AlignSelf dos filhos, sem rebentar', (
    tester,
  ) async {
    final (f, col) = _coluna();
    final linha = col.add(TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..padding = 0
      ..gap = 0);
    final host = linha.add(TWidgetHost()..contentWidth = true);
    host.add(_caixa('Dentro', h: 20, self: TAlignSelf.asEnd)); // o host tem 25 de altura
    await _show(tester, f);
    expect(tester.takeException(), isNull);
    expect(find.text('Dentro'), findsOneWidget);
  });

  testWidgets('sem nenhum AlignSelf, a linha e a coluna ficam como eram', (tester) async {
    final (f, col) = _coluna(items: TFlowAlign.faCenter);
    col.add(_caixa('A'));
    await _show(tester, f);
    expect(_centro(tester, 'A').dx, 150);
    expect(find.byType(IntrinsicHeight), findsNothing);
  });

  test('metadados, ajuda, enum do designer e código gerado', () {
    for (final type in ['TLabel', 'TButton', 'TPanel', 'TFlowPanel', 'TEdit']) {
      final d = radMeta[type]!.prop('AlignSelf');
      expect(d?.def, 'asAuto', reason: type);
      expect(d?.enumType, 'TAlignSelf');
      expect(propHelp(type, 'AlignSelf', lang: 'pt'), isNotEmpty);
      expect(propHelp(type, 'AlignSelf', lang: 'en'), isNotEmpty);
    }
    expect(runtimeEnums['TAlignSelf'], TAlignSelf.values);
    expect(TLabel().alignSelf, TAlignSelf.asAuto);
    final form = newFormModel('Form1');
    final l = CompModel(type: 'TLabel', name: 'Label1', props: {'AlignSelf': 'asEnd'});
    form.children.add(l);
    l.parent = form;
    expect(generateFormBase(form), contains('..alignSelf = TAlignSelf.asEnd'));
  });
}
