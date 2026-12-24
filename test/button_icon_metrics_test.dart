// m4-importador-1-1-10: o TButton com ícone (Icon + IconPosition) e FlutterMetrics fica como os .icon
// do Flutter (TextButton.icon e afins), com o iconAlignment start (ipLeft) ou end (ipRight): o mesmo
// tamanho, o ícone e o texto nos mesmos sítios, também com a escrita da direita para a esquerda.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Põe [control] num TFlowPanel e, por baixo, o widget do Flutter [reference] no mesmo tema.
Future<void> _side(WidgetTester tester, TControl control, Widget reference, {bool rtl = false}) async {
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
      home: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 300, child: TFormView(form: f)),
            Builder(
              builder: (context) => Theme(
                data: Theme.of(context)
                    .copyWith(visualDensity: VisualDensity.standard, materialTapTargetSize: MaterialTapTargetSize.padded),
                child: Material(child: Align(alignment: AlignmentDirectional.topStart, child: reference)),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// O retângulo de [finder] (o número [index]) relativo ao botão do Flutter [type] com o mesmo número.
Rect _inButton(WidgetTester tester, Finder finder, Type type, int index) {
  final b = tester.getRect(find.byType(type).at(index));
  return tester.getRect(finder.at(index)).shift(-b.topLeft);
}

void main() {
  for (final (style, type, make) in <(TButtonStyle, Type, Widget Function(IconAlignment))>[
    (
      TButtonStyle.bsText,
      TextButton,
      (a) => TextButton.icon(onPressed: () {}, icon: const Icon(Icons.share), label: const Text('Partilhar'), iconAlignment: a),
    ),
    (
      TButtonStyle.bsFilled,
      FilledButton,
      (a) => FilledButton.icon(onPressed: () {}, icon: const Icon(Icons.share), label: const Text('Partilhar'), iconAlignment: a),
    ),
    (
      TButtonStyle.bsOutlined,
      OutlinedButton,
      (a) => OutlinedButton.icon(onPressed: () {}, icon: const Icon(Icons.share), label: const Text('Partilhar'), iconAlignment: a),
    ),
    (
      TButtonStyle.bsElevated,
      ElevatedButton,
      (a) => ElevatedButton.icon(onPressed: () {}, icon: const Icon(Icons.share), label: const Text('Partilhar'), iconAlignment: a),
    ),
  ]) {
    for (final (pos, align) in [(TIconPosition.ipLeft, IconAlignment.start), (TIconPosition.ipRight, IconAlignment.end)]) {
      for (final rtl in [false, true]) {
        testWidgets('$type.icon, iconAlignment ${align.name}${rtl ? ' (RTL)' : ''}: o TButton fica igual', (
          tester,
        ) async {
          final b = TButton()
            ..caption = 'Partilhar'
            ..icon = Icons.share
            ..iconPosition = pos
            ..style = style
            ..autoSize = true
            ..flutterMetrics = true
            ..setBounds(0, 0, 100, 48);
          await _side(tester, b, make(align), rtl: rtl);
          final ours = tester.getRect(find.byType(type).at(0));
          final theirs = tester.getRect(find.byType(type).at(1));
          expect(ours.size, theirs.size, reason: 'o tamanho do botão');
          expect(_inButton(tester, find.byIcon(Icons.share), type, 0), _inButton(tester, find.byIcon(Icons.share), type, 1),
              reason: 'o sítio do ícone');
          expect(_inButton(tester, find.text('Partilhar'), type, 0), _inButton(tester, find.text('Partilhar'), type, 1),
              reason: 'o sítio do texto');
        });
      }
    }
  }
}
