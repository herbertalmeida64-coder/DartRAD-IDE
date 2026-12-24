// TLayoutBox (1-1-19): o LayoutBuilder como contentor. Os VisibleFromWidth e VisibleUntilWidth dos
// filhos diretos medem a largura da caixa (o maxWidth do LayoutBuilder), e não a da janela; fora de
// uma caixa continuam a medir a janela. Compara-se com o LayoutBuilder do Flutter num painel estreito
// numa janela larga, onde as duas réguas discordam.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _janela = Size(800, 600);

/// Uma caixa que se encontra pelo nome (o Semantics cobre o componente todo).
TPanel _caixa(String nome, {double from = 0, double until = 0}) => TPanel()
  ..name = nome
  ..semanticLabel = nome
  ..bevelOuter = TBevelCut.bvNone
  ..height = 50
  ..visibleFromWidth = from
  ..visibleUntilWidth = until;

Finder _da(String nome) => find.byWidgetPredicate((w) => w is Semantics && w.properties.label == nome);

Future<void> _pump(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = _janela;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: radTheme(), home: home));
  await tester.pumpAndSettle();
}

/// Um formulário com [box] de [largura] × 200, no canto.
Future<void> _form(WidgetTester tester, TControl box, double largura) {
  final f = TForm()
    ..titleBar = false
    ..width = _janela.width
    ..height = _janela.height;
  f.add(box..setBounds(0, 0, largura, 200));
  return _pump(tester, TFormView(form: f));
}

/// O par largo/estreito com o ponto de quebra em 600.
TLayoutBox _box() => TLayoutBox()
  ..padding = 0
  ..gap = 0
  ..add(_caixa('Largo', from: 600))
  ..add(_caixa('Estreito', until: 600));

/// A referência: um LayoutBuilder do Flutter com a mesma escolha, numa caixa de [largura].
Future<void> _flutter(WidgetTester tester, double largura) => _pump(
  tester,
  Scaffold(
    body: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: largura,
        height: 200,
        child: LayoutBuilder(
          builder: (context, k) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [SizedBox(key: ValueKey(k.maxWidth >= 600 ? 'Largo' : 'Estreito'), height: 50)],
          ),
        ),
      ),
    ),
  ),
);

