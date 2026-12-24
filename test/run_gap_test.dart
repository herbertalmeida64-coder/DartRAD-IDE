// RunGap no TFlowPanel (o runSpacing do Wrap do Flutter): com Wrap, o espaço entre as linhas (ou
// colunas) que se formam. -1 (a omissão) = o Gap, como sempre foi; 0 escrito dá 0.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uma linha que dá a volta: quatro caixas de 150 × 40 num painel de 320 (duas por linha).
Future<TFlowPanel> _show(WidgetTester tester, {double? runGap}) async {
  tester.view.physicalSize = const Size(320, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 320
    ..height = 400;
  final linha = f.add(TFlowPanel()
    ..direction = TFlowDirection.fdRow
    ..wrap = true
    ..padding = 0
    ..gap = 8
    ..setBounds(0, 0, 320, 200));
  if (runGap != null) linha.runGap = runGap;
  for (final t in ['A', 'B', 'C', 'D']) {
    linha.add(TPanel()
      ..caption = t
      ..bevelOuter = TBevelCut.bvNone
      ..width = 150
      ..height = 40);
  }
  await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
  await tester.pumpAndSettle();
  return linha;
}

double _entreLinhas(WidgetTester tester) => tester.getCenter(find.text('C')).dy - tester.getCenter(find.text('A')).dy;
double _entreColunas(WidgetTester tester) => tester.getCenter(find.text('B')).dx - tester.getCenter(find.text('A')).dx;

void main() {
  testWidgets('por omissão (-1) o espaço entre as linhas é o Gap, como era', (tester) async {
    final linha = await _show(tester);
    expect(linha.runGap, -1);
    expect(_entreLinhas(tester), 40 + 8);
    expect(_entreColunas(tester), 150 + 8);
  });

  testWidgets('RunGap à parte: 20 entre as linhas, o Gap fica entre os componentes', (tester) async {
    await _show(tester, runGap: 20);
    expect(_entreLinhas(tester), 40 + 20);
    expect(_entreColunas(tester), 150 + 8);
  });

  testWidgets('um RunGap de 0 escrito dá 0 (não volta ao Gap)', (tester) async {
    await _show(tester, runGap: 0);
    expect(_entreLinhas(tester), 40);
  });

  test('metadados, ajuda, código gerado e .rform antigos', () {
    final d = radMeta['TFlowPanel']!.prop('RunGap');
    expect(d?.def, -1);
    expect(propHelp('TFlowPanel', 'RunGap', lang: 'pt'), contains('-1'));
    expect(propHelp('TFlowPanel', 'RunGap', lang: 'en'), contains('-1'));
    final form = newFormModel('Form1');
    final antigo = CompModel(type: 'TFlowPanel', name: 'Antigo', props: {'Wrap': true});
    final novo = CompModel(type: 'TFlowPanel', name: 'Novo', props: {'Wrap': true, 'RunGap': 0});
    form.children.addAll([antigo, novo]);
    antigo.parent = form;
    novo.parent = form;
    final code = generateFormBase(form);
    final linhasAntigo = code.split('\n').where((l) => l.contains('runGap')).toList();
    expect(linhasAntigo, ['      ..runGap = 0;'], reason: 'só o novo; um .rform antigo (sem RunGap) gera o mesmo de antes');
  });
}
