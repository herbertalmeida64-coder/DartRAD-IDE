// Font.LineHeight: a altura de linha dos estilos do tema. Caso do padroes/secao_icone: um Text com
// o titleMedium (letra 16, peso 500, 24 px de linha) vira um TLabel; com Font.LineHeight = 24 fica
// com a mesma altura e o texto no mesmo sítio. Sem a propriedade fica como era.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TLabel _title({double lineHeight = 0}) => TLabel()
  ..caption = 'Notificações'
  ..fontSize = 16
  ..fontWeight = 500
  ..fontLineHeight = lineHeight
  ..setBounds(0, 0, 300, 20);

/// O TLabel num TFlowPanel e, por baixo, o Text com o titleMedium do tema.
Future<void> _side(WidgetTester tester, TLabel label) async {
  tester.view.physicalSize = const Size(400, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 100;
  f
      .add(
        TFlowPanel()
          ..alignItems = TFlowAlign.faStart
          ..padding = 0
          ..gap = 0
          ..setBounds(0, 0, 400, 100),
      )
      .add(label);
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      home: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 100, child: TFormView(form: f)),
          Builder(
            builder: (context) => Material(child: Text('Notificações', style: Theme.of(context).textTheme.titleMedium)),
          ),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('com Font.LineHeight = 24: a altura (24) e o sítio do texto do titleMedium', (tester) async {
    await _side(tester, _title(lineHeight: 24));
    final texts = find.text('Notificações');
    final theme = Theme.of(tester.element(texts.at(1)));
    expect(theme.textTheme.titleMedium!.fontSize! * theme.textTheme.titleMedium!.height!, 24);
    expect(tester.getSize(texts.at(0)).height, 24);
    expect(tester.getSize(texts.at(0)).height, tester.getSize(texts.at(1)).height);
    // O mesmo espaço por cima da letra (a linha reparte o que sobra por cima e por baixo).
    final ours = tester.widget<Text>(texts.at(0)).style!;
    expect(ours.leadingDistribution, theme.textTheme.titleMedium!.leadingDistribution);
  });

  testWidgets('sem Font.LineHeight fica a altura natural da letra (como era), mais baixa', (tester) async {
    await _side(tester, _title());
    final texts = find.text('Notificações');
    expect(tester.widget<Text>(texts.at(0)).style!.height, isNull);
    expect(tester.getSize(texts.at(0)).height, lessThan(24));
  });

  testWidgets('Font.LetterSpacing = 0,5 com 16/24: a largura e a altura do Text com o bodyLarge (o Login)', (
    tester,
  ) async {
    const words = 'Entrar com a conta da igreja para gerir os avisos';
    tester.view.physicalSize = const Size(400, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    TLabel label(double spacing) => TLabel()
      ..caption = words
      ..fontSize = 16
      ..fontLineHeight = 24
      ..fontLetterSpacing = spacing
      ..wordWrap = true
      ..setBounds(0, 0, 400, 24);
    Future<Size> measure(TLabel l) async {
      final f = TForm()
        ..titleBar = false
        ..width = 400
        ..height = 100;
      f
          .add(
            TFlowPanel()
              ..alignItems = TFlowAlign.faStart
              ..padding = 0
              ..gap = 0
              ..setBounds(0, 0, 400, 100),
          )
          .add(l);
      await tester.pumpWidget(
        MaterialApp(
          theme: radTheme(),
          home: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 100, child: TFormView(form: f)),
              Builder(
                builder: (context) => Material(child: Text(words, style: Theme.of(context).textTheme.bodyLarge)),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      return tester.getSize(find.text(words).at(0));
    }

    final with05 = await measure(label(0.5));
    final theirs = tester.getSize(find.text(words).at(1));
    expect(Theme.of(tester.element(find.text(words).at(1))).textTheme.bodyLarge!.letterSpacing, 0.5);
    expect(with05, theirs);
    await measure(label(0));
    expect(tester.widget<Text>(find.text(words).at(0)).style!.letterSpacing, isNull, reason: 'como era');
  });

  test('Font.LetterSpacing: metadados, ajuda e código gerado (igual sem ela)', () {
    expect(radMeta['TLabel']!.prop('Font.LetterSpacing')!.def, 0);
    expect(propHelp('TLabel', 'Font.LetterSpacing', lang: 'pt'), contains('bodyLarge'));
    expect(propHelp('TLabel', 'Font.LetterSpacing', lang: 'en'), contains('bodyLarge'));
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TLabel', name: 'C1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(generateFormBase(form({'Font.LetterSpacing': 0})), plain);
    expect(generateFormBase(form({'Font.LetterSpacing': 0.5})), contains('..fontLetterSpacing = 0.5'));
  });

  test('metadados (em todos os que têm letra), ajuda e código gerado', () {
    expect(radMeta['TLabel']!.prop('Font.LineHeight')!.def, 0);
    expect(radMeta['TButton']!.prop('Font.LineHeight'), isNotNull);
    expect(propHelp('TLabel', 'Font.LineHeight', lang: 'pt'), contains('titleMedium'));
    expect(propHelp('TLabel', 'Font.LineHeight', lang: 'en'), contains('titleMedium'));
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TLabel', name: 'C1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(plain, isNot(contains('fontLineHeight')));
    expect(generateFormBase(form({'Font.LineHeight': 0})), plain);
    expect(generateFormBase(form({'Font.LineHeight': 24})), contains('..fontLineHeight = 24'));
  });
}
