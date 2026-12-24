// O fundo do formulário com a cor por omissão: num tema Material é a cor de fundo do tema (a do
// Scaffold), como os estilos da VCL fazem ao clBtnFace; no tema clássico fica o cinzento de sempre.
// O designer pinta o mesmo que a execução, e o título grande deixa de fazer emenda por baixo da barra.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, TForm f, {ThemeMode mode = ThemeMode.light}) async {
  tester.view.physicalSize = const Size(400, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      darkTheme: radTheme(brightness: Brightness.dark),
      themeMode: mode,
      home: TFormView(form: f),
    ),
  );
  await tester.pumpAndSettle();
}

/// A cor pintada pelo Scaffold do formulário (o seu Material de fundo).
Color? _formBackground(WidgetTester tester) =>
    tester.widget<Material>(find.descendant(of: find.byType(Scaffold), matching: find.byType(Material)).first).color;

ThemeData _theme(WidgetTester tester) => Theme.of(tester.element(find.byType(Scaffold)));

TForm _form() => TForm()
  ..caption = 'Fundo'
  ..width = 400
  ..height = 500;

void main() {
  testWidgets('tema Material claro: a cor por omissão é a de fundo do tema, não o clBtnFace', (tester) async {
    await _show(tester, _form());
    final t = _theme(tester);
    expect(_formBackground(tester), t.scaffoldBackgroundColor);
    expect(_formBackground(tester), t.colorScheme.surface);
    expect(_formBackground(tester), isNot(clBtnFace));
  });

  testWidgets('tema Material escuro: a de fundo do tema, como já era', (tester) async {
    await _show(tester, _form(), mode: ThemeMode.dark);
    expect(_formBackground(tester), _theme(tester).colorScheme.surface);
  });

  testWidgets('uma cor dada no formulário continua a mandar', (tester) async {
    await _show(tester, _form()..color = clBtnFace);
    expect(_formBackground(tester), clBtnFace);
    await _show(tester, _form()..color = clCream);
    expect(_formBackground(tester), clCream);
  });

  testWidgets('tema clássico: o cinzento de sempre', (tester) async {
    radStyle = TRadStyle.rsClassic;
    addTearDown(() => radStyle = TRadStyle.rsMaterial);
    await _show(tester, _form());
    expect(_formBackground(tester), clClassicFace);
  });

  testWidgets('título grande no tema claro: o cabeçalho e o corpo têm a mesma cor (sem emenda)', (tester) async {
    final f = _form()..largeTitle = TLargeTitle.ltLarge;
    await _show(tester, f);
    final header = tester.widget<Material>(find.byKey(const ValueKey('rad-large-title'))).color;
    expect(header, _formBackground(tester));
  });

  testWidgets('designer: o formulário com a cor por omissão pinta o mesmo que a execução', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1');
    ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
    await tester.pumpWidget(
      MaterialApp(
        theme: ideTheme(),
        home: StudioPage(ctl: ctl),
      ),
    );
    await tester.pumpAndSettle();
    final client = tester.widget<Material>(
      find.ancestor(of: find.byType(RadLayout).first, matching: find.byType(Material)).first,
    );
    expect(client.color, radTheme().scaffoldBackgroundColor);
    expect(client.color, isNot(clBtnFace));
  });

  test('o .rform e o código gerado não mudam: a cor por omissão não se grava', () {
    final f = newFormModel('Form1');
    expect(f.toJson()['props'], isNot(contains('Color')));
    expect(generateFormBase(f), isNot(contains('color =')));
  });
}
