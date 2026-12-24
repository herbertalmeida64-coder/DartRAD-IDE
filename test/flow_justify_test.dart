// Justify do TFlowPanel: onde ficam os filhos no sentido em que fluem, quando sobra espaço.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/registry_ui.dart' show jsonToRuntime;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um painel de 400 × 200 em (0, 0) com dois botões de 80 × 30, sem margem e com 10 de intervalo.
({TForm form, TFlowPanel panel}) _form({TFlowDirection direction = TFlowDirection.fdRow}) {
  final f = TForm()
    ..titleBar = false
    ..width = 600
    ..height = 400;
  final p = f.add(
    TFlowPanel()
      ..direction = direction
      ..autoSize = false
      ..padding = 0
      ..gap = 10
      ..alignItems = TFlowAlign.faStart
      ..setBounds(0, 0, 400, 200),
  );
  for (final n in ['A', 'B']) {
    p.add(
      TButton()
        ..caption = n
        ..setBounds(0, 0, 80, 30),
    );
  }
  return (form: f, panel: p);
}

Future<void> _show(WidgetTester tester, TForm f) async {
  await tester.pumpWidget(RadApp(title: 'App', form: f));
  await tester.pumpAndSettle();
}

Rect _rect(WidgetTester tester, String caption) =>
    tester.getRect(find.ancestor(of: find.text(caption), matching: find.byType(ElevatedButton)));

void main() {
  testWidgets('linha: fjStart (por omissão), fjCenter, fjEnd e fjSpaceBetween', (tester) async {
    final x = _form();
    await _show(tester, x.form);
    final left = tester.getRect(find.byType(RadFlow)).left;
    expect(x.panel.justify, TFlowJustify.fjStart);
    expect(_rect(tester, 'A').left - left, 0);
    expect(_rect(tester, 'B').left - left, 90);

    x.panel.justify = TFlowJustify.fjEnd;
    await tester.pumpAndSettle();
    expect(_rect(tester, 'B').right - left, 400);
    expect(_rect(tester, 'A').left - left, 400 - 80 - 10 - 80);

    x.panel.justify = TFlowJustify.fjCenter;
    await tester.pumpAndSettle();
    expect(_rect(tester, 'A').left - left, (400 - 170) / 2);

    x.panel.justify = TFlowJustify.fjSpaceBetween;
    await tester.pumpAndSettle();
    expect(_rect(tester, 'A').left - left, 0);
    expect(_rect(tester, 'B').right - left, 400);
  });

  testWidgets('coluna com altura fixa: fjEnd encosta ao fundo', (tester) async {
    final x = _form(direction: TFlowDirection.fdColumn);
    x.panel.justify = TFlowJustify.fjEnd;
    await _show(tester, x.form);
    final top = tester.getRect(find.byType(RadFlow)).top;
    expect(_rect(tester, 'B').bottom - top, 200);
    expect(_rect(tester, 'A').top - top, 200 - 30 - 10 - 30);
  });

  testWidgets('com Wrap: fjEnd encosta cada linha à direita', (tester) async {
    final x = _form();
    x.panel
      ..wrap = true
      ..justify = TFlowJustify.fjEnd;
    await _show(tester, x.form);
    final left = tester.getRect(find.byType(RadFlow)).left;
    expect(_rect(tester, 'B').right - left, 400);
  });

  testWidgets('não faz nada quando um filho alClient fica com o que sobra', (tester) async {
    final x = _form();
    x.panel.justify = TFlowJustify.fjEnd;
    x.panel.add(
      TPanel()
        ..align = TAlign.alClient
        ..setBounds(0, 0, 50, 30),
    );
    await _show(tester, x.form);
    final left = tester.getRect(find.byType(RadFlow)).left;
    expect(_rect(tester, 'A').left - left, 0);
  });

  for (final (nome, ponta, intervalo) in [('fjSpaceAround', 30, 70), ('fjSpaceEvenly', 40, 50)]) {
    for (final direcao in TFlowDirection.values) {
      for (final wrap in [false, true]) {
        testWidgets('$nome em ${direcao.name} com Wrap=$wrap', (tester) async {
          final x = _form(direction: direcao);
          final linha = direcao == TFlowDirection.fdRow;
          x.panel
            ..setBounds(0, 0, 290, 190)
            ..wrap = wrap
            ..justify = TFlowJustify.values.byName(nome);
          if (wrap) {
            x.panel.add(
              TButton()
                ..caption = 'C'
                ..setBounds(0, 0, linha ? 250 : 80, linha ? 30 : 150),
            );
          }
          await _show(tester, x.form);
          final painel = tester.getRect(find.byType(RadFlow));
          final a = _rect(tester, 'A');
          final b = _rect(tester, 'B');
          // Sobram 120 px no eixo principal depois dos dois botões e do Gap de 10.
          expect(linha ? a.left - painel.left : a.top - painel.top, ponta);
          expect(linha ? b.left - a.right : b.top - a.bottom, intervalo);
          expect(linha ? painel.right - b.right : painel.bottom - b.bottom, ponta);
          if (wrap) {
            final c = _rect(tester, 'C');
            // O terceiro botão fica sozinho na linha ou coluna seguinte.
            expect(linha ? c.top : c.left, greaterThan(linha ? a.bottom : a.right));
            expect(linha ? c.left - painel.left : c.top - painel.top, 20);
          }
        });
      }
    }
  }

  test('metadados, ajuda e código gerado', () {
    final p = radMeta['TFlowPanel']!.props.firstWhere((p) => p.key == 'Justify');
    expect(p.def, 'fjStart');
    expect(radEnumNames[p.enumType], ['fjStart', 'fjCenter', 'fjEnd', 'fjSpaceBetween', 'fjSpaceAround', 'fjSpaceEvenly']);

    final root = newFormModel('Form1');
    root.children.add(CompModel(type: 'TFlowPanel', name: 'FlowPanel1')..props['Justify'] = 'fjEnd');
    expect(generateFormBase(root), contains('justify = TFlowJustify.fjEnd'));
    for (final nome in ['fjSpaceAround', 'fjSpaceEvenly']) {
      expect(jsonToRuntime(p, nome), TFlowJustify.values.byName(nome));
      for (final lingua in ['pt', 'en']) {
        expect(propHelp('TFlowPanel', 'Justify', lang: lingua), contains(nome));
      }
      root.children.single.props['Justify'] = nome;
      expect(generateFormBase(decodeForm(encodeForm(root))), contains('justify = TFlowJustify.$nome'));
    }
  });

  test('formulários existentes conservam a omissão e os quatro valores anteriores', () {
    final root = newFormModel('Form1');
    final painel = CompModel(type: 'TFlowPanel', name: 'FlowPanel1');
    root.children.add(painel);
    final semJustify = generateFormBase(root);
    expect(semJustify, isNot(contains('justify =')));
    for (final nome in [null, 'fjStart', 'fjCenter', 'fjEnd', 'fjSpaceBetween']) {
      if (nome != null) painel.props['Justify'] = nome;
      final texto = encodeForm(root);
      final antigo = decodeForm(texto);
      expect(encodeForm(antigo), texto);
      final codigo = generateFormBase(antigo);
      if (nome == null || nome == 'fjStart') {
        expect(codigo, semJustify);
      } else {
        expect(codigo, contains('justify = TFlowJustify.$nome'));
      }
    }
  });
}
