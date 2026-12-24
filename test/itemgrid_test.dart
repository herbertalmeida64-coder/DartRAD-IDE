// TItemGrid (m7-importador-100-9, parte de runtime): a grelha com modelo de item, no desenho do
// TItemList. Os filhos são o modelo de UMA célula; na app repete-se por item, numa grelha preguiçosa
// (como o GridView.builder) com Columns colunas, ou tantas quantas couberem com MinItemWidth, células
// quadradas ou com ItemHeight, e Spacing entre elas. No designer, o modelo é a primeira célula e as
// cópias esbatidas, com os dados de desenho, enchem as seguintes.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, TItemGrid grade, {Size size = const Size(400, 600)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = size.width
    ..height = size.height;
  f.add(grade);
  await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

/// Uma grelha de [n] itens em código: cada célula com o rótulo 'Item i'.
TItemGrid _codigo(int n, {void Function(TItemView)? onItem}) => TItemGrid()
  ..itemCount = n
  ..align = TAlign.alClient
  ..padding = 0
  ..template = (item) {
    item.add(TLabel()..name = 'L');
  }
  ..onItem = (item) {
    (item['L']! as TLabel).caption = 'Item ${item.index}';
    onItem?.call(item);
  };

double _y(WidgetTester tester, String t) => tester.getTopLeft(find.text(t)).dy;
double _x(WidgetTester tester, String t) => tester.getTopLeft(find.text(t)).dx;

class _Design implements RadDesignDelegate {
  @override
  Widget wrap(TComponent component, Widget child) => child;

  @override
  ImageProvider? resolveImage(String path) => null;

  @override
  Widget webImagePlaceholder(String url) => const SizedBox();

  @override
  void userChanged(TComponent component, String prop) {}

  @override
  void select(TComponent component) {}

  @override
  List<String> problemsOf(TComponent component) => const [];

  @override
  TComponent? createComponent(String className) =>
      radMeta.containsKey(className) ? createRuntime(className) : null;
}

