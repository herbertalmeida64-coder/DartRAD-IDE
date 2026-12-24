// O estilo do IDE (Clássico ou Moderno): a preferência, a escolha no primeiro arranque, as Opções
// e a guarda do Clássico (tokens e medidas iguais aos de antes do Moderno).
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/sample.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/inspector.dart';
import 'package:dartrad_studio/ui/modern/appearance_section.dart';
import 'package:dartrad_studio/ui/modern/modern_palette.dart';
import 'package:dartrad_studio/ui/modern/property_groups.dart';
import 'package:dartrad_studio/ui/panels.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/modern/style_choice.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    ideStyle.value = 'classic';
    ideStyle.onSaved = null;
    ideLanguage.value = 'pt';
  });

  group('preferência', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('dartrad_estilo'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('sem settings.json é uma instalação nova; o estilo por omissão é o Clássico', () {
      final s = StudioSettings.load(from: File('${dir.path}/settings.json'));
      expect(s.firstRun, isTrue);
      expect(s.ideStyle, 'classic');
    });

    test('quem já tem definições de uma versão anterior (sem ideStyle) fica no Clássico e não vê a escolha', () {
      final f = File('${dir.path}/settings.json')..writeAsStringSync(jsonEncode({'theme': 'dark', 'recent': []}));
      final s = StudioSettings.load(from: f);
      expect(s.firstRun, isFalse);
      expect(s.ideStyle, 'classic');
      expect(s.theme, 'dark');
    });

    test('o Moderno guardado lê-se; um valor que não se conhece fica Clássico', () {
      final f = File('${dir.path}/settings.json')..writeAsStringSync(jsonEncode({'ideStyle': 'modern'}));
      expect(StudioSettings.load(from: f).ideStyle, 'modern');
      f.writeAsStringSync(jsonEncode({'ideStyle': 'retro'}));
      expect(StudioSettings.load(from: f).ideStyle, 'classic');
    });

    test('mudar o estilo avisa quem grava; mudar para o mesmo não', () {
      final saved = <String>[];
      ideStyle
        ..init('classic')
        ..onSaved = saved.add;
      ideStyle.setStyle('modern');
      ideStyle.setStyle('modern');
      ideStyle.setStyle('moderno'); // (aceita o nome em português)
      expect(saved, ['modern']);
      expect(ideStyle.modern, isTrue);
      ideStyle.init('modern', override: 'classic');
      expect(ideStyle.value, 'classic');
    });
  });

  group('guarda do Clássico', () {
    test('as cores do Clássico são as de antes do Moderno', () {
      String hex(Color c) => c.toARGB32().toRadixString(16).toUpperCase();
      Map<String, String> tokens(IdeColors c) => {
        'chrome': hex(c.chrome),
        'header': hex(c.header),
        'surface': hex(c.surface),
        'surfaceAlt': hex(c.surfaceAlt),
        'raised': hex(c.raised),
        'workspace': hex(c.workspace),
        'border': hex(c.border),
        'borderStrong': hex(c.borderStrong),
        'line': hex(c.line),
        'text': hex(c.text),
        'textMuted': hex(c.textMuted),
        'textFaint': hex(c.textFaint),
        'icon': hex(c.icon),
        'accent': hex(c.accent),
        'selection': hex(c.selection),
        'hover': hex(c.hover),
        'shadow': hex(c.shadow),
      };
      expect(tokens(IdeColors.light), {
        'chrome': 'FFEEF1F5',
        'header': 'FFE2E6EC',
        'surface': 'FFFFFFFF',
        'surfaceAlt': 'FFF4F6F8',
        'raised': 'FFFFFFFF',
        'workspace': 'FFC9CFD8',
        'border': 'FFC5CBD3',
        'borderStrong': 'FF8E98A4',
        'line': 'FFE6E9ED',
        'text': 'FF1B2530',
        'textMuted': 'FF596573',
        'textFaint': 'FFA3ACB7',
        'icon': 'FF3A4756',
        'accent': 'FF0B5CAD',
        'selection': 'FFCFE2F7',
        'hover': 'FFE4EAF1',
        'shadow': '33101820',
      });
      expect(tokens(IdeColors.darkColors), {
        'chrome': 'FF2B2D31',
        'header': 'FF34373C',
        'surface': 'FF1F2023',
        'surfaceAlt': 'FF26282C',
        'raised': 'FF2F3237',
        'workspace': 'FF17181A',
        'border': 'FF43474E',
        'borderStrong': 'FF6C737D',
        'line': 'FF303338',
        'text': 'FFE4E7EB',
        'textMuted': 'FFA9B0BA',
        'textFaint': 'FF6A717B',
        'icon': 'FFC5CBD3',
        'accent': 'FF5BA3F0',
        'selection': 'FF20446D',
        'hover': 'FF3A3E44',
        'shadow': '80000000',
      });
      expect(IdeColors.forStyle('classic', dark: false), same(IdeColors.light));
      expect(IdeColors.forStyle('classic', dark: true), same(IdeColors.darkColors));
    });

    test('as medidas do Clássico são as de antes do Moderno', () {
      ideStyle.value = 'classic';
      expect(
        {
          'fontSmall': IdeDims.fontSmall,
          'font': IdeDims.font,
          'fontLarge': IdeDims.fontLarge,
          'row': IdeDims.row,
          'treeRow': IdeDims.treeRow,
          'header': IdeDims.header,
          'tabs': IdeDims.tabs,
          'statusBar': IdeDims.statusBar,
          'toolButton': IdeDims.toolButton,
          'iconSmall': IdeDims.iconSmall,
          'icon': IdeDims.icon,
          'iconTool': IdeDims.iconTool,
          'iconLarge': IdeDims.iconLarge,
          'radius': IdeDims.radius,
          'radiusLarge': IdeDims.radiusLarge,
        },
        {
          'fontSmall': 11.0,
          'font': 12.0,
          'fontLarge': 13.0,
          'row': 24.0,
          'treeRow': 22.0,
          'header': 26.0,
          'tabs': 28.0,
          'statusBar': 24.0,
          'toolButton': 28.0,
          'iconSmall': 14.0,
          'icon': 16.0,
          'iconTool': 18.0,
          'iconLarge': 20.0,
          'radius': 4.0,
          'radiusLarge': 8.0,
        },
      );
      expect(IdeDims.uiFont, 'Segoe UI');
      expect(IdeDims.monoFont, 'Consolas');
      expect(ideTheme().extension<IdeModernColors>(), isNull);
      expect(ideTheme().extension<IdeColors>(), same(IdeColors.light));
    });

    test('o Moderno tem as medidas da especificação e um tema próprio', () {
      ideStyle.value = 'modern';
      expect(
        [IdeDims.font, IdeDims.row, IdeDims.treeRow, IdeDims.header, IdeDims.radius, IdeDims.radiusLarge],
        [13.0, 34.0, 30.0, 44.0, 8.0, 12.0],
      );
      expect(ideTheme().extension<IdeColors>(), same(IdeColors.modernLight));
      expect(ideTheme(dark: true).extension<IdeColors>(), same(IdeColors.modernDark));
      expect(ideTheme().extension<IdeModernColors>(), isNotNull);
      expect(identical(ideTheme(), ideTheme(style: 'classic')), isFalse);
    });
  });

  group('arrumação', () {
    testWidgets('o Clássico tem a arrumação de sempre: paleta em cima, estrutura e inspetor à esquerda', (t) async {
      ideStyle.value = 'classic';
      await _pumpIde(t, _galleryCtl(), const Size(1440, 900));
      expect(find.byType(ComponentPalette), findsOneWidget);
      expect(find.byType(ModernPalette), findsNothing);
      expect(find.byKey(const ValueKey('modern-view-bar')), findsNothing);
      final palette = t.getRect(find.byType(ComponentPalette));
      final tree = t.getRect(find.byType(StructureView));
      final inspector = t.getRect(find.byType(ObjectInspector));
      expect(palette.bottom, lessThan(tree.top)); // a paleta fica na barra de cima
      expect(tree.bottom, lessThan(inspector.top)); // estrutura por cima do inspetor
      expect(inspector.right, lessThan(720)); // os dois à esquerda
      expect(tree.left, closeTo(inspector.left, 1));
    });

    testWidgets('o Moderno: componentes e estrutura à esquerda, inspetor à direita, barra flutuante', (t) async {
      ideStyle.value = 'modern';
      final ctl = _galleryCtl();
      await _pumpIde(t, ctl, const Size(1920, 1080));
      expect(find.byType(ComponentPalette), findsNothing);
      final palette = t.getRect(find.byType(ModernPalette));
      final tree = t.getRect(find.byType(StructureView));
      final inspector = t.getRect(find.byType(ObjectInspector));
      expect(palette.bottom, lessThan(tree.top));
      expect(palette.left, closeTo(tree.left, 1));
      expect(inspector.left, greaterThan(1400)); // à direita
      expect(find.byKey(const ValueKey('modern-project-pill')), findsOneWidget);
      // A barra flutuante muda a vista, como os separadores do Clássico.
      await t.tap(find.byKey(const ValueKey('modern-view-code')));
      await t.pumpAndSettle();
      expect(ctl.view, EditorView.code);
      // As mensagens recolhem.
      await t.tap(find.byKey(const ValueKey('modern-messages-toggle')));
      await t.pumpAndSettle();
      expect(find.byType(MessagesView), findsNothing);
      await t.pump(const Duration(seconds: 1)); // (os tamanhos gravam-se pouco depois)
    });

    testWidgets('trocar de estilo aplica-se logo e o projeto fica aberto', (t) async {
      ideStyle.value = 'classic';
      final ctl = _galleryCtl();
      await _pumpIde(t, ctl, const Size(1440, 900));
      ideStyle.setStyle('modern');
      await t.pumpAndSettle();
      expect(find.byType(ModernPalette), findsOneWidget);
      expect(ctl.project?.name, 'Galeria');
      ideStyle.setStyle('classic');
      await t.pumpAndSettle();
      expect(find.byType(ComponentPalette), findsOneWidget);
    });

    testWidgets('o Moderno a 1366 × 768 cabe sem transbordar', (t) async {
      ideStyle.value = 'modern';
      await _pumpIde(t, _galleryCtl(), const Size(1366, 768));
      expect(t.takeException(), isNull);
      expect(find.byType(ModernPalette), findsOneWidget);
    });

    testWidgets('a pesquisa do inspetor (Moderno) filtra as propriedades', (t) async {
      ideStyle.value = 'modern';
      final ctl = _galleryCtl();
      await _pumpIde(t, ctl, const Size(1920, 1080));
      ctl.select(ctl.active!.root.children.firstWhere((c) => c.type == 'TButton'));
      await t.pumpAndSettle();
      expect(find.text('Caption'), findsWidgets);
      await t.enterText(find.byKey(const ValueKey('inspector-search')), 'capt');
      await t.pumpAndSettle();
      expect(find.text('Align'), findsNothing);
      expect(find.text('Caption'), findsWidgets);
    });
  });

  group('inspetor do Moderno', () {
    testWidgets('propriedades em grupos que fecham; booleanos com interruptor', (t) async {
      ideStyle.value = 'modern';
      final ctl = _galleryCtl();
      await _pumpIde(t, ctl, const Size(1920, 1080));
      final btn = ctl.active!.root.children.firstWhere((c) => c.type == 'TButton');
      ctl.select(btn);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('inspector-group-Comum')), findsOneWidget);
      expect(find.byKey(const ValueKey('inspector-group-Posição')), findsOneWidget);
      expect(find.text('Left'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('inspector-group-Posição')));
      await t.pumpAndSettle();
      expect(find.text('Left'), findsNothing);
      // O interruptor do Enabled (o primeiro booleano do inspetor) muda a propriedade.
      await t.tap(find.descendant(of: find.byType(ObjectInspector), matching: find.byType(Switch)).first);
      await t.pumpAndSettle();
      expect(btn.prop('Enabled'), isFalse);
    });

    testWidgets('em inglês, os grupos aparecem traduzidos (COMMON, POSITION…)', (t) async {
      ideStyle.value = 'modern';
      ideLanguage.value = 'en';
      final ctl = _galleryCtl();
      await _pumpIde(t, ctl, const Size(1920, 1080));
      ctl.select(ctl.active!.root.children.firstWhere((c) => c.type == 'TButton'));
      await t.pumpAndSettle();
      expect(find.text('COMMON'), findsOneWidget);
      expect(find.text('POSITION'), findsOneWidget);
      expect(find.text('APPEARANCE'), findsOneWidget);
      expect(find.text('COMUM'), findsNothing);
    });

    test('todos os grupos do inspetor têm tradução inglesa (o teste dos literais não os vê: são tr(g))', () {
      expect(missingTranslations('en', inspectorGroups), isEmpty);
    });

    test('a tabela dos grupos ordena Comum, Posição, Aspeto… e põe o resto em Outras', () {
      expect(sortForInspector(['Color', 'Left', 'Caption', 'Zoom', 'Name', 'Align']), [
        'Name',
        'Caption',
        'Align',
        'Left',
        'Color',
        'Zoom',
      ]);
      expect(inspectorGroupOf('Zoom'), 'Outras');
    });
  });

  group('escolha', () {
    Widget app(Widget child) => MaterialApp(home: child);

    testWidgets('o primeiro arranque traz o Moderno pré-selecionado e devolve o escolhido', (t) async {
      await t.binding.setSurfaceSize(const Size(1366, 900));
      addTearDown(() => t.binding.setSurfaceSize(null));
      String? chosen;
      await t.pumpWidget(app(StyleChoicePage(onContinue: (s) => chosen = s)));
      expect(find.text('Como preferes o IDE?'), findsOneWidget);
      expect(find.text('Podes mudar depois em Ferramentas › Opções › Estilo do IDE.'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('style-continue')));
      expect(chosen, 'modern');
      await t.tap(find.byKey(const ValueKey('style-card-classic')));
      await t.pump();
      await t.tap(find.byKey(const ValueKey('style-continue')));
      expect(chosen, 'classic');
    });

    testWidgets('em inglês', (t) async {
      await t.binding.setSurfaceSize(const Size(1366, 900));
      addTearDown(() => t.binding.setSurfaceSize(null));
      ideLanguage.value = 'en';
      await t.pumpWidget(app(StyleChoicePage(onContinue: (_) {})));
      expect(find.text('How do you want the IDE to look?'), findsOneWidget);
      expect(find.text('Classic'), findsOneWidget);
      expect(find.text('Modern'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('o Estilo do IDE das Opções muda o estilo e o tema', (t) async {
      await t.binding.setSurfaceSize(const Size(1000, 900));
      addTearDown(() => t.binding.setSurfaceSize(null));
      var style = 'classic', theme = 'light';
      await t.pumpWidget(
        app(
          Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => SizedBox(
                width: 720,
                child: AppearanceSection(
                  style: style,
                  theme: theme,
                  onStyle: (s) => setState(() => style = s),
                  onTheme: (v) => setState(() => theme = v),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.byKey(const ValueKey('style-card-modern')));
      await t.pump();
      expect(style, 'modern');
      await t.tap(find.text('Escuro'));
      await t.pump();
      expect(theme, 'dark');
    });
  });
}

StudioController _galleryCtl() {
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  ctl.loadInMemory(RadProject(dir: '.', name: 'Galeria', forms: ['Form1'], mainForm: 'Form1'), [
    (root: galleryForm(), code: initialUserUnit('Form1')),
  ]);
  return ctl;
}

Future<void> _pumpIde(WidgetTester t, StudioController ctl, Size size) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: ideTheme(),
      home: StudioPage(ctl: ctl),
    ),
  );
  await t.pumpAndSettle();
}
