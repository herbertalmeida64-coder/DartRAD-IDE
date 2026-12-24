// TPageControl: barra das abas limitada e centrada (TabBarMaxWidth) e abas a repartirem a
// largura por igual (TabsFill), como a TabBar do Flutter. Mede as posições a 1280 px, na
// execução e no designer.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, TForm f, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      home: TFormView(form: f),
    ),
  );
  await tester.pumpAndSettle();
}

/// O retângulo do separador com este texto (a zona que recebe o toque).
Rect _tab(WidgetTester tester, String caption) =>
    tester.getRect(find.ancestor(of: find.text(caption), matching: find.byType(GestureDetector)).first);

TPageControl _musica(TForm f) {
  final pc = f.add(TPageControl()..align = TAlign.alClient);
  for (final c in ['Hinos', 'Salmos', 'Cânticos']) {
    pc.add(TTabSheet()..caption = c);
  }
  return pc;
}

void main() {
  testWidgets('faixa das abas da Música: 62 px de altura, barra de 20 a 380 a 400 px e de 364 a 916 a 1280', (
    tester,
  ) async {
    final f = TForm()..titleBar = false;
    final pc = _musica(f)
      ..tabBarHeight = 40
      ..tabBarMarginTop = 12
      ..tabBarMarginBottom = 10
      ..tabBarMargin = 20
      ..tabBarMaxWidth = 552
      ..tabsFill = true;
    pc.pages[0].add(
      TLabel()
        ..caption = 'conteúdo'
        ..align = TAlign.alTop,
    );
    await _show(tester, f, const Size(400, 720));
    var a = _tab(tester, 'Hinos');
    expect(a.left, 20);
    expect(_tab(tester, 'Cânticos').right, 380);
    expect(a.top, 12);
    expect(a.height, 40);
    // A página começa por baixo da faixa: 12 + 40 + 10 = 62 (mais 2 px do contorno da página).
    expect(tester.getTopLeft(find.text('conteúdo')).dy, 64);

    await _show(tester, f, const Size(1280, 720));
    a = _tab(tester, 'Hinos');
    expect(a.left, 364);
    expect(_tab(tester, 'Cânticos').right, 916);
    expect(a.top, 12);
    expect(a.height, 40);
    expect(tester.getTopLeft(find.text('conteúdo')).dy, 64);
  });

  testWidgets('a página começa 2 px abaixo da faixa Material de 48 ou dos 28 explícitos', (tester) async {
    final f = TForm()..m3Metrics = true..titleBar = false;
    final pc = _musica(f);
    pc.pages[0].add(
      TLabel()
        ..caption = 'conteúdo'
        ..align = TAlign.alTop,
    );
    await _show(tester, f, const Size(400, 720));
    expect(_tab(tester, 'Hinos').top, 0);
    expect(_tab(tester, 'Hinos').height, 48);
    expect(tester.getTopLeft(find.text('conteúdo')).dy, 50);

    pc.tabBarHeight = 28;
    await tester.pumpAndSettle();
    expect(_tab(tester, 'Hinos').height, 28);
    expect(tester.getTopLeft(find.text('conteúdo')).dy, 30);
  });

  testWidgets('TabBarMargin = 20 com TabBarMaxWidth = 552: 20 a 380 a 400 px, 364 a 916 a 1280 px', (tester) async {
    final f = TForm()..titleBar = false;
    _musica(f)
      ..tabBarMargin = 20
      ..tabBarMaxWidth = 552
      ..tabsFill = true;
    await _show(tester, f, const Size(400, 720));
    expect(_tab(tester, 'Hinos').left, 20);
    expect(_tab(tester, 'Cânticos').right, 380);
    expect(_tab(tester, 'Salmos').width, 120);

    await _show(tester, f, const Size(1280, 720));
    expect(_tab(tester, 'Hinos').left, 364);
    expect(_tab(tester, 'Cânticos').right, 916);
  });

  testWidgets('TabBarMargin sem TabsFill nem máximo: as abas começam depois da margem', (tester) async {
    final f = TForm()..titleBar = false;
    _musica(f).tabBarMargin = 16;
    await _show(tester, f, const Size(400, 720));
    expect(_tab(tester, 'Hinos').left, 16);
  });

  testWidgets('por omissão: abas encostadas à esquerda, com a largura do texto', (tester) async {
    final f = TForm()..titleBar = false;
    _musica(f);
    await _show(tester, f, const Size(1280, 720));
    final a = _tab(tester, 'Hinos'), b = _tab(tester, 'Salmos'), c = _tab(tester, 'Cânticos');
    expect(a.left, 0);
    expect(b.left, a.right);
    expect(c.left, b.right);
    expect(c.right, lessThan(400));
    expect(a.width, isNot(c.width));
  });

  testWidgets('TabBarMaxWidth = 552 e TabsFill a 1280 px: barra de 364 a 916, três abas de 184', (tester) async {
    final f = TForm()..titleBar = false;
    final pc = _musica(f)
      ..tabBarMaxWidth = 552
      ..tabsFill = true;
    pc.pages[0].add(
      TEdit()
        ..text = 'conteúdo'
        ..align = TAlign.alTop,
    );
    await _show(tester, f, const Size(1280, 720));
    final a = _tab(tester, 'Hinos'), b = _tab(tester, 'Salmos'), c = _tab(tester, 'Cânticos');
    expect(a.left, 364);
    expect(c.right, 916);
    expect([a.width, b.width, c.width], [184, 184, 184]);
    expect(a.height, TPageControl.tabHeight);
    // O texto fica ao meio da aba.
    expect(tester.getCenter(find.text('Salmos')).dx, closeTo(640, 0.5));
    // A página continua à largura toda.
    expect(tester.getSize(find.byType(TextField)).width, greaterThan(1200));

    // Tocar numa aba muda de página.
    await tester.tap(find.text('Cânticos'));
    await tester.pumpAndSettle();
    expect(pc.activePageIndex, 2);

    // Janela mais estreita do que o limite: a barra ocupa a largura toda.
    await _show(tester, f, const Size(360, 720));
    expect(_tab(tester, 'Hinos').left, 0);
    expect(_tab(tester, 'Cânticos').right, 360);
    expect(_tab(tester, 'Salmos').width, 120);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TabBarMaxWidth sem TabsFill: barra centrada, abas com a largura do texto', (tester) async {
    final f = TForm()..titleBar = false;
    _musica(f).tabBarMaxWidth = 552;
    await _show(tester, f, const Size(1280, 720));
    final a = _tab(tester, 'Hinos'), c = _tab(tester, 'Cânticos');
    expect(a.left, 364);
    expect(c.right, lessThan(916));
  });

  testWidgets('TabsFill sem limite: as abas repartem a largura do componente', (tester) async {
    final f = TForm()..titleBar = false;
    _musica(f).tabsFill = true;
    await _show(tester, f, const Size(1200, 720));
    expect(_tab(tester, 'Hinos'), const Rect.fromLTWH(0, 0, 400, TPageControl.tabHeight));
    expect(_tab(tester, 'Cânticos').right, 1200);
  });

  testWidgets('estilo clássico: as mesmas posições', (tester) async {
    addTearDown(() => radStyle = TRadStyle.rsMaterial);
    radStyle = TRadStyle.rsClassic;
    final f = TForm()..titleBar = false;
    _musica(f)
      ..tabBarMaxWidth = 552
      ..tabsFill = true;
    await _show(tester, f, const Size(1280, 720));
    expect(_tab(tester, 'Hinos').left, 364);
    expect(_tab(tester, 'Cânticos').right, 916);
    expect(tester.takeException(), isNull);
  });

  testWidgets('designer: desenha igual à execução e o código gerado leva as duas propriedades', (tester) async {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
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
    final origin = tester.getTopLeft(find.byType(RadLayout).first);
    ctl.setTool('TPageControl');
    await tester.tapAt(origin + const Offset(16, 16));
    await tester.pumpAndSettle();
    final CompModel pc = ctl.selected!;
    expect(pc.meta.prop('TabBarMaxWidth')!.def, 0);
    expect(pc.meta.prop('TabsFill')!.def, false);
    // Por omissão nada se grava nem se gera.
    expect(generateFormBase(ctl.active!.root), isNot(contains('tabsFill')));

    ctl.setProp(pc, pc.meta.prop('TabBarMaxWidth')!, 200);
    ctl.setProp(pc, pc.meta.prop('TabsFill')!, true);
    await tester.pumpAndSettle();
    final left = origin.dx + (pc.props['Left'] as num) + ((pc.props['Width'] as num) - 200) / 2;
    final a = _tab(tester, 'TabSheet1'), b = _tab(tester, 'TabSheet2');
    expect(a.left, closeTo(left, 0.01));
    expect([a.width, b.width], [100, 100]);
    expect(b.right, closeTo(left + 200, 0.01));

    final code = generateFormBase(ctl.active!.root);
    expect(code, contains('..tabBarMaxWidth = 200'));
    expect(code, contains('..tabsFill = true'));
    expect(tester.takeException(), isNull);
  });
}
