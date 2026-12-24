// Fase 2 (variantes literais): a TabBar com o TabController do ecrã e abas escritas no sítio passa a
// um TPageControl com TabsOnly (só a faixa das abas), ligado ao controller nos dois sentidos. O
// código do original continua a ler `_tabs.index` e a ouvi-lo, e um TabBarView que tenha ficado num
// host segue as abas pelo mesmo controller. Antes ficava num TWidgetHost (o FormRoutedTabs do
// padroes, o SavedTab de um projeto real, os do appflowy e do pilipala).
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um ecrã com estado e um TabController `_tabs`; [build] é o corpo do build.
String _screen(String build) => '''
import 'package:flutter/material.dart';

class Abas extends StatefulWidget {
  const Abas({super.key});
  @override
  State<Abas> createState() => _AbasState();
}

class _AbasState extends State<Abas> with SingleTickerProviderStateMixin {
  late TabController _tabs;
  var _page = 'Populares';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this)..addListener(_changed);
  }

  void _changed() => setState(() => _page = ['Populares', 'Novos', 'Todos'][_tabs.index]);

  String get novos => 'Novos';

  @override
  Widget build(BuildContext context) {
    $build
  }
}
''';

ImportedScreen _import(String build) => importFlutterSource(_screen(build)).screens.single;

List<CompModel> _all(ImportedScreen s, String type) => s.form.descendants.where((c) => c.type == type).toList();

bool _tabBarHost(ImportedScreen s) => s.code.contains('=> TabBar(');

String _lower(String n) => n[0].toLowerCase() + n.substring(1);

