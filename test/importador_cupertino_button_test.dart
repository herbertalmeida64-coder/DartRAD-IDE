// O CupertinoButton (fase 2, ORDEM do Líder de 10/12; pesos-hosts-555b74a.md: 12 hosts no banco interno,
// 17 nas apps de fora): o botão com um Text de filho passa a TButton com o estilo do iOS (bsCupertino; o
// .filled, bsCupertinoFilled), que o runtime desenha com o CupertinoButton do Flutter. O que o TButton
// não mostra (padding, minimumSize, um filho que não é um Text, um ícone do Cupertino) fica no host.
// Com um teste visual (o CupertinoButton original e o TButton, píxel a píxel) e um controlo negativo.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

String _screen(String body) => """
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [$body]);
  }
}
""";

ImportedScreen _import(String body) => importFlutterSource(_screen(body)).screens.single;

/// A fração de píxeis com um canal RGBA a mais de [threshold]/255 de diferença.
double _fractionDifferent(Uint8List a, Uint8List b, {int threshold = 8}) {
  if (a.length != b.length || a.isEmpty) throw ArgumentError('Dimensões incompatíveis.');
  var n = 0;
  for (var i = 0; i < a.length; i += 4) {
    for (var c = 0; c < 4; c++) {
      if ((a[i + c] - b[i + c]).abs() > threshold) {
        n++;
        break;
      }
    }
  }
  return n / (a.length ~/ 4);
}

final _shot = GlobalKey();

/// Os píxeis de [rect] no ecrã inteiro (o RepaintBoundary à volta da app).
Future<Uint8List> _pixels(WidgetTester tester, Rect rect) async {
  final boundary = _shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      return (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    } finally {
      image.dispose();
    }
  });
  final width = boundary.size.width.round();
  final out = BytesBuilder();
  for (var y = rect.top.round(); y < rect.bottom.round(); y++) {
    final start = (y * width + rect.left.round()) * 4;
    out.add(bytes!.buffer.asUint8List(bytes.offsetInBytes + start, rect.width.round() * 4));
  }
  return out.toBytes();
}

const _white = Color(0xFFFFFFFF);

