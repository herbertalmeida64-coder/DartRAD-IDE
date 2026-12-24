// Linhas (ícone + texto, botões com AutoSize), TChip, TSegmentedButton e showSnackBar.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _app(WidgetTester tester, TForm f, {Size size = const Size(360, 700)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'T', form: f));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('linha AutoSize esticada pelo pai: largura toda, ícone ao meio do texto de 2 linhas', (tester) async {
    final f = TForm()..titleBar = false;
    final col = f.add(TScrollBox()
      ..align = TAlign.alClient
      ..padding = 0);
    final row = col.add(TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..padding = 0);
    row.add(TIcon()
      ..icon = Icons.info_outline
      ..width = 24
      ..height = 24);
    row.add(TLabel()
      ..caption = 'Ainda não há Devocional para hoje. Veja os anteriores no arquivo.'
      ..wordWrap = true);
    await _app(tester, f);
    final label = tester.getRect(find.textContaining('Ainda não há'));
    final icon = tester.getRect(find.byIcon(Icons.info_outline));
    expect(label.height, greaterThan(30), reason: 'duas linhas');
    expect(icon.center.dy, closeTo(label.center.dy, 2), reason: 'ícone ao meio, não em baixo');
    expect(label.right, lessThanOrEqualTo(360.5));
  });

  testWidgets('TButton AutoSize numa linha: largura do texto; sem espaço, encurta sem transbordar', (tester) async {
    final f = TForm()..titleBar = false;
    final row = f.add(TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..autoSize = false
      ..padding = 0
      ..width = 360
      ..height = 48);
    row.add(TButton()
      ..caption = 'Mt 11'
      ..autoSize = true
      ..width = 300);
    row.add(TButton()
      ..caption = 'Mateus 11:28-30 — Vinde a mim todos os que estais cansados e oprimidos'
      ..autoSize = true
      ..icon = Icons.menu_book
      ..width = 40);
    await _app(tester, f);
    final short = tester.getRect(find.ancestor(of: find.text('Mt 11'), matching: find.byType(ElevatedButton)));
    expect(short.width, lessThan(120), reason: 'não usa os 300 do inspetor');
    final long = tester.getRect(find.ancestor(of: find.textContaining('Mateus'), matching: find.byType(ElevatedButton)));
    expect(long.right, lessThanOrEqualTo(360.5), reason: 'encurta com … em vez de transbordar');
    expect(long.width, greaterThan(100), reason: 'não usa os 40 do inspetor');
  });

  testWidgets('TChip: etiqueta encolhe ao texto; filtro liga e desliga', (tester) async {
    final f = TForm()..titleBar = false;
    final wrap = f.add(TFlowPanel()
      ..direction = TFlowDirection.fdRow
      ..wrap = true
      ..align = TAlign.alTop
      ..height = 100);
    wrap.add(TChip()
      ..caption = 'Fixado'
      ..width = 300); // não conta: a largura é a do texto
    final filtro = wrap.add(TChip()
      ..caption = 'Só favoritos'
      ..kind = TChipKind.ckFilter);
    var clicks = 0;
    filtro.onClick = (_) => clicks++;
    await _app(tester, f);
    final pill = tester.getRect(find.ancestor(of: find.text('Fixado'), matching: find.byType(Container)).first);
    expect(pill.width, lessThan(tester.getSize(find.text('Fixado')).width + 40));
    await tester.tap(find.text('Só favoritos'));
    await tester.pumpAndSettle();
    expect(filtro.checked, isTrue);
    expect(clicks, 1);
  });

  testWidgets('TSegmentedButton e showSnackBar', (tester) async {
    final f = TForm()..titleBar = false;
    final seg = f.add(TSegmentedButton()
      ..width = 340
      ..height = 48);
    seg.items.assign(['Sistema', 'Claro', 'Escuro']);
    seg.onChange = (_) => showSnackBar('Tema: ${seg.text}', action: 'Desfazer', onAction: () => seg.itemIndex = 0);
    await _app(tester, f);
    expect(find.byType(RadSegmentedBar), findsOneWidget);
    await tester.tap(find.text('Escuro'));
    await tester.pumpAndSettle();
    expect(seg.itemIndex, 2);
    expect(find.text('Tema: Escuro'), findsOneWidget);
    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    expect(seg.itemIndex, 0);
  });
}
