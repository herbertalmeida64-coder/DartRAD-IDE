// Concha da aplicação: TNavigationBar (com TNavItem) + TFormHost, e SemanticLabel.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um ecrã simples com um contador de OnCreate.
TForm _page(String text, List<String> log) {
  final f = TForm()..titleBar = false;
  f.add(TEdit()
    ..width = 200
    ..height = 32);
  f.add(TLabel()
    ..caption = text
    ..top = 40
    ..width = 200);
  f.onCreate = (_) => log.add('create $text');
  f.onShow = (_) => log.add('show $text');
  return f;
}

void main() {
  testWidgets('barra em baixo no telemóvel, em cima no ecrã largo; TFormHost guarda os ecrãs', (tester) async {
    final log = <String>[];
    final home = _page('Página inicial', log), notices = _page('Lista de avisos', log);
    final shell = TForm()..titleBar = false;
    final nav = shell.add(TNavigationBar()
      ..align = TAlign.alBottom
      ..height = 80);
    nav.add(TNavItem()
      ..caption = 'Início'
      ..icon = Icons.home_outlined
      ..selectedIcon = Icons.home);
    nav.add(TNavItem()
      ..caption = 'Avisos'
      ..icon = Icons.campaign_outlined
      ..badge = '3');
    final host = shell.add(TFormHost()..align = TAlign.alClient);
    host.form = home;
    nav.onChange = (_) => host.form = nav.itemIndex == 0 ? home : notices;

    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: shell)));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.getRect(find.byType(NavigationBar)).bottom, 800);
    expect(find.byIcon(Icons.home), findsOneWidget, reason: 'o escolhido usa o SelectedIcon');
    expect(find.text('3'), findsOneWidget, reason: 'Badge');
    expect(find.text('Página inicial'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'escrito antes');
    await tester.tap(find.text('Avisos'));
    await tester.pumpAndSettle();
    expect(nav.itemIndex, 1);
    expect(find.text('Lista de avisos'), findsOneWidget);
    expect(find.text('Página inicial'), findsNothing, reason: 'o outro fica escondido');

    await tester.tap(find.text('Início'));
    await tester.pumpAndSettle();
    expect(find.text('escrito antes'), findsOneWidget, reason: 'o ecrã guardado não perdeu o que tinha');
    expect(log.where((l) => l == 'create Página inicial').length, 1, reason: 'OnCreate só uma vez');
    expect(log.last, 'show Página inicial', reason: 'ao voltar corre o OnShow');

    // Ecrã largo: barra de topo com texto
    tester.view.physicalSize = const Size(1200, 800);
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    final top = tester.getRect(find.ancestor(of: find.text('Avisos'), matching: find.byType(TextButton)));
    expect(top.top, lessThan(80), reason: 'MoveToTopWhenWide: passou para cima');
  });

  testWidgets('SemanticLabel: o que os leitores de ecrã dizem', (tester) async {
    final semantics = tester.ensureSemantics();
    final f = TForm()..titleBar = false;
    f.add(TIcon()
      ..icon = Icons.church
      ..semanticLabel = 'Igreja');
    await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Igreja'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('designer: a barra nasce com 3 destinos; tocar escolhe o destino; Novo destino', (tester) async {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'),
        [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
    await tester.pumpAndSettle();
    final o = tester.getTopLeft(find.byType(RadLayout).first);

    ctl.setTool('TNavigationBar');
    await tester.tapAt(o + const Offset(8, 200));
    await tester.pumpAndSettle();
    final bar = ctl.active!.root.find('NavigationBar1')!;
    expect([for (final c in bar.children) c.type], ['TNavItem', 'TNavItem', 'TNavItem']);

    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Pesquisar')));
    await tester.pumpAndSettle();
    expect(ctl.selected?.name, 'NavItem2', reason: 'tocar no destino escolhe-o no inspetor');

    ctl.addNavItem(bar);
    await tester.pumpAndSettle();
    expect(bar.children.length, 4);

    // Um botão largado na barra vai para o formulário, não para a barra
    ctl.addComponent('TButton', bar, const Offset(8, 8));
    expect(ctl.active!.root.find('Button1')!.parent!.isRoot, isTrue);

    final code = generateFormBase(ctl.active!.root);
    expect(code, contains('navigationBar1.add(navItem1);'));
    expect(code, contains("..caption = 'Início'"));
    expect(code, contains('..icon = Icons.home_outlined'));
  });
}
