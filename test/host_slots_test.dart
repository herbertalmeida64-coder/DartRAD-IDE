// O host estruturado (1-1-18, fatia 1): o TWidgetHost guarda o construtor de fora no WidgetCode, e
// cada argumento Widget é um ramo (Slots no host; Slot em cada filho). As medidas comparam-se com o
// widget do Flutter feito à mão; o codegen declara cada ramo, não reformata o WidgetCode e nunca
// gera código que cala um filho.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _w = 400.0;

/// Uma caixa de tamanho fixo que se encontra pelo nome.
TPanel _caixa(String nome, {String slot = '', double w = 40, double h = 40}) => TPanel()
  ..name = nome
  ..semanticLabel = nome
  ..bevelOuter = TBevelCut.bvNone
  ..slot = slot
  ..width = w
  ..height = h;

Finder _da(String nome) => find.byWidgetPredicate((w) => w is Semantics && w.properties.label == nome);

Future<void> _janela(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(_w, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: radTheme(), home: home));
  await tester.pumpAndSettle();
}

/// O host numa página (um TScrollBox que enche o formulário, onde o host tem a altura do widget),
/// com o builder que o codegen escreve.
Future<void> _host(WidgetTester tester, TWidgetHost h, Widget Function(BuildContext context) builder) async {
  final f = TForm()
    ..titleBar = false
    ..width = _w
    ..height = 600;
  f.add(TScrollBox()
    ..align = TAlign.alClient
    ..padding = 0
    ..gap = 0
    ..add(h..autoSize = true));
  h.builder = builder;
  await _janela(tester, TFormView(form: f));
}

Widget _ref(String key, {double w = 40, double h = 40}) => SizedBox(key: ValueKey(key), width: w, height: h);

