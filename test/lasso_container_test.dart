// Seleção por retângulo dentro de contentores (painéis, páginas, áreas alClient), não só
// no fundo do formulário.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

StudioController _ctl() {
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1');
  ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
  return ctl;
}

Future<void> _pump(WidgetTester tester, StudioController ctl) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: ideTheme(),
      home: StudioPage(ctl: ctl),
    ),
  );
  await tester.pumpAndSettle();
}

Offset _origin(WidgetTester tester) => tester.getTopLeft(find.byType(RadLayout).first);

Future<CompModel> _place(WidgetTester tester, StudioController ctl, String type, Offset at) async {
  ctl.setTool(type);
  await tester.tapAt(_origin(tester) + at);
  await tester.pumpAndSettle();
  return ctl.selected!;
}

/// Arrasta de [from] a [to] (posições no formulário), em passos, e larga.
Future<void> _drag(WidgetTester tester, Offset from, Offset to) async {
  final o = _origin(tester);
  final g = await tester.startGesture(o + from);
  final step = (to - from) / 4;
  for (var i = 0; i < 4; i++) {
    await g.moveBy(step);
    await tester.pump();
  }
  await g.up();
  await tester.pumpAndSettle();
}

/// Um painel em (200, 40) de 240×200 com três botões dentro e um botão fora.
Future<({CompModel panel, List<CompModel> inside, CompModel outside})> _panelWithButtons(
  WidgetTester tester,
  StudioController ctl,
) async {
  final panel = await _place(tester, ctl, 'TPanel', const Offset(200, 40));
  ctl.setProp(panel, panel.meta.prop('Width')!, 240);
  ctl.setProp(panel, panel.meta.prop('Height')!, 200);
  await tester.pumpAndSettle();
  final inside = [
    await _place(tester, ctl, 'TButton', const Offset(200 + 16, 40 + 16)),
    await _place(tester, ctl, 'TButton', const Offset(200 + 16, 40 + 64)),
    await _place(tester, ctl, 'TButton', const Offset(200 + 16, 40 + 152)),
  ];
  for (final b in inside) {
    expect(identical(b.parent, panel), isTrue);
  }
  final outside = await _place(tester, ctl, 'TButton', const Offset(16, 16));
  // Passa o tempo do duplo clique, para o próximo toque não contar como um.
  await tester.pump(const Duration(milliseconds: 600));
  return (panel: panel, inside: inside, outside: outside);
}

void main() {
  testWidgets('Ctrl+arrastar dentro de um painel seleciona os componentes de dentro', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);
    final x = await _panelWithButtons(tester, ctl);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    // Do canto livre do painel até apanhar os dois primeiros botões (não o terceiro).
    await _drag(tester, const Offset(200 + 150, 40 + 4), const Offset(200 + 20, 40 + 80));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();

    expect(ctl.active!.selection.map((m) => m.name), [x.inside[0].name, x.inside[1].name]);
    // O painel não saiu do sítio.
    expect(x.panel.props['Left'], 200);
    expect(x.panel.props['Top'], 40);
  });

  testWidgets('sem Ctrl, arrastar um painel solto move-o (como antes)', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);
    final x = await _panelWithButtons(tester, ctl);
    await _drag(tester, const Offset(200 + 150, 40 + 4), const Offset(200 + 150 + 32, 40 + 4 + 16));
    expect(x.panel.props['Left'], 232);
    expect(x.panel.props['Top'], 56);
    expect(ctl.active!.selection.map((m) => m.name), [x.panel.name]);
  });

  testWidgets('num contentor que não se move (alClient), arrastar no fundo seleciona por retângulo', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);
    final panel = await _place(tester, ctl, 'TPanel', const Offset(40, 40));
    ctl.setProp(panel, panel.meta.prop('Align')!, 'alClient');
    await tester.pumpAndSettle();
    final a = await _place(tester, ctl, 'TButton', const Offset(16, 16));
    final b = await _place(tester, ctl, 'TButton', const Offset(16, 64));
    final c = await _place(tester, ctl, 'TButton', const Offset(240, 240));
    expect(identical(c.parent, panel), isTrue);
    await tester.pump(const Duration(milliseconds: 600));

    final o = _origin(tester);
    final g = await tester.startGesture(o + const Offset(200, 4));
    await g.moveBy(const Offset(-100, 40));
    await g.moveBy(const Offset(-90, 50));
    await tester.pump();
    // O retângulo desenha-se enquanto se arrasta.
    expect(find.byKey(const ValueKey('designer-lasso')), findsOneWidget);
    await g.up();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('designer-lasso')), findsNothing);
    expect(ctl.active!.selection.map((m) => m.name), [a.name, b.name]);

    // Um retângulo que não apanha nada deixa o contentor selecionado.
    await _drag(tester, const Offset(300, 100), const Offset(340, 140));
    expect(ctl.active!.selection.map((m) => m.name), [panel.name]);
  });

  testWidgets('dentro de uma página do TPageControl também', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);
    final pc = await _place(tester, ctl, 'TPageControl', const Offset(16, 16));
    ctl.setProp(pc, pc.meta.prop('Width')!, 400);
    ctl.setProp(pc, pc.meta.prop('Height')!, 300);
    await tester.pumpAndSettle();
    final a = await _place(tester, ctl, 'TButton', const Offset(16 + 24, 16 + 64));
    final b = await _place(tester, ctl, 'TButton', const Offset(16 + 24, 16 + 112));
    expect(identical(a.parent, pc.children.first), isTrue);
    await tester.pump(const Duration(milliseconds: 600));

    await _drag(tester, const Offset(16 + 300, 16 + 60), const Offset(16 + 30, 16 + 130));
    expect(ctl.active!.selection.map((m) => m.name), [a.name, b.name]);
  });

  testWidgets('Ctrl+clique num contentor, sem arrastar, continua a juntar à seleção', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);
    final x = await _panelWithButtons(tester, ctl);
    final o = _origin(tester);
    await tester.tapAt(o + const Offset(30, 30)); // o botão de fora
    await tester.pump(const Duration(milliseconds: 600));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.tapAt(o + const Offset(200 + 150, 40 + 4)); // o painel
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(ctl.active!.selection.map((m) => m.name), [x.outside.name, x.panel.name]);
  });
}
