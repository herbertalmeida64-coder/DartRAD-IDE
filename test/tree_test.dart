// Unidade opcional tree (sem pacotes): TTreeView, com os nós em texto com recuo (Items) e em código (nodes).
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart' show createRuntime;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_tree.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _fruta = 'Frutas\n  Maçãs\n  Pêras\nLegumes\n  Cenouras\n    Baby\nPeixe';

Future<void> _app(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(600, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'T', form: f));
  await tester.pump(const Duration(milliseconds: 100));
}

TTreeView _arvore([String items = _fruta]) => TTreeView()..items.text = items;

void main() {
  group('os nós a partir do Items', () {
    test('o recuo (dois espaços por nível) diz de quem é filho', () {
      final t = _arvore();
      expect(t.nodes.map((n) => n.text), ['Frutas', 'Legumes', 'Peixe']);
      expect(t.nodes[0].children.map((n) => n.text), ['Maçãs', 'Pêras']);
      expect(t.nodes[1].children.single.children.single.text, 'Baby');
      expect(t.nodes[1].children.single.children.single.level, 2);
      expect(t.nodes[0].children.first.parent, same(t.nodes[0]));
    });

    test('tabs valem dois espaços; linhas vazias saltam; um salto de mais de um nível fica a um nível', () {
      final t = _arvore('A\n\n\tB\n        C\nD');
      expect(t.nodes.map((n) => n.text), ['A', 'D']);
      expect(t.nodes[0].children.single.text, 'B');
      expect(t.nodes[0].children.single.children.single.text, 'C');
      expect(t.nodes[0].children.single.children.single.level, 2);
    });

    test('limites: 2000 nós, 20 níveis; texto sem invisíveis nem direção', () {
      final muitos = _arvore([for (var i = 0; i < 2500; i++) 'N$i'].join('\n'));
      expect(muitos.nodes.length, 2000);
      expect(muitos.itemsProblems, isNotEmpty);
      final fundo = _arvore([for (var i = 0; i < 40; i++) '${'  ' * i}N$i'].join('\n'));
      int fundura(TTreeNode n) => n.children.isEmpty ? 0 : 1 + n.children.map(fundura).reduce((a, b) => a > b ? a : b);
      expect(fundura(fundo.nodes.single), lessThanOrEqualTo(19));
      expect(fundo.itemsProblems, isNotEmpty);
      final t = _arvore('\u202EOK\u200B');
      expect(t.nodes.single.text, 'OK');
    });

    test('ExpandLevel: -1 abre tudo, 0 fecha tudo, n abre até ao nível n', () {
      final t = _arvore()..expandLevel = -1;
      expect(t.visibleNodes.map((n) => n.text), ['Frutas', 'Maçãs', 'Pêras', 'Legumes', 'Cenouras', 'Baby', 'Peixe']);
      t.expandLevel = 0;
      expect(t.visibleNodes.map((n) => n.text), ['Frutas', 'Legumes', 'Peixe']);
      t.expandLevel = 1;
      expect(t.visibleNodes.map((n) => n.text), ['Frutas', 'Maçãs', 'Pêras', 'Legumes', 'Cenouras', 'Peixe']);
    });

    test('mudar o Items refaz os nós; mexer nos nós em código fica até o Items mudar', () {
      final t = _arvore();
      final extra = t.addNode('Extra');
      extra.addChild('Filho');
      expect(t.nodes.map((n) => n.text), contains('Extra'));
      expect(t.nodes.map((n) => n.text), contains('Extra'), reason: 'continua');
      t.items.add('Novo');
      expect(t.nodes.map((n) => n.text), isNot(contains('Extra')));
      expect(t.nodes.last.text, 'Novo');
    });
  });

  group('revisão e Segurança', () {
    testWidgets('fechar e reabrir o formulário não usa o FocusNode depois de descartado', (tester) async {
      final f = TForm()..titleBar = false;
      final t = f.add(_arvore()
        ..width = 300
        ..height = 400);
      await _app(tester, f);
      await tester.tap(find.text('Frutas'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(RadApp(title: 'T', form: f));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Frutas'));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(t.selectedNode!.text, 'Legumes', reason: 'as setas ainda funcionam');
    });

    testWidgets('uma árvore funda numa caixa estreita não transborda (recuo limitado à largura)', (tester) async {
      final f = TForm()..titleBar = false;
      f.add(_arvore([for (var i = 0; i < 20; i++) '${'  ' * i}Nível $i'].join('\n'))
        ..showCheckBoxes = true
        ..indent = 64
        ..expandLevel = -1
        ..width = 200
        ..height = 600);
      await _app(tester, f);
      expect(tester.takeException(), isNull);
    });

    test('ciclos e nós duplicados no modelo em código são recusados', () {
      final t = _arvore('A\n  B\n    C');
      final a = t.findNode('A')!, b = t.findNode('B')!, c = t.findNode('C')!;
      expect(() => c.add(a), throwsArgumentError, reason: 'o avô não pode ser filho do neto');
      expect(() => a.add(a), throwsArgumentError);
      expect(() => b.add(b), throwsArgumentError);
      expect(a.level, 0);
      expect(c.level, 2);
      final extra = t.addNode('X');
      a.add(extra); // um nó de topo passa a filho de A: sai da lista de topo
      expect(t.nodes.map((n) => n.text), ['A']);
      expect(extra.parent, same(a));
      expect(a.children, contains(extra));
      expect(() => a.children.add(TTreeNode('Z')), throwsUnsupportedError, reason: 'children só se muda pelos métodos');
      b.add(c); // o mesmo pai: não duplica
      expect(b.children.where((n) => identical(n, c)), hasLength(1));
      t.expandAll();
      t.setChecked(a, true);
      expect(t.selectedPath, '');
      a.remove(extra);
      expect(extra.parent, isNull);
    });

    test('mudar o Items avisa o OnChange se havia seleção (e selectedNode nunca devolve um nó descartado)', () async {
      final t = _arvore('A\nB');
      var avisos = 0;
      t.onChange = (_) => avisos++;
      t.select(t.findNode('B'));
      expect(avisos, 1);
      t.items.text = 'C\nD';
      expect(t.selectedNode, isNull, reason: 'sem ler nodes antes');
      await Future<void>.delayed(Duration.zero);
      expect(avisos, 2);
    });

    test('ExpandLevel em código não apaga os nós acrescentados nem a seleção', () {
      final t = _arvore('A\n  B');
      final x = t.addNode('X');
      t.select(t.findNode('B'));
      t.expandLevel = -1;
      expect(t.nodes.map((n) => n.text), ['A', 'X']);
      expect(identical(t.nodes.last, x), isTrue);
      expect(t.selectedNode!.text, 'B');
      expect(t.findNode('A')!.expanded, isTrue);
    });

    testWidgets('acessibilidade: cada nó diz o nível e a seta tem nome', (tester) async {
      final handle = tester.ensureSemantics();
      final f = TForm()..titleBar = false;
      f.add(_arvore('Pai\n  Filho')
        ..expandLevel = -1
        ..width = 300
        ..height = 300);
      await _app(tester, f);
      expect(find.bySemanticsLabel(RegExp('Filho')), findsWidgets);
      final no = tester.getSemantics(find.text('Filho').first);
      expect('${no.label} ${no.value} ${no.hint}', contains('2'), reason: 'o nível 2 anuncia-se');
      expect(find.bySemanticsLabel(RegExp('Fechar|Collapse')), findsOneWidget);
      handle.dispose();
    });
  });

  group('abrir, fechar, selecionar, marcar', () {
    test('expandAll, collapseAll, toggle e os eventos', () {
      final t = _arvore();
      final eventos = <String>[];
      t.onExpanded = (_) => eventos.add('abriu:${t.node!.text}');
      t.onCollapsed = (_) => eventos.add('fechou:${t.node!.text}');
      t.toggle(t.nodes[0]);
      t.toggle(t.nodes[0]);
      expect(eventos, ['abriu:Frutas', 'fechou:Frutas']);
      t.expandAll();
      expect(t.visibleNodes.length, 7);
      t.collapseAll();
      expect(t.visibleNodes.length, 3);
      t.toggle(t.nodes[2]); // Peixe não tem filhos
      expect(t.visibleNodes.length, 3);
    });

    test('select: OnChange, selectedNode e selectedPath (a cadeia até ao nó)', () {
      final t = _arvore()..expandLevel = -1;
      var mudou = 0;
      t.onChange = (_) => mudou++;
      t.select(t.findNode('Baby'));
      expect(t.selectedNode!.text, 'Baby');
      expect(t.selectedPath, 'Legumes/Cenouras/Baby');
      expect(mudou, 1);
      t.select(t.findNode('Baby'));
      expect(mudou, 1, reason: 'o mesmo nó não avisa');
      expect(t.findNode('nao existe'), isNull);
      t.select(null);
      expect(t.selectedNode, isNull);
      expect(t.selectedPath, '');
    });

    test('selecionar um nó escondido abre os pais', () {
      final t = _arvore();
      t.select(t.findNode('Baby'));
      expect(t.visibleNodes.map((n) => n.text), contains('Baby'));
    });

    test('caixas: marcar um pai marca os filhos; os filhos todos marcados marcam o pai; checkedNodes', () {
      final t = _arvore()
        ..showCheckBoxes = true
        ..expandLevel = -1;
      final avisos = <String>[];
      t.onCheck = (_) => avisos.add('${t.node!.text}:${t.node!.checked}');
      t.setChecked(t.nodes[0], true);
      expect(t.findNode('Maçãs')!.checked && t.findNode('Pêras')!.checked, isTrue);
      expect(t.checkedNodes.map((n) => n.text), unorderedEquals(['Frutas', 'Maçãs', 'Pêras']));
      t.setChecked(t.findNode('Maçãs')!, false);
      expect(t.nodes[0].checked, isFalse, reason: 'um filho desmarcado desmarca o pai');
      t.setChecked(t.findNode('Maçãs')!, true);
      expect(t.nodes[0].checked, isTrue);
      expect(avisos.first, 'Frutas:true');
    });
  });

  group('no ecrã', () {
    testWidgets('só os visíveis se desenham; tocar na seta abre; tocar no texto seleciona e corre o OnNodeClick', (tester) async {
      final f = TForm()..titleBar = false;
      final t = f.add(_arvore()
        ..width = 300
        ..height = 400);
      var cliques = 0;
      t.onNodeClick = (_) => cliques++;
      await _app(tester, f);
      expect(find.text('Frutas'), findsOneWidget);
      expect(find.text('Maçãs'), findsNothing);
      await tester.tap(find.byIcon(Icons.chevron_right).first);
      await tester.pump();
      expect(find.text('Maçãs'), findsOneWidget);
      await tester.tap(find.text('Maçãs'));
      await tester.pump();
      expect(t.selectedNode!.text, 'Maçãs');
      expect(cliques, 1);
    });

    testWidgets('as caixas aparecem com ShowCheckBoxes e tocar nelas marca', (tester) async {
      final f = TForm()..titleBar = false;
      final t = f.add(_arvore()
        ..showCheckBoxes = true
        ..width = 300
        ..height = 400);
      await _app(tester, f);
      expect(find.byType(Checkbox), findsNWidgets(3));
      await tester.tap(find.byType(Checkbox).first);
      await tester.pump();
      expect(t.nodes[0].checked, isTrue);
    });

    testWidgets('o teclado: setas percorrem, direita abre, esquerda fecha, Enter corre o OnNodeClick', (tester) async {
      final f = TForm()..titleBar = false;
      final t = f.add(_arvore()
        ..width = 300
        ..height = 400);
      var cliques = 0;
      t.onNodeClick = (_) => cliques++;
      await _app(tester, f);
      await tester.tap(find.text('Frutas'));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(t.visibleNodes.map((n) => n.text), contains('Maçãs'));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(t.selectedNode!.text, 'Maçãs');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(t.selectedNode!.text, 'Frutas', reason: 'um nó sem filhos sobe ao pai');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(t.visibleNodes.map((n) => n.text), isNot(contains('Maçãs')));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(cliques, greaterThanOrEqualTo(2));
    });

    testWidgets('com Enabled falso nada reage; no designer nada abre nem seleciona', (tester) async {
      final f = TForm()..titleBar = false;
      final t = f.add(_arvore()
        ..enabled = false
        ..width = 300
        ..height = 400);
      await _app(tester, f);
      await tester.tap(find.text('Frutas'), warnIfMissed: false);
      await tester.pump();
      expect(t.selectedNode, isNull);
    });

    testWidgets('2000 nós desenham-se depressa (só os visíveis)', (tester) async {
      final f = TForm()..titleBar = false;
      f.add(_arvore([for (var i = 0; i < 2000; i++) 'Nó $i'].join('\n'))
        ..width = 300
        ..height = 400);
      final t = Stopwatch()..start();
      await _app(tester, f);
      expect(t.elapsedMilliseconds, lessThan(5000));
      expect(tester.takeException(), isNull);
    });

    testWidgets('RowHeight, Indent e valores hostis não rebentam', (tester) async {
      final f = TForm()..titleBar = false;
      final t = f.add(_arvore()
        ..width = 300
        ..height = 400
        ..expandLevel = -1);
      await _app(tester, f);
      for (final v in [double.nan, double.infinity, -5.0, 0.0, 1e9]) {
        t.rowHeight = v;
        t.indent = v;
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$v');
      }
    });
  });

  group('infraestrutura', () {
    test('a unidade tree não tem pacotes e o TTreeView pertence-lhe', () {
      final u = radUnits['tree']!;
      expect(u.file, 'dartrad_tree.dart');
      expect(u.packages, isEmpty);
      expect(radMeta['TTreeView']!.unit, 'tree');
      expect(radMeta['TTreeView']!.hints, isNotEmpty);
      expect(createRuntime('TTreeView').className, 'TTreeView');
      expect(unitsUsedBy(['TTreeView']), {'tree'});
    });

    test('o código gerado importa a unidade e escreve o Items', () {
      final form = CompModel(type: 'TForm', name: 'Form1', children: [
        CompModel(type: 'TTreeView', name: 'TreeView1')..props['Items'] = ['Frutas', '  Maçãs'],
      ]);
      final code = generateFormBase(form);
      expect(code, contains("import '../rad/dartrad_tree.dart';"));
      expect(code, contains('treeView1 = TTreeView()'));
      expect(code, contains('Maçãs'));
    });
  });
}
