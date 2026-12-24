// m5-ide-1-4-7. Referências do Flutter com o mesmo tema das barras do formulário.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<double> nativeBar(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(bottomNavigationBar: NavigationBar(destinations: const [
      NavigationDestination(icon: Icon(Icons.home), label: 'Início'),
      NavigationDestination(icon: Icon(Icons.more_horiz), label: 'Mais'),
    ]))));
    return tester.getSize(find.byType(NavigationBar)).height;
  }

  testWidgets('a NavigationBar sem Height acompanha a do Flutter e recebe toques', (tester) async {
    final reference = await nativeBar(tester);
    final form = TForm()..titleBar = false..m3Metrics = true;
    final nav = form.add(TNavigationBar()
      ..align = TAlign.alBottom
      ..wideStyle = false);
    nav.add(TNavItem()..caption = 'Início'..icon = Icons.home);
    nav.add(TNavItem()..caption = 'Mais'..icon = Icons.more_horiz);
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    await tester.pumpAndSettle();
    final bar = find.byType(NavigationBar);
    expect(tester.getSize(bar).height, reference);
    await tester.tap(find.text('Mais'));
    await tester.pumpAndSettle();
    expect(nav.itemIndex, 1);
    nav.height = 72;
    await tester.pumpAndSettle();
    expect(tester.getSize(bar).height, 72);
  });

  testWidgets('a opção usa a altura da AppBar e respeita TitleBarHeight explícito', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(appBar: AppBar())));
    final expected = tester.getSize(find.byType(AppBar)).height;
    final form = TForm()..caption = 'Hoje';
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    await tester.pumpAndSettle();
    double height() => tester.getSize(find.byType(AppBar)).height;
    expect(height(), 44);
    form.m3Metrics = true;
    await tester.pumpWidget(MaterialApp(home: TFormView(form: form)));
    await tester.pumpAndSettle();
    expect(height(), expected);
    final prop = formMeta.prop('TitleBarHeight')!;
    for (final value in [44, 72, null]) {
      FormDoc.applyToMirror(form, prop, value);
      await tester.pumpAndSettle();
      expect(height(), value ?? expected);
    }
  });

  for (final kind in [TLargeTitle.ltMedium, TLargeTitle.ltLarge]) {
    testWidgets('$kind aberto e recolhido com a opção Material', (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      const marker = ValueKey('início');
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: CustomScrollView(controller: scroll, slivers: [
        if (kind == TLargeTitle.ltMedium)
          const SliverAppBar.medium(title: Text('Hoje'))
        else
          const SliverAppBar.large(title: Text('Hoje')),
        const SliverToBoxAdapter(child: SizedBox(key: marker, height: 1200)),
      ]))));
      await tester.pumpAndSettle();
      final expanded = tester.getTopLeft(find.byKey(marker)).dy;
      scroll.jumpTo(200);
      await tester.pumpAndSettle();
      final collapsed = tester.getSize(find.byType(AppBar)).height;
      final form = TForm()
        ..caption = 'Hoje'
        ..largeTitle = kind
        ..m3Metrics = true;
      final box = form.add(TScrollBox()..align = TAlign.alClient..padding = 0..gap = 0);
      box.add(TLabel()..caption = 'Primeiro'..autoSize = false..height = 40);
      box.add(TPanel()..height = 1200);
      await tester.pumpWidget(RadApp(title: 'Exemplo', form: form));
      await tester.pumpAndSettle();
      final first = find.text('Primeiro');
      expect(tester.getTopLeft(first).dy, expanded);
      Scrollable.of(tester.element(first)).position.jumpTo(200);
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(AppBar)).height, collapsed);
    });
  }

  test('a opção é facultativa e conserva uma altura explícita de 44 no código', () {
    final form = newFormModel('Form1');
    final before = generateFormBase(form);
    form.props['TitleBarHeight'] = 44;
    expect(generateFormBase(form), before);
    final code = generateFormBase(decodeForm(encodeForm(form)), m3Metrics: true);
    expect(code, contains('titleBarHeight = 44'));
  });

  testWidgets('a caixa de TNavigationBar conserva as alturas dadas e repõe a natural no inspetor', (tester) async {
    final reference = await nativeBar(tester);
    final form = TForm()..titleBar = false;
    final control = form.add(TNavigationBar()..width = 360);
    expect(control.height, 25);
    form.m3Metrics = true;
    final prop = metaOf('TNavigationBar').prop('Height')!;
    await tester.pumpWidget(MaterialApp(home: Material(child: RadLayout(container: form))));
    final slot = find.byWidgetPredicate((w) => w is LayoutId && w.id == control);
    for (final height in [25, 64, null]) {
      FormDoc.applyToMirror(control, prop, height);
      await tester.pumpAndSettle();
      expect(tester.getSize(slot).height, height ?? reference);
    }
  });

  test('o .rform conserva os bytes e o código distingue Height 25 da omissão', () {
    final form = newFormModel('Form1');
    final child = CompModel(type: 'TNavigationBar', name: 'C1')
      ..parent = form
      ..props.addAll({'Width': 360});
    form.children.add(child);
    for (final height in [25, 64, null]) {
      if (height == null) {
        child.props.remove('Height');
      } else {
        child.props['Height'] = height;
      }
      final bytes = encodeForm(form);
      final model = decodeForm(bytes);
      final code = generateFormBase(model, m3Metrics: true);
      if (height == 25) expect(generateFormBase(model), isNot(contains('..height = 25')));
      expect(encodeForm(model), bytes);
      if (height == null) {
        expect(code, isNot(contains('..height = ')));
      } else {
        expect(code, contains('..height = $height'));
      }
    }
  });
}
