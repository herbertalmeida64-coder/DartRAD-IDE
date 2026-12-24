// FlutterMetrics: o TButton com as medidas dos widgets do Flutter (Material 3), para
// os ecrãs convertidos ficarem do tamanho do original. Desligado (o habitual) fica como era.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Põe [control] num TFlowPanel e, ao lado, o widget do Flutter [reference] no mesmo tema.
Future<void> _side(WidgetTester tester, TControl control, Widget reference) async {
  tester.view.physicalSize = const Size(400, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 300;
  f
      .add(
        TFlowPanel()
          ..alignItems = TFlowAlign.faStart
          ..padding = 0
          ..gap = 0
          ..setBounds(0, 0, 400, 300),
      )
      .add(control);
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      home: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 300, child: TFormView(form: f)),
          // O widget do Flutter com o tema sem densidade nem área de toque dadas (em teste, as de
          // Android: padrão e 48 px), como numa app Flutter sem tema próprio.
          Builder(
            builder: (context) => Theme(
              data: Theme.of(context)
                  .copyWith(visualDensity: VisualDensity.standard, materialTapTargetSize: MaterialTapTargetSize.padded),
              child: Material(
                child: Align(alignment: Alignment.topLeft, child: reference),
              ),
            ),
          ),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Rect _box(WidgetTester tester, Type type, int index) => tester.getRect(find.byType(type).at(index));

void main() {
  testWidgets('TButton sem FlutterMetrics: como era (cantos de 4 px, sem altura mínima)', (tester) async {
    final b = TButton()
      ..caption = 'Partilhar'
      ..style = TButtonStyle.bsText
      ..autoSize = true
      ..setBounds(0, 0, 100, 48);
    await _side(tester, b, TextButton(onPressed: () {}, child: const Text('Partilhar')));
    expect(b.flutterMetrics, isFalse);
    // O nosso é mais estreito e mais baixo do que o do Flutter.
    expect(_box(tester, TextButton, 0).width, lessThan(_box(tester, TextButton, 1).width));
  });

  for (final (style, type, make) in <(TButtonStyle, Type, Widget Function())>[
    (TButtonStyle.bsText, TextButton, () => TextButton(onPressed: () {}, child: const Text('Partilhar'))),
    (TButtonStyle.bsFilled, FilledButton, () => FilledButton(onPressed: () {}, child: const Text('Partilhar'))),
    (TButtonStyle.bsOutlined, OutlinedButton, () => OutlinedButton(onPressed: () {}, child: const Text('Partilhar'))),
  ]) {
    testWidgets('TButton $style com FlutterMetrics e AutoSize: o tamanho do $type do Flutter', (tester) async {
      final b = TButton()
        ..caption = 'Partilhar'
        ..style = style
        ..autoSize = true
        ..flutterMetrics = true
        ..setBounds(0, 0, 100, 48);
      await _side(tester, b, make());
      final ours = _box(tester, type, 0), theirs = _box(tester, type, 1);
      expect(ours.size, theirs.size);
      // A parte desenhada (o Material do botão) tem 40 px; a área de toque, 48.
      Size material(int i) =>
          tester.getSize(find.descendant(of: find.byType(type).at(i), matching: find.byType(Material)).first);
      final m0 = material(0), m1 = material(1);
      expect(m0, m1);
      expect(m0.height, 40);
      expect(ours.height, 48);
    });
  }

  testWidgets('TButton com FlutterMetrics sem AutoSize: a largura do Width, a altura do Flutter ao centro', (
    tester,
  ) async {
    final b = TButton()
      ..caption = 'Entrar'
      ..style = TButtonStyle.bsFilled
      ..autoSize = false
      ..flutterMetrics = true
      ..setBounds(0, 0, 200, 48);
    await _side(tester, b, FilledButton(onPressed: () {}, child: const Text('Entrar')));
    final m = tester.getRect(
      find.descendant(of: find.byType(FilledButton).first, matching: find.byType(Material)).first,
    );
    expect(m.width, 200);
    expect(m.height, 40);
    expect(m.top, 4);
  });

  testWidgets('MinHeight = 48 com Align = alTop: o botão a toda a largura e com 48, como o minimumSize do Flutter', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final f = TForm()
      ..titleBar = false
      ..width = 400
      ..height = 200;
    f.add(
      TButton()
        ..caption = 'Ler a política'
        ..style = TButtonStyle.bsFilled
        ..flutterMetrics = true
        ..minHeight = 48
        ..align = TAlign.alTop
        ..setBounds(0, 0, 160, 48),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: radTheme(),
        home: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 200, child: TFormView(form: f)),
            Theme(
              data: radTheme().copyWith(
                visualDensity: VisualDensity.standard,
                materialTapTargetSize: MaterialTapTargetSize.padded,
              ),
              child: Material(
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  onPressed: () {},
                  child: const Text('Ler a política'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    Rect visible(int i) =>
        tester.getRect(find.descendant(of: find.byType(FilledButton).at(i), matching: find.byType(Material)).first);
    expect(visible(0).size, visible(1).size);
    expect(visible(0).size, const Size(400, 48));
  });

  testWidgets('sem MinHeight, um Height de 48 continua a dar o botão de 40 ao centro (como era)', (tester) async {
    final b = TButton()
      ..caption = 'Entrar'
      ..style = TButtonStyle.bsFilled
      ..autoSize = false
      ..flutterMetrics = true
      ..setBounds(0, 0, 200, 48);
    await _side(tester, b, const SizedBox());
    final m = tester.getRect(find.descendant(of: find.byType(FilledButton), matching: find.byType(Material)).first);
    expect(m.height, 40);
  });

  test('MinHeight: metadados, ajuda e código gerado (igual sem ela)', () {
    expect(radMeta['TButton']!.prop('MinHeight')!.def, 0);
    expect(propHelp('TButton', 'MinHeight', lang: 'pt'), contains('minimumSize'));
    expect(propHelp('TButton', 'MinHeight', lang: 'en'), contains('minimumSize'));
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TButton', name: 'C1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(generateFormBase(form({'MinHeight': 0})), plain);
    expect(generateFormBase(form({'MinHeight': 48})), contains('..minHeight = 48'));
  });

  test('código gerado: sem a propriedade fica igual; com ela, uma linha', () {
    CompModel form(Map<String, Object?> props) {
      final f = newFormModel('Form1');
      final c = CompModel(type: 'TButton', name: 'C1')..props.addAll(props);
      f.children.add(c);
      c.parent = f;
      return f;
    }

    final plain = generateFormBase(form({}));
    expect(generateFormBase(form({'FlutterMetrics': false})), plain);
    final on = generateFormBase(form({'FlutterMetrics': true}));
    expect(on, contains('..flutterMetrics = true'));
  });

  test('metadados e ajuda', () {
    expect(radMeta['TButton']!.prop('FlutterMetrics')!.def, false);
    expect(propHelp('TButton', 'FlutterMetrics', lang: 'pt'), contains('Flutter'));
    expect(propHelp('TButton', 'FlutterMetrics', lang: 'en'), contains('Flutter'));
  });
}
