// Os botões flutuantes (Style = bsFab, bsFabSmall, bsFabLarge): o TButton e o TIconButton
// desenham o FloatingActionButton do Flutter (Material 3), com o tamanho, a cor primaryContainer e
// os cantos dele. Antes, um botão flutuante convertido era um TButton cheio (bsFilled), com o ícone
// de 18 e a largura da caixa.
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Abre um formulário só com [control]; [inFlow]: dentro de um TFlowPanel (o tamanho é o do
/// conteúdo), senão posto à mão com [bounds].
Future<void> _open(WidgetTester tester, TControl control, {bool inFlow = true, Rect? bounds}) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 800;
  if (inFlow) {
    f
        .add(
          TFlowPanel()
            ..alignItems = TFlowAlign.faStart
            ..padding = 0
            ..gap = 0
            ..setBounds(0, 0, 400, 800),
        )
        .add(control);
  } else {
    final b = bounds!;
    f.add(control..setBounds(b.left, b.top, b.width, b.height));
  }
  await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

/// O tamanho de [reference] no mesmo tema.
Future<Size> _reference(WidgetTester tester, Widget reference) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      home: Scaffold(body: Align(alignment: Alignment.topLeft, child: reference)),
    ),
  );
  await tester.pumpAndSettle();
  return tester.getSize(find.byType(FloatingActionButton));
}

void main() {
  testWidgets('bsFab só com ícone: o FloatingActionButton de 56 × 56, com o ícone de 24', (tester) async {
    final want = await _reference(tester, FloatingActionButton(onPressed: () {}, child: const Icon(Icons.add)));
    await _open(
      tester,
      TButton()
        ..style = TButtonStyle.bsFab
        ..icon = Icons.add
        ..autoSize = true,
    );
    expect(find.byType(FloatingActionButton), findsOneWidget);
    expect(tester.getSize(find.byType(FloatingActionButton)), want);
    expect(want, const Size(56, 56));
    expect(tester.getSize(find.byIcon(Icons.add)), const Size(24, 24));
  });

  testWidgets('bsFab com texto: o FloatingActionButton.extended, com a largura do conteúdo', (tester) async {
    final want = await _reference(
      tester,
      FloatingActionButton.extended(onPressed: () {}, icon: const Icon(Icons.edit), label: const Text('Criar')),
    );
    await _open(
      tester,
      TButton()
        ..style = TButtonStyle.bsFab
        ..icon = Icons.edit
        ..caption = 'Criar'
        ..autoSize = true,
    );
    expect(tester.getSize(find.byType(FloatingActionButton)), want);
    expect(find.text('Criar'), findsOneWidget);
  });

  testWidgets('bsFabSmall e bsFabLarge: o tamanho do .small e do .large', (tester) async {
    // (o .small tem 40, mais a área de toque que o tema dá na plataforma: 48 nos testes)
    final small = await _reference(tester, FloatingActionButton.small(onPressed: () {}, child: const Icon(Icons.add)));
    final large = await _reference(tester, FloatingActionButton.large(onPressed: () {}, child: const Icon(Icons.add)));
    expect(large, const Size(96, 96));
    for (final (style, want) in [(TButtonStyle.bsFabSmall, small), (TButtonStyle.bsFabLarge, large)]) {
      await _open(
        tester,
        TButton()
          ..style = style
          ..icon = Icons.add
          ..autoSize = true,
      );
      expect(tester.getSize(find.byType(FloatingActionButton)), want, reason: '$style');
    }
  });

  testWidgets('a cor de fundo é a primaryContainer do tema (a do Flutter), ou a Color dada', (tester) async {
    await _open(
      tester,
      TButton()
        ..style = TButtonStyle.bsFab
        ..icon = Icons.add
        ..autoSize = true,
    );
    final fab = tester.widget<FloatingActionButton>(find.byType(FloatingActionButton));
    expect(fab.backgroundColor, isNull, reason: 'sem Color, a do tema');
    await _open(
      tester,
      TButton()
        ..style = TButtonStyle.bsFab
        ..icon = Icons.add
        ..color = Colors.orange
        ..autoSize = true,
    );
    expect(tester.widget<FloatingActionButton>(find.byType(FloatingActionButton)).backgroundColor, Colors.orange);
  });

  testWidgets('posto à mão numa caixa maior, fica com o tamanho dele, no canto de baixo à direita', (tester) async {
    await _open(
      tester,
      TButton()
        ..style = TButtonStyle.bsFab
        ..icon = Icons.add,
      inFlow: false,
      bounds: const Rect.fromLTWH(100, 600, 200, 100),
    );
    final r = tester.getRect(find.byType(FloatingActionButton));
    expect(r.size, const Size(56, 56));
    expect(r.bottomRight, const Offset(300, 700));
  });

  testWidgets('o .extended com um texto comprido numa caixa larga: cabe, encostado à direita', (tester) async {
    await _open(
      tester,
      TButton()
        ..style = TButtonStyle.bsFab
        ..icon = Icons.add
        ..caption = 'Novo atendimento',
      inFlow: false,
      bounds: const Rect.fromLTWH(24, 728, 360, 56),
    );
    expect(tester.takeException(), isNull);
    final r = tester.getRect(find.byType(FloatingActionButton));
    expect(r.right, 384);
    expect(r.width, lessThan(360));
    expect(find.text('Novo atendimento'), findsOneWidget);
  });

  testWidgets('o Hint é a dica do botão flutuante (o nome para os leitores de ecrã)', (tester) async {
    await _open(
      tester,
      TButton()
        ..style = TButtonStyle.bsFab
        ..icon = Icons.add
        ..hint = 'Novo'
        ..autoSize = true,
    );
    expect(tester.widget<FloatingActionButton>(find.byType(FloatingActionButton)).tooltip, 'Novo');
  });

  testWidgets('o clique corre o OnClick; sem Enabled, o botão não responde', (tester) async {
    var clicks = 0;
    final b = TButton()
      ..style = TButtonStyle.bsFab
      ..icon = Icons.add
      ..autoSize = true
      ..onClick = (_) => clicks++;
    await _open(tester, b);
    await tester.tap(find.byType(FloatingActionButton));
    expect(clicks, 1);
    b.enabled = false;
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton), warnIfMissed: false);
    expect(clicks, 1);
  });

  testWidgets('dois botões flutuantes no mesmo ecrã não chocam (sem heroTag)', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final f = TForm()
      ..titleBar = false
      ..width = 400
      ..height = 800;
    final p = f.add(
      TFlowPanel()
        ..padding = 0
        ..setBounds(0, 0, 400, 800),
    );
    for (var i = 0; i < 2; i++) {
      p.add(
        TButton()
          ..style = TButtonStyle.bsFab
          ..icon = Icons.add
          ..autoSize = true,
      );
    }
    await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(FloatingActionButton), findsNWidgets(2));
  });

  testWidgets('TIconButton com bsFab: o FloatingActionButton com o ícone', (tester) async {
    await _open(
      tester,
      TIconButton()
        ..style = TButtonStyle.bsFab
        ..icon = Icons.add
        ..setBounds(0, 0, 56, 56),
    );
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  test('o designer conhece os três estilos', () {
    expect(radEnumNames['TButtonStyle'], containsAll(['bsFab', 'bsFabSmall', 'bsFabLarge']));
  });
}
