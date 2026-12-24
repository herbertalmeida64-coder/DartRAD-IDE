// m4-importador-1-3-24. O rodapé deve medir e distribuir os controlos como
// o Scaffold, incluindo a passagem do grupo inteiro de uma linha a uma coluna.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/registry_ui.dart' show jsonToRuntime, runtimeEnums;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void _set(TFlowPanel panel, String key, Object value) {
  final prop = metaOf('TFlowPanel').prop(key)!;
  panel.setProperty(prop.dart, jsonToRuntime(prop, value));
}

TForm _page() => TForm()
  ..titleBar = false
  ..autoScroll = false;

TFlowPanel _group(TFlowDirection direction) => TFlowPanel()
  ..direction = direction
  ..contentWidth = true
  ..alignItems = TFlowAlign.faCenter
  ..padding = 0
  ..gap = 0;

TLabel _label(String text) => TLabel()
  ..autoSize = true
  ..parentFont = true
  ..caption = text;

TButton _action(String text, VoidCallback press, {TButtonStyle style = TButtonStyle.bsFilled}) => TButton()
  ..caption = text
  ..style = style
  ..autoSize = true
  ..flutterMetrics = true
  ..onClick = (_) => press();

Future<void> _show(WidgetTester tester, Widget page, {TextDirection direction = TextDirection.ltr}) async {
  await tester.pumpWidget(MaterialApp(
    home: Directionality(
      textDirection: direction,
      child: MediaQuery(
        data: MediaQueryData(size: tester.view.physicalSize, padding: const EdgeInsets.only(bottom: 20)),
        child: page,
      ),
    ),
  ));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void _size(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

Scaffold _scaffold(WidgetTester tester) => tester.widget<Scaffold>(find.byType(Scaffold));

Map<String, Rect> _positions(WidgetTester tester, List<String> texts) => {
  for (final text in texts) text: tester.getRect(find.text(text)),
};

void main() {
  test('o inspetor, o formulário gravado, o código e a Ajuda conservam os modos do painel', () {
    final meta = metaOf('TFlowPanel');
    final root = newFormModel('Form1');
    final panel = CompModel(type: 'TFlowPanel', name: 'Panel1')..parent = root;
    root.children.add(panel);
    final old = encodeForm(root);
    expect(encodeForm(decodeForm(old)), old);
    final before = generateFormBase(root);
    expect(before, isNot(contains('..footer =')));
    expect(before, isNot(contains('..overflowBar =')));
    expect(meta.prop('Footer')?.def, 'ffNone');
    expect(meta.prop('Footer')?.enumType, 'TFlowFooter');
    expect(meta.prop('OverflowBar')?.type, PType.boolean);
    expect(meta.prop('OverflowBar')?.def, false);
    expect(radEnumNames['TFlowFooter'], ['ffNone', 'ffEnd', 'ffCenter']);
    expect(runtimeEnums['TFlowFooter']!.map((e) => e.name), radEnumNames['TFlowFooter']);
    panel.props.addAll({'Footer': 'ffNone', 'OverflowBar': false});
    expect(generateFormBase(root), before);
    for (final value in ['ffEnd', 'ffCenter']) {
      panel.props['Footer'] = value;
      final code = generateFormBase(decodeForm(encodeForm(root)));
      expect(code, contains('..footer = TFlowFooter.$value'));
    }
    panel.props.addAll({'Footer': 'ffNone', 'OverflowBar': true});
    expect(generateFormBase(decodeForm(encodeForm(root))), contains('..overflowBar = true'));
    for (final lang in ['pt', 'en']) {
      expect(propHelp('TFlowPanel', 'Footer', lang: lang), contains('persistentFooterButtons'));
      expect(propHelp('TFlowPanel', 'OverflowBar', lang: lang), contains('OverflowBar'));
      expect(referenceMarkdown('TFlowPanel', lang: lang), contains('TFlowFooter'));
    }
  });

  for (final size in [const Size(400, 1000), const Size(1280, 900)]) {
    testWidgets('dois contadores e duas ações, com o espaço de 10 e a margem segura, em $size', (tester) async {
      _size(tester, size);
      const texts = ['Colunas: 50', 'Fixar', 'Linhas: 20', 'Libertar'];
      await _show(tester, Scaffold(
        persistentFooterAlignment: AlignmentDirectional.center,
        persistentFooterButtons: [
          Text(texts[0]),
          FilledButton(onPressed: () {}, child: Text(texts[1])),
          const SizedBox.square(dimension: 10),
          Text(texts[2]),
          FilledButton(onPressed: () {}, child: Text(texts[3])),
        ],
        body: const SizedBox.expand(key: ValueKey('corpo')),
      ));
      final expected = _positions(tester, texts);
      final body = tester.getRect(find.byWidget(_scaffold(tester).body!));
      final form = _page();
      final footer = form.add(TFlowPanel());
      _set(footer, 'Footer', 'ffCenter');
      final columns = footer.add(_label(texts[0]));
      footer.add(_action(texts[1], () => columns.caption = 'Colunas: 1'));
      footer.add(TFlowPanel()
        ..autoSize = false
        ..padding = 0
        ..setBounds(0, 0, 10, 10));
      final rows = footer.add(_label(texts[2]));
      footer.add(_action(texts[3], () => rows.caption = 'Linhas: 1'));
      await _show(tester, TFormView(form: form));
      expect(_scaffold(tester).persistentFooterButtons, hasLength(5));
      expect(_scaffold(tester).persistentFooterAlignment, AlignmentDirectional.center);
      expect(_positions(tester, texts), expected);
      expect(tester.getRect(find.byType(RadLayout)), body);
      expect(find.descendant(of: find.byType(RadLayout), matching: find.byType(FilledButton)), findsNothing);
      await tester.tap(find.text(texts[1]));
      await tester.pumpAndSettle();
      await tester.tap(find.text(texts[3]));
      await tester.pumpAndSettle();
      expect(find.text('Colunas: 1'), findsOneWidget);
      expect(find.text('Linhas: 1'), findsOneWidget);
    });

    testWidgets('OverflowBar mantém o seletor e as três ações na ordem do Flutter em $size', (tester) async {
      _size(tester, size);
      const actions = ['Início', 'Fim', 'Mais'];
      const texts = ['Seleção', 'Uma', 'Várias', ...actions];
      await _show(tester, Scaffold(
        persistentFooterButtons: [
          OverflowBar(alignment: MainAxisAlignment.spaceEvenly, children: [
            Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Seleção'),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('Uma')),
                  ButtonSegment(value: 1, label: Text('Várias')),
                ],
                selected: const {0},
                onSelectionChanged: (_) {},
              ),
            ]),
            Row(mainAxisSize: MainAxisSize.min, children: [
              for (final action in actions) TextButton(onPressed: () {}, child: Text(action)),
            ]),
          ]),
        ],
      ));
      final expected = _positions(tester, texts);
      final form = _page();
      final footer = form.add(TFlowPanel());
      _set(footer, 'Footer', 'ffEnd');
      final bar = footer.add(_group(TFlowDirection.fdRow)..justify = TFlowJustify.fjSpaceEvenly);
      _set(bar, 'OverflowBar', true);
      final column = bar.add(_group(TFlowDirection.fdColumn));
      column.add(_label('Seleção'));
      final calls = <String>[];
      final selector = column.add(TSegmentedButton()
        ..flutterMetrics = true
        ..items.assign(['Uma', 'Várias'])
        ..onChange = (_) => calls.add('seleção'));
      final row = bar.add(_group(TFlowDirection.fdRow));
      for (final action in actions) {
        row.add(_action(action, () => calls.add(action), style: TButtonStyle.bsText));
      }
      await _show(tester, TFormView(form: form));
      expect(_scaffold(tester).persistentFooterButtons, hasLength(1));
      expect(find.byType(OverflowBar), findsNWidgets(2));
      expect(_positions(tester, texts), expected);
      await tester.tap(find.text('Várias'));
      await tester.pumpAndSettle();
      expect(selector.itemIndex, 1);
      for (final action in actions) {
        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
      }
      expect(calls, ['seleção', ...actions]);
    });
  }

  testWidgets('o fim acompanha a direção e a visibilidade não deixa lugares vazios', (tester) async {
    _size(tester, const Size(400, 700));
    final form = _page();
    final panel = form.add(TFlowPanel());
    _set(panel, 'Footer', 'ffEnd');
    final first = panel.add(_label('Uma'));
    final last = panel.add(_label('Duas'));
    await _show(tester, TFormView(form: form), direction: TextDirection.rtl);
    expect(_scaffold(tester).persistentFooterAlignment, AlignmentDirectional.centerEnd);
    expect(tester.getTopLeft(find.text('Duas')).dx, 8);
    last.visible = false;
    await tester.pumpAndSettle();
    expect(_scaffold(tester).persistentFooterButtons, hasLength(1));
    expect(tester.getTopLeft(find.text('Uma')).dx, 8);
    first.visible = false;
    await tester.pumpAndSettle();
    expect(_scaffold(tester).persistentFooterButtons, isNull);
    last.visible = true;
    await tester.pumpAndSettle();
    expect(find.text('Duas'), findsOneWidget);
    panel.visible = false;
    await tester.pumpAndSettle();
    expect(_scaffold(tester).persistentFooterButtons, isNull);
    expect(find.text('Duas'), findsNothing);
  });

  testWidgets('mudar Footer, juntar e retirar ações e mudar para Cupertino', (tester) async {
    final form = _page();
    final panel = form.add(TFlowPanel()..align = TAlign.alClient);
    panel.add(_label('Texto'));
    await _show(tester, TFormView(form: form));
    _set(panel, 'Footer', 'ffCenter');
    await tester.pumpAndSettle();
    expect(_scaffold(tester).persistentFooterButtons, hasLength(1));
    final second = panel.add(_label('Extra'));
    await tester.pumpAndSettle();
    expect(_scaffold(tester).persistentFooterButtons, hasLength(2));
    second.visible = false;
    await tester.pumpAndSettle();
    expect(_scaffold(tester).persistentFooterButtons, hasLength(1));
    panel.remove(second);
    form.pageStyle = TPageStyle.psCupertino;
    await tester.pumpAndSettle();
    expect(_scaffold(tester).persistentFooterButtons, isNull);
    expect(find.descendant(of: find.byType(RadLayout), matching: find.text('Texto')), findsOneWidget);
  });

  testWidgets('um painel normal e um painel aninhado continuam no corpo', (tester) async {
    final form = _page();
    final panel = form.add(TFlowPanel()..align = TAlign.alClient);
    final nested = panel.add(TFlowPanel());
    _set(nested, 'Footer', 'ffEnd');
    nested.add(_label('Corpo'));
    await _show(tester, TFormView(form: form));
    expect(_scaffold(tester).persistentFooterButtons, isNull);
    expect(find.descendant(of: find.byType(RadLayout), matching: find.text('Corpo')), findsOneWidget);
  });
}
