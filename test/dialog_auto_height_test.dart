// Formulário em modo de diálogo: com DialogAutoHeight o showModal fica com a altura do
// conteúdo (curto, comprido a deslizar, letra grande) e o Caption como título de diálogo.
import 'dart:async';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderCustomMultiChildLayoutBox;
import 'package:flutter_test/flutter_test.dart';

/// Um diálogo como um AlertDialog: título, [lines] linhas de texto num TFlowPanel alClient e
/// uma linha de botões alBottom encostados à direita.
TForm _dialog({int lines = 2, bool auto = true}) {
  final f = TForm()
    ..name = 'FormDlg'
    ..caption = 'Apagar o estudo?'
    ..width = 320
    ..height = 500
    ..dialogAutoHeight = auto;
  final body = f.add(
    TFlowPanel()
      ..name = 'Body'
      ..align = TAlign.alClient
      ..padding = 24
      ..gap = 8,
  );
  for (var i = 0; i < lines; i++) {
    body.add(
      TLabel()
        ..caption = 'Linha $i'
        ..setBounds(0, 0, 200, 20),
    );
  }
  final actions = f.add(
    TFlowPanel()
      ..name = 'Actions'
      ..align = TAlign.alBottom
      ..direction = TFlowDirection.fdRow
      ..justify = TFlowJustify.fjEnd
      ..padding = 8
      ..gap = 8
      ..setBounds(0, 440, 320, 60),
  );
  actions.add(
    TButton()
      ..name = 'BtnCancel'
      ..caption = 'Cancelar'
      ..style = TButtonStyle.bsText
      ..setBounds(0, 0, 90, 36)
      ..onClick = (_) => f.close(false),
  );
  actions.add(
    TButton()
      ..name = 'BtnOk'
      ..caption = 'Apagar'
      ..setBounds(0, 0, 90, 36)
      ..onClick = (_) => f.close(true),
  );
  return f;
}

Future<void> _host(WidgetTester tester, {double scale = 1}) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: radNavigatorKey,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: const Scaffold(body: SizedBox.expand()),
    ),
  );
}

Rect _dialogRect(WidgetTester tester) => tester.getRect(find.byType(TFormView));

