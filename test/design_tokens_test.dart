// Importar tema de design tokens: os três formatos, aliases, modos, cores e a
// proposta de lugares no tema; aplicar ao projeto e o diálogo.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/design_tokens.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:dartrad_studio/ui/tokens_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TokenFile fixture(String name) => parseDesignTokens(File('test/fixtures/tokens/$name').readAsStringSync());

/// O valor de cada lugar ocupado na proposta.
Map<ThemeSlot, String?> slots(TokenImportPlan p) => {for (final r in p.used) r.slot!: r.value};

TokenRow row(TokenImportPlan p, String path) => p.rows.firstWhere((r) => r.token.path == path);

void main() {
  group('cores', () {
    test('RGBA 0–1 (Figma) e 0–255 para hexadecimal', () {
      expect(rgbaToHex(0.18, 0.49, 0.196), '#2E7D32');
      expect(rgbaToHex(1, 1, 1, 1), '#FFFFFF');
      expect(rgbaToHex(0, 0, 0, 0.5), '#80000000', reason: 'com transparência: #AARRGGBB, como no DartRAD');
      expect(parseTokenColor({'r': 0.678, 'g': 0.078, 'b': 0.341, 'a': 1}), '#AD1457');
      expect(parseTokenColor({'r': 108, 'g': 33, 'b': 126}), '#6C217E');
    });

    test('formatos de texto e o objeto de cor do W3C', () {
      expect(parseTokenColor('#fff'), '#FFFFFF');
      expect(parseTokenColor('#6c217e'), '#6C217E');
      expect(parseTokenColor('#1C1B1FCC'), '#CC1C1B1F', reason: 'no CSS a transparência vem no fim');
      expect(parseTokenColor('#0008'), '#88000000');
      expect(parseTokenColor('rgb(198, 40, 40)'), '#C62828');
      expect(parseTokenColor('rgba(0, 0, 0, 0.5)'), '#80000000');
      expect(parseTokenColor('rgb(100% 0% 0% / 50%)'), '#80FF0000');
      expect(parseTokenColor('hsl(0, 100%, 50%)'), '#FF0000');
      expect(parseTokenColor('transparent'), '#00000000');
      expect(
        parseTokenColor({
          'colorSpace': 'srgb',
          'components': [0, 0.537, 0.482],
          'alpha': 1,
        }),
        '#00897B',
      );
      expect(
        parseTokenColor({
          'colorSpace': 'display-p3',
          'components': [1, 0, 0],
          'hex': '#FF0000',
        }),
        '#FF0000',
      );
      expect(parseTokenColor('16px'), isNull);
      expect(parseTokenColor('red'), isNull, reason: 'nomes do CSS não são lidos');
    });
  });

  group('W3C Design Tokens', () {
    late TokenFile f;
    setUp(() => f = fixture('w3c.tokens.json'));

    test('lê grupos, tipos herdados e aliases', () {
      expect(f.format, TokenFormat.w3c);
      final light = {for (final t in f.view('light')) t.path: t};
      expect(light['color.palette.purple.600']!.type, 'color', reason: r'o $type vem do grupo');
      expect(light['color.brand.primary']!.color, '#6C217E');
      expect(light['color.brand.primary']!.aliasOf, 'color.palette.purple.600');
      expect(light['color.palette.teal.500']!.color, '#00897B');
      expect(light['color.feedback.danger']!.color, '#C62828');
      expect(light['font.family.body']!.fontFamily, 'Geist');
      expect(light['typography.heading']!.fontFamily, 'Geist', reason: 'alias dentro da tipografia');
      expect(light['radius.md']!.type, 'dimension');
    });

    test(r'modos em $extensions.mode: o valor base é o claro', () {
      expect(f.modes, ['light', 'dark']);
      expect(f.defaultMode, 'light');
      final dark = {for (final t in f.view('dark')) t.path: t};
      expect(dark['color.brand.primary']!.color, '#F1E4F5');
      expect(dark['color.background.primary']!.color, '#121212');
      expect(dark['color.brand.secondary']!.color, '#C4A501', reason: 'sem variante escura: o mesmo valor');
    });

    test('proposta: marca, secundária, destaque, perigo e a fonte do corpo', () {
      final p = proposeTokenMapping(f);
      expect(p.mode, 'light');
      expect(slots(p), {
        ThemeSlot.seed: '#6C217E',
        ThemeSlot.secondary: '#C4A501',
        ThemeSlot.tertiary: '#00897B',
        ThemeSlot.error: '#C62828',
        ThemeSlot.font: 'Geist',
      });
      expect(row(p, 'color.brand.primary').slot, ThemeSlot.seed);
      expect(p.themeMode, 'system', reason: 'claro e escuro no ficheiro');
      // O que não tem lugar fica listado como não usado, com o motivo.
      expect(row(p, 'color.brand.on-primary').reason, UnusedReason.role);
      expect(row(p, 'color.brand.on-primary').role, 'on');
      expect(row(p, 'color.background.primary').role, 'background', reason: 'fundo "primary" não é a cor da marca');
      expect(row(p, 'color.text.primary').role, 'text');
      expect(row(p, 'color.feedback.success').role, 'success');
      expect(row(p, 'color.palette.purple.900').reason, UnusedReason.noRole);
      expect(row(p, 'radius.md').reason, UnusedReason.type);
      expect(row(p, 'font.family.mono').reason, UnusedReason.notChosen);
      expect(p.rows.length, f.view('light').length, reason: 'nada se perde em silêncio');
    });

    test('grupos light/dark no caminho também são modos', () {
      final f2 = parseDesignTokensJson({
        'light': {
          'color': {
            'primary': {r'$type': 'color', r'$value': '#0B5CAD'},
          },
        },
        'dark': {
          'color': {
            'primary': {r'$type': 'color', r'$value': '#9ECAFF'},
          },
        },
      });
      expect(f2.modes, ['light', 'dark']);
      expect(f2.view('dark').single.key, 'color.primary');
      expect(f2.view('dark').single.color, '#9ECAFF');
      expect(slots(proposeTokenMapping(f2, mode: 'dark')), {ThemeSlot.seed: '#9ECAFF'});
    });

    test('aliases em cadeia, circulares e em falta', () {
      final f3 = parseDesignTokensJson({
        'a': {r'$type': 'color', r'$value': '{b}'},
        'b': {r'$value': '{c}'},
        'c': {r'$value': '#123456'},
        'x': {r'$type': 'color', r'$value': '{y}'},
        'y': {r'$type': 'color', r'$value': '{x}'},
        'brand': {r'$type': 'color', r'$value': '{nao.existe}'},
        'shadow': {r'$value': 'rgba({c}, 0.5)'},
      });
      final v = {for (final t in f3.view()) t.path: t};
      expect(v['a']!.color, '#123456');
      expect(v['b']!.type, 'color', reason: 'o tipo vem do alvo');
      expect(v['x']!.unresolved, isTrue);
      expect(v['brand']!.unresolved, isTrue);
      expect(v['shadow']!.value, 'rgba(#123456, 0.5)', reason: 'aliases dentro de texto');
      final p = proposeTokenMapping(f3);
      expect(row(p, 'brand').reason, UnusedReason.unresolved);
      expect(row(p, 'brand').slot, isNull);
    });
  });

  group('Tokens Studio', () {
    late TokenFile f;
    setUp(() => f = fixture('tokens-studio.json'));

    test('sets, temas e aliases sem o nome do set', () {
      expect(f.format, TokenFormat.tokensStudio);
      expect(f.modes, ['light', 'dark']);
      final light = {for (final t in f.view('light')) t.key: t};
      final dark = {for (final t in f.view('dark')) t.key: t};
      expect(light['primary']!.color, '#1565C0');
      expect(dark['primary']!.color, '#90CAF9');
      expect(light['primary']!.token.set, 'light');
      expect(light['colors.blue.500']!.token.set, 'core');
      expect(light['fontFamilies.sans']!.type, 'fontFamily');
      expect(light['typography.body']!.fontFamily, 'Inter');
      expect(light['borderRadius.md']!.type, 'dimension');
    });

    test('proposta no claro e no escuro', () {
      final p = proposeTokenMapping(f);
      expect(slots(p), {
        ThemeSlot.seed: '#1565C0',
        ThemeSlot.secondary: '#EF6C00',
        ThemeSlot.error: '#D32F2F',
        ThemeSlot.font: 'Inter',
      });
      expect(row(p, 'surface').reason, UnusedReason.role);
      expect(row(p, 'spacing.base').reason, UnusedReason.type);
      final d = proposeTokenMapping(f, mode: 'dark');
      expect(slots(d)[ThemeSlot.seed], '#90CAF9');
      expect(slots(d)[ThemeSlot.error], '#E57373');
    });

    test('ficheiro de um só set (sem \$themes)', () {
      final f2 = parseDesignTokensJson({
        'brand': {'value': '#AD1457', 'type': 'color'},
        'danger': {'value': '{brand}', 'type': 'color'},
      });
      expect(f2.format, TokenFormat.tokensStudio);
      expect(f2.modes, isEmpty);
      expect(slots(proposeTokenMapping(f2)), {ThemeSlot.seed: '#AD1457', ThemeSlot.error: '#AD1457'});
    });
  });

  group('Figma Variables', () {
    late TokenFile f;
    setUp(() => f = fixture('figma-variables.json'));

    test('coleções, modos, RGBA e aliases por id', () {
      expect(f.format, TokenFormat.figma);
      expect(f.modes, ['light', 'dark'], reason: '"Mode 1" (um só modo) vale para todos');
      final light = {for (final t in f.view('light')) t.path: t};
      final dark = {for (final t in f.view('dark')) t.path: t};
      expect(light['green.600']!.color, '#2E7D32');
      expect(light['green.600']!.token.set, 'Primitives');
      expect(light['color.primary']!.color, '#2E7D32');
      expect(light['color.primary']!.aliasOf, 'green.600');
      expect(dark['color.primary']!.color, '#A5D6A7');
      expect(dark['color.tertiary']!.color, '#F48FB1');
      expect(light['color.scrim']!.color, '#80000000');
      expect(light['font.family.body']!.type, 'fontFamily', reason: 'STRING com "font family" no nome');
      expect(light['radius.md']!.type, 'number');
    });

    test('proposta', () {
      final p = proposeTokenMapping(f);
      expect(slots(p), {ThemeSlot.seed: '#2E7D32', ThemeSlot.tertiary: '#AD1457', ThemeSlot.font: 'Fraunces'});
      expect(row(p, 'color.on-primary').role, 'on');
      expect(row(p, 'color.scrim').role, 'overlay');
      expect(row(p, 'radius.md').reason, UnusedReason.type);
    });

    test('exportação de plugin: coleções com modos e variáveis', () {
      final f2 = parseDesignTokensJson({
        'collections': [
          {
            'name': 'Primitives',
            'modes': [
              {
                'name': 'Value',
                'variables': [
                  {
                    'name': 'blue/600',
                    'type': 'color',
                    'value': {'r': 0.043, 'g': 0.361, 'b': 0.678, 'a': 1},
                  },
                ],
              },
            ],
          },
          {
            'name': 'Semantic',
            'modes': [
              {
                'name': 'Light',
                'variables': [
                  {
                    'name': 'brand/primary',
                    'type': 'color',
                    'isAlias': true,
                    'value': {'collection': 'Primitives', 'name': 'blue/600'},
                  },
                ],
              },
              {
                'name': 'Dark',
                'variables': [
                  {'name': 'brand/primary', 'type': 'color', 'value': '#9ECAFF'},
                ],
              },
            ],
          },
        ],
      });
      expect(f2.format, TokenFormat.figma);
      expect(f2.modes, ['light', 'dark']);
      expect(slots(proposeTokenMapping(f2)), {ThemeSlot.seed: '#0B5CAD'});
      expect(slots(proposeTokenMapping(f2, mode: 'dark')), {ThemeSlot.seed: '#9ECAFF'});
    });
  });

  group('heurísticas dos nomes', () {
    ResolvedToken color(String path, {String? alias}) => ResolvedToken(
      DesignToken(path: path, type: 'color', rawType: 'color', raw: '#000000'),
      'color',
      '#000000',
      aliasOf: alias,
    );
    double score(String path, ThemeSlot s) => colorSlotScore(color(path), s).$1;

    test('palavras dos caminhos', () {
      expect(tokenWords('color.brandPrimary-500'), ['color', 'brand', 'primary', '500']);
      expect(tokenWords('Primary500'), ['primary', '500']);
    });

    test('papéis reconhecidos e o que fica de fora', () {
      expect(score('color.primary', ThemeSlot.seed), greaterThan(0));
      expect(score('brand.500', ThemeSlot.seed), greaterThan(0));
      expect(score('color.accent', ThemeSlot.tertiary), greaterThan(0));
      expect(score('color.destructive', ThemeSlot.error), greaterThan(0));
      expect(score('color.onPrimary', ThemeSlot.seed), 0, reason: 'o texto por cima da cor');
      expect(score('text.primary', ThemeSlot.seed), 0);
      expect(score('border.brand', ThemeSlot.seed), 0);
      expect(score('background.primary', ThemeSlot.seed), 0, reason: 'hierarquia, não a marca');
      expect(score('bg.brand', ThemeSlot.seed), greaterThan(0), reason: 'fundo da cor da marca');
      expect(score('color.secondary', ThemeSlot.seed), 0);
    });

    test('a cor base ganha às variações e aos tons extremos', () {
      expect(score('primary.500', ThemeSlot.seed), greaterThan(score('primary.900', ThemeSlot.seed)));
      expect(score('primary', ThemeSlot.seed), greaterThan(score('primary.hover', ThemeSlot.seed)));
      expect(score('primary', ThemeSlot.seed), greaterThan(score('primary-container', ThemeSlot.seed)));
      expect(
        score('brand.secondary', ThemeSlot.secondary),
        greaterThan(score('brand.secondary', ThemeSlot.seed)),
        reason: 'a palavra mais específica ganha',
      );
      expect(
        colorSlotScore(color('semantic.primary', alias: 'blue.600'), ThemeSlot.seed).$1,
        greaterThan(score('semantic.primary', ThemeSlot.seed)),
        reason: 'os tokens semânticos (aliases) primeiro',
      );
    });

    test('mudar o lugar de uma linha tira-o à que o tinha', () {
      final p = proposeTokenMapping(fixture('w3c.tokens.json'));
      final purple900 = row(p, 'color.palette.purple.900');
      p.assign(purple900, ThemeSlot.seed);
      expect(slots(p)[ThemeSlot.seed], '#3A0F45');
      expect(row(p, 'color.brand.primary').slot, isNull);
      p.assign(purple900, null);
      expect(slots(p).containsKey(ThemeSlot.seed), isFalse);
    });
  });

  test('ficheiros que não são tokens', () {
    expect(
      () => parseDesignTokens('{ nada'),
      throwsA(isA<DesignTokensException>().having((e) => e.problem, 'problem', TokenFileProblem.invalidJson)),
    );
    expect(
      () => parseDesignTokens(jsonEncode({'name': 'x', 'version': 1})),
      throwsA(isA<DesignTokensException>().having((e) => e.problem, 'problem', TokenFileProblem.noTokens)),
    );
  });

  group('aplicar ao projeto', () {
    tearDown(() {
      Application.seedColor = null;
      Application.secondaryColor = null;
      Application.tertiaryColor = null;
      Application.errorColor = null;
      Application.fontFamily = null;
    });

    StudioController open(RadProject proj) =>
        StudioController(settings: StudioSettings(), runtimeSource: '')
          ..loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);

    test('a proposta muda o tema do projeto pelo caminho das Opções do projeto', () {
      final proj = RadProject(dir: '.', name: 'Tenda', forms: ['Form1'], mainForm: 'Form1')
        ..seedColor = '#000000'
        ..fontFamily = 'Roboto'
        ..startup = 'app/arranque.dart#arrancar';
      final ctl = open(proj);
      expect(ctl.anyDirty, isFalse);

      final p = proposeTokenMapping(fixture('figma-variables.json'));
      ctl.applyDesignTokens(p);
      expect(proj.seedColor, '#2E7D32');
      expect(proj.tertiaryColor, '#AD1457');
      expect(proj.secondaryColor, '', reason: 'sem token: fica como estava');
      expect(proj.errorColor, '');
      expect(proj.fontFamily, 'Fraunces');
      expect(proj.themeMode, 'system');
      expect(proj.startup, 'app/arranque.dart#arrancar', reason: 'o arranque não muda');
      expect(ctl.anyDirty, isTrue, reason: 'fica por gravar, como ao mudar o tema à mão');
      expect(Application.seedColor, const Color(0xFF2E7D32), reason: 'o designer passa a desenhar com o tema novo');
      expect(Application.tertiaryColor, const Color(0xFFAD1457));
      expect(ctl.messages.last.kind, MsgKind.success);

      // Gravado no .radproj e no main.dart gerado.
      final back = RadProject.fromJson('.', jsonDecode(jsonEncode(proj.toJson())) as Map<String, Object?>);
      expect((back.seedColor, back.tertiaryColor, back.fontFamily), ('#2E7D32', '#AD1457', 'Fraunces'));
      final main = generateMain(proj);
      expect(main, contains('Application.tertiaryColor = const Color(0xFFAD1457);'));
      expect(main, isNot(contains('Application.errorColor')));
    });

    test('linhas ignoradas e o modo do tema "manter" não mexem no projeto', () {
      final proj = RadProject(dir: '.', name: 'X', forms: ['Form1'], mainForm: 'Form1')
        ..seedColor = '#111111'
        ..themeMode = 'dark';
      final ctl = open(proj);
      final p = proposeTokenMapping(fixture('tokens-studio.json'))..themeMode = null;
      p.assign(p.rows.firstWhere((r) => r.slot == ThemeSlot.seed), null);
      ctl.applyDesignTokens(p);
      expect(proj.seedColor, '#111111');
      expect(proj.secondaryColor, '#EF6C00');
      expect(proj.errorColor, '#D32F2F');
      expect(proj.themeMode, 'dark');
    });

    test('a cor de erro e a terciária entram no tema da aplicação', () {
      Application.seedColor = const Color(0xFF6C217E);
      Application.errorColor = const Color(0xFFB00020);
      Application.tertiaryColor = const Color(0xFF00897B);
      final s = radTheme().colorScheme;
      expect(s.error, const Color(0xFFB00020));
      expect(s.tertiary, const Color(0xFF00897B));
    });
  });

  testWidgets('diálogo: mostra a proposta e Aplicar devolve-a', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    TokenImportPlan? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: ideTheme(dark: false),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showDesignTokensDialog(
                context,
                path: 'test/fixtures/tokens/tokens-studio.json',
                current: (
                  seedColor: '',
                  secondaryColor: '',
                  tertiaryColor: '',
                  errorColor: '',
                  fontFamily: '',
                  themeMode: 'system',
                ),
                fonts: const ['Inter'],
              );
            },
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Importar tema (design tokens)'), findsOneWidget);
    expect(find.text('Tokens Studio'), findsOneWidget);
    expect(find.text('primary'), findsOneWidget);
    expect(find.text('Cor principal'), findsWidgets);
    expect(find.textContaining('não usado'), findsWidgets);
    await tester.tap(find.text('Aplicar'));
    await tester.pumpAndSettle();
    expect(result, isNotNull);
    expect(result!.valueOf(ThemeSlot.seed), '#1565C0');
  });
}
