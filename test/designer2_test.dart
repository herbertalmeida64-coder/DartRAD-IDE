import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/sample.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

StudioController _ctl({CompModel? form, String style = 'material'}) {
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1', style: style);
  ctl.loadInMemory(proj, [(root: form ?? newFormModel('Form1'), code: initialUserUnit('Form1'))]);
  return ctl;
}

Future<void> _pump(WidgetTester tester, StudioController ctl) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(() => radStyle = TRadStyle.rsMaterial);
  await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
  await tester.pumpAndSettle();
}

Offset _origin(WidgetTester tester) => tester.getTopLeft(find.byType(RadLayout).first);

Future<CompModel> _place(WidgetTester tester, StudioController ctl, String type, Offset at) async {
  ctl.setTool(type);
  await tester.tapAt(_origin(tester) + at);
  await tester.pumpAndSettle();
  return ctl.selected!;
}

void main() {
  testWidgets('Shift+clique seleciona vários; arrastar move todos; alinhar', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);
    final a = await _place(tester, ctl, 'TButton', const Offset(16, 16));
    final b = await _place(tester, ctl, 'TButton', const Offset(160, 64));
    final c = await _place(tester, ctl, 'TButton', const Offset(320, 112));
    final o = _origin(tester);

    await tester.tapAt(o + const Offset(30, 30));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.tapAt(o + const Offset(180, 80));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tapAt(o + const Offset(340, 130));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    final d = ctl.active!;
    expect(d.selection.length, 3);
    expect(find.text('3 componentes selecionados'), findsOneWidget);

    // Arrastar o primeiro: os três andam 16 px para baixo
    final g = await tester.startGesture(o + const Offset(30, 30));
    await g.moveBy(const Offset(0, 8));
    await g.moveBy(const Offset(0, 8));
    await g.up();
    await tester.pumpAndSettle();
    expect([a, b, c].map((m) => m.props['Top']), [32, 80, 128]);

    ctl.alignSelection('left');
    expect([a, b, c].map((m) => m.props['Left']), [16, 16, 16]);
    ctl.alignSelection('spaceV');
    expect(b.props['Top'], 80);

    // Mudar uma propriedade no inspetor muda-a nos três
    ctl.setPropAll('Caption', 'OK');
    expect([a, b, c].every((m) => m.props['Caption'] == 'OK'), isTrue);
    expect((d.mirror[c]! as TButton).caption, 'OK');

    // Del apaga os três de uma vez; Ctrl+Z devolve-os
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pumpAndSettle();
    expect(d.root.children, isEmpty);
    ctl.undo();
    await tester.pumpAndSettle();
    expect(d.root.children.length, 3);
  });

  testWidgets('arrastar no fundo do formulário seleciona por retângulo', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);
    await _place(tester, ctl, 'TLabel', const Offset(16, 16));
    await _place(tester, ctl, 'TLabel', const Offset(16, 64));
    await _place(tester, ctl, 'TLabel', const Offset(240, 240));
    final o = _origin(tester);
    final g = await tester.startGesture(o + const Offset(4, 4));
    await g.moveBy(const Offset(100, 50));
    await g.moveBy(const Offset(50, 50));
    await tester.pump();
    expect(find.byType(Positioned), findsWidgets);
    await g.up();
    await tester.pumpAndSettle();
    expect(ctl.active!.selection.map((m) => m.name), ['Label1', 'Label2']);
  });

  testWidgets('TPageControl: páginas, componentes na página ativa, separadores', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);
    final pc = await _place(tester, ctl, 'TPageControl', const Offset(16, 16));
    expect(pc.children.map((s) => s.type), ['TTabSheet', 'TTabSheet']);
    expect(pc.children.map((s) => s.props['Caption']), ['TabSheet1', 'TabSheet2']);

    // Clicar dentro da página põe o botão nessa página
    final b = await _place(tester, ctl, 'TButton', const Offset(16 + 40, 16 + 60));
    expect(identical(b.parent, pc.children[0]), isTrue);

    // Clicar no 2.º separador muda a página ativa e seleciona a página
    await tester.tap(find.text('TabSheet2'));
    await tester.pumpAndSettle();
    expect(pc.props['ActivePageIndex'], 1);
    expect(identical(ctl.selected, pc.children[1]), isTrue);
    expect(find.text('Button1'), findsNothing);

    ctl.addPage(pc);
    expect(pc.children.length, 3);
    final code = generateFormBase(ctl.active!.root);
    expect(code, contains('pageControl1.add(tabSheet1);'));
    expect(code, contains('tabSheet1.add(button1);'));
    expect(code, contains('..activePageIndex = 2'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('estilo clássico: todos os componentes desenham sem erros', (tester) async {
    final ctl = _ctl(form: galleryForm(), style: 'classic');
    await _pump(tester, ctl);
    expect(radStyle, TRadStyle.rsClassic);
    expect(find.text('Gravar'), findsWidgets);
    expect(tester.takeException(), isNull);
    ctl.setProjectStyle('material');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(generateMain(ctl.project!), isNot(contains('rsClassic')));
    ctl.setProjectStyle('classic');
    expect(generateMain(ctl.project!), contains('style: TRadStyle.rsClassic,'));
  });

  test('TStringGrid: células e linhas', () {
    final g = TStringGrid();
    g.setProperty('rows', ['Nome;Idade', 'Ana;30']);
    expect(g.cell(0, 1), 'Ana');
    expect(g.cell(1, 1), '30');
    expect(g.cell(4, 4), '');
    g.setCell(2, 3, 'x;y');
    expect(g.rows.count, 4);
    expect(g.cell(2, 3), 'x,y');
    g.clearCells();
    expect(g.cell(1, 1), '');
    expect(g.cell(0, 1), 'Ana');
  });

  test('TRadioGroup: text', () {
    final r = TRadioGroup()..items.assign(['A', 'B']);
    expect(r.text, '');
    r.itemIndex = 1;
    expect(r.text, 'B');
  });
}
