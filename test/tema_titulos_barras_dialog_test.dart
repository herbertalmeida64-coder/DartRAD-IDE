// O diálogo Projeto ▸ Tema com a letra dos títulos (só as famílias de assets/fonts; a que falta avisa e
// cai na letra do texto) e as barras (só papéis do esquema, com o aviso de contraste), e as amostras com
// os dois aplicados.
import 'package:dartrad_studio/core/project_theme.dart';
import 'package:dartrad_studio/ui/tema_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<ProjectThemeResult? Function()> _abrir(WidgetTester tester, {ProjectTheme? block}) async {
  tester.view.physicalSize = const Size(1600, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  ProjectThemeResult? r;
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (c) => TextButton(
        onPressed: () async => r = await showProjectThemeDialog(c,
            seed: '#336699', block: block, fonts: const ['Fraunces', 'Geist'], textFamily: 'Geist'),
        child: const Text('abrir'),
      ),
    ),
  ));
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return () => r;
}

Future<void> _escolher(WidgetTester tester, String key, String valor) async {
  await tester.ensureVisible(find.byKey(ValueKey(key)));
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.text(valor).last);
  await tester.pumpAndSettle();
}

Future<void> _ok(WidgetTester tester) async {
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('escolhe a letra dos títulos e as barras; o OK devolve um bloco versão 2', (tester) async {
    final r = await _abrir(tester);
    await _escolher(tester, 'fonte-titulos', 'Fraunces');
    await _escolher(tester, 'barra-topo.fundo', 'primary');
    await _escolher(tester, 'barra-topo.texto', 'onPrimary');
    await _ok(tester);
    final b = r()!.block!;
    expect(b.titleFontFamily, 'Fraunces');
    expect(b.bars, {'topo.fundo': 'primary', 'topo.texto': 'onPrimary'});
    expect((b.toJson() as Map)['versao'], 2);
  });

  testWidgets('a lista da letra dos títulos só tem as famílias de assets/fonts', (tester) async {
    await _abrir(tester);
    await tester.tap(find.byKey(const ValueKey('fonte-titulos')));
    await tester.pumpAndSettle();
    expect(find.text('Fraunces'), findsWidgets);
    expect(find.text('Geist'), findsWidgets);
    expect(find.text('A do texto'), findsWidgets);
  });

  testWidgets('uma família que falta em assets/fonts avisa e fica, e os títulos caem na letra do texto',
      (tester) async {
    final r = await _abrir(tester, block: ProjectTheme(titleFontFamily: 'Lora'));
    expect(find.byKey(const ValueKey('fonte-titulos-falta')), findsOneWidget);
    expect(find.textContaining('Lora não está em assets/fonts'), findsOneWidget);
    final titulo = tester.widget<Text>(find.byKey(const ValueKey('amostra-titulo-Claro')));
    final estilo = DefaultTextStyle.of(tester.element(find.byKey(const ValueKey('amostra-titulo-Claro')))).style
        .merge(titulo.style);
    expect(estilo.fontFamilyFallback, ['Geist']);
    await _ok(tester);
    expect(r()!.block!.titleFontFamily, 'Lora');
  });

  testWidgets('as amostras mostram a letra dos títulos e a barra de topo com o papel escolhido', (tester) async {
    await _abrir(tester, block: ProjectTheme(titleFontFamily: 'Fraunces', bars: {'topo.fundo': 'tertiary'}));
    expect(find.byKey(const ValueKey('fonte-titulos-falta')), findsNothing);
    final ctx = tester.element(find.byKey(const ValueKey('amostra-titulo-Claro')));
    final t = Theme.of(ctx);
    expect(t.textTheme.headlineSmall?.fontFamily, 'Fraunces');
    expect(t.appBarTheme.backgroundColor, t.colorScheme.tertiary);
    final bar = tester.widget<Material>(find.descendant(
        of: find.byKey(const ValueKey('amostra-topo-Claro')), matching: find.byType(Material)).first);
    expect(bar.color, t.colorScheme.tertiary);
  });

  testWidgets('com a letra dos títulos ou as barras, o diálogo diz que o tema fica calculado no arranque',
      (tester) async {
    await _abrir(tester);
    expect(find.byKey(const ValueKey('nota-arranque')), findsNothing);
    await _escolher(tester, 'barra-navegacao.indicador', 'primaryContainer');
    expect(find.byKey(const ValueKey('nota-arranque')), findsOneWidget);
    expect(find.textContaining('aplicarTema()'), findsOneWidget);
  });

  testWidgets('uma barra com texto e fundo do mesmo papel avisa do contraste', (tester) async {
    await _abrir(tester, block: ProjectTheme(bars: {'topo.fundo': 'primary', 'topo.texto': 'primary'}));
    expect(find.textContaining('primary sobre primary'), findsWidgets);
  });

  testWidgets('voltar tudo a Herdada/A do texto não deixa bloco', (tester) async {
    final r = await _abrir(tester, block: ProjectTheme(titleFontFamily: 'Fraunces', bars: {'navegacao.fundo': 'surface'}));
    await _escolher(tester, 'fonte-titulos', 'A do texto');
    await _escolher(tester, 'barra-navegacao.fundo', 'Herdada');
    await _ok(tester);
    expect(r()!.block, isNull);
  });
}
