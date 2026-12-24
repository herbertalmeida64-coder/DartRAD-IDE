import 'package:dartrad_studio/core/codegen.dart' show generateFormBase;
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart' show RadApp;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// NavigationDrawerSection de material_3_demo/lib/src/component_screen.dart.
// As duas listas são constantes. Os cabeçalhos e a divisória não são destinos.
const _fonte = '''
import 'package:material_ui/material_ui.dart';

class ExampleDestination {
  const ExampleDestination(this.label, this.icon, this.selectedIcon);
  final String label;
  final Widget icon;
  final Widget selectedIcon;
}

const List<ExampleDestination> destinations = <ExampleDestination>[
  ExampleDestination('Inbox', Icon(Icons.inbox_outlined), Icon(Icons.inbox)),
  ExampleDestination('Outbox', Icon(Icons.send_outlined), Icon(Icons.send)),
  ExampleDestination('Favorites', Icon(Icons.favorite_outline), Icon(Icons.favorite)),
  ExampleDestination('Trash', Icon(Icons.delete_outline), Icon(Icons.delete)),
];
const List<ExampleDestination> labelDestinations = <ExampleDestination>[
  ExampleDestination('Family', Icon(Icons.bookmark_border), Icon(Icons.bookmark)),
  ExampleDestination('School', Icon(Icons.bookmark_border), Icon(Icons.bookmark)),
  ExampleDestination('Work', Icon(Icons.bookmark_border), Icon(Icons.bookmark)),
];

class NavigationDrawerSection extends StatefulWidget {
  const NavigationDrawerSection({super.key});
  @override
  State<NavigationDrawerSection> createState() => _NavigationDrawerSectionState();
}

class _NavigationDrawerSectionState extends State<NavigationDrawerSection> {
  int navDrawerIndex = 0;
  @override
  Widget build(BuildContext context) {
    return NavigationDrawer(
      selectedIndex: navDrawerIndex,
      onDestinationSelected: (selectedIndex) {
        setState(() { navDrawerIndex = selectedIndex; });
      },
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 16, 16, 10),
          child: Text('Mail', style: Theme.of(context).textTheme.titleSmall),
        ),
        ...destinations.map((destination) {
          return NavigationDrawerDestination(label: Text(destination.label), icon: destination.icon, selectedIcon: destination.selectedIcon);
        }),
        const Divider(indent: 28, endIndent: 28),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 16, 16, 10),
          child: Text('Labels', style: Theme.of(context).textTheme.titleSmall),
        ),
        ...labelDestinations.map((destination) {
          return NavigationDrawerDestination(label: Text(destination.label), icon: destination.icon, selectedIcon: destination.selectedIcon);
        }),
      ],
    );
  }
}
''';

void main() {
  // Em material_3_demo a mesma secção abre sozinha e dentro de uma caixa de 520 px.
  const pagina = '''
class NavigationDrawers extends StatelessWidget {
  const NavigationDrawers({super.key});
  @override
  Widget build(BuildContext context) => Column(children: [
    const SizedBox(height: 520, child: NavigationDrawerSection()),
    const Text('Show modal navigation drawer'),
  ]);
}
''';

  for (final nome in ['FormNavigationDrawerSection', 'FormNavigationDrawers']) {
    test('$nome gera a gaveta com a altura do corpo ou da moldura', () {
      final ecra = importFlutterSource(_fonte + pagina).screens.singleWhere((s) => s.form.name == nome);
      final codigo = nome == 'FormNavigationDrawerSection' ? generateFormBase(ecra.form) : ecra.code;
      // Isola a construção da gaveta exterior. O filho TNavigationBar já tinha alClient.
      final gaveta = RegExp(r'\b\w+ = TDrawer\(\)([^;]*);').allMatches(codigo).single;
      expect(gaveta.group(1), contains('..inline = true'));
      expect(gaveta.group(1), contains('..align = TAlign.alClient'));
    });
  }

  testWidgets('a gaveta visível do material_3_demo conserva os destinos dos dois grupos', (tester) async {
    final ecra = importFlutterSource(_fonte).screens.single;
    final gaveta = ecra.form.descendants.where((c) => c.type == 'TDrawer').single;
    expect(gaveta.props['Inline'], true);
    final barra = gaveta.children.single;
    expect(barra.props['Style'], 'nbDrawer');
    expect(barra.events['OnChange'], isNotEmpty);
    expect(barra.children.map((c) => c.props['Caption']), ['Inbox', 'Outbox', 'Favorites', 'Trash', 'Family', 'School', 'Work']);
    expect(barra.children.where((c) => c.props.containsKey('SectionHeader')).map((c) => c.props['SectionHeader']), ['Mail', 'Labels']);
    expect(barra.children.where((c) => c.props['DividerBefore'] == true).single.props['Caption'], 'Family');
    expect(barra.children.first.props['SelectedIcon'], 'inbox');
    final doc = FormDoc(root: ecra.form, code: ecra.code);
    addTearDown(doc.code.dispose);
    addTearDown(doc.codeFocus.dispose);
    addTearDown(tester.view.reset);
    for (final tamanho in [const Size(400, 1000), const Size(1280, 900)]) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = tamanho;
      await tester.pumpWidget(RadApp(title: 'Navegação', form: doc.mirrorForm));
      await tester.pumpAndSettle();
      var anterior = double.negativeInfinity;
      for (final nome in ['Mail', 'Inbox', 'Outbox', 'Favorites', 'Trash', 'Labels', 'Family', 'School', 'Work']) {
        final texto = find.text(nome);
        expect(texto, findsOneWidget);
        final y = tester.getCenter(texto).dy;
        expect(y, greaterThan(anterior), reason: nome);
        anterior = y;
      }
    }
  });

  test('uma lista mutável e um map com efeitos conservam a gaveta original', () {
    for (final fonte in [
      _fonte.replaceFirst('const List<ExampleDestination> destinations', 'final List<ExampleDestination> destinations'),
      _fonte.replaceFirst('...destinations.map((destination) {', "...destinations.map((destination) { debugPrint('destino');"),
    ]) {
      final ecra = importFlutterSource(fonte).screens.single;
      expect(ecra.form.descendants.where((c) => c.type == 'TNavItem'), isEmpty);
      expect(ecra.form.descendants.where((c) => c.type == 'TWidgetHost'), isNotEmpty);
    }
  });
}
