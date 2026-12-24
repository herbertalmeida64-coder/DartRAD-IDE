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

StudioController _ctl({bool sample = false}) {
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1');
  ctl.loadInMemory(proj, [
    sample
        ? (root: sampleForm(), code: sampleCode)
        : (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
  ]);
  return ctl;
}

Future<void> _pump(WidgetTester tester, StudioController ctl) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
  await tester.pumpAndSettle();
}

/// Posição no ecrã do canto superior esquerdo da área do formulário.
Offset _formOrigin(WidgetTester tester, StudioController ctl) =>
    tester.getTopLeft(find.byType(RadLayout).first);

void main() {
  testWidgets('clicar na paleta e no formulário coloca um TButton', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);

    await tester.tap(find.byTooltip(RegExp(r'^TButton')));
    await tester.pump();
    expect(ctl.paletteTool, 'TButton');

    final o = _formOrigin(tester, ctl);
    await tester.tapAt(o + const Offset(50, 60));
    await tester.pumpAndSettle();

    final b = ctl.active!.root.find('Button1')!;
    expect(b.type, 'TButton');
    expect(b.props['Left'], 48); // encaixa na grelha de 8
    expect(b.props['Top'], 64);
    expect(b.props['Caption'], 'Button1');
    expect(ctl.paletteTool, isNull);
    expect(identical(ctl.selected, b), isTrue);
    // O espelho do runtime tem o botão
    expect(ctl.active!.mirrorForm.findComponent('Button1'), isA<TButton>());
    expect(find.text('Button1'), findsWidgets);
  });

  // Camadas (m4-importador-1-1-23): Ctrl+PageUp/PageDown sobe e desce a camada selecionada. O
  // Ctrl+Shift+↑/↓ já é do designer (redimensionar 1 px), por isso não se usa.
  testWidgets('Ctrl+PageUp e Ctrl+PageDown sobem e descem a camada selecionada', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);
    final o = _formOrigin(tester, ctl);
    await tester.tapAt(o + const Offset(300, 300)); // o foco no designer
    await tester.pumpAndSettle();
    final root = ctl.active!.root;
    final panel = ctl.addComponent('TLayerPanel', root, const Offset(8, 8))!;
    final a = ctl.addComponent('TLabel', panel, const Offset(8, 8))!;
    final b = ctl.addComponent('TLabel', panel, const Offset(16, 16))!;
    ctl.select(a);
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(panel.children, [b, a]);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(panel.children, [a, b]);
    // O Ctrl+Shift+↑ continua a redimensionar (1 px), como antes.
    final h = a.props['Height'];
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(panel.children, [a, b], reason: 'não mexe na ordem');
    expect(a.props['Height'], isNot(h));
  });

  testWidgets('arrastar move; Del elimina; Ctrl+Z desfaz', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);
    final o = _formOrigin(tester, ctl);
    ctl.setTool('TButton');
    await tester.tapAt(o + const Offset(16, 16));
    await tester.pumpAndSettle();
    final b = ctl.active!.root.find('Button1')!;

    // Arrastar o botão 40 px para a direita e 24 para baixo
    final g = await tester.startGesture(o + const Offset(40, 30));
    await tester.pump(const Duration(milliseconds: 500));
    await g.moveBy(const Offset(20, 12));
    await g.moveBy(const Offset(20, 12));
    await g.up();
    await tester.pumpAndSettle();
    expect(b.props['Left'], 56);
    expect(b.props['Top'], 40);
    expect((ctl.active!.mirror[b]! as TButton).left, 56);

    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pumpAndSettle();
    expect(ctl.active!.root.find('Button1'), isNull);

    ctl.undo();
    await tester.pumpAndSettle();
    expect(ctl.active!.root.find('Button1'), isNotNull);
  });

  testWidgets('componente dentro de um painel', (tester) async {
    final ctl = _ctl();
    ctl.setProjectM3Metrics(true);
    await _pump(tester, ctl);
    final o = _formOrigin(tester, ctl);
    ctl.setTool('TPanel');
    await tester.tapAt(o + const Offset(8, 8));
    await tester.pumpAndSettle();
    final panel = ctl.active!.root.find('Panel1')!;
    ctl.setProp(panel, panel.meta.prop('Width')!, 300);
    ctl.setProp(panel, panel.meta.prop('Height')!, 200);
    await tester.pumpAndSettle();

    ctl.setTool('TCheckBox');
    await tester.tapAt(o + const Offset(8 + 100, 8 + 100));
    await tester.pumpAndSettle();
    final chk = ctl.active!.root.find('CheckBox1')!;
    expect(identical(chk.parent, panel), isTrue);
    expect(chk.props['Left'], 104);
    expect(chk.props.containsKey('Height'), isFalse);
    expect(generateFormBase(ctl.active!.root), contains('panel1.add(checkBox1);'));

    ctl.setProjectM3Metrics(false);
    await tester.pumpAndSettle();
    ctl.setTool('TCheckBox');
    await tester.tapAt(_formOrigin(tester, ctl) + const Offset(56, 48));
    await tester.pumpAndSettle();
    final second = ctl.active!.root.find('CheckBox2')!;
    expect(second.props['Height'], second.meta.height);
  });

  testWidgets('duplo clique cria o procedimento e abre o código', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);
    final o = _formOrigin(tester, ctl);
    ctl.setTool('TButton');
    await tester.tapAt(o + const Offset(16, 16));
    await tester.pumpAndSettle();

    await tester.tapAt(o + const Offset(30, 30));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(o + const Offset(30, 30));
    await tester.pumpAndSettle();

    expect(ctl.view, EditorView.code);
    final b = ctl.active!.root.find('Button1')!;
    expect(b.events['OnClick'], 'button1Click');
    expect(ctl.active!.code.text, contains('void button1Click(TComponent sender) {'));
    expect(generateFormBase(ctl.active!.root), contains('button1.onClick = button1Click;'));
  });

  testWidgets('inspetor: mudar o Name renomeia (e o Caption acompanha)', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);
    final o = _formOrigin(tester, ctl);
    ctl.setTool('TLabel');
    await tester.tapAt(o + const Offset(16, 16));
    await tester.pumpAndSettle();
    final l = ctl.active!.root.find('Label1')!;
    expect(ctl.rename(l, 'class'), isNotNull);
    expect(ctl.rename(l, 'caption'), isNotNull);
    expect(ctl.rename(l, 'LabelTitulo'), isNull);
    expect(l.name, 'LabelTitulo');
    expect(l.props['Caption'], 'LabelTitulo');
    await tester.pumpAndSettle();
    expect(find.text('LabelTitulo'), findsWidgets);
  });

  testWidgets('o exemplo abre no designer sem erros', (tester) async {
    final ctl = _ctl(sample: true);
    await _pump(tester, ctl);
    expect(find.text('Cumprimentar'), findsWidgets);
    expect(find.byTooltip('Timer1: TTimer'), findsOneWidget);
    ctl.setView(EditorView.code);
    await tester.pumpAndSettle();
    ctl.setView(EditorView.generated);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
