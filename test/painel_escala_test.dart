// Painel que escala o conteúdo (m4-importador-1-1-2, peça 3), como o FittedBox do Flutter: com
// ScaleContent, os filhos ficam no tamanho do desenho (Width × Height) e o conjunto escala para o
// tamanho que o painel tem na janela. O fundo e a moldura do painel não escalam.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um painel alClient desenhado a 200 × 100, com uma caixa interior que o enche e o texto X ao meio.
(TForm, TPanel) _form(TContentScale scale) {
  final f = TForm()
    ..width = 400
    ..height = 400
    ..titleBar = false;
  final painel = f.add(TPanel()
    ..align = TAlign.alClient
    ..width = 200
    ..height = 100
    ..bevelOuter = TBevelCut.bvNone
    ..scaleContent = scale);
  painel.add(TPanel()
    ..setBounds(0, 0, 200, 100)
    ..bevelOuter = TBevelCut.bvNone
    ..caption = 'X');
  return (f, painel);
}

Future<void> _show(WidgetTester tester, TForm f, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

/// O texto X sem escala (o tamanho de referência).
Future<Size> _base(WidgetTester tester) async {
  final (f, _) = _form(TContentScale.csNone);
  await _show(tester, f, const Size(200, 100));
  return tester.getRect(find.text('X')).size;
}

void main() {
  testWidgets('csNone (a omissão): os filhos ficam onde o desenho os pôs, sem escala', (tester) async {
    final base = await _base(tester);
    final (f, painel) = _form(TContentScale.csNone);
    expect(painel.scaleContent, TContentScale.csNone);
    await _show(tester, f, const Size(800, 400));
    expect(tester.getCenter(find.text('X')), const Offset(100, 50));
    expect(tester.getRect(find.text('X')).size, base);
  });

  testWidgets('csContain: escala o conjunto até caber, sem deformar', (tester) async {
    final base = await _base(tester);
    final (f, _) = _form(TContentScale.csContain);
    await _show(tester, f, const Size(800, 400));
    final r = tester.getRect(find.text('X'));
    expect(r.center, const Offset(400, 200));
    expect(r.height, moreOrLessEquals(base.height * 4, epsilon: 0.01));
  });

  testWidgets('csScaleDown: só encolhe (numa janela maior fica no tamanho do desenho, ao meio)', (tester) async {
    final base = await _base(tester);
    final (f, _) = _form(TContentScale.csScaleDown);
    await _show(tester, f, const Size(800, 400));
    expect(tester.getCenter(find.text('X')), const Offset(400, 200));
    expect(tester.getRect(find.text('X')).height, moreOrLessEquals(base.height, epsilon: 0.01));
    await _show(tester, f, const Size(100, 50));
    expect(tester.getRect(find.text('X')).height, moreOrLessEquals(base.height / 2, epsilon: 0.01));
  });

  testWidgets('csFill: estica em cada eixo à parte', (tester) async {
    final base = await _base(tester);
    final (f, _) = _form(TContentScale.csFill);
    // A janela não pode ser mais baixa do que o formulário (400): senão ele desliza e o painel fica
    // com os 400. Aqui o painel tem 400 × 400: 2 na largura, 4 na altura.
    await _show(tester, f, const Size(400, 400));
    final r = tester.getRect(find.text('X'));
    expect(r.width, moreOrLessEquals(base.width * 2, epsilon: 0.01));
    expect(r.height, moreOrLessEquals(base.height * 4, epsilon: 0.01));
  });

  testWidgets('csFitWidth: a largura manda (o que passar da altura não se vê fora do painel)', (tester) async {
    final base = await _base(tester);
    final (f, _) = _form(TContentScale.csFitWidth);
    await _show(tester, f, const Size(400, 100));
    expect(tester.getRect(find.text('X')).height, moreOrLessEquals(base.height * 2, epsilon: 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('num TFlowPanel, a linha de filhos encolhe para caber na largura', (tester) async {
    final f = TForm()
      ..width = 400
      ..height = 400
      ..titleBar = false;
    final col = f.add(TFlowPanel()
      ..align = TAlign.alClient
      ..padding = 0);
    final linha = col.add(TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..padding = 0
      ..gap = 0
      ..width = 400
      ..height = 40
      ..autoSize = false
      ..scaleContent = TContentScale.csScaleDown);
    linha.add(TLabel()
      ..caption = 'Um texto comprido'
      ..autoSize = false
      ..width = 400
      ..height = 40);
    await _show(tester, f, const Size(400, 400));
    final inteiro = tester.getRect(find.text('Um texto comprido')).height;
    await _show(tester, f, const Size(200, 400));
    expect(tester.getRect(find.text('Um texto comprido')).height, moreOrLessEquals(inteiro / 2, epsilon: 0.01));
    expect(tester.takeException(), isNull, reason: 'encolhe em vez de transbordar');
  });

  testWidgets('um botão dentro do conteúdo escalado recebe o toque onde se vê', (tester) async {
    final (f, painel) = _form(TContentScale.csContain);
    var cliques = 0;
    painel.add(TButton()
      ..setBounds(150, 70, 40, 20)
      ..caption = 'Ok').onClick = (_) => cliques++;
    await _show(tester, f, const Size(800, 400));
    // A escala é 4: o botão desenhado em (150, 70) aparece em (600, 280), com 160 × 80.
    expect(tester.getCenter(find.text('Ok')), const Offset(680, 320));
    await tester.tap(find.text('Ok'));
    await tester.pump();
    expect(cliques, 1);
  });

  testWidgets('a margem fica por fora: no tamanho do desenho, o conteúdo fica a 1:1', (tester) async {
    final base = await _base(tester);
    final (f, painel) = _form(TContentScale.csContain);
    painel.margin = 10;
    painel.controls.single.setBounds(0, 0, 180, 80);
    await _show(tester, f, const Size(200, 100));
    expect(tester.getRect(find.text('X')).height, moreOrLessEquals(base.height, epsilon: 0.01));
  });

  test('metadados, ajuda, enum do designer e código gerado', () {
    for (final type in ['TPanel', 'TFlowPanel']) {
      final d = radMeta[type]!.prop('ScaleContent');
      expect(d?.def, 'csNone', reason: type);
      expect(d?.enumType, 'TContentScale');
      expect(propHelp(type, 'ScaleContent', lang: 'pt'), isNotEmpty);
      expect(propHelp(type, 'ScaleContent', lang: 'en'), isNotEmpty);
    }
    expect(runtimeEnums['TContentScale'], TContentScale.values);
    final form = newFormModel('Form1');
    final p = CompModel(type: 'TPanel', name: 'Placar', props: {'ScaleContent': 'csContain'});
    form.children.add(p);
    p.parent = form;
    expect(generateFormBase(form), contains('..scaleContent = TContentScale.csContain'));
  });
}