void main() {
  group('runtime: os ramos medem como no Flutter', () {
    testWidgets('ListTile com leading, title e trailing', (tester) async {
      await _janela(
        tester,
        Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: ListTile(leading: _ref('L'), title: _ref('T', w: 100, h: 20), trailing: _ref('R')),
          ),
        ),
      );
      final ref = {for (final k in ['L', 'T', 'R']) k: tester.getRect(find.byKey(ValueKey(k)))};
      final h = TWidgetHost()
        ..add(_caixa('L', slot: 'leading'))
        ..add(_caixa('T', slot: 'title', w: 100, h: 20))
        ..add(_caixa('R', slot: 'trailing'));
      await _host(
        tester,
        h,
        (context) => ListTile(
          leading: h.buildSlot(context, 'leading'),
          title: h.buildSlot(context, 'title'),
          trailing: h.buildSlot(context, 'trailing'),
        ),
      );
      for (final k in ['L', 'T', 'R']) {
        expect(tester.getRect(_da(k)), ref[k], reason: k);
      }
    });

    testWidgets('um ramo nulo (argumento opcional ausente) fica como sem ele no Flutter', (tester) async {
      await _janela(tester, Scaffold(body: Align(alignment: Alignment.topCenter, child: ListTile(title: _ref('T', w: 100, h: 20)))));
      final ref = tester.getRect(find.byKey(const ValueKey('T')));
      final h = TWidgetHost()..add(_caixa('T', slot: 'title', w: 100, h: 20));
      await _host(
        tester,
        h,
        (context) => ListTile(leading: h.buildSlot(context, 'leading'), title: h.buildSlot(context, 'title')),
      );
      expect(h.buildSlot(tester.element(find.byType(ListTile)), 'leading'), isNull);
      expect(tester.getRect(_da('T')), ref);
    });

    testWidgets('a lista de ramos preserva a ordem (as ações da AppBar)', (tester) async {
      await _janela(
        tester,
        Scaffold(appBar: AppBar(title: _ref('T', w: 100, h: 20), actions: [_ref('A'), _ref('B'), _ref('C')])),
      );
      final ref = {for (final k in ['T', 'A', 'B', 'C']) k: tester.getRect(find.byKey(ValueKey(k)))};
      final h = TWidgetHost()
        ..add(_caixa('A', slot: 'actions[]'))
        ..add(_caixa('T', slot: 'title', w: 100, h: 20))
        ..add(_caixa('B', slot: 'actions[]'))
        ..add(_caixa('C', slot: 'actions[]'));
      final f = TForm()
        ..titleBar = false
        ..width = _w
        ..height = 600;
      f.add(h
        ..align = TAlign.alClient
        ..autoSize = false);
      h.builder = (context) => Scaffold(
        appBar: AppBar(title: h.buildSlot(context, 'title'), actions: h.buildSlotList(context, 'actions')),
      );
      await _janela(tester, TFormView(form: f));
      for (final k in ['T', 'A', 'B', 'C']) {
        expect(tester.getRect(_da(k)), ref[k], reason: k);
      }
    });

    testWidgets('vários filhos no mesmo ramo vão em coluna, pela ordem', (tester) async {
      final h = TWidgetHost()
        ..add(_caixa('Um', slot: 'child', w: 50, h: 20))
        ..add(_caixa('Dois', slot: 'child', w: 50, h: 30));
      await _host(tester, h, (context) => Card(child: h.buildSlot(context, 'child')));
      expect(tester.getTopLeft(_da('Dois')).dy, tester.getBottomLeft(_da('Um')).dy);
    });

    testWidgets('child e children ficam só com os filhos sem ramo', (tester) async {
      final h = TWidgetHost()
        ..add(_caixa('Solto'))
        ..add(_caixa('NoRamo', slot: 'title'));
      late List<Widget> kids;
      await _host(tester, h, (context) {
        kids = h.buildChildren(context);
        return Column(children: [h.buildChild(context), h.buildSlot(context, 'title')!]);
      });
      expect(kids, hasLength(1));
      expect(_da('Solto'), findsOneWidget);
      expect(_da('NoRamo'), findsOneWidget, reason: 'só no ramo, não repetido no child');
    });
  });

  group('codegen', () {
    CompModel host(String code, List<String> slots, List<(String, String)> kids) {
      final h = CompModel(type: 'TWidgetHost', name: 'Host1', props: {'WidgetCode': code, 'Slots': slots});
      for (final (name, slot) in kids) {
        final k = CompModel(type: 'TPanel', name: name, props: {if (slot.isNotEmpty) 'Slot': slot});
        h.children.add(k);
        k.parent = h;
      }
      return h;
    }

    String gen(CompModel h) {
      final form = newFormModel('Form1');
      form.children.add(h);
      h.parent = form;
      return generateFormBase(form);
    }

    test('declara cada ramo pela ordem dos Slots e copia o WidgetCode tal como está', () {
      // O leading está nos Slots e no código mas não tem filhos: é um ramo nulo.
      const code = 'AppBar(title:title ,\n   leading: leading,  actions: actions,   elevation: 2)';
      final h = host(code, ['title', 'leading', 'actions[]'], [('A', 'actions[]'), ('T', 'title'), ('B', 'actions[]')]);
      final out = gen(h);
      expect(
        out,
        contains(
          '    host1.builder = (context) {\n'
          "      final title = host1.buildSlot(context, 'title');\n"
          "      final leading = host1.buildSlot(context, 'leading');\n"
          "      final actions = host1.buildSlotList(context, 'actions');\n"
          '      return $code;\n'
          '    };\n',
        ),
      );
      expect(hostSlotProblems(h), isEmpty, reason: 'o leading sem filhos é um ramo nulo, não um erro');
      expect(out, isNot(contains('ERRO DO DARTRAD')));
      expect(out, contains("..slot = 'actions[]'"));
    });

    test('um ramo sem uso no código é erro: o código gerado não compila e diz porquê', () {
      final h = host('ListTile(title: title)', ['title', 'trailing'], [('T', 'title'), ('R', 'trailing')]);
      expect(hostSlotProblems(h), [contains('trailing')]);
      expect(gen(h), contains("const <Never>['ERRO DO DARTRAD:"));
    });

    test('um filho num ramo que o host não tem é erro', () {
      final h = host('ListTile(title: title)', ['title'], [('T', 'title'), ('X', 'subtitle')]);
      expect(hostSlotProblems(h), [contains('subtitle')]);
      expect(gen(h), contains('ERRO DO DARTRAD'));
    });

    test('um nome de ramo que não é um identificador é erro', () {
      final h = host('ListTile(title: title)', ['title', 'sub title'], [('T', 'title')]);
      expect(hostSlotProblems(h), [contains('sub title')]);
    });

    test('um host de hoje (sem Slots) gera o mesmo código de antes', () {
      final h = host('Card(child: child)', [], [('A', '')]);
      expect(hostSlotProblems(h), isEmpty);
      expect(
        gen(h),
        contains(
          '    host1.builder = (context) {\n'
          '      final child = host1.buildChild(context);\n'
          '      return Card(child: child);\n'
          '    };\n',
        ),
      );
    });
  });

  group('hostLevel: nativo, host estruturado, host opaco', () {
    test('cada componente e a contagem de um formulário', () {
      final form = newFormModel('Form1');
      void add(CompModel parent, CompModel k) {
        parent.children.add(k);
        k.parent = parent;
      }

      final opaco = CompModel(type: 'TWidgetHost', name: 'Opaco', props: {'WidgetCode': 'FlutterLogo()'});
      final estr = CompModel(type: 'TWidgetHost', name: 'Estr', props: {'WidgetCode': 'Card(child: child)'});
      final dentro = CompModel(type: 'TLabel', name: 'Dentro', props: {});
      final fora = CompModel(type: 'TButton', name: 'Fora', props: {});
      add(form, opaco);
      add(form, estr);
      add(estr, dentro);
      add(form, fora);
      expect(hostLevel(fora), HostLevel.native);
      expect(hostLevel(dentro), HostLevel.native, reason: 'os convertidos dentro de um host contam como nativos');
      expect(hostLevel(estr), HostLevel.structured);
      expect(hostLevel(opaco), HostLevel.opaque);
      final n = hostLevels(form);
      expect((n.native, n.structured, n.opaque), (2, 1, 1));
    });
  });

  test('metadados e ajuda', () {
    expect(radMeta['TButton']!.prop('Slot')?.def, '');
    final s = radMeta['TWidgetHost']!.prop('Slots');
    expect(s?.def, <String>[]);
    expect(s?.designOnly, isTrue);
    for (final lang in ['pt', 'en']) {
      expect(propHelp('TButton', 'Slot', lang: lang), isNotEmpty);
      expect(propHelp('TWidgetHost', 'Slots', lang: lang), isNotEmpty);
    }
  });
}
