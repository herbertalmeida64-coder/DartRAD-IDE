// InTitleBar dentro de uma moldura (TFrame) ou de um contentor que entra em código: o caso do
// Detalhe do aviso de uma app real (o botão de partilhar vem numa moldura que o _updateTexts põe no
// formulário). Vai para a barra do formulário, pela ordem da árvore, só os visíveis; e sai quando a
// moldura sai.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(400, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'App', form: f));
  await tester.pumpAndSettle();
}

TIconButton _action(String name, IconData icon) => TIconButton()
  ..name = name
  ..icon = icon
  ..inTitleBar = true
  ..setBounds(0, 0, 48, 48);

Finder _inBar(IconData icon) => find.descendant(of: find.byType(AppBar), matching: find.byIcon(icon));

/// Uma moldura com um botão de partilhar na barra e um texto no corpo.
TFrame _frame(TForm f) {
  final fr = TFrame(f)..name = 'FrameDetail';
  fr.add(_action('BtnShare', Icons.share));
  fr.add(
    TLabel()
      ..caption = 'Texto do aviso'
      ..setBounds(0, 0, 200, 20),
  );
  return fr;
}

void main() {
  testWidgets('moldura já no formulário ao abrir: o botão vai para a barra e não para o corpo', (tester) async {
    final f = TForm()
      ..caption = 'Aviso'
      ..width = 400
      ..height = 500;
    final col = f.add(
      TFlowPanel()
        ..align = TAlign.alClient
        ..padding = 0
        ..gap = 0,
    );
    col.add(_frame(f));
    await _show(tester, f);
    expect(_inBar(Icons.share), findsOneWidget);
    expect(find.byIcon(Icons.share), findsOneWidget, reason: 'não fica também no corpo');
  });

  testWidgets('pelo insert e num painel sem moldura posto depois de abrir: também sobe para a barra', (tester) async {
    final f = TForm()
      ..caption = 'Aviso'
      ..width = 400
      ..height = 500;
    final col = f.add(
      TFlowPanel()
        ..align = TAlign.alClient
        ..padding = 0
        ..gap = 0,
    );
    await _show(tester, f);
    col.insert(0, _frame(f));
    await tester.pumpAndSettle();
    expect(_inBar(Icons.share), findsOneWidget, reason: 'pelo insert');
    final inner = TFlowPanel()..padding = 0;
    inner.add(_action('BtnPrint', Icons.print));
    final outer = TFlowPanel()..padding = 0;
    outer.add(inner);
    col.add(outer);
    await tester.pumpAndSettle();
    expect(_inBar(Icons.print), findsOneWidget, reason: 'painel aninhado, sem moldura');
  });

  testWidgets('mudar o botão de dono (de um formulário para outro): sai de um e entra no outro', (tester) async {
    final a = TForm()
      ..caption = 'A'
      ..width = 400
      ..height = 500;
    final b = TForm()
      ..caption = 'B'
      ..width = 400
      ..height = 500;
    final btn = a.add(_action('BtnShare', Icons.share));
    final colB = b.add(
      TFlowPanel()
        ..align = TAlign.alClient
        ..padding = 0,
    );
    await _show(tester, a);
    expect(_inBar(Icons.share), findsOneWidget);
    colB.add(btn);
    await tester.pumpAndSettle();
    // O A ainda está no ecrã: a barra dele já não tem o botão (e a do B, ao abrir, tem).
    expect(find.text('A'), findsOneWidget);
    expect(_inBar(Icons.share), findsNothing, reason: 'saiu da barra do A');
    await _show(tester, b);
    expect(_inBar(Icons.share), findsOneWidget, reason: 'entrou na do B');
  });

  testWidgets('moldura posta depois num formulário com TitleBar = False: o botão fica no corpo', (tester) async {
    final f = TForm()
      ..caption = 'Aviso'
      ..titleBar = false
      ..width = 400
      ..height = 500;
    final col = f.add(
      TFlowPanel()
        ..align = TAlign.alClient
        ..padding = 0,
    );
    await _show(tester, f);
    col.add(_frame(f));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsNothing);
    expect(find.byIcon(Icons.share), findsOneWidget);
  });

  testWidgets('moldura posta em código depois de abrir (o _updateTexts): o botão sobe para a barra', (tester) async {
    final f = TForm()
      ..caption = 'Aviso'
      ..width = 400
      ..height = 500;
    f.add(_action('BtnMore', Icons.more_vert));
    final col = f.add(
      TFlowPanel()
        ..align = TAlign.alClient
        ..padding = 0
        ..gap = 0,
    );
    await _show(tester, f);
    expect(_inBar(Icons.share), findsNothing);
    final fr = col.add(_frame(f));
    await tester.pumpAndSettle();
    expect(_inBar(Icons.share), findsOneWidget);
    expect(find.text('Texto do aviso'), findsOneWidget);
    // Pela ordem da árvore: o do formulário (antes) e depois o da moldura.
    expect(tester.getCenter(_inBar(Icons.more_vert)).dx, lessThan(tester.getCenter(_inBar(Icons.share)).dx));
    // Esconder o botão tira-o da barra; tirar a moldura também.
    (fr.findComponent('BtnShare')! as TIconButton).visible = false;
    await tester.pumpAndSettle();
    expect(_inBar(Icons.share), findsNothing);
    (fr.findComponent('BtnShare')! as TIconButton).visible = true;
    await tester.pumpAndSettle();
    expect(_inBar(Icons.share), findsOneWidget);
    col.remove(fr);
    await tester.pumpAndSettle();
    expect(_inBar(Icons.share), findsNothing);
    expect(_inBar(Icons.more_vert), findsOneWidget);
  });
}
