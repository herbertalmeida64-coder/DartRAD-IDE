// m5-ide-1-3-6. O fundo do cabeçalho deve seguir a barra nativa ao rolar.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart' show jsonToRuntime;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _open(WidgetTester tester, TScrollHeader header) async {
  final form = TForm()..titleBar = false;
  final box = form.add(TScrollBox()
    ..align = TAlign.alClient
    ..gap = 0
    ..padding = 0);
  box.add(header);
  box.add(TPanel()..height = 1600);
  await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
  await tester.pumpAndSettle();
}

void main() {
  for (final (name, mode, shift) in [
    ('cmParallax', CollapseMode.parallax, 18),
    ('cmPin', CollapseMode.pin, 72),
    ('cmNone', CollapseMode.none, 0),
  ]) {
    testWidgets('fundo com título fixo, $name', (tester) async {
      final header = TScrollHeader()
        ..caption = 'Viagens'
        ..pinned = true
        ..expandedHeight = 200
        ..setProperty('flexibleColor', Colors.blue);
      final prop = metaOf('TScrollHeader').prop('CollapseMode');
      expect(prop, isNotNull);
      header.setProperty('collapseMode', jsonToRuntime(prop!, name));
      await _open(tester, header);
      final bar = tester.widget<SliverAppBar>(find.byType(SliverAppBar));
      expect((bar.title as Text).data, 'Viagens');
      final space = bar.flexibleSpace as FlexibleSpaceBar;
      expect(space.title, isNull);
      expect(space.collapseMode, mode);
      final background = space.background as DecoratedBox;
      expect((background.decoration as BoxDecoration).color, Colors.blue);
      final target = find.byWidget(background);
      final start = tester.getRect(target);
      expect(start.height, 200);
      final scroll = Scrollable.of(tester.element(target)).position;
      scroll.jumpTo(72);
      await tester.pumpAndSettle();
      expect(tester.getRect(target).top, closeTo(start.top - shift, 0.1));
      expect(tester.getSize(target).height, 200);
      scroll.jumpTo(144);
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(AppBar)).height, closeTo(56, 0.1));
    });
  }

  testWidgets('imagem com gradiente e título flexível, também fora da lista', (tester) async {
    final header = TScrollHeader()
      ..caption = 'Praia'
      ..expandedHeight = 180
      ..flexibleTitle = true
      ..backgroundPicture = 'assets/images/praia.png'
      ..setProperty('flexibleColor', Colors.blue)
      ..setProperty('flexibleColor2', Colors.white);
    await _open(tester, header);
    for (final preview in [false, true]) {
      if (preview) {
        await tester.pumpWidget(MaterialApp(home: Material(child: Builder(builder: header.build))));
        await tester.pumpAndSettle();
      }
      final space = tester.widget<FlexibleSpaceBar>(find.byType(FlexibleSpaceBar));
      expect((space.title as Text).data, 'Praia');
      expect(space.collapseMode, CollapseMode.parallax);
      final decoration = (space.background as DecoratedBox).decoration as BoxDecoration;
      expect((decoration.image!.image as AssetImage).assetName, 'assets/images/praia.png');
      expect(decoration.image!.fit, BoxFit.cover);
      expect(decoration.gradient!.colors, [Colors.blue, Colors.white]);
      expect(tester.takeException(), isNull);
    }
  });

  test('sem fundo conserva o formulário e o código, com fundo gera as opções e a Ajuda', () {
    final form = newFormModel('Form1');
    final header = CompModel(type: 'TScrollHeader', name: 'Header1')..parent = form;
    form.children.add(header);
    final old = encodeForm(form);
    final before = generateFormBase(form);
    expect(encodeForm(decodeForm(old)), old);
    header.props.addAll({
      'FlexibleColor': 'clDefault',
      'FlexibleColor2': 'clDefault',
      'BackgroundPicture': '',
      'CollapseMode': 'cmParallax',
    });
    expect(generateFormBase(form), before);
    header.props.addAll({
      'FlexibleColor': 'clPrimary',
      'FlexibleColor2': 'clSurface',
      'BackgroundPicture': 'assets/images/praia.png',
      'CollapseMode': 'cmPin',
    });
    final code = generateFormBase(decodeForm(encodeForm(form)));
    expect(code, contains('..collapseMode = TCollapseMode.cmPin'));
    expect(code, contains('..flexibleColor = clPrimary'));
    expect(code, contains('..flexibleColor2 = clSurface'));
    expect(code, contains("..backgroundPicture = 'assets/images/praia.png'"));
    for (final lang in ['pt', 'en']) {
      final page = referenceMarkdown('TScrollHeader', lang: lang);
      for (final key in header.props.keys) {
        expect(page, contains(key));
      }
    }
  });
}
