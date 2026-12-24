// Revisão de design 2, diálogos: editor da lista de ícones, erros por campo, botão principal
// do formulário por descrição, e nada transborda em janelas pequenas, também em inglês.
import 'package:dartrad_studio/assistant/anthropic_client.dart' show CancelToken;
import 'package:dartrad_studio/core/android_publish.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/dialogs.dart';
import 'package:dartrad_studio/ui/form_description_dialog.dart';
import 'package:dartrad_studio/ui/publish_android_dialog.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:dartrad_studio/ui/tokens_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uma página vazia de onde se abrem os diálogos; devolve o contexto.
Future<BuildContext> _host(WidgetTester tester, {Size size = const Size(1200, 900)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  late BuildContext ctx;
  await tester.pumpWidget(
    MaterialApp(
      theme: ideTheme(),
      home: Builder(
        builder: (c) {
          ctx = c;
          return const SizedBox();
        },
      ),
    ),
  );
  return ctx;
}

const _defaults = AndroidPublishDefaults(
  version: AppVersion('1.4.0', 9),
  keystorePath: r'C:\casa\keystores\app-upload-keystore.jks',
  alias: 'upload',
  existing: false,
  newKeystorePath: r'C:\casa\keystores\app-upload-keystore.jks',
);

const _answer = r'''
{"caption": "Inscrição", "componentes": [
  {"tipo": "TEdit", "nome": "EditEmail"},
  {"tipo": "TButton", "nome": "BtnInscrever", "propriedades": {"Caption": "Inscrever"}}
], "eventos": [{"componente": "BtnInscrever", "evento": "OnClick", "codigo": "showSnackBar('ok');"}]}''';

Future<String> _fake(String system, String user, {void Function(String)? onText, CancelToken? cancel}) async => _answer;

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  testWidgets('lista de ícones: um lugar por item, escolher no seletor, tirar e OK', (tester) async {
    final ctx = await _host(tester);
    final result = showIconListEditor(ctx, 'Vista.Icons', ['map'], labels: ['Mapa', 'Lista']);
    await tester.pumpAndSettle();
    expect(find.text('Ícones — Vista.Icons'), findsOneWidget);
    expect(find.textContaining('Mapa'), findsOneWidget);
    expect(find.textContaining('(sem ícone)'), findsOneWidget, reason: 'o item Lista ainda não tem ícone');

    // Clicar na linha abre o seletor de ícones.
    await tester.tap(find.byKey(const ValueKey('icone-1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'menu book');
    await tester.pumpAndSettle();
    await tester.tap(find.text('menu_book'));
    await tester.pumpAndSettle();
    expect(find.textContaining('menu_book'), findsOneWidget);

    await tester.tap(find.byTooltip('Tirar da lista').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(await result, ['menu_book']);
  });

  testWidgets('lista de ícones: os lugares vazios do fim não se guardam', (tester) async {
    final ctx = await _host(tester);
    final result = showIconListEditor(ctx, 'Vista.Icons', ['map'], labels: ['Mapa', 'Lista', 'Satélite']);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(await result, ['map']);
  });

  testWidgets('formulário por descrição: Gerar é o botão principal, Ctrl+Enter gera, singular certo', (tester) async {
    final ctx = await _host(tester);
    final result = showFormFromDescriptionDialog(
      ctx,
      defaultName: 'Form2',
      existing: const ['Form1'],
      engine: 'LaLa',
      generate: _fake,
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Gerar'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Gerar')).onPressed, isNull);
    expect(find.text('Criar formulário'), findsNothing, reason: 'ainda não há nada para criar');

    await tester.enterText(find.byKey(const ValueKey('descricao')), 'Inscrição');
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.text('3 componentes, 1 procedimento de evento.'), findsOneWidget, reason: 'o formulário conta');
    expect(find.widgetWithText(OutlinedButton, 'Gerar de novo'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Criar formulário'));
    await tester.pumpAndSettle();
    expect((await result)!.root.find('BtnInscrever'), isNotNull);
  });

  testWidgets('publicar: os erros ficam por baixo dos campos e as palavras-passe podem ver-se', (tester) async {
    final ctx = await _host(tester);
    showPublishAndroidDialog(ctx, _defaults);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'País (2 letras)'), 'Portugal');
    await tester.tap(find.text('Publicar'));
    await tester.pumpAndSettle();
    // Três campos por corrigir de uma vez: nome, país e palavra-passe.
    final name = tester.widget<TextField>(find.widgetWithText(TextField, 'Nome (CN)'));
    expect(name.decoration!.errorText, contains('Escreve o teu nome'));
    expect(find.textContaining('duas letras'), findsOneWidget);
    expect(find.textContaining('pelo menos 6'), findsOneWidget);
    expect(find.text('Falta corrigir 3 campos (estão assinalados acima).'), findsOneWidget);

    // Corrigir um campo tira-lhe o erro.
    await tester.enterText(find.widgetWithText(TextField, 'Nome (CN)'), 'Ana');
    await tester.pump();
    expect(find.textContaining('Escreve o teu nome'), findsNothing);

    final pass = find.widgetWithText(TextField, 'Palavra-passe');
    expect(tester.widget<TextField>(pass).obscureText, isTrue);
    await tester.tap(find.byTooltip('Mostrar as palavras-passe').first);
    await tester.pump();
    expect(tester.widget<TextField>(pass).obscureText, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('novo projeto: o erro fica no campo e o diálogo devolve nome e pasta', (tester) async {
    final ctx = await _host(tester);
    final result = showNewProjectDialog(ctx, r'C:\Projetos', name: '1mau');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Criar'));
    await tester.pump();
    final name = tester.widget<TextField>(find.widgetWithText(TextField, 'Nome do projeto'));
    expect(name.decoration!.errorText, contains('a começar por letra'));
    await tester.enterText(find.widgetWithText(TextField, 'Nome do projeto'), 'Loja2');
    await tester.pump();
    expect(find.textContaining(r'C:\Projetos\Loja2'), findsOneWidget);
    await tester.tap(find.text('Criar'));
    await tester.pumpAndSettle();
    expect(await result, ('Loja2', r'C:\Projetos'));
  });

  // Em inglês os textos são mais compridos ou mais curtos: nada pode transbordar, mesmo com
  // a janela pequena (800 × 520).
  for (final lang in ['pt', 'en']) {
    testWidgets('janela pequena ($lang): os diálogos não transbordam', (tester) async {
      ideLanguage.value = lang;
      const small = Size(800, 520);
      Future<void> check(String what, void Function(BuildContext) open) async {
        final ctx = await _host(tester, size: small);
        open(ctx);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: what);
        Navigator.of(ctx, rootNavigator: true).pop();
        await tester.pumpAndSettle();
      }

      await check('publicar', (c) => showPublishAndroidDialog(c, _defaults));
      await check('modelo', (c) => showTemplateDialog(c, r'C:\Projetos'));
      await check('novo projeto', (c) => showNewProjectDialog(c, r'C:\Projetos'));
      await check('ícones', (c) => showIconListEditor(c, 'Vista.Icons', ['map', 'list'], labels: ['Mapa', 'Lista']));
      await check(
        'descrição',
        (c) =>
            showFormFromDescriptionDialog(c, defaultName: 'Form2', existing: const [], engine: 'LaLa', generate: _fake),
      );
      await check(
        'tokens',
        (c) => showDesignTokensDialog(
          c,
          path: 'test/fixtures/tokens/tokens-studio.json',
          current: (
            seedColor: '',
            secondaryColor: '',
            tertiaryColor: '',
            errorColor: '',
            fontFamily: '',
            themeMode: 'system',
          ),
        ),
      );
      await check(
        'tokens (ficheiro que não serve)',
        (c) => showDesignTokensDialog(
          c,
          path: 'nao-existe.json',
          read: (_) => '{"nada": 1}',
          current: (
            seedColor: '',
            secondaryColor: '',
            tertiaryColor: '',
            errorColor: '',
            fontFamily: '',
            themeMode: 'system',
          ),
        ),
      );
    });
  }
}
