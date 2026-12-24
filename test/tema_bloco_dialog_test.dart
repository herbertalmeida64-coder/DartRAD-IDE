// m5-ide-1-2-13: o diálogo Projeto ▸ Tema ligado ao bloco "tema" do .radproj (ProjectTheme do Produto):
// papéis por modo, raios e densidade, e o bloco de uma versão mais nova só à vista.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/project_theme.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/tema_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<ProjectThemeResult? Function()> _abrir(WidgetTester tester, {ProjectTheme? block}) async {
  tester.view.physicalSize = const Size(1600, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  ProjectThemeResult? r;
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (c) => TextButton(
        onPressed: () async => r = await showProjectThemeDialog(c, seed: '#336699', block: block),
        child: const Text('abrir'),
      ),
    ),
  ));
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return () => r;
}

Future<void> _ok(WidgetTester tester) async {
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sem bloco e sem mexer, o OK devolve as cores e nenhum bloco', (tester) async {
    final r = await _abrir(tester);
    await _ok(tester);
    expect(r()!.colors, (seed: '#336699', secondary: '', tertiary: '', error: ''));
    expect(r()!.block, isNull, reason: 'um bloco vazio não se grava (o código gerado não muda)');
  });

  testWidgets('raios e densidade vêm do bloco, mudam-se e Repor volta ao herdado', (tester) async {
    final r = await _abrir(tester, block: ProjectTheme(controlRadius: 12, cardRadius: 20, density: 'compacta'));
    expect(find.widgetWithText(TextField, '12'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('raio-dialogos')), '28');
    await tester.tap(find.byKey(const ValueKey('repor-raio-cartoes')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('densidade')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confortável').last);
    await tester.pumpAndSettle();
    await _ok(tester);
    final b = r()!.block!;
    expect(b.controlRadius, 12);
    expect(b.cardRadius, isNull);
    expect(b.dialogRadius, 28);
    expect(b.density, 'confortavel');
  });

  testWidgets('um raio que não é número de 0 a 64 fica a vermelho e o OK não aceita', (tester) async {
    await _abrir(tester);
    await tester.enterText(find.byKey(const ValueKey('raio-controlos')), '99');
    await tester.pump();
    expect(find.text('Raio inválido: de 0 a 64'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'OK')).onPressed, isNull);
  });

  testWidgets('um papel do modo escuro junta-se, entra na amostra e nos avisos, e tira-se', (tester) async {
    final r = await _abrir(tester, block: ProjectTheme(light: {'primary': '#112233'}));
    Color of(String mode, Color Function(ColorScheme) f) =>
        f(Theme.of(tester.element(find.byKey(ValueKey('dentro-$mode')))).colorScheme);
    expect(of('Claro', (s) => s.primary), const Color(0xFF112233));
    await tester.tap(find.byKey(const ValueKey('juntar-escuro')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('onSurface').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('papel-escuro-onSurface')), '#141218');
    await tester.pump();
    expect(of('Escuro', (s) => s.onSurface), const Color(0xFF141218));
    expect(find.textContaining('Escuro · onSurface sobre surface'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('papel-escuro-onSurface')), '141218');
    await tester.pump();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'OK')).onPressed, isNull,
        reason: 'no bloco as cores levam o #');
    await tester.tap(find.byKey(const ValueKey('tirar-escuro-onSurface')));
    await tester.pump();
    await _ok(tester);
    expect(r()!.block!.light, {'primary': '#112233'});
    expect(r()!.block!.dark, isEmpty);
  });

  testWidgets('um bloco de versão mais nova vê-se, não se muda e volta tal como veio', (tester) async {
    final novo = ProjectTheme.fromJson({'versao': 99, 'coisa': 1});
    final r = await _abrir(tester, block: novo);
    expect(find.byKey(const ValueKey('bloco-so-leitura')), findsOneWidget);
    expect(find.byKey(const ValueKey('raio-controlos')), findsNothing);
    await _ok(tester);
    expect(identical(r()!.block, novo), isTrue);
  });

  group('o controlador grava o bloco', () {
    tearDown(() {
      Application.controlRadius = null;
      Application.cardRadius = null;
      Application.dialogRadius = null;
      Application.density = null;
      Application.lightColors = null;
    });

    StudioController open(RadProject proj) => StudioController(settings: StudioSettings(), runtimeSource: '')
      ..loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);

    RadProject proj0() => RadProject(dir: '.', name: 'X', forms: ['Form1'], mainForm: 'Form1');

    test('o bloco do diálogo vai para o projeto antes de o designer o aplicar, e fica por gravar', () {
      final proj = proj0();
      final ctl = open(proj);
      ctl.setProjectTheme(
        seedColor: '',
        secondaryColor: '',
        fontFamily: '',
        themeMode: 'system',
        startup: '',
        block: (value: ProjectTheme(controlRadius: 10, density: 'compacta', light: {'primary': '#112233'})),
      );
      expect(proj.theme?.controlRadius, 10);
      expect(Application.controlRadius, 10, reason: 'o designer desenha já com o raio novo');
      expect(Application.density, VisualDensity.compact);
      expect(ctl.anyDirty, isTrue);
    });

    test('sem block o bloco fica; com (value: null) sai; o mesmo bloco não suja o projeto', () {
      final proj = proj0()..theme = ProjectTheme(cardRadius: 8);
      final ctl = open(proj);
      ctl.setProjectTheme(seedColor: '', secondaryColor: '', fontFamily: '', themeMode: 'system', startup: '');
      expect(proj.theme?.cardRadius, 8);
      expect(ctl.anyDirty, isFalse);
      ctl.setProjectTheme(
          seedColor: '', secondaryColor: '', fontFamily: '', themeMode: 'system', startup: '',
          block: (value: ProjectTheme(cardRadius: 8)));
      expect(ctl.anyDirty, isFalse, reason: 'um bloco igual não é mudança');
      ctl.setProjectTheme(
          seedColor: '', secondaryColor: '', fontFamily: '', themeMode: 'system', startup: '',
          block: (value: null));
      expect(proj.theme, isNull);
      expect(Application.cardRadius, isNull);
      expect(ctl.anyDirty, isTrue);
    });
  });
}