void main() {
  group('a TabBar com o controller do ecrã', () {
    test('no bottom da AppBar: TPageControl com TabsOnly no topo, uma aba por Tab, com o ícone', () {
      final s = _import('''
    return Scaffold(
      appBar: AppBar(
        title: const Text('Livros'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Populares', icon: Icon(Icons.people)),
            Tab(text: 'Novos', icon: Icon(Icons.new_releases)),
            Tab(text: 'Todos', icon: Icon(Icons.list)),
          ],
        ),
      ),
      body: Center(child: Text(_page)),
    );''');
      expect(_tabBarHost(s), isFalse, reason: 'a TabBar já não fica num host');
      final pc = _all(s, 'TPageControl').single;
      expect(pc.props['TabsOnly'], isTrue);
      expect(pc.props['TabsFill'], isTrue, reason: 'a TabBar que não desliza reparte a largura');
      expect(pc.props['Align'], 'alTop');
      expect(pc.props['TabBarHeight'], 72, reason: 'ícone e texto: kTextAndIconTabHeight');
      expect(pc.props['Height'], 74, reason: 'as abas e os 2 do indicador');
      // (m4-importador-1-1-48: o ícone por cima do texto, como a Tab do Material 3; o FormRoutedTabs)
      expect(pc.props['TabIconPosition'], 'tipTop');
      final sheets = pc.children.where((c) => c.type == 'TTabSheet').toList();
      expect(sheets.map((c) => c.props['Caption']), ['Populares', 'Novos', 'Todos']);
      expect(sheets.map((c) => c.props['Icon']), ['people', 'new_releases', 'list']);
      final n = _lower(pc.name);
      expect(s.code, contains('$n.activePageIndex = _tabs.index;'));
      expect(s.code, contains('$n.onChange = (_) => _tabs.animateTo($n.activePageIndex);'));
      expect(s.code, contains('_tabs.addListener(() => $n.activePageIndex = _tabs.index);'));
      // (as linhas da ligação vêm depois do controller criado, no formCreate)
      final create = s.code.indexOf('_tabs = TabController(');
      expect(create, greaterThanOrEqualTo(0));
      expect(s.code.indexOf('$n.activePageIndex = _tabs.index;'), greaterThan(create));
    });

    test('numa coluna, a deslizar e com textos calculados: TabsFill desligado e o Caption no _updateTexts', () {
      final s = _import('''
    return Column(children: [
      TabBar(controller: _tabs, isScrollable: true, tabs: [
        const Tab(text: 'Populares'),
        Tab(text: novos),
        const Tab(child: Text('Todos')),
      ]),
      Expanded(child: Center(child: Text(_page))),
    ]);''');
      expect(_tabBarHost(s), isFalse);
      final pc = _all(s, 'TPageControl').single;
      expect(pc.props['TabsOnly'], isTrue);
      expect(pc.props['TabsFill'], isNot(isTrue));
      expect(pc.props['TabBarHeight'], 46, reason: 'só texto: kTabHeight');
      expect(pc.props.containsKey('TabIconPosition'), isFalse, reason: 'só texto: sem ícone, a omissão');
      final sheets = pc.children.where((c) => c.type == 'TTabSheet').toList();
      expect(sheets.map((c) => c.props['Caption']), ['Populares', '', 'Todos']);
      expect(s.code, contains('${_lower(sheets[1].name)}.caption = novos;'));
    });

    // (LOW da Segurança no 10a78fe1, condição 3 do Líder a 14/12: o tipTop só quando há uma aba com
    // ícone E texto; uma aba só com texto fica como estava, porque o runtime só o aplica a quem tem ícone)
    test('abas mistas: tipTop no TPageControl, e as abas só com texto ficam sem Icon', () {
      final s = _import('''
    return Column(children: [
      TabBar(controller: _tabs, tabs: const [
        Tab(icon: Icon(Icons.people), text: 'Populares'),
        Tab(text: 'Novos'),
        Tab(child: Text('Todos')),
      ]),
      Expanded(child: Center(child: Text(_page))),
    ]);''');
      expect(_tabBarHost(s), isFalse);
      final pc = _all(s, 'TPageControl').single;
      expect(pc.props['TabIconPosition'], 'tipTop');
      final sheets = pc.children.where((c) => c.type == 'TTabSheet').toList();
      expect(sheets.map((c) => c.props['Icon']), ['people', null, null]);
      expect(sheets.map((c) => c.props['Caption']), ['Populares', 'Novos', 'Todos']);
    });

    test('um controller anulável (TabController? _x) fica no host: as linhas da ligação não compilavam', () {
      // (o FormDeviceSettings e o FormImportExport do invoiceninja: 8 erros no portão de a600a58)
      final src = _screen('''
    return Column(children: [
      TabBar(controller: _talvez, tabs: const [Tab(text: 'A'), Tab(text: 'B')]),
    ]);''').replaceFirst('late TabController _tabs;', 'late TabController _tabs;\n  TabController? _talvez;');
      final s = importFlutterSource(src).screens.single;
      expect(_all(s, 'TPageControl'), isEmpty);
      expect(_tabBarHost(s), isTrue);
      expect(s.code, isNot(contains('_talvez.addListener')));
    });

    test('o que a regra não cobre fica no host: sem controller, ou com outros argumentos', () {
      final semController = _import('''
    return DefaultTabController(length: 2, child: Scaffold(
      appBar: AppBar(bottom: const TabBar(tabs: [Tab(text: 'A'), Tab(text: 'B')])),
      body: const Text('x'),
    ));''');
      expect(_all(semController, 'TPageControl').where((c) => c.props['TabsOnly'] == true), isEmpty);
      final comCor = _import('''
    return Column(children: [
      TabBar(controller: _tabs, labelColor: Colors.red, tabs: const [Tab(text: 'A'), Tab(text: 'B')]),
    ]);''');
      expect(_all(comCor, 'TPageControl'), isEmpty);
      expect(_tabBarHost(comCor), isTrue);
    });
  });

  group('runtime: o TPageControl com TabsOnly ligado a um TabController', () {
    testWidgets('tocar numa aba muda o controller; mudar o controller muda a aba', (tester) async {
      final tabs = TabController(length: 3, vsync: const TestVSync());
      addTearDown(tabs.dispose);
      final abas = TPageControl()
        ..tabsOnly = true
        ..tabsFill = true
        ..tabBarHeight = 46;
      for (final t in ['Populares', 'Novos', 'Todos']) {
        abas.add(TTabSheet()..caption = t);
      }
      // (as linhas que o importador gera)
      abas.activePageIndex = tabs.index;
      abas.onChange = (_) => tabs.animateTo(abas.activePageIndex);
      tabs.addListener(() => abas.activePageIndex = tabs.index);
      await tester.pumpWidget(MaterialApp(
        home: Material(child: SizedBox(width: 400, height: 48, child: Builder(builder: abas.build))),
      ));
      await tester.tap(find.text('Todos'));
      await tester.pumpAndSettle();
      expect(tabs.index, 2);
      tabs.index = 1;
      await tester.pumpAndSettle();
      expect(abas.activePageIndex, 1);
    });

    testWidgets('tipTop: a aba com ícone e texto põe o ícone por cima; a só com texto fica só com o texto', (tester) async {
      final abas = TPageControl()
        ..tabsOnly = true
        ..tabsFill = true
        ..tabBarHeight = 72
        ..tabIconPosition = TTabIconPosition.tipTop;
      abas
        ..add(TTabSheet()
          ..caption = 'Populares'
          ..icon = Icons.people)
        ..add(TTabSheet()..caption = 'Novos');
      await tester.pumpWidget(MaterialApp(
        home: Material(child: SizedBox(width: 400, height: 74, child: Builder(builder: abas.build))),
      ));
      final icon = tester.getRect(find.byIcon(Icons.people));
      final populares = tester.getRect(find.text('Populares'));
      expect(icon.bottom, lessThanOrEqualTo(populares.top), reason: 'o ícone por cima do texto');
      expect(find.byType(Icon), findsOneWidget, reason: 'a aba só com texto não ganha ícone');
      expect(find.ancestor(of: find.text('Novos'), matching: find.byType(Column)), findsNothing,
          reason: 'a aba só com texto fica como estava: só o texto');
    });
  });
}
