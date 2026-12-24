// Paleta pesquisável: a caixa de pesquisa filtra os componentes de todas as páginas pelo nome,
// pela dica e pelas palavras-chave; Enter põe o primeiro no formulário; Esc limpa.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('paletteSearch: nome primeiro, depois dica e palavras-chave; sem acentos; nas duas línguas', () {
    List<String> types(String q, {String lang = 'pt'}) => [for (final c in paletteSearch(q, lang: lang)) c.type];
    expect(types(''), isEmpty);
    expect(types('   '), isEmpty);
    expect(types('but').first, 'TButton');
    expect(types('but'), containsAll(['TButton', 'TIconButton', 'TSegmentedButton']));
    expect(types('TBUT').first, 'TButton');
    // Pela palavra-chave em português, com e sem acento.
    expect(types('botão'), contains('TButton'));
    expect(types('botao'), contains('TButton'));
    expect(types('separadores'), contains('TPageControl'));
    expect(types('painel'), contains('TAnimatedPanel'));
    expect(types('painel animado'), contains('TAnimatedPanel'));
    // Em inglês valem as palavras-chave inglesas.
    expect(types('animated panel', lang: 'en'), contains('TAnimatedPanel'));
    expect(types('tabs', lang: 'en'), contains('TPageControl'));
    // Só o que está na paleta: as páginas e os itens de menu não se põem sozinhos.
    expect(types('tabsheet'), isEmpty);
    expect(types('menuitem'), isEmpty);
    expect(types('zzzz'), isEmpty);
  });

  group('no IDE', () {
    late StudioController ctl;

    Future<void> open(WidgetTester tester) async {
      addTearDown(() => ideLanguage.value = 'pt');
      ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
      final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1', style: 'material');
      ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: ideTheme(),
          home: StudioPage(ctl: ctl),
        ),
      );
      await tester.pumpAndSettle();
    }

    final field = find.byKey(const ValueKey('palette-search'));
    Finder tool(String type) => find.byKey(ValueKey('palette-$type'));

    testWidgets('escrever filtra todas as páginas; Enter põe o primeiro; a caixa fica limpa', (tester) async {
      await open(tester);
      expect(field, findsOneWidget);
      // Na página Standard não está o TPageControl (é da Additional).
      expect(tool('TButton'), findsOneWidget);
      expect(tool('TPageControl'), findsNothing);

      await tester.enterText(field, 'page');
      await tester.pumpAndSettle();
      expect(tool('TPageControl'), findsOneWidget);
      expect(tool('TButton'), findsNothing);

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(ctl.active!.root.children.map((m) => m.type), ['TPageControl']);
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      // Sem pesquisa volta a página que estava.
      expect(tool('TButton'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('clicar num resultado escolhe-o como ferramenta; Esc limpa; sem resultados diz-o', (tester) async {
      await open(tester);
      await tester.enterText(field, 'grelha');
      await tester.pumpAndSettle();
      expect(tool('TStringGrid'), findsOneWidget);
      await tester.tap(tool('TStringGrid'));
      await tester.pumpAndSettle();
      expect(ctl.paletteTool, 'TStringGrid');

      await tester.enterText(field, 'zzzz');
      await tester.pumpAndSettle();
      expect(find.textContaining('zzzz'), findsWidgets);
      expect(find.text('Nenhum componente com "zzzz"'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      expect(tool('TButton'), findsOneWidget);
    });

    testWidgets('Ctrl+Alt+P leva o foco para a pesquisa', (tester) async {
      await open(tester);
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isFalse);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
    });

    testWidgets('em inglês: dica da caixa e mensagem traduzidas', (tester) async {
      ideLanguage.value = 'en';
      await open(tester);
      await tester.enterText(field, 'zzzz');
      await tester.pumpAndSettle();
      expect(find.text('No component with "zzzz"'), findsOneWidget);
    });
  });
}