void main() {
  for (final helper in ['', 'Indique o apelido']) {
    testWidgets('o diálogo inclui todo o TEdit natural no fundo, ajuda "$helper"', (tester) async {
      await _host(tester);
      final form = TForm()
        ..width = 320
        ..m3Metrics = true
        ..titleBar = false
        ..dialogAutoHeight = true;
      form.add(TEdit()
        ..top = 40
        ..width = 280
        ..flutterMetrics = true
        ..helperText = helper);
      final result = form.showModal();
      await tester.pumpAndSettle();
      final field = tester.getRect(find.byType(TextField));
      expect(field.bottom, closeTo(_dialogRect(tester).bottom, 0.1));
      final layout = tester.renderObject<RenderCustomMultiChildLayoutBox>(
        find.ancestor(
          of: find.byType(TextField),
          matching: find.byWidgetPredicate((w) => w is CustomMultiChildLayout),
        ).first,
      );
      expect(layout.getDryLayout(layout.constraints), layout.size);
      if (helper.isNotEmpty) expect(tester.getRect(find.text(helper)).bottom, lessThanOrEqualTo(field.bottom));
      form.close(true);
      await tester.pumpAndSettle();
      await result;
    });
  }

  testWidgets('conteúdo curto: o diálogo tem a altura do conteúdo, com título e botões à direita', (tester) async {
    await _host(tester);
    final f = _dialog();
    final result = f.showModal();
    await tester.pumpAndSettle();

    final r = _dialogRect(tester);
    expect(r.width, 320);
    expect(r.height, lessThan(300), reason: 'não usa os 500 do desenho');
    expect(r.height, greaterThan(150));
    expect(tester.takeException(), isNull);

    // O título é o Caption, em letra de título, sem barra nem seta de voltar.
    expect(find.byType(AppBar), findsNothing);
    final title = tester.widget<Text>(find.text('Apagar o estudo?'));
    expect(title.style?.fontSize, Theme.of(tester.element(find.byType(TFormView))).textTheme.headlineSmall?.fontSize);
    expect(tester.getTopLeft(find.text('Apagar o estudo?')), r.topLeft + const Offset(24, 24));

    // Ordem: título, corpo, botões; os botões encostados à direita e ao fundo.
    expect(
      tester.getTopLeft(find.text('Linha 0')).dy,
      greaterThan(tester.getBottomLeft(find.text('Apagar o estudo?')).dy),
    );
    final ok = tester.getRect(find.ancestor(of: find.text('Apagar'), matching: find.byType(ElevatedButton)));
    expect(ok.right, r.right - 8);
    expect(ok.top, greaterThan(tester.getBottomLeft(find.text('Linha 1')).dy));
    expect(ok.bottom, lessThanOrEqualTo(r.bottom));

    await tester.tap(find.text('Apagar'));
    await tester.pumpAndSettle();
    expect(await result, true);
    expect(find.byType(TFormView), findsNothing);
  });

  testWidgets('widget() de um formulário em modo de diálogo: a mesma janela do showModal, ao centro', (tester) async {
    // Primeiro pelo showModal, para comparar.
    await _host(tester);
    unawaited(_dialog().showModal());
    await tester.pumpAndSettle();
    final modal = _dialogRect(tester);
    // Depois posto numa página, como o AlertDialog do original.
    await tester.pumpWidget(MaterialApp(home: Material(child: _dialog().widget())));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    final r = _dialogRect(tester);
    expect(r, modal);
    expect(r.center, const Offset(400, 300));
    expect(find.byType(AppBar), findsNothing);
    expect(tester.getTopLeft(find.text('Apagar o estudo?')), r.topLeft + const Offset(24, 24));
  });

  testWidgets('widget() sem DialogAutoHeight: a página de sempre (barra de título em cima)', (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: _dialog(auto: false).widget()));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(find.byType(AppBar), findsOneWidget);
    expect(tester.getRect(find.byType(TFormView)), const Rect.fromLTWH(0, 0, 800, 600));
  });

  testWidgets('conteúdo comprido: o diálogo para na altura do ecrã, o corpo desliza e os botões ficam à vista', (
    tester,
  ) async {
    await _host(tester);
    final f = _dialog(lines: 60);
    f.showModal();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final r = _dialogRect(tester);
    expect(r.height, lessThanOrEqualTo(600));
    expect(r.height, greaterThan(450));
    expect(r.top, greaterThanOrEqualTo(0));
    final ok = tester.getRect(find.ancestor(of: find.text('Apagar'), matching: find.byType(ElevatedButton)));
    expect(ok.bottom, lessThanOrEqualTo(r.bottom));
    expect(find.text('Apagar o estudo?').hitTestable(), findsOneWidget);

    // A última linha só aparece depois de deslizar.
    expect(find.text('Linha 59').hitTestable(), findsNothing);
    await tester.drag(find.text('Linha 3'), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(find.text('Linha 59').hitTestable(), findsOneWidget);
    expect(find.text('Apagar').hitTestable(), findsOneWidget);
  });

  testWidgets('letra grande: o diálogo cresce com o texto, sem transbordar', (tester) async {
    await _host(tester);
    final small = _dialog(lines: 4);
    small.showModal();
    await tester.pumpAndSettle();
    final h1 = _dialogRect(tester).height;
    small.close();
    await tester.pumpAndSettle();

    await _host(tester, scale: 2);
    final big = _dialog(lines: 4);
    big.showModal();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final r = _dialogRect(tester);
    expect(r.height, greaterThan(h1 + 40));
    expect(r.height, lessThanOrEqualTo(600));
    expect(tester.getRect(find.text('Linha 3')).bottom, lessThan(tester.getRect(find.text('Apagar')).top));

    // Letra grande e conteúdo comprido: continua a caber, a deslizar.
    big.close();
    await tester.pumpAndSettle();
    final long = _dialog(lines: 40);
    long.showModal();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(_dialogRect(tester).height, lessThanOrEqualTo(600));
    expect(find.text('Apagar').hitTestable(), findsOneWidget);
  });

  testWidgets('um TScrollBox ao meio também fica com a altura do conteúdo', (tester) async {
    await _host(tester);
    final f = TForm()
      ..caption = 'Título'
      ..width = 300
      ..height = 500
      ..dialogAutoHeight = true;
    final box = f.add(TScrollBox()..align = TAlign.alClient);
    for (var i = 0; i < 3; i++) {
      box.add(
        TLabel()
          ..caption = 'Item $i'
          ..setBounds(0, 0, 100, 20),
      );
    }
    f.showModal();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(_dialogRect(tester).height, lessThan(250));
  });

  testWidgets('filhos em posições absolutas: a altura é o fundo do filho mais baixo', (tester) async {
    await _host(tester);
    final f = TForm()
      ..titleBar = false
      ..width = 300
      ..height = 500
      ..dialogAutoHeight = true;
    f.add(
      TLabel()
        ..caption = 'Em cima'
        ..autoSize = false
        ..setBounds(10, 10, 100, 20),
    );
    f.add(
      TButton()
        ..caption = 'Em baixo'
        ..setBounds(10, 100, 100, 40),
    );
    f.showModal();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final r = _dialogRect(tester);
    expect(r.height, 140);
    expect(tester.getRect(find.byType(ElevatedButton)).bottom, r.bottom);
  });

  testWidgets('desligado, o showModal fica como era: Width e Height do desenho, com barra', (tester) async {
    await _host(tester);
    final f = _dialog(auto: false);
    f.showModal();
    await tester.pumpAndSettle();
    expect(_dialogRect(tester).size, const Size(320, 544));
    expect(find.byType(AppBar), findsOneWidget);
  });

  test('metadados, ajuda e código gerado', () {
    final p = formMeta.props.firstWhere((p) => p.key == 'DialogAutoHeight');
    expect(p.def, false);
    expect(propHelp('TForm', 'DialogAutoHeight', lang: 'pt'), isNotEmpty);
    expect(propHelp('TForm', 'DialogAutoHeight', lang: 'en'), isNotEmpty);
    final root = newFormModel('Form1')..props['DialogAutoHeight'] = true;
    expect(generateFormBase(root), contains('dialogAutoHeight = true'));
  });
}
