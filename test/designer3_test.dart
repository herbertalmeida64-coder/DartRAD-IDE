import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/insight.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/sample.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/code_editor.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

StudioController _ctl({List<FormSource>? forms}) {
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  final f = forms ?? [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))];
  final proj = RadProject(dir: '.', name: 'Teste', forms: [for (final x in f) x.root.name], mainForm: 'Form1');
  ctl.loadInMemory(proj, f);
  return ctl;
}

Future<void> _pump(WidgetTester tester, StudioController ctl) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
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
  group('Code Insight', () {
    final form = sampleForm();
    List<String> names(String before, {bool explicit = false}) =>
        complete(before, form, explicit: explicit)?.items.map((m) => m.name).toList() ?? [];

    test('membros de um componente depois do ponto', () {
      final n = names('    btnCumprimentar.');
      expect(n, containsAll(['caption', 'click', 'enabled', 'onClick', 'style', 'left']));
      expect(names('    editNome.te'), ['text', 'textHint']);
    });

    test('cadeia: listBoxHistorico.items.', () {
      expect(names('    listBoxHistorico.items.'), containsAll(['add', 'clear', 'count', 'delete']));
    });

    test('sender, Application e Ctrl+Espaço', () {
      expect(names('sender.'), containsAll(['name', 'tag']));
      expect(names('Application.'), containsAll(['mainForm', 'terminate', 'title', 'themeMode', 'locale', 'openRoute']));
      expect(names('    lab', explicit: true), ['labelNome', 'labelRelogio', 'labelResposta']);
      expect(names('    show', explicit: true), ['showLicenses', 'showMessage', 'showSnackBar']);
    });

    test('nada dentro de comentários, textos ou nomes desconhecidos', () {
      expect(complete('// btnLimpar.', form), isNull);
      expect(complete("  x = 'btnLimpar.", form), isNull);
      expect(complete('  naoExiste.', form), isNull);
      expect(complete('  lab', form), isNull);
    });
  });

  testWidgets('editor: escrever "editNome." mostra a lista e Enter insere', (tester) async {
    final ctl = _ctl(forms: [(root: sampleForm(), code: sampleCode)]);
    await _pump(tester, ctl);
    final d = ctl.active!;
    final at = d.code.text.indexOf('  void btnLimparClick');
    ctl.showCodeAt(d, at);
    await tester.pumpAndSettle();
    final st = tester.state<CodeEditorState>(find.byType(CodeEditor));
    final base = d.code.text;
    void type(String s) => d.code.value = TextEditingValue(
        text: base.replaceRange(at, at, s), selection: TextSelection.collapsed(offset: at + s.length));
    type('    editNome');
    await tester.pumpAndSettle();
    expect(st.suggestions, isEmpty);
    type('    editNome.');
    await tester.pumpAndSettle();
    expect(st.suggestions.map((m) => m.name), contains('text'));
    expect(find.text('align'), findsOneWidget); // 1.ª linha da lista
    type('    editNome.tex');
    await tester.pumpAndSettle();
    expect(st.suggestions.map((m) => m.name), ['text', 'textHint']);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(d.code.text.substring(at, at + 17), '    editNome.text');
    expect(st.suggestions, isEmpty);
  });

  testWidgets('menus: editor de menus, código gerado, clique abre o OnClick', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);
    final menu = await _place(tester, ctl, 'TMainMenu', const Offset(300, 200));
    expect(find.textContaining('menu vazio'), findsOneWidget);

    final err = ctl.setMenuItems(menu, [
      MenuRow(caption: '&Ficheiro', name: 'MnuFicheiro'),
      MenuRow(caption: '&Abrir', name: 'MnuAbrir', shortCut: 'Ctrl+O', depth: 1),
      MenuRow(caption: '-', name: 'N1', depth: 1),
      MenuRow(caption: '&Sair', name: 'MnuSair', depth: 1),
      MenuRow(caption: 'A&juda', name: 'MnuAjuda'),
    ]);
    expect(err, isNull);
    await tester.pumpAndSettle();
    expect(menu.children.map((c) => c.name), ['MnuFicheiro', 'MnuAjuda']);
    expect(menu.children.first.children.length, 3);
    expect(find.text('Ficheiro'), findsNWidgets(2)); // o do IDE e o do formulário

    final code = generateFormBase(ctl.active!.root);
    expect(code, contains('mainMenu1.add(mnuFicheiro);'));
    expect(code, contains('mnuFicheiro.add(mnuAbrir);'));
    expect(code, contains("..shortCut = 'Ctrl+O'"));

    // Abrir o menu no designer e clicar em "Abrir" cria o OnClick
    await tester.tap(find.text('Ficheiro').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(ctl.view, EditorView.code);
    expect(ctl.active!.code.text, contains('void mnuAbrirClick(TComponent sender)'));

    // Nomes repetidos são recusados
    expect(ctl.setMenuItems(menu, [MenuRow(caption: 'X', name: 'MainMenu1')]), isNotNull);
    expect(ctl.menuItemName('&Ação…', {}), 'Acao1');
  });

  testWidgets('arrastar um botão para dentro de um painel muda-lhe o pai', (tester) async {
    final ctl = _ctl();
    await _pump(tester, ctl);
    final panel = await _place(tester, ctl, 'TPanel', const Offset(200, 40));
    ctl.setProp(panel, panel.meta.prop('Width')!, 240);
    ctl.setProp(panel, panel.meta.prop('Height')!, 160);
    final b = await _place(tester, ctl, 'TButton', const Offset(16, 16));
    await tester.pumpAndSettle();
    final o = _origin(tester);
    final g = await tester.startGesture(o + const Offset(30, 30));
    await tester.pump(const Duration(milliseconds: 600));
    for (var i = 0; i < 10; i++) {
      await g.moveBy(const Offset(22, 8));
      await tester.pump();
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(identical(b.parent, panel), isTrue);
    expect(b.props['Left'], 40);
    expect(b.props['Top'], 56);
    expect(generateFormBase(ctl.active!.root), contains('panel1.add(button1);'));
    ctl.undo();
    expect(ctl.active!.root.find('Button1')!.parent!.isRoot, isTrue);
  });

  test('uses automático: TForm2 no código do Form1 junta o import', () {
    final ctl = _ctl(forms: [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1').replaceFirst('{\n}', '{\n  void x(TComponent sender) {\n    TForm2().show();\n  }\n}')),
      (root: newFormModel('Form2'), code: initialUserUnit('Form2')),
    ]);
    ctl.ensureFormImports();
    final code = ctl.docs.first.code.text;
    expect(code, contains("import 'form1.g.dart';\nimport 'form2.dart';"));
    ctl.ensureFormImports();
    expect("import 'form2.dart';".allMatches(ctl.docs.first.code.text).length, 1);
    expect(ctl.docs[1].code.text, isNot(contains("import 'form1.dart'")));
  });

  test('atalhos dos menus', () {
    String s(String x) {
      final a = radParseShortCut(x)!;
      return '${a.control ? 'C' : ''}${a.shift ? 'S' : ''}${a.alt ? 'A' : ''}+${a.trigger.keyLabel}';
    }
    expect(s('Ctrl+S'), 'C+S');
    expect(s('ctrl+shift+n'), 'CS+N');
    expect(s('F5'), '+F5');
    expect(s('Alt+X'), 'A+X');
    expect(radParseShortCut('Ctrl+Coisa'), isNull);
    expect(radParseShortCut(''), isNull);
  });
}