void main() {
  group('a régua é a largura da caixa, como no LayoutBuilder', () {
    for (final (largura, mostra, esconde) in [(300.0, 'Estreito', 'Largo'), (700.0, 'Largo', 'Estreito')]) {
      testWidgets('caixa de $largura numa janela de ${_janela.width}: $mostra', (tester) async {
        await _flutter(tester, largura);
        final ref = tester.getRect(find.byKey(ValueKey(mostra)));
        await _form(tester, _box(), largura);
        expect(_da(mostra), findsOneWidget);
        expect(_da(esconde), findsNothing);
        expect(tester.getRect(_da(mostra)), ref);
      });
    }

    testWidgets('muda de ramo quando a caixa muda de largura', (tester) async {
      final box = _box();
      await _form(tester, box, 300);
      expect(_da('Estreito'), findsOneWidget);
      box.width = 700;
      await tester.pumpAndSettle();
      expect(_da('Largo'), findsOneWidget);
      expect(_da('Estreito'), findsNothing);
    });

    testWidgets('um filho sem limites aparece sempre, em coluna com o ramo', (tester) async {
      final box = _box()..add(_caixa('Sempre'));
      await _form(tester, box, 300);
      expect(_da('Sempre'), findsOneWidget);
      expect(tester.getTopLeft(_da('Sempre')).dy, tester.getBottomLeft(_da('Estreito')).dy);
    });
  });

  testWidgets('regressão: fora de um TLayoutBox os limites medem a janela, como sempre', (tester) async {
    final painel = TFlowPanel()
      ..padding = 0
      ..gap = 0
      ..add(_caixa('Largo', from: 600))
      ..add(_caixa('Estreito', until: 600));
    await _form(tester, painel, 300);
    // O painel tem 300, mas a janela tem 800: conta a janela.
    expect(_da('Largo'), findsOneWidget);
    expect(_da('Estreito'), findsNothing);
  });

  testWidgets('os netos continuam a medir a janela (só os filhos diretos mudam de régua)', (tester) async {
    final box = TLayoutBox()
      ..padding = 0
      ..add(TFlowPanel()
        ..padding = 0
        ..add(_caixa('Neto', from: 600)));
    await _form(tester, box, 300);
    expect(_da('Neto'), findsOneWidget);
  });

  testWidgets('no designer: só o ramo da largura atual; os outros ficam na árvore', (tester) async {
    final box = _box()..name = 'Caixa';
    final f = TForm()
      ..titleBar = false
      ..width = _janela.width
      ..height = _janela.height;
    f.add(box..setBounds(0, 0, 300, 200));
    await _pump(
      tester,
      Scaffold(body: RadDesign(delegate: _Design(), child: SizedBox.fromSize(size: _janela, child: RadLayout(container: f)))),
    );
    expect(find.byKey(const ValueKey('c-Estreito')), findsOneWidget);
    expect(find.byKey(const ValueKey('c-Largo')), findsNothing);
    expect(box.controls.map((c) => c.name), ['Largo', 'Estreito'], reason: 'os dois continuam filhos da caixa');
  });

  test('codegen: a caixa e os ramos voltam como TLayoutBox (um LayoutBuilder a correr)', () {
    final form = newFormModel('Form1');
    final box = CompModel(type: 'TLayoutBox', name: 'LayoutBox1', props: {});
    final a = CompModel(type: 'TPanel', name: 'Largo', props: {'VisibleFromWidth': 600});
    final b = CompModel(type: 'TPanel', name: 'Estreito', props: {'VisibleUntilWidth': 600});
    form.children.add(box);
    box.parent = form;
    for (final k in [a, b]) {
      box.children.add(k);
      k.parent = box;
    }
    final code = generateFormBase(form);
    expect(code, contains('layoutBox1 = TLayoutBox()'));
    expect(code, contains('..visibleFromWidth = 600'));
    expect(code, contains('..visibleUntilWidth = 600'));
    expect(code, contains('layoutBox1.add(largo)'));
  });

  testWidgets('a correr, a caixa é um LayoutBuilder', (tester) async {
    await _form(tester, _box()..name = 'Caixa', 300);
    expect(find.descendant(of: find.byType(TFormView), matching: find.byType(LayoutBuilder)), findsWidgets);
  });

  test('hostLevel: a caixa conta como nativa só quando os ramos são nativos', () {
    CompModel caixa(List<String> tipos) {
      final box = CompModel(type: 'TLayoutBox', name: 'B', props: {});
      for (final (i, t) in tipos.indexed) {
        final k = CompModel(type: t, name: 'K$i', props: {});
        box.children.add(k);
        k.parent = box;
      }
      return box;
    }

    expect(hostLevel(caixa(['TPanel', 'TPanel'])), HostLevel.native);
    expect(hostLevel(caixa(['TPanel', 'TWidgetHost'])), isNot(HostLevel.native));
  });

  test('metadados, registo e ajuda', () {
    final m = radMeta['TLayoutBox']!;
    expect(m.container, isTrue);
    expect(m.page, 'Layout');
    expect(createRuntime('TLayoutBox'), isA<TLayoutBox>());
    for (final lang in ['pt', 'en']) {
      expect(propHelp('TPanel', 'VisibleFromWidth', lang: lang), contains('TLayoutBox'));
      expect(propHelp('TPanel', 'VisibleUntilWidth', lang: lang), contains('TLayoutBox'));
    }
  });
}

class _Design implements RadDesignDelegate {
  @override
  Widget wrap(TComponent component, Widget child) => KeyedSubtree(key: ValueKey('c-${component.name}'), child: child);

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
  List<String> problemsOf(TComponent component) => const [];
}
