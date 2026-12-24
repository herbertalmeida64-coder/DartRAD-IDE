// m5-ide-1-3-59. A altura do parágrafo e o passo entre linhas são independentes
// da distância ao controlo anterior que o relatório de fidelidade também mede.
import 'dart:io';

import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final _theme = ThemeData.localize(
  ThemeData(useMaterial3: true, platform: TargetPlatform.android),
  Typography.englishLike2021,
);
final _text = _theme.textTheme;
final _styles = {
  'displayLarge': _text.displayLarge!,
  'displayMedium': _text.displayMedium!,
  'displaySmall': _text.displaySmall!,
  'headlineLarge': _text.headlineLarge!,
  'headlineMedium': _text.headlineMedium!,
  'headlineSmall': _text.headlineSmall!,
  'titleLarge': _text.titleLarge!,
  'titleMedium': _text.titleMedium!,
  'titleSmall': _text.titleSmall!,
  'bodyLarge': _text.bodyLarge!,
  'bodyMedium': _text.bodyMedium!,
  'bodySmall': _text.bodySmall!,
  'labelLarge': _text.labelLarge!,
  'labelMedium': _text.labelMedium!,
  'labelSmall': _text.labelSmall!,
};

// O mesmo SDK do ensaio de fidelidade, sem procurar fontes na rede.
Future<void> _load(String name, List<String> files) async {
  final dir = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  final loader = FontLoader(name);
  for (final file in files) {
    loader.addFont(File('$dir/$file.ttf').readAsBytes().then((b) => ByteData.sublistView(b)));
  }
  await loader.load();
}

List<double> _tops(RenderParagraph paragraph, String text) => [
  for (var i = 0; i < text.length; i++)
    if (i == 0 || text[i - 1] == '\n')
      paragraph.getBoxesForSelection(TextSelection(baseOffset: i, extentOffset: i + 1)).single.top,
];

Future<double> _measure(WidgetTester tester, TextStyle style, int lines, bool inherit, double scale,
    {double? explicitScale}) async {
  final caption = List.filled(lines, 'Ágj').join('\n');
  final label = TLabel()
    ..autoSize = true
    ..wordWrap = true
    ..parentFont = inherit
    ..textScaleFactor = explicitScale
    ..caption = caption;
  if (!inherit) {
    label
      ..fontName = style.fontFamily!
      ..fontSize = style.fontSize!
      ..fontWeight = style.fontWeight!.value
      ..fontLetterSpacing = style.letterSpacing ?? 0
      ..fontLineHeight = double.parse((style.height! * style.fontSize!).toStringAsFixed(2));
  }
  const key = ValueKey('label');
  await tester.pumpWidget(Theme(
    data: _theme,
    child: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(scale)),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: DefaultTextStyle(
          style: inherit ? style : _text.bodyMedium!,
          child: Center(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                width: 350,
                child: Text(caption, style: inherit ? null : style,
                    textScaler: explicitScale == null ? null : TextScaler.linear(explicitScale)),
              ),
              SizedBox(key: key, width: 350, child: Builder(builder: label.build)),
            ]),
          ),
        ),
      ),
    ),
  ));
  final paragraphs = tester.renderObjectList<RenderParagraph>(find.byType(RichText)).toList();
  expect(paragraphs, hasLength(2));
  final original = paragraphs.first;
  final actual = paragraphs.last;
  final reason = '${style.fontFamily} ${style.fontSize} × ${style.height}, $lines linhas, ParentFont=$inherit, escala $scale';
  expect(actual.size.height, original.size.height, reason: reason);
  expect(tester.getSize(find.byKey(key)).height, original.size.height, reason: reason);
  expect(actual.getDryBaseline(actual.constraints, TextBaseline.alphabetic),
      original.getDryBaseline(original.constraints, TextBaseline.alphabetic), reason: reason);
  expect(_tops(actual, caption), _tops(original, caption), reason: reason);
  return original.size.height;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await _load('Roboto', ['roboto-regular', 'roboto-medium']);
    await _load('Roboto Condensed', ['robotocondensed-regular', 'robotocondensed-bold']);
  });

  testWidgets('a escala explícita de 5 explica a passagem de 20 a 100 px', (tester) async {
    final style = _text.bodyMedium!.copyWith(fontFamily: 'Roboto');
    expect(await _measure(tester, style, 1, false, 1), 20);
    expect(await _measure(tester, style, 1, false, 1, explicitScale: 5), 100);
    expect(await _measure(tester, style, 1, true, 1.25, explicitScale: 5), 100);
  });

  testWidgets('copyWith muda o tamanho e conserva o fator de altura do tema', (tester) async {
    for (final style in [_text.bodyMedium!, _text.titleMedium!, _text.labelLarge!]) {
      for (var lines = 1; lines <= 3; lines++) {
        await _measure(tester, style.copyWith(fontFamily: 'Roboto', fontSize: 18), lines, false, 1);
      }
    }
  });

  for (final entry in _styles.entries) {
    testWidgets('TLabel e Text, ${entry.key}, 1 a 3 linhas, letra própria e herdada', (tester) async {
      for (final family in ['Roboto', 'Roboto Condensed', 'Ahem']) {
        final style = entry.value.copyWith(fontFamily: family);
        for (final scale in [1.0, 1.25]) {
          final heights = <double>[];
          for (var lines = 1; lines <= 3; lines++) {
            heights.add(await _measure(tester, style, lines, false, scale));
            await _measure(tester, style, lines, true, scale);
          }
          if (const bool.fromEnvironment('MEDIR_LABEL')) {
            debugPrint('${entry.key} $family $scale $heights');
          }
        }
      }
    });
  }
}
