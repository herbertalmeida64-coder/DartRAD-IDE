import 'dart:ui' as ui;

import 'package:dartrad_studio/ide/registry_ui.dart' show colorFromJson;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const _shot = ValueKey('amostra');

Future<void> _show(WidgetTester tester, ColorScheme scheme, Widget child) async {
  await tester.pumpWidget(MaterialApp(
    theme: ThemeData(
      colorScheme: scheme,
      // Se o botão não escolher a sua cor, o tema denuncia a omissão.
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: Colors.pink)),
    ),
    home: Material(child: Center(child: RepaintBoundary(
      key: _shot,
      child: ColoredBox(color: const Color(0xFF223344), child: child),
    ))),
  ));
  await tester.pumpAndSettle();
}

Future<List<int>> _pixels(WidgetTester tester) async {
  final surface = tester.renderObject<RenderRepaintBoundary>(find.byKey(_shot));
  final bytes = await tester.runAsync(() async {
    final image = await surface.toImage(pixelRatio: 1);
    try {
      final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } finally {
      image.dispose();
    }
  });
  return bytes!;
}

// Distinguir também os papéis a que fromSeed dá a mesma cor.
ColorScheme _palette(Brightness brightness, Map<String, Color> samples) {
  Color sample(String name) {
    final n = samples.length + 1;
    return samples[name] = Color.fromARGB(255, n * 5, (n * 41) % 256, brightness == Brightness.light ? 210 : 45);
  }

  return ColorScheme.fromSeed(seedColor: Colors.blue, brightness: brightness).copyWith(
    primary: sample('clPrimary'),
    onPrimary: sample('clOnPrimary'),
    primaryContainer: sample('clPrimaryContainer'),
    onPrimaryContainer: sample('clOnPrimaryContainer'),
    secondary: sample('clSecondary'),
    onSecondary: sample('clOnSecondary'),
    secondaryContainer: sample('clSecondaryContainer'),
    onSecondaryContainer: sample('clOnSecondaryContainer'),
    tertiary: sample('clTertiary'),
    onTertiary: sample('clOnTertiary'),
    tertiaryContainer: sample('clTertiaryContainer'),
    onTertiaryContainer: sample('clOnTertiaryContainer'),
    error: sample('clError'),
    onError: sample('clOnError'),
    errorContainer: sample('clErrorContainer'),
    onErrorContainer: sample('clOnErrorContainer'),
    surface: sample('clSurface'),
    onSurface: sample('clOnSurface'),
    onSurfaceVariant: sample('clOnSurfaceVariant'),
    surfaceContainerLowest: sample('clSurfaceContainerLowest'),
    surfaceContainerLow: sample('clSurfaceContainerLow'),
    surfaceContainer: sample('clSurfaceContainer'),
    surfaceContainerHigh: sample('clSurfaceContainerHigh'),
    surfaceContainerHighest: sample('clSurfaceContainerHighest'),
    outline: sample('clOutline'),
    outlineVariant: sample('clOutlineVariant'),
    inverseSurface: sample('clInverseSurface'),
    onInverseSurface: sample('clOnInverseSurface'),
    inversePrimary: sample('clInversePrimary'),
    primaryFixed: sample('clPrimaryFixed'),
    primaryFixedDim: sample('clPrimaryFixedDim'),
    onPrimaryFixed: sample('clOnPrimaryFixed'),
    onPrimaryFixedVariant: sample('clOnPrimaryFixedVariant'),
    secondaryFixed: sample('clSecondaryFixed'),
    secondaryFixedDim: sample('clSecondaryFixedDim'),
    onSecondaryFixed: sample('clOnSecondaryFixed'),
    onSecondaryFixedVariant: sample('clOnSecondaryFixedVariant'),
    tertiaryFixed: sample('clTertiaryFixed'),
    tertiaryFixedDim: sample('clTertiaryFixedDim'),
    onTertiaryFixed: sample('clOnTertiaryFixed'),
    onTertiaryFixedVariant: sample('clOnTertiaryFixedVariant'),
    surfaceDim: sample('clSurfaceDim'),
    surfaceBright: sample('clSurfaceBright'),
    shadow: sample('clShadow'),
    scrim: sample('clScrim'),
    surfaceTint: sample('clSurfaceTint'),
  );
}

Widget _panel(String name) {
  final panel = TPanel()
    ..bevelOuter = TBevelCut.bvNone
    ..color = colorFromJson(name);
  return Builder(builder: panel.build);
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('Os 46 papéis M3, opacos e com alfa, pintam como o Flutter em $brightness', (tester) async {
      final samples = <String, Color>{};
      final scheme = _palette(brightness, samples);
      expect(samples, hasLength(46));
      const size = 12;
      final rows = <Widget>[];
      for (final alpha in [false, true]) {
        for (final reference in [false, true]) {
          rows.add(Row(mainAxisSize: MainAxisSize.min, children: [
            for (final e in samples.entries)
              SizedBox.square(
                dimension: size.toDouble(),
                child: reference
                    ? ColoredBox(color: alpha ? e.value.withAlpha(77) : e.value)
                    : _panel(alpha ? '${e.key}@77' : e.key),
              ),
          ]));
        }
      }
      await _show(tester, scheme, Column(mainAxisSize: MainAxisSize.min, children: rows));
      final pixels = await _pixels(tester);
      List<int> center(int row, int col) {
        final x = col * size + size ~/ 2;
        final y = row * size + size ~/ 2;
        final i = (y * size * samples.length + x) * 4;
        return pixels.sublist(i, i + 4);
      }

      for (final (col, name) in samples.keys.indexed) {
        expect(center(0, col), center(1, col), reason: name);
        expect(center(2, col), center(3, col), reason: '$name@77');
      }
    });

    testWidgets('O ícone pintado usa onSurfaceVariant até se escolher IconColor em $brightness', (tester) async {
      final scheme = ColorScheme.fromSeed(seedColor: Colors.teal, brightness: brightness);
      final button = TIconButton()..icon = Icons.mail;
      await _show(tester, scheme, SizedBox.square(dimension: 120, child: Builder(builder: button.build)));
      Color? ink() {
        final glyph = find.descendant(of: find.byIcon(Icons.mail), matching: find.byType(RichText));
        return tester.renderObject<RenderParagraph>(glyph).text.style?.color;
      }

      expect(ink(), scheme.onSurfaceVariant);
      button.iconColor = clRed;
      await tester.pumpAndSettle();
      expect(ink(), clRed);
    });
  }

  testWidgets('O distintivo passa de 999 a 999+ e ao limpar repõe os píxeis do botão', (tester) async {
    final button = TIconButton()..icon = Icons.mail;
    final scheme = ColorScheme.fromSeed(seedColor: Colors.blue);
    await _show(tester, scheme, SizedBox.square(dimension: 120, child: Builder(builder: button.build)));
    final original = await _pixels(tester);
    for (final (count, label) in [('999', '999'), ('1000', '999+')]) {
      button.setProperty('badge', count);
      await tester.pumpAndSettle();
      expect(find.text(label), findsOneWidget);
      expect(tester.getRect(find.byKey(_shot)).contains(tester.getCenter(find.text(label))), isTrue);
      expect(await _pixels(tester), isNot(orderedEquals(original)));
    }
    button.setProperty('badge', '');
    await tester.pumpAndSettle();
    expect(find.byType(Badge), findsNothing);
    expect(await _pixels(tester), orderedEquals(original));
  });
}
