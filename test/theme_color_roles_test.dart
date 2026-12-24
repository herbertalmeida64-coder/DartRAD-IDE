// Os papéis do Material 3 chegam ao .rform como nomes, sem congelar a cor.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_theme.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/ide/theme_extras.dart';
import 'package:dartrad_studio/ide/theme_roles.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/dialogs.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Color> _newColors(ColorScheme s) => {
      'clPrimaryFixed': s.primaryFixed,
      'clPrimaryFixedDim': s.primaryFixedDim,
      'clOnPrimaryFixed': s.onPrimaryFixed,
      'clOnPrimaryFixedVariant': s.onPrimaryFixedVariant,
      'clSecondaryFixed': s.secondaryFixed,
      'clSecondaryFixedDim': s.secondaryFixedDim,
      'clOnSecondaryFixed': s.onSecondaryFixed,
      'clOnSecondaryFixedVariant': s.onSecondaryFixedVariant,
      'clTertiaryFixed': s.tertiaryFixed,
      'clTertiaryFixedDim': s.tertiaryFixedDim,
      'clOnTertiaryFixed': s.onTertiaryFixed,
      'clOnTertiaryFixedVariant': s.onTertiaryFixedVariant,
      'clOnError': s.onError,
      'clSurfaceDim': s.surfaceDim,
      'clSurfaceBright': s.surfaceBright,
      'clShadow': s.shadow,
      'clScrim': s.scrim,
      'clInverseSurface': s.inverseSurface,
      'clOnInverseSurface': s.onInverseSurface,
      'clInversePrimary': s.inversePrimary,
      'clSurfaceTint': s.surfaceTint,
    };

void main() {
  final prop = metaOf('TIconButton').prop('IconColor')!;
  for (final brightness in Brightness.values) {
    final scheme = ColorScheme.fromSeed(seedColor: Colors.deepOrange, brightness: brightness);
    for (final e in _newColors(scheme).entries) {
      test('${e.key} em $brightness no inspetor, no código e no tema', () {
        expect(radColorValues.containsKey(e.key), isTrue);
        expect(radColorValues[e.key], isNull);
        final color = jsonToRuntime(prop, e.key) as TThemeColor;
        expect(color.resolve(scheme), e.value);
        expect(colorToJson(color), e.key);
        expect(dartLiteral(prop, e.key), e.key);
        expect(kThemeRoles, contains(color.role));
        expect(themeRoleColor(scheme, color.role), e.value);
        final custom = withThemeRoles(scheme, {color.role: '#112233'});
        expect(_newColors(custom)[e.key], const Color(0xFF112233));
      });
    }

    test('alfa sobre o papel em $brightness, incluindo os limites', () {
      for (final a in [0, 77, 255]) {
        final value = 'clSurfaceContainerHighest@$a';
        final color = colorFromJson(value) as TThemeColor;
        expect(color.resolve(scheme), scheme.surfaceContainerHighest.withAlpha(a));
        expect(colorToJson(color), value);
        expect(color, isNot(clSurfaceContainerHighest));
        expect(clSurfaceContainerHighest.withAlpha(a), color);
        expect(dartLiteral(prop, value), 'clSurfaceContainerHighest.withAlpha($a)');
        expect(color.withAlpha(42), colorFromJson('clSurfaceContainerHighest@42'));
      }
    });

    testWidgets('TIconButton em $brightness segue onSurfaceVariant e respeita IconColor', (tester) async {
      final form = TForm()..titleBar = false;
      form.add(TIconButton());
      form.add(TIconButton()
        ..top = 60
        ..iconColor = clRed);
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(colorScheme: scheme),
        home: TFormView(form: form),
      ));
      await tester.pumpAndSettle();
      final buttons = tester.widgetList<IconButton>(find.byType(IconButton));
      expect(buttons.map((b) => b.style?.foregroundColor?.resolve(<WidgetState>{})),
          [scheme.onSurfaceVariant, clRed]);
    });
  }

  test('só se gera alfa inteiro de 0 a 255 para um papel conhecido', () {
    for (final v in ['clDefault@1', 'clRed@2', 'clNada@77', 'clPrimary@-1', 'clPrimary@256',
      'clPrimary@0.1', 'clPrimary@', 'clPrimary@7);f()', 'clPrimary@1@2']) {
      expect(colorFromJson(v), isNull, reason: v);
      final code = dartLiteral(prop, v);
      expect(code, contains('REVER'), reason: v);
      expect(code, isNot(contains(v)));
    }
  });

  test('formulário anterior conserva os bytes e não ganha IconColor no código', () {
    const old = '''
{
  "format": "dartrad-form/1",
  "form": {
    "type": "TForm",
    "name": "Form1",
    "children": [
      {
        "type": "TIconButton",
        "name": "Btn1"
      },
      {
        "type": "TIconButton",
        "name": "Btn2",
        "props": {
          "IconColor": "clPrimary"
        }
      },
      {
        "type": "TIconButton",
        "name": "Btn3",
        "props": {
          "IconColor": "#DD000000"
        }
      }
    ]
  }
}''';
    final form = decodeForm(old);
    expect(encodeForm(form), old);
    expect(prop.def, 'clDefault');
    final code = generateFormBase(form);
    expect(RegExp(r'\.\.iconColor = ').allMatches(code), hasLength(2));
    expect(code, contains('..iconColor = clPrimary'));
    expect(code, contains('..iconColor = const Color(0xDD000000)'));
    form.children.first.props['IconColor'] = 'clDefault';
    expect(generateFormBase(form), code);
    form.children.first.props['IconColor'] = 'clOnError@77';
    expect(generateFormBase(decodeForm(encodeForm(form))), contains('..iconColor = clOnError.withAlpha(77)'));
  });

  testWidgets('o inspetor mostra clOnError e aceita um papel com alfa', (tester) async {
    String? picked;
    await tester.pumpWidget(MaterialApp(
      theme: ideTheme(),
      home: Builder(
        builder: (c) => TextButton(
          onPressed: () async => picked = await showColorDialog(c, 'clSurfaceContainerHighest'),
          child: const Text('abrir'),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('clOnError'), findsOneWidget);
    final field = find.byType(TextField);
    await tester.ensureVisible(field);
    expect(tester.widget<TextField>(field).controller!.text, 'clSurfaceContainerHighest');
    await tester.enterText(field, 'clSurfaceContainerHighest@77');
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(picked, 'clSurfaceContainerHighest@77');
  });

  test('os 46 papéis e o alfa constam da Ajuda nas duas línguas', () {
    final roles = radNamedColors.values.whereType<TThemeColor>().map((c) => c.role);
    expect(roles, unorderedEquals(kThemeRoles));
    expect(roles.toSet(), hasLength(46));
    for (final lang in ['pt', 'en']) {
      final help = referenceMarkdown('cores', lang: lang)!;
      for (final entry in radNamedColors.entries.where((e) => e.value is TThemeColor)) {
        expect(help, contains(entry.key));
      }
      expect(help, contains('clSurfaceContainerHighest@77'));
    }
  });
}
