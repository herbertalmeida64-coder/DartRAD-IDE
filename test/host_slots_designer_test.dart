// O host estruturado no designer (1-1-18, fatia 2): os filhos agrupados por ramo, com o nome do
// ramo por cima; os problemas do hostSlotProblems como aviso na faixa do host; o Slot escolhe-se
// no inspetor, numa lista com os ramos do host, e só aparece nos filhos de um TWidgetHost.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Como o designer: sem moldura, e os problemas que se lhe dão.
class _Design implements RadDesignDelegate {
  _Design([this.problems = const []]);
  final List<String> problems;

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
  TComponent? createComponent(String className) => null;

  @override
  List<String> problemsOf(TComponent component) => component is TWidgetHost ? problems : const [];
}

TLabel _l(String caption, {String slot = ''}) => TLabel()
  ..caption = caption
  ..slot = slot;

Future<void> _show(WidgetTester tester, TWidgetHost h, {List<String> problems = const []}) async {
  tester.view.physicalSize = const Size(400, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 600;
  f.add(TScrollBox()
    ..align = TAlign.alClient
    ..add(h..autoSize = true));
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: RadDesign(delegate: _Design(problems), child: SizedBox(width: 400, height: 600, child: RadLayout(container: f))),
    ),
  ));
  await tester.pumpAndSettle();
}

double _y(WidgetTester tester, String text) => tester.getTopLeft(find.text(text)).dy;

void main() {
  group('runtime, no designer', () {
    testWidgets('os filhos agrupados por ramo, pela ordem, com o nome do ramo por cima', (tester) async {
      final h = TWidgetHost()
        ..name = 'Host1'
        ..widgetCode = 'AppBar(title: title, actions: actions)'
        ..add(_l('A1', slot: 'actions[]'))
        ..add(_l('Título', slot: 'title'))
        ..add(_l('A2', slot: 'actions[]'));
      await _show(tester, h);
      expect(find.text('actions[]:'), findsOneWidget);
      expect(find.text('title:'), findsOneWidget);
      // O grupo das ações vem primeiro (o primeiro filho é dele) e tem os dois, pela ordem.
      expect(_y(tester, 'actions[]:'), lessThan(_y(tester, 'A1')));
      expect(_y(tester, 'A1'), lessThan(_y(tester, 'A2')));
      expect(_y(tester, 'A2'), lessThan(_y(tester, 'title:')));
      expect(_y(tester, 'title:'), lessThan(_y(tester, 'Título')));
      // Todos têm ramo: não há o aviso de "não usa child nem children".
      expect(find.textContaining('não usa child nem children'), findsNothing);
    });

    testWidgets('os filhos sem ramo ficam no grupo child/children', (tester) async {
      final h = TWidgetHost()
        ..name = 'Host1'
        ..widgetCode = 'ListTile(title: title, subtitle: child)'
        ..add(_l('Solto'))
        ..add(_l('Título', slot: 'title'));
      await _show(tester, h);
      expect(find.text('child/children:'), findsOneWidget);
      expect(find.text('title:'), findsOneWidget);
    });

    testWidgets('um host de hoje (sem ramos) fica como era: sem nomes de grupo', (tester) async {
      final h = TWidgetHost()
        ..name = 'Host1'
        ..widgetCode = 'Card(child: child)'
        ..add(_l('Um'));
      await _show(tester, h);
      expect(find.textContaining(':'), findsOneWidget, reason: 'só a faixa "Host1: Card(child: child)"');
    });

    testWidgets('os problemas do designer aparecem na faixa, a vermelho', (tester) async {
      final h = TWidgetHost()
        ..name = 'Host1'
        ..widgetCode = 'ListTile(title: title)'
        ..add(_l('X', slot: 'subtitle'));
      await _show(tester, h, problems: ["O X está no ramo 'subtitle', que o Host1 não tem (Slots: title)."]);
      final t = tester.widget<Text>(find.textContaining('que o Host1 não tem'));
      expect(t.style?.color, isNotNull);
    });
  });

  test('hostSlotChoices: os ramos do host pai, com o vazio (child/children) e o valor atual', () {
    final h = CompModel(type: 'TWidgetHost', name: 'Host1', props: {
      'Slots': ['title', 'actions[]'],
    });
    final k = CompModel(type: 'TLabel', name: 'L', props: {'Slot': 'velho'});
    h.children.add(k);
    k.parent = h;
    expect(hostSlotChoices(k), ['', 'title', 'actions[]', 'velho']);
    final solto = CompModel(type: 'TLabel', name: 'S', props: {});
    expect(hostSlotChoices(solto), isEmpty, reason: 'fora de um TWidgetHost não há ramos');
  });

  group('no IDE', () {
    Future<StudioController> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final root = newFormModel('Form1');
      final h = CompModel(type: 'TWidgetHost', name: 'Host1', props: {
        'WidgetCode': 'ListTile(title: title)',
        'Slots': ['title'],
        'Left': 10,
        'Top': 10,
        'Width': 300,
        'Height': 200,
      });
      final ok = CompModel(type: 'TLabel', name: 'Bom', props: {'Slot': 'title', 'Caption': 'Bom'});
      final mau = CompModel(type: 'TLabel', name: 'Mau', props: {'Slot': 'subtitle', 'Caption': 'Mau'});
      final fora = CompModel(type: 'TButton', name: 'Fora', props: {'Left': 10, 'Top': 300});
      root.children.addAll([h, fora]);
      h.parent = root;
      fora.parent = root;
      for (final k in [ok, mau]) {
        h.children.add(k);
        k.parent = h;
      }
      final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
      ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
        (root: root, code: initialUserUnit('Form1')),
      ]);
      await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
      await tester.pumpAndSettle();
      return ctl;
    }

    testWidgets('o designer mostra o erro do hostSlotProblems como aviso', (tester) async {
      await pump(tester);
      expect(find.textContaining('que o Host1 não tem'), findsOneWidget);
    });

    testWidgets('o Slot aparece no inspetor só nos filhos de um TWidgetHost', (tester) async {
      // A lista do inspetor só constrói o que se vê: rola-se até lá (o Slot fica perto do fim).
      final ctl = await pump(tester);
      ctl.select(ctl.active!.root.find('Bom')!);
      await tester.pumpAndSettle();
      // Fixa-se o Scrollable pelo elemento, uma vez: a linha Caption sai da vista ao rolar.
      final el = find.ancestor(of: find.text('Caption').first, matching: find.byType(Scrollable)).evaluate().first;
      final lista = find.byElementPredicate((e) => identical(e, el));
      await tester.scrollUntilVisible(find.text('Slot'), 120, scrollable: lista);
      expect(find.text('Slot'), findsOneWidget);
      ctl.select(ctl.active!.root.find('Fora')!);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Width'), 120, scrollable: lista);
      expect(find.text('Slot', skipOffstage: false), findsNothing);
    });
  });
}