void main() {
  testWidgets('com um DataSource: uma célula por registo, Columns por linha, {campo} trocado', (tester) async {
    final t = TMemTable()..jsonData = '[{"nome": "Ana"}, {"nome": "Rui"}, {"nome": "Eva"}]';
    await t.open();
    final grade = TItemGrid()
      ..dataSource = (TDataSource()..dataSet = t)
      ..align = TAlign.alClient
      ..columns = 2
      ..template = (item) {
        item.add(TLabel()..caption = '{nome}');
      };
    await _show(tester, grade);
    expect(_y(tester, 'Rui'), _y(tester, 'Ana'), reason: 'Ana e Rui na mesma linha');
    expect(_x(tester, 'Rui'), greaterThan(_x(tester, 'Ana')));
    expect(_y(tester, 'Eva'), greaterThan(_y(tester, 'Ana')), reason: 'Eva na linha seguinte');
    expect(find.text('{nome}'), findsNothing);
  });

  testWidgets('MinItemWidth: tantas colunas quantas couberem', (tester) async {
    final grade = _codigo(6)
      ..minItemWidth = 120
      ..spacing = 8;
    await _show(tester, grade);
    // 400 de largura: (400 + 8) / (120 + 8) = 3 colunas.
    expect(_y(tester, 'Item 2'), _y(tester, 'Item 0'));
    expect(_y(tester, 'Item 3'), greaterThan(_y(tester, 'Item 0')));
  });

  testWidgets('ItemHeight dá a altura das células (sem ele, quadradas), com o Spacing entre linhas', (tester) async {
    final grade = _codigo(4)
      ..columns = 2
      ..itemHeight = 100
      ..spacing = 10;
    await _show(tester, grade);
    expect(_y(tester, 'Item 2') - _y(tester, 'Item 0'), 110);
    grade.itemHeight = 0;
    await tester.pumpAndSettle();
    // Quadradas: (400 - 10) / 2 = 195 de lado.
    expect(_y(tester, 'Item 2') - _y(tester, 'Item 0'), 205);
  });

  testWidgets('é preguiçosa: com 10 000 itens só constrói os que se veem', (tester) async {
    var construidos = 0;
    final grade = _codigo(10000, onItem: (_) => construidos++)
      ..columns = 3
      ..itemHeight = 60;
    await _show(tester, grade);
    expect(find.text('Item 0'), findsOneWidget);
    expect(find.text('Item 9999'), findsNothing);
    expect(construidos, lessThan(120), reason: 'só os visíveis (e a margem da grelha)');
  });

  testWidgets('os eventos dos filhos sabem de que célula vêm (TItemView.of)', (tester) async {
    final toques = <int>[];
    final grade = TItemGrid()
      ..itemCount = 4
      ..align = TAlign.alClient
      ..columns = 2
      ..template = (item) {
        item.add(TButton()
          ..caption = 'Ver'
          ..setBounds(0, 0, 80, 32)).onClick = (sender) => toques.add(TItemView.of(sender)!.index);
      };
    await _show(tester, grade);
    await tester.tap(find.text('Ver').at(3));
    await tester.tap(find.text('Ver').at(1));
    expect(toques, [3, 1]);
  });

  testWidgets('no designer: o modelo é a 1.ª célula e as cópias de desenho enchem as seguintes', (tester) async {
    final f = TForm()..name = 'Form1';
    final grade = f.add(TItemGrid()
      ..name = 'Grade'
      ..columns = 2
      ..designCount = 3);
    grade.add(TLabel()
      ..name = 'Nome'
      ..caption = '{nome}');
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RadDesign(
          delegate: _Design(),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 400, height: 500, child: Builder(builder: grade.build)),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final textos = find.text('{nome}');
    expect(textos, findsNWidgets(4), reason: 'o modelo e 3 cópias');
    final p = [for (var i = 0; i < 4; i++) tester.getTopLeft(textos.at(i))];
    expect(p[1].dy, p[0].dy, reason: 'a 1.ª cópia na linha do modelo');
    expect(p[1].dx, greaterThan(p[0].dx));
    expect(p[2].dy, greaterThan(p[0].dy), reason: 'a 2.ª cópia na linha seguinte');
  });

  testWidgets('no designer, com Padding, o modelo e as cópias alinham como na app (o Padding à volta)', (tester) async {
    final f = TForm()..name = 'Form1';
    final grade = f.add(TItemGrid()
      ..name = 'Grade'
      ..columns = 2
      ..padding = 12
      ..designCount = 3);
    grade.add(TLabel()
      ..name = 'Nome'
      ..caption = '{nome}');
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RadDesign(
          delegate: _Design(),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 400, height: 500, child: Builder(builder: grade.build)),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final textos = find.text('{nome}');
    final modelo = tester.getTopLeft(textos.at(0));
    final debaixo = tester.getTopLeft(textos.at(2)); // a 2.ª cópia: a 1.ª coluna da 2.ª linha
    final aoLado = tester.getTopLeft(textos.at(1));
    expect(debaixo.dx, modelo.dx, reason: 'a mesma coluna, a mesma posição');
    expect(aoLado.dy, modelo.dy, reason: 'a mesma linha, a mesma altura');
    expect(tester.takeException(), isNull);
  });

  testWidgets('numa secção ssList de um TScrollBox: SliverGrid preguiçosa, na rolagem dele', (tester) async {
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final f = TForm()
      ..titleBar = false
      ..width = 400
      ..height = 600;
    final sb = f.add(TScrollBox()
      ..align = TAlign.alClient
      ..padding = 0
      ..gap = 0);
    final s = sb.add(TScrollSection()..kind = TSectionKind.ssList);
    s.add(_codigo(10000)
      ..columns = 3
      ..itemHeight = 60);
    await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
    await tester.pumpAndSettle();
    expect(find.byType(SliverGrid), findsOneWidget);
    expect(find.byType(GridView), findsNothing, reason: 'as células vão na rolagem do TScrollBox');
    expect(_y(tester, 'Item 2'), _y(tester, 'Item 0'), reason: '3 colunas');
    expect(find.textContaining('Item ', skipOffstage: false).evaluate().length, lessThan(120));
  });

  testWidgets('dentro de algo que já rola: fica com a altura das células, sem erro', (tester) async {
    final grade = _codigo(5)..columns = 2;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: SizedBox(width: 400, child: Builder(builder: grade.build)))),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Item 4'), findsOneWidget);
  });

  test('metadados, ajuda, paleta e código gerado (o modelo como função)', () {
    final m = radMeta['TItemGrid']!;
    expect(m.container, isTrue);
    expect(m.page, 'Data');
    expect(m.prop('DataSource')?.enumType, 'TDataSource');
    for (final p in ['ItemCount', 'Columns', 'MinItemWidth', 'ItemHeight', 'Spacing', 'DesignCount']) {
      expect(m.prop(p), isNotNull, reason: p);
      expect(propHelp('TItemGrid', p, lang: 'pt'), isNotEmpty, reason: p);
      expect(propHelp('TItemGrid', p, lang: 'en'), isNotEmpty, reason: p);
    }
    expect(m.prop('Separator'), isNull, reason: 'numa grelha o espaço é o Spacing');
    expect(createRuntime('TItemGrid'), isA<TItemGrid>());
    expect(radIcons['TItemGrid'], isNotNull);

    final form = newFormModel('Form1');
    final grade = CompModel(type: 'TItemGrid', name: 'Grade', props: {'Columns': 3});
    final nome = CompModel(type: 'TLabel', name: 'LabelNome', props: {'Caption': '{nome}'});
    grade.children.add(nome);
    nome.parent = grade;
    form.children.add(grade);
    grade.parent = form;
    final code = generateFormBase(form);
    expect(code, contains('late final TItemGrid grade;'));
    expect(code, contains('..columns = 3'));
    expect(code, isNot(contains('late final TLabel labelNome;')), reason: 'os filhos do modelo não são campos');
    expect(code, contains('grade.template = (item) {'));
    expect(code, contains('item.add(labelNome);'));
  });
}