/// O CupertinoButton [button] encostado em cima à esquerda, num fundo branco, no tema do DartRAD.
Future<Rect> _original(WidgetTester tester, Widget button) async {
  await tester.pumpWidget(
    RepaintBoundary(
      key: _shot,
      child: MaterialApp(
        theme: radTheme(),
        home: Material(color: _white, child: Align(alignment: Alignment.topLeft, child: button)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return tester.getRect(find.byType(CupertinoButton));
}

/// O TButton [button] num TFlowPanel encostado em cima à esquerda, num formulário branco.
Future<void> _converted(WidgetTester tester, TButton button) async {
  final f = TForm()
    ..titleBar = false
    ..color = _white
    ..width = 800
    ..height = 600;
  f.add(
    TFlowPanel()
      ..alignItems = TFlowAlign.faStart
      ..padding = 0
      ..gap = 0
      ..setBounds(0, 0, 800, 600),
  ).add(button);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _shot,
      child: MaterialApp(theme: radTheme(), home: TFormView(form: f)),
    ),
  );
  await tester.pumpAndSettle();
}

void _view(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

TButton _button(TButtonStyle style, String caption) => TButton()
  ..style = style
  ..flutterMetrics = true
  ..autoSize = true
  ..caption = caption;

void main() {
  test('o CupertinoButton com um Text passa a TButton bsCupertino; o .filled a bsCupertinoFilled', () {
    final s = _import(
      "CupertinoButton(child: const Text('Enabled'), onPressed: () {}), "
      "const CupertinoButton(onPressed: null, child: Text('Disabled')), "
      "CupertinoButton.filled(child: const Text('Show Sheet'), onPressed: () {})",
    );
    final buttons = s.form.descendants.where((c) => c.type == 'TButton').toList();
    expect(buttons.map((c) => c.props['Caption']), ['Enabled', 'Disabled', 'Show Sheet']);
    expect(buttons.map((c) => c.props['Style']), ['bsCupertino', 'bsCupertino', 'bsCupertinoFilled']);
    expect(buttons.map((c) => c.props['FlutterMetrics']), everyElement(isTrue));
    expect(buttons.map((c) => c.props['AutoSize']), everyElement(isTrue));
    expect(buttons[0].events['OnClick'], isNotNull);
    expect(buttons[1].props['Enabled'], isFalse);
    expect(buttons[2].events['OnClick'], isNotNull);
    expect(s.form.descendants.where((c) => c.type == 'TWidgetHost'), isEmpty);
  });

  test('o que o TButton não mostra fica no host (padding, minimumSize, ícone do Cupertino, linha, cor)', () {
    final s = _import(
      "CupertinoButton(padding: EdgeInsets.zero, child: const Text('Cancel'), onPressed: () {}), "
      "CupertinoButton(minimumSize: Size.zero, child: const Text('Done'), onPressed: () {}), "
      'CupertinoButton(child: const Icon(CupertinoIcons.plus), onPressed: () {}), '
      "CupertinoButton(child: const Row(children: [Icon(CupertinoIcons.back), Text('Voltar')]), onPressed: () {}), "
      "CupertinoButton(color: CupertinoColors.destructiveRed, child: const Text('Log out'), onPressed: () {}), "
      "CupertinoButton(child: const Text('Estilo', style: TextStyle(fontSize: 30)), onPressed: () {})",
    );
    expect(s.form.descendants.where((c) => c.type == 'TButton' && '${c.props['Style']}'.startsWith('bsCupertino')),
        isEmpty);
    expect(s.form.descendants.where((c) => c.type == 'TWidgetHost'), hasLength(6));
  });

  test('o runtime e o inspetor conhecem os dois estilos do iOS', () {
    expect(TButtonStyle.values.map((v) => v.name), containsAll(['bsCupertino', 'bsCupertinoFilled']));
    expect(radEnumNames['TButtonStyle'], containsAll(['bsCupertino', 'bsCupertinoFilled']));
  });

  testWidgets('visual: o bsCupertino desenha o CupertinoButton, e o .filled nota-se', (tester) async {
    _view(tester);
    final rect = await _original(tester, CupertinoButton(onPressed: () {}, child: const Text('Enabled')));
    final original = await _pixels(tester, rect);
    // (o controlo negativo: o .filled tem fundo, com o mesmo texto)
    final filledRect = await _original(tester, CupertinoButton.filled(onPressed: () {}, child: const Text('Enabled')));
    final filled = await _pixels(tester, filledRect);

    await _converted(tester, _button(TButtonStyle.bsCupertino, 'Enabled'));
    expect(tester.getRect(find.byType(CupertinoButton)), rect, reason: 'o mesmo sítio e o mesmo tamanho');
    final converted = await _pixels(tester, rect);
    expect(_fractionDifferent(original, converted), lessThanOrEqualTo(0.005));

    await _converted(tester, _button(TButtonStyle.bsCupertinoFilled, 'Enabled'));
    expect(tester.getRect(find.byType(CupertinoButton)), filledRect);
    final convertedFilled = await _pixels(tester, filledRect);
    expect(_fractionDifferent(filled, convertedFilled), lessThanOrEqualTo(0.005));

    expect(filledRect.size, rect.size);
    expect(_fractionDifferent(original, filled), greaterThan(0.005));
  });

  testWidgets('visual: desativado (onPressed: null) desenha-se como o do Flutter', (tester) async {
    _view(tester);
    final rect = await _original(tester, const CupertinoButton(onPressed: null, child: Text('Disabled')));
    final original = await _pixels(tester, rect);
    await _converted(tester, _button(TButtonStyle.bsCupertino, 'Disabled')..enabled = false);
    expect(tester.getRect(find.byType(CupertinoButton)), rect);
    expect(_fractionDifferent(original, await _pixels(tester, rect)), lessThanOrEqualTo(0.005));
  });

  testWidgets('o toque do bsCupertino chama o OnClick', (tester) async {
    _view(tester);
    var clicks = 0;
    await _converted(tester, _button(TButtonStyle.bsCupertino, 'Enabled')..onClick = (_) => clicks++);
    await tester.tap(find.byType(CupertinoButton));
    await tester.pumpAndSettle();
    expect(clicks, 1);
  });
}
