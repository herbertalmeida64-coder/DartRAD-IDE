// Conversão dos destinos, seleção e apresentação da faixa lateral e da gaveta.
// Os testes de runtime também cobrem os formulários antigos com o Style nbRail.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

String _screen(String build) => '''
import 'package:flutter/material.dart';

class Nav extends StatefulWidget {
  const Nav({super.key});
  @override
  State<Nav> createState() => _NavState();
}

class _NavState extends State<Nav> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: $build);
  }
}
''';

ImportedScreen _import(String build) => importFlutterSource(_screen(build)).screens.single;

List<CompModel> _all(ImportedScreen s, String type) => s.form.descendants.where((c) => c.type == type).toList();

const _rail = '''
NavigationRail(
      selectedIndex: index,
      onDestinationSelected: (i) => setState(() => index = i),
      labelType: NavigationRailLabelType.all,
      destinations: const [
        NavigationRailDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: Text('Início')),
        NavigationRailDestination(icon: Icon(Icons.star), label: Text('Favoritos')),
      ],
    )''';

const _drawer = '''
NavigationDrawer(
      selectedIndex: index,
      onDestinationSelected: (i) => setState(() => index = i),
      children: const [
        Padding(padding: EdgeInsets.all(16), child: Text('Correio')),
        NavigationDrawerDestination(icon: Icon(Icons.inbox), label: Text('Entrada')),
        NavigationDrawerDestination(icon: Icon(Icons.send), label: Text('Enviados')),
      ],
    )''';

const _animatedRailFab = '''
class ComposeAction extends StatelessWidget {
  const ComposeAction({super.key, this.activate});
  final VoidCallback? activate;
  @override
  Widget build(BuildContext context) {
    final Animation<double> motion = NavigationRail.extendedAnimation(context);
    return AnimatedBuilder(animation: motion, builder: (context, child) {
      return Container(height: 56, padding: .symmetric(vertical: lerpDouble(0, 6, motion.value)!),
        child: motion.value == 0
          ? FloatingActionButton(onPressed: activate, child: const Icon(Icons.edit))
          : Align(alignment: .centerStart, widthFactor: motion.value,
              child: Padding(padding: const .directional(start: 8),
                child: FloatingActionButton.extended(icon: const Icon(Icons.edit),
                  label: const Text('Escrever'), onPressed: activate))));
    });
  }
}
''';

ImportedScreen _withAnimatedFab(String helper) {
  final rail = _rail.replaceFirst('labelType: NavigationRailLabelType.all', '''
    extended: railOpen, labelType: NavigationRailLabelType.none,
    leading: ComposeAction(activate: () => setState(() => railOpen = !railOpen))''');
  final screen = _screen(rail).replaceFirst('int index = 0;', 'int index = 0; bool railOpen = false;');
  return importFlutterSource("import 'dart:ui' show lerpDouble;\n$screen\n$helper")
      .screens.firstWhere((s) => s.className == '_NavState' || s.className == 'Nav');
}

/// A fração de píxeis com um canal RGBA a mais de [threshold]/255 de diferença.
double _fractionDifferent(Uint8List a, Uint8List b, {int threshold = 8}) {
  if (a.length != b.length || a.isEmpty) throw ArgumentError('Dimensões incompatíveis.');
  var n = 0;
  for (var i = 0; i < a.length; i += 4) {
    for (var c = 0; c < 4; c++) {
      if ((a[i + c] - b[i + c]).abs() > threshold) {
        n++;
        break;
      }
    }
  }
  return n / (a.length ~/ 4);
}

final _shot = GlobalKey();

Future<Uint8List> _pixels(WidgetTester tester, Rect rect) async {
  final boundary = _shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      return (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    } finally {
      image.dispose();
    }
  });
  final width = boundary.size.width.round();
  final out = BytesBuilder();
  for (var y = rect.top.round(); y < rect.bottom.round(); y++) {
    final start = (y * width + rect.left.round()) * 4;
    out.add(bytes!.buffer.asUint8List(bytes.offsetInBytes + start, rect.width.round() * 4));
  }
  return out.toBytes();
}

