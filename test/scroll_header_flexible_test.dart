// O título flexível do TScrollHeader comparado com a barra do Flutter.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TScrollHeader _header() => TScrollHeader()
  ..caption = 'Viagens'
  ..pinned = true
  ..expandedHeight = 200;

Future<void> _show(WidgetTester tester, TScrollHeader header) async {
  final f = TForm()..titleBar = false;
  final box = f.add(TScrollBox()
    ..align = TAlign.alClient
    ..gap = 0
    ..padding = 0);
  box.add(header);
  box.add(TPanel()..height = 1600);
  await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

// A transformação do FlexibleSpaceBar muda o tamanho pintado sem alterar o do RenderBox.
Future<List<Rect>> _positions(WidgetTester tester) async {
  final title = find.text('Viagens');
  final position = Scrollable.of(tester.element(title)).position;
  final rects = <Rect>[];
  for (final offset in [0.0, 72.0, 144.0]) {
    position.jumpTo(offset);
    await tester.pumpAndSettle();
    final box = tester.renderObject<RenderBox>(title);
    rects.add(Rect.fromPoints(box.localToGlobal(Offset.zero), box.localToGlobal(box.size.bottomRight(Offset.zero))));
  }
  return rects;
}

void main() {
  test('o formulário antigo conserva os bytes e a omissão não altera o código', () {
    const old = '''
{
  "format": "dartrad-form/1",
  "form": {
    "type": "TForm",
    "name": "Form1",
    "children": [
      {
        "type": "TScrollHeader",
        "name": "Header1",
        "props": {
          "Caption": "Viagens",
          "ExpandedHeight": 200
        }
      }
    ]
  }
}''';
    final form = decodeForm(old);
    expect(encodeForm(form), old);
    final original = generateFormBase(form);
    expect(original, isNot(contains('..flexibleTitle')));
    form.children.single.props['FlexibleTitle'] = false;
    expect(generateFormBase(form), original);
  });

  test('o inspetor, o .rform e a Ajuda conservam a opção e a tradução do Caption', () {
    final prop = metaOf('TScrollHeader').prop('FlexibleTitle');
    expect(prop?.type, PType.boolean);
    expect(prop?.def, false);
    final form = newFormModel('Form1');
    form.children.add(CompModel(type: 'TScrollHeader', name: 'Header1', props: {
      'Caption': 'Viagens',
      'Caption@en': 'Trips',
      'FlexibleTitle': true,
    }));
    final saved = decodeForm(encodeForm(form));
    expect(saved.children.single.prop('FlexibleTitle'), isTrue);
    final code = generateFormBase(saved);
    expect(code, contains('..flexibleTitle = true'));
    expect(code, contains("translate('caption', 'en', 'Trips')"));
    for (final lang in ['pt', 'en']) {
      expect(propHelp('TScrollHeader', 'FlexibleTitle', lang: lang), contains('FlexibleSpaceBar'));
      expect(referenceMarkdown('TScrollHeader', lang: lang), contains('FlexibleTitle'));
    }
  });

  testWidgets('a posição e a escala seguem o Flutter ao abrir, a meio e ao recolher', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: CustomScrollView(slivers: [
          SliverAppBar(
            automaticallyImplyLeading: false,
            expandedHeight: 200,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(centerTitle: false, title: Text('Viagens')),
          ),
          SliverToBoxAdapter(child: SizedBox(height: 1600)),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    final expected = await _positions(tester);
    await _show(tester, _header()..setProperty('flexibleTitle', true));
    final actual = await _positions(tester);
    expect(actual.first.top, greaterThan(100));
    expect(actual.first.left, lessThan(40));
    expect(actual.first.height, greaterThan(actual[1].height));
    expect(actual[1].height, greaterThan(actual.last.height));
    for (var i = 0; i < expected.length; i++) {
      expect(actual[i], rectMoreOrLessEquals(expected[i], epsilon: 0.1));
    }
  });

  for (final kind in TScrollHeaderKind.values) {
    testWidgets('$kind mantém a barra original e permite mudar o título em execução', (tester) async {
      final header = _header()..kind = kind;
      var clicks = 0;
      header.add(TIconButton()
        ..icon = Icons.search
        ..onClick = (_) => clicks++);
      await _show(tester, header);
      SliverAppBar bar() => tester.widget<SliverAppBar>(find.byType(SliverAppBar));
      expect((bar().title as Text).data, 'Viagens');
      expect(bar().flexibleSpace, isNull);
      header.setProperty('flexibleTitle', true);
      await tester.pumpAndSettle();
      expect(bar().title, isNull);
      expect(bar().flexibleSpace, isA<FlexibleSpaceBar>());
      expect(find.text('Viagens'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();
      expect(clicks, 1);
      header.caption = 'Destinos';
      await tester.pumpAndSettle();
      expect(find.text('Destinos'), findsOneWidget);
      expect(find.text('Viagens'), findsNothing);
      header.setProperty('flexibleTitle', false);
      await tester.pumpAndSettle();
      expect((bar().title as Text).data, 'Destinos');
      expect(bar().flexibleSpace, isNull);
    });
  }
}
