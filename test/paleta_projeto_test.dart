// m7-importador-100-11, fatia 3: a página "Projeto" da paleta, feita do catálogo dos widgets da app.
// Só os que se podem pôr (os obrigatórios são de tipos literais); um clique põe um TWidgetHost com o
// WidgetCode (a classe e os obrigatórios com a omissão ou uma amostra), o import e a ProjectClass, num
// só passo do desfazer. O código do widget continua no ficheiro da app.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/project_widgets.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/panels.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

final _catalogo = [
  ...projectWidgetsIn('''
class ChartCard extends StatelessWidget {
  const ChartCard({super.key, required this.title, this.value = 0, required this.visible});
  final String title;
  final double value;
  final bool visible;
}
''', importUri: 'package:loja/widgets/chart_card.dart'),
  ...projectWidgetsIn('''
class Badge extends StatelessWidget {
  const Badge(this.label, {super.key});
  final String label;
}
class Mapa extends StatelessWidget {
  const Mapa({super.key, required this.controller});
  final MapController controller;
}
''', importUri: 'package:loja/widgets/outros.dart'),
];

StudioController _ctl() {
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
    (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
  ]);
  ctl.setProjectWidgets(_catalogo);
  return ctl;
}

void main() {
  test('a página Projeto lista só os widgets que se podem pôr, por nome', () {
    final ctl = _ctl();
    expect(ctl.projectPaletteWidgets.map((w) => w.className), ['Badge', 'ChartCard'], reason: 'o Mapa pede um controller');
  });

  test('o código com que um widget entra: os posicionais e os obrigatórios, com amostras do tipo', () {
    final ctl = _ctl();
    final chart = ctl.projectPaletteWidgets.firstWhere((w) => w.className == 'ChartCard');
    final badge = ctl.projectPaletteWidgets.firstWhere((w) => w.className == 'Badge');
    expect(projectWidgetCode(chart), "ChartCard(title: '', visible: false)");
    expect(projectWidgetCode(badge), "Badge('')");
  });

  test('pôr um widget do projeto: um TWidgetHost com o código, o import e a ProjectClass, num só desfazer', () {
    final ctl = _ctl();
    final chart = ctl.projectPaletteWidgets.firstWhere((w) => w.className == 'ChartCard');
    final m = ctl.addProjectWidget(chart)!;
    expect(m.type, 'TWidgetHost');
    expect(m.prop('WidgetCode'), "ChartCard(title: '', visible: false)");
    expect(m.prop('Imports'), ['package:loja/widgets/chart_card.dart']);
    expect(m.props[projectClassKey], 'ChartCard');
    expect(ctl.active!.selected, m);
    expect(ctl.projectProblems(m), isEmpty, reason: 'bate com o catálogo');
    ctl.undo();
    expect(ctl.active!.root.descendants.where((c) => c.type == 'TWidgetHost'), isEmpty);
  });

  testWidgets('a paleta clássica mostra a página Projeto; um duplo clique põe o widget', (t) async {
    final ctl = _ctl();
    await t.pumpWidget(MaterialApp(theme: ideTheme(), home: Scaffold(body: ComponentPalette(ctl: ctl))));
    await t.tap(find.text('Projeto'));
    await t.pump();
    final b = find.byKey(const ValueKey('palette-project-package:loja/widgets/chart_card.dart#ChartCard'));
    expect(b, findsOneWidget);
    expect(find.byKey(const ValueKey('palette-project-package:loja/widgets/outros.dart#Mapa')), findsNothing);
    await t.tap(b);
    await t.pump(const Duration(milliseconds: 50));
    await t.tap(b);
    await t.pump();
    expect(ctl.active!.root.descendants.where((c) => c.props[projectClassKey] == 'ChartCard'), hasLength(1));
  });

  testWidgets('sem widgets do projeto, a página Projeto não aparece', (t) async {
    final ctl = _ctl()..setProjectWidgets(const []);
    await t.pumpWidget(MaterialApp(theme: ideTheme(), home: Scaffold(body: ComponentPalette(ctl: ctl))));
    expect(find.text('Projeto'), findsNothing);
  });

  // ---- revisão do flutter-reviewer (MEDIUM)

  test('MEDIUM 1: um ficheiro com um nome que não serve num import não entra no catálogo', () {
    final dir = Directory.systemTemp.createTempSync('paleta_nomes_');
    addTearDown(() => dir.deleteSync(recursive: true));
    File(p.join(dir.path, 'pubspec.yaml')).writeAsStringSync('name: loja\n');
    const src = 'class Bom extends StatelessWidget {\n  const Bom({super.key});\n}\n';
    File(p.join(dir.path, 'lib', 'bom.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync(src);
    File(p.join(dir.path, 'lib', "a'b.dart")).writeAsStringSync(src.replaceAll('Bom', 'Mau'));
    File(p.join(dir.path, 'lib', r'x$y.dart')).writeAsStringSync(src.replaceAll('Bom', 'Pior'));
    final cat = scanProjectWidgets(dir.path);
    expect(cat.map((w) => w.className), ['Bom']);
  });

  final repetidos = [
    ...projectWidgetsIn('class HomeCard extends StatelessWidget {\n  const HomeCard({super.key});\n}\n',
        importUri: 'package:loja/a/home_card.dart'),
    ...projectWidgetsIn('class HomeCard extends StatelessWidget {\n  const HomeCard({super.key});\n}\n',
        importUri: 'package:loja/b/home_card.dart'),
  ];

  testWidgets('MEDIUM 2: duas classes com o mesmo nome em ficheiros diferentes são dois botões distintos', (t) async {
    final ctl = _ctl()..setProjectWidgets(repetidos);
    await t.pumpWidget(MaterialApp(theme: ideTheme(), home: Scaffold(body: ComponentPalette(ctl: ctl))));
    await t.tap(find.text('Projeto'));
    await t.pump();
    final a = find.byKey(const ValueKey('palette-project-package:loja/a/home_card.dart#HomeCard'));
    final b = find.byKey(const ValueKey('palette-project-package:loja/b/home_card.dart#HomeCard'));
    expect(a, findsOneWidget);
    expect(b, findsOneWidget);
    // Um toque num e outro no outro não é um duplo clique: nada se põe.
    await t.tap(a);
    await t.pump(const Duration(milliseconds: 50));
    await t.tap(b);
    await t.pump();
    expect(ctl.active!.root.descendants.where((c) => c.type == 'TWidgetHost'), isEmpty);
  });

  testWidgets('MEDIUM 3: na página Projeto, se os widgets desaparecem, a paleta volta à primeira página', (t) async {
    final ctl = _ctl();
    await t.pumpWidget(MaterialApp(theme: ideTheme(), home: Scaffold(body: ComponentPalette(ctl: ctl))));
    await t.tap(find.text('Projeto'));
    await t.pump();
    ctl.setProjectWidgets(const []);
    await t.pumpWidget(MaterialApp(theme: ideTheme(), home: Scaffold(body: ComponentPalette(ctl: ctl))));
    await t.pump();
    expect(find.byKey(const ValueKey('palette-TButton')), findsOneWidget, reason: 'a página Standard, não uma vazia');
  });

  testWidgets('MEDIUM 4: cada widget do projeto tem o nome para o leitor de ecrã e põe-se pela ação dele', (t) async {
    final ctl = _ctl();
    await t.pumpWidget(MaterialApp(theme: ideTheme(), home: Scaffold(body: ComponentPalette(ctl: ctl))));
    await t.tap(find.text('Projeto'));
    await t.pump();
    final s = find.bySemanticsLabel(RegExp('^ChartCard'));
    expect(s, findsOneWidget);
    t.semantics.tap(find.semantics.byLabel(RegExp('^ChartCard')));
    await t.pump();
    expect(ctl.active!.root.descendants.where((c) => c.props[projectClassKey] == 'ChartCard'), hasLength(1));
  });

  // ---- LOW da revisão

  test('LOW: a lista da página Projeto faz-se uma vez por catálogo (a mesma em cada desenho)', () {
    final ctl = _ctl();
    expect(identical(ctl.projectPaletteWidgets, ctl.projectPaletteWidgets), isTrue);
    final antes = ctl.projectPaletteWidgets;
    ctl.setProjectWidgets(_catalogo);
    expect(identical(antes, ctl.projectPaletteWidgets), isFalse, reason: 'um catálogo novo dá uma lista nova');
  });

  test('LOW: quem ouve o controlador nunca vê o host sem o código (sem aviso momentâneo)', () {
    final ctl = _ctl();
    final vistos = <String?>[];
    ctl.addListener(() {
      final hosts = ctl.active?.root.descendants.where((c) => c.type == 'TWidgetHost');
      if (hosts != null && hosts.isNotEmpty) vistos.add(hosts.first.props[projectClassKey] as String?);
    });
    ctl.addProjectWidget(ctl.projectPaletteWidgets.firstWhere((w) => w.className == 'ChartCard'));
    expect(vistos, isNotEmpty);
    expect(vistos, everyElement('ChartCard'), reason: 'um aviso com o host ainda sem ProjectClass');
  });

  test('LOW: um ficheiro "part of" com widgets não entra no catálogo (o import dele não compila)', () {
    final dir = Directory.systemTemp.createTempSync('paleta_part_');
    addTearDown(() => dir.deleteSync(recursive: true));
    File(p.join(dir.path, 'pubspec.yaml')).writeAsStringSync('name: loja\n');
    File(p.join(dir.path, 'lib', 'casa.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync("part 'parte.dart';\nclass Casa extends StatelessWidget {\n  const Casa({super.key});\n}\n");
    File(p.join(dir.path, 'lib', 'parte.dart'))
      .writeAsStringSync("part of 'casa.dart';\nclass Parte extends StatelessWidget {\n  const Parte({super.key});\n}\n");
    expect(scanProjectWidgets(dir.path).map((w) => w.className), ['Casa']);
  });
}