void _view(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

const _box = Rect.fromLTWH(0, 0, 360, 400);

/// O widget [w] do Flutter numa caixa de [_box], em cima à esquerda, no tema do DartRAD.
Future<void> _original(WidgetTester tester, Widget w) async {
  await tester.pumpWidget(RepaintBoundary(
    key: _shot,
    child: MaterialApp(
      theme: radTheme(),
      home: Material(
        color: Colors.white,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: _box.width, height: _box.height, child: w),
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

/// O TNavigationBar [nav] com as medidas de [_box], num formulário branco.
Future<void> _converted(WidgetTester tester, TNavigationBar nav) async {
  final f = TForm()
    ..titleBar = false
    ..color = Colors.white
    ..width = 800
    ..height = 600;
  f.add(nav..setBounds(0, 0, _box.width, _box.height));
  await tester.pumpWidget(RepaintBoundary(
    key: _shot,
    child: MaterialApp(theme: radTheme(), home: TFormView(form: f)),
  ));
  await tester.pumpAndSettle();
}

TNavigationBar _nav(TNavBarStyle style, {bool labels = false, String header = ''}) {
  final n = TNavigationBar()
    ..style = style
    ..railLabels = labels
    ..header = header;
  n.add(TNavItem()
    ..caption = 'Início'
    ..icon = Icons.home_outlined
    ..selectedIcon = Icons.home);
  n.add(TNavItem()
    ..caption = 'Favoritos'
    ..icon = Icons.star);
  return n;
}

void main() {
  group('importador', () {
    test('a aplicação e a página da faixa reativa continuam a ser dois formulários', () {
      const source = '''
import 'package:material_ui/material_ui.dart';
void main() => runApp(const NavigationRailExampleApp());
class NavigationRailExampleApp extends StatelessWidget {
  const NavigationRailExampleApp({super.key});
  @override
  Widget build(BuildContext context) => const MaterialApp(home: NavRailExample());
}
class NavRailExample extends StatefulWidget {
  const NavRailExample({super.key});
  @override
  State<NavRailExample> createState() => _NavRailExampleState();
}
class _NavRailExampleState extends State<NavRailExample> {
  MainAxisAlignment? alignment;
  double groupAlignment = -1.0;
  bool showLeading = false;
  int index = 0;
  @override
  Widget build(BuildContext context) {
    return Scaffold(body: SafeArea(child: Row(children: [
      NavigationRail(mainAxisAlignment: alignment, groupAlignment: groupAlignment,
        selectedIndex: index, onDestinationSelected: (i) => setState(() => index = i),
        leading: showLeading ? FloatingActionButton(
          elevation: 0, onPressed: () {}, child: const Icon(Icons.add)) : null,
        destinations: const [
          NavigationRailDestination(icon: Icon(Icons.home), label: Text('First')),
          NavigationRailDestination(icon: Icon(Icons.book), label: Text('Second')),
        ]),
      const Expanded(child: Text('Body')),
    ])));
  }
}
''';
      final result = importFlutterSource(source, sourceImport: '../navigation_rail/navigation_rail.0.dart');
      expect(result.screens.map((s) => s.form.name),
          unorderedEquals(['FormNavigationRailExampleApp', 'FormNavRailExample']));
      final page = result.screens.singleWhere((s) => s.form.name == 'FormNavRailExample');
      final rail = _all(page, 'TNavigationRail').single;
      expect(rail.props['Leading'], _all(page, 'TButton').single.name);
      final alternative = _all(page, 'TWidgetHost').singleWhere((c) => c.name.startsWith('HostNavigationRail'));
      expect(alternative.props['Visible'], isFalse);
    });

    test('NavigationRail com destinos escritos conserva TNavItem, seleção e OnChange', () {
      final s = _import(_rail);
      expect(s.code, isNot(contains('=> NavigationRail(')), reason: 'já não fica num host');
      final nav = _all(s, 'TNavigationRail').single;
      expect(nav.props['LabelType'], 'rlAll');
      expect(nav.props.containsKey('Width'), isFalse);
      final items = nav.children.where((c) => c.type == 'TNavItem').toList();
      expect(items.map((c) => c.props['Caption']), ['Início', 'Favoritos']);
      expect(items.map((c) => c.props['Icon']), ['home_outlined', 'star']);
      expect(items.first.props['SelectedIcon'], 'home');
      expect(nav.events['OnChange'], isNotNull);
      final n = nav.name[0].toLowerCase() + nav.name.substring(1);
      expect(s.code, contains('$n.itemIndex = index;'));
      expect(s.code, contains('index = $n.itemIndex'));
    });

    for (final (origem, destino) in [('none', 'rlNone'), ('selected', 'rlSelected'), ('all', 'rlAll')]) {
      test('NavigationRail importa o modo $origem e o Badge no ícone normal e no selecionado', () {
        final s = _import(_rail
            .replaceFirst('NavigationRailLabelType.all', '.$origem')
            .replaceFirst('Icon(Icons.home_outlined)', "Badge(label: Text('4'), child: Icon(Icons.home_outlined))")
            .replaceFirst('Icon(Icons.home)', "Badge(label: Text('4'), child: Icon(Icons.home))"));
        final rail = _all(s, 'TNavigationRail').single;
        expect(rail.props['LabelType'] ?? 'rlNone', destino);
        final item = rail.children.first;
        expect(item.props['Badge'], '4');
        expect(item.props['Icon'], 'home_outlined');
        expect(item.props['SelectedIcon'], 'home');
        expect(rail.children.last.props['Badge'], isNull);
        expect(_all(s, 'TWidgetHost'), isEmpty);
      });
    }

    test('um Badge diferente ao selecionar conserva o comportamento original no host', () {
      final s = _import(_rail.replaceFirst('Icon(Icons.home)', "Badge(label: Text('4'), child: Icon(Icons.home))"));
      expect(_all(s, 'TNavigationRail'), isEmpty);
      expect(_all(s, 'TWidgetHost'), isNotEmpty);
    });

    test('a faixa acompanha o campo de estado com os três valores de NavigationRailLabelType', () {
      final source = _screen(_rail.replaceFirst('NavigationRailLabelType.all', 'railLabels')).replaceFirst(
        'int index = 0;', 'int index = 0; NavigationRailLabelType railLabels = NavigationRailLabelType.selected;');
      final s = importFlutterSource(source).screens.single;
      final rail = _all(s, 'TNavigationRail').single;
      expect(s.code, contains('${fieldName(rail.name)}.labelType = switch (railLabels)'));
      for (final (source, target) in [('none', 'rlNone'), ('selected', 'rlSelected'), ('all', 'rlAll')]) {
        expect(s.code, contains('NavigationRailLabelType.$source => TRailLabelType.$target'));
      }
      expect(_all(s, 'TWidgetHost'), isEmpty);
    });

    test('um getter chamado all pode devolver selected e conserva a faixa no host', () {
      final source = _screen(_rail.replaceFirst('NavigationRailLabelType.all', 'options.all'))
          .replaceFirst('int index = 0;', 'int index = 0; final options = RailOptions();');
      final s = importFlutterSource('$source\nclass RailOptions { NavigationRailLabelType get all => NavigationRailLabelType.selected; }')
          .screens.single;
      expect(_all(s, 'TNavigationRail'), isEmpty);
      expect(_all(s, 'TWidgetHost'), isNotEmpty);
    });

    test('os três alinhamentos literais são representados na faixa', () {
      for (final (argumento, esperado) in [
        ('groupAlignment: -1.0', 'gaTop'),
        ('groupAlignment: 0.0', 'gaCenter'),
        ('groupAlignment: 1.0', 'gaBottom'),
        ('mainAxisAlignment: MainAxisAlignment.start', 'gaTop'),
        ('mainAxisAlignment: .center', 'gaCenter'),
        ('mainAxisAlignment: MainAxisAlignment.end', 'gaBottom'),
      ]) {
        final s = _import(_rail.replaceFirst('labelType:', '$argumento, labelType:'));
        final rail = _all(s, 'TNavigationRail').single;
        expect(rail.props['GroupAlignment'] ?? 'gaTop', esperado, reason: argumento);
      }
    });

    test('o ponto do primeiro destino e o contador do segundo são independentes da seleção', () {
      final s = _import(_rail
          .replaceFirst('Icon(Icons.home_outlined)', 'Badge(child: Icon(Icons.home_outlined))')
          .replaceFirst('Icon(Icons.home)', 'Badge(child: Icon(Icons.home))')
          .replaceFirst('Icon(Icons.star)', 'Badge.count(count: 1234, child: Icon(Icons.star))'));
      final itens = _all(s, 'TNavigationRail').single.children;
      expect(itens.first.props['BadgeDot'], true);
      expect(itens.first.props['Badge'], isNull);
      expect(itens.last.props['Badge'], '1234');
      expect(itens.last.props['BadgeDot'] ?? false, false);
    });

    test('os valores intermédios escolhem o alinhamento mais próximo e deixam nota no relatório', () {
      for (final (value, target) in [
        (-0.8, 'gaTop'), (-0.5, 'gaCenter'), (-0.2, 'gaCenter'),
        (0.25, 'gaCenter'), (0.5, 'gaCenter'), (0.9, 'gaBottom'),
      ]) {
        final s = _import(_rail.replaceFirst('labelType:', 'groupAlignment: $value, labelType:'));
        final rail = _all(s, 'TNavigationRail').single;
        expect(rail.props['GroupAlignment'], target);
        expect(s.todos.any((note) => note.contains('groupAlignment') && note.contains('$value') && note.contains(target)), isTrue);
      }
    });

    test('os três alinhamentos distribuídos conservam o Flutter e identificam o motivo', () {
      for (final value in ['spaceEvenly', 'spaceBetween', 'spaceAround']) {
        final s = _import(_rail.replaceFirst('labelType:', 'mainAxisAlignment: MainAxisAlignment.$value, labelType:'));
        expect(_all(s, 'TNavigationRail'), isEmpty);
        expect(_all(s, 'TWidgetHost'), isNotEmpty);
        expect(s.todos.any((note) => note.contains(value)), isTrue);
      }
    });

    test('a faixa da Row alterna entre o componente e o host conforme o alinhamento escolhido', () {
      final rail = _rail.replaceFirst('labelType:', 'groupAlignment: posicao, mainAxisAlignment: eixo, labelType:');
      final source = _screen("Row(children: [$rail, const Expanded(child: Text('Corpo'))])").replaceFirst(
        'int index = 0;', 'int index = 0; double posicao = -1; MainAxisAlignment? eixo;');
      final s = importFlutterSource(source).screens.single;
      final component = _all(s, 'TNavigationRail').single;
      final host = _all(s, 'TWidgetHost').single;
      final n = fieldName(component.name), h = fieldName(host.name);
      expect(host.parent, same(component.parent));
      expect(component.props['AlignSelf'], 'asStretch');
      expect(host.props['AlignSelf'], 'asStretch');
      expect(host.props['ContentWidth'], isNot(true));
      expect(s.code, contains('$n.groupAlignment = '));
      expect(s.code, contains('eixo == null'));
      for (final mode in ['start', 'center', 'end']) {
        expect(s.code, contains('MainAxisAlignment.$mode'));
      }
      expect(s.code, contains('posicao < -0.5'));
      expect(s.code, contains('posicao > 0.5'));
      expect(s.code, contains('$h.visible = !$n.visible;'));
      expect(s.code, contains('$h.width = $n.width;'));
      expect(s.todos.any((note) => note.contains('spaceEvenly') && note.contains('spaceBetween') && note.contains('spaceAround')), isTrue);
    });

    test('a elevação de repouso é opcional nos quatro formatos de FAB', () {
      for (final ctor in ['', '.small', '.large', '.extended']) {
        for (final elevation in <double?>[null, 0, 3.5]) {
          final args = ctor == '.extended' ? "label: const Text('Criar'), icon: const Icon(Icons.add)" : 'child: const Icon(Icons.add)';
          final explicit = elevation == null ? '' : 'elevation: $elevation, ';
          final s = _import('FloatingActionButton$ctor(${explicit}onPressed: () {}, $args)');
          final props = _all(s, 'TButton').single.props;
          expect(props.containsKey('Elevation'), elevation != null);
          if (elevation != null) expect(props['Elevation'], elevation);
        }
      }
      final s = _import(_rail.replaceFirst('labelType:',
          'leading: FloatingActionButton(elevation: 0, onPressed: () {}, child: Icon(Icons.add)), labelType:'));
      expect(_all(s, 'TNavigationRail').single.props['Leading'], _all(s, 'TButton').single.name);
      expect(_all(s, 'TButton').single.props['Elevation'], 0);
    });

    test('a faixa liga os dois botões do formulário e preserva os callbacks', () {
      final s = _import(_rail.replaceFirst('labelType:', '''
        leading: FloatingActionButton(onPressed: () => setState(() => index = 1), child: Icon(Icons.add)),
        trailing: IconButton(onPressed: () => setState(() => index = 0), icon: Icon(Icons.more_horiz)),
        labelType:'''));
      final rail = _all(s, 'TNavigationRail').single;
      final fab = _all(s, 'TButton').single;
      final more = _all(s, 'TIconButton').single;
      expect(s.form.children, containsAll([fab, more]));
      expect(rail.children.map((c) => c.type), everyElement('TNavItem'));
      expect(rail.props['Leading'], fab.name);
      expect(rail.props['Trailing'], more.name);
      expect(fab.props['Style'], 'bsFab');
      expect(fab.props['Icon'], 'add');
      expect(more.props['Icon'], 'more_horiz');
      expect(fab.events['OnClick'], isNotNull);
      expect(more.events['OnClick'], isNotNull);
      final base = generateFormBase(s.form);
      expect(base, contains('.leading = ${fieldName(fab.name)};'));
      expect(base, contains('.trailing = ${fieldName(more.name)};'));
      expect(_all(s, 'TWidgetHost'), isEmpty);
    });

    test('a faixa expandida sem controlos dispensa ligações e conserva a largura natural', () {
      final s = _import(_rail.replaceFirst('labelType: NavigationRailLabelType.all',
          'extended: true, leading: null, trailing: null, labelType: NavigationRailLabelType.none'));
      final rail = _all(s, 'TNavigationRail').single;
      expect(rail.props['Extended'], true);
      for (final prop in ['Leading', 'Trailing', 'Width']) {
        expect(rail.props.containsKey(prop), isFalse, reason: prop);
      }
      expect(_all(s, 'TButton'), isEmpty);
      expect(_all(s, 'TIconButton'), isEmpty);
    });

    testWidgets('a faixa diretamente na Row ocupa a altura e acompanha a expansão nos dois tamanhos', (tester) async {
      final rail = _rail.replaceFirst('NavigationRailLabelType.all', 'NavigationRailLabelType.none');
      final s = _import("Row(children: [$rail, const VerticalDivider(width: 1), const Expanded(child: Text('Corpo'))])");
      final doc = FormDoc(root: s.form, code: s.code);
      addTearDown(doc.code.dispose);
      addTearDown(doc.codeFocus.dispose);
      addTearDown(tester.view.reset);
      final component = doc.mirror[_all(s, 'TNavigationRail').single]! as TNavigationRail;
      for (final size in [const Size(400, 1000), const Size(1280, 900)]) {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: doc.mirrorForm)));
        for (final extended in [false, true, false]) {
          component.extended = extended;
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final rect = tester.getRect(find.byType(NavigationRail));
          expect(rect, Rect.fromLTWH(0, 0, extended ? 256 : 80, size.height));
        }
      }
    });

    test('a caixa de altura explícita mantém o seu limite na Row', () {
      final s = _import("Row(children: [SizedBox(height: 320, child: $_rail), const Expanded(child: Text('Corpo'))])");
      final rail = _all(s, 'TNavigationRail').single;
      expect(rail.props['Height'], 320);
      expect(rail.props['AlignSelf'], isNot('asStretch'));
    });

    test('a caixa só com largura limita a faixa horizontalmente e deixa-a preencher a altura', () {
      final s = _import("Row(children: [SizedBox(width: 192, child: $_rail), const Expanded(child: Text('Corpo'))])");
      final rail = _all(s, 'TNavigationRail').single;
      expect(rail.props['Width'], 192);
      expect(rail.props['AlignSelf'], 'asStretch');
    });

    test('o botão local animado partilha ícone, texto e callback com o FAB da faixa', () {
      final s = _withAnimatedFab(_animatedRailFab);
      final rail = _all(s, 'TNavigationRail').single;
      final fab = _all(s, 'TButton').single;
      expect(s.form.children, contains(fab));
      expect(rail.props['Leading'], fab.name);
      expect(fab.props['Style'], 'bsFab');
      expect(fab.props['Icon'], 'edit');
      expect(fab.props['Caption'], 'Escrever');
      expect(fab.events['OnClick'], isNotNull);
      expect(s.code, contains('railOpen = !railOpen'));
      expect(_all(s, 'TWidgetHost'), isEmpty);
    });

    test('conserva o botão local no host se a ação expandida ou a origem da animação mudarem', () {
      for (final helper in [
        _animatedRailFab.replaceFirst("Text('Escrever'), onPressed: activate", "Text('Escrever'), onPressed: () {}"),
        _animatedRailFab.replaceFirst('NavigationRail.extendedAnimation(context)', 'AlwaysStoppedAnimation<double>(0)'),
        _animatedRailFab.replaceFirst('extended(icon: const Icon(Icons.edit)', 'extended(icon: const Icon(Icons.save)'),
      ]) {
        final s = _withAnimatedFab(helper);
        expect(_all(s, 'TNavigationRail'), isEmpty);
        expect(_all(s, 'TWidgetHost'), isNotEmpty);
      }
    });

    test('a expansão e os dois controlos seguem os três campos de estado independentemente', () {
      final source = _screen(_rail.replaceFirst('labelType: NavigationRailLabelType.all', '''
        extended: railOpen,
        leading: showLeading ? FloatingActionButton(onPressed: () {}, child: Icon(Icons.add)) : null,
        trailing: showTrailing ? IconButton(onPressed: () {}, icon: Icon(Icons.more_horiz)) : null,
        labelType: NavigationRailLabelType.none''')).replaceFirst('int index = 0;',
          'int index = 0; bool railOpen = false; bool showLeading = false; bool showTrailing = true;');
      final s = importFlutterSource(source).screens.single;
      final rail = _all(s, 'TNavigationRail').single;
      final name = fieldName(rail.name);
      expect(s.code, contains('$name.extended = railOpen;'));
      expect(rail.props.containsKey('Width'), isFalse);
      for (final (kind, slot, cond) in [('TButton', 'leading', 'showLeading'), ('TIconButton', 'trailing', 'showTrailing')]) {
        final control = fieldName(_all(s, kind).single.name);
        expect(s.code, contains('$control.visible = $cond;'));
        expect(s.code, contains('$name.$slot = $control.visible ? $control : null;'));
      }
      expect(_all(s, 'TWidgetHost'), isEmpty);
    });

    test('NavigationDrawer com um título e destinos: TNavigationBar nbDrawer com o Header', () {
      final s = _import(_drawer);
      expect(s.code, isNot(contains('=> NavigationDrawer(')));
      final nav = _all(s, 'TNavigationBar').single;
      expect(nav.props['Style'], 'nbDrawer');
      expect(nav.props['Header'], 'Correio');
      expect(nav.children.map((c) => c.props['Caption']), ['Entrada', 'Enviados']);
    });

    test('a gaveta do Scaffold (drawer:) continua um TDrawer que abre e fecha, não um nbDrawer fixo', () {
      final s = importFlutterSource(_screen('const Text("Corpo")').replaceFirst(
        'Scaffold(body:',
        'Scaffold(drawer: $_drawer, body:',
      )).screens.single;
      expect(_all(s, 'TDrawer'), hasLength(1));
      expect(_all(s, 'TNavigationBar').where((c) => c.props['Style'] == 'nbDrawer'), isEmpty);
    });

    test('um FlutterLogo no leading, um alinhamento fora do intervalo ou um ícone colorido conservam o host', () {
      final comLeading = _import(_rail.replaceFirst('labelType:', 'leading: const FlutterLogo(), labelType:'));
      final foraDoIntervalo = _import(_rail.replaceFirst('labelType:', 'groupAlignment: 1.5, labelType:'));
      final comCor = _import(_rail.replaceFirst('Icon(Icons.star)', 'Icon(Icons.star, color: Colors.red)'));
      for (final s in [comLeading, foraDoIntervalo, comCor]) {
        expect(_all(s, 'TNavigationRail'), isEmpty);
        expect(_all(s, 'TWidgetHost'), isNotEmpty);
      }
    });

    test('a gaveta com um divisor conserva o comportamento anterior', () {
      final comDivisor = _import(_drawer.replaceFirst("Padding(padding: EdgeInsets.all(16), child: Text('Correio')),", 'Divider(),'));
      expect(_all(comDivisor, 'TNavigationBar'), isEmpty);
    });
  });

  group('runtime', () {
    test('o Style, o RailLabels e o Header estão no meta e na ajuda', () {
      expect(radEnumNames['TNavBarStyle'], ['nbBar', 'nbRail', 'nbDrawer']);
      final keys = metaOf('TNavigationBar').props.map((p) => p.key).toSet();
      expect(keys, containsAll(['Style', 'RailLabels', 'Header']));
      for (final k in ['Style', 'RailLabels', 'Header']) {
        expect(propHelp('TNavigationBar', k), isNotEmpty, reason: k);
        expect(propHelp('TNavigationBar', k, lang: 'en'), isNotEmpty, reason: k);
      }
    });

    testWidgets('nbRail: tocar num destino muda o ItemIndex e corre o OnChange', (tester) async {
      _view(tester);
      final nav = _nav(TNavBarStyle.nbRail, labels: true);
      final mudou = <int>[];
      nav.onChange = (_) => mudou.add(nav.itemIndex);
      await _converted(tester, nav);
      expect(find.byType(NavigationRail), findsOneWidget);
      await tester.tap(find.text('Favoritos'));
      await tester.pumpAndSettle();
      expect(nav.itemIndex, 1);
      expect(mudou, [1]);
    });

    testWidgets('nbDrawer: o título por cima e os destinos; tocar muda o ItemIndex', (tester) async {
      _view(tester);
      final nav = _nav(TNavBarStyle.nbDrawer, header: 'Correio');
      await _converted(tester, nav);
      expect(find.byType(NavigationDrawer), findsOneWidget);
      expect(find.text('Correio'), findsOneWidget);
      await tester.tap(find.text('Favoritos'));
      await tester.pumpAndSettle();
      expect(nav.itemIndex, 1);
    });

    testWidgets('píxeis: o nbRail e o nbDrawer desenham-se como os do Flutter (≤ 0,5 %), e a barra não', (tester) async {
      _view(tester);
      const dests = [
        NavigationRailDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: Text('Início')),
        NavigationRailDestination(icon: Icon(Icons.star), label: Text('Favoritos')),
      ];
      await _original(tester, NavigationRail(
        selectedIndex: 0,
        labelType: NavigationRailLabelType.all,
        destinations: dests,
      ));
      final rail = await _pixels(tester, _box);
      await _converted(tester, _nav(TNavBarStyle.nbRail, labels: true));
      expect(_fractionDifferent(rail, await _pixels(tester, _box)), lessThanOrEqualTo(0.005));

      await _original(tester, NavigationDrawer(
        selectedIndex: 0,
        children: const [
          Padding(padding: EdgeInsets.all(16), child: Text('Correio')),
          NavigationDrawerDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: Text('Início')),
          NavigationDrawerDestination(icon: Icon(Icons.star), label: Text('Favoritos')),
        ],
      ));
      final drawer = await _pixels(tester, _box);
      await _converted(tester, _nav(TNavBarStyle.nbDrawer, header: 'Correio'));
      expect(_fractionDifferent(drawer, await _pixels(tester, _box)), lessThanOrEqualTo(0.005));

      // (controlo negativo: a barra de baixo não passa por um rail)
      await _converted(tester, _nav(TNavBarStyle.nbBar));
      expect(_fractionDifferent(rail, await _pixels(tester, _box)), greaterThan(0.05));
    });
  });
}
