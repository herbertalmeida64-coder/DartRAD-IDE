// TColorDialog: a caixa de escolha de cor (como no Delphi), não visual, sem pacotes.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<TColorDialog> _show(WidgetTester tester, {Size size = const Size(800, 600)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()..caption = 'Teste';
  final dlg = f.add(TColorDialog()..name = 'ColorDialog1');
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: radNavigatorKey,
      theme: radTheme(),
      home: TFormView(form: f),
    ),
  );
  await tester.pumpAndSettle();
  return dlg;
}

void main() {
  testWidgets('execute(): escolher uma amostra e OK devolve true e muda a cor', (tester) async {
    final dlg = await _show(tester);
    expect(dlg.color, clBlack, reason: 'a cor inicial é preto, como no Delphi');
    dlg.title = 'Cor do fundo';
    bool? result;
    dlg.execute().then((r) => result = r);
    await tester.pumpAndSettle();
    expect(find.text('Cor do fundo'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('color-swatch-FF0000')));
    await tester.pumpAndSettle();
    // A caixa do hexadecimal acompanha a amostra escolhida.
    expect(tester.widget<TextField>(find.byKey(const ValueKey('color-hex'))).controller!.text, '#FF0000');
    expect(result, isNull, reason: 'só fecha com OK');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
    expect(dlg.color.toARGB32(), 0xFFFF0000);
    expect(find.byKey(const ValueKey('color-hex')), findsNothing);
  });

  testWidgets('Cancelar (ou fechar por fora) devolve false e a cor fica como estava', (tester) async {
    final dlg = await _show(tester);
    dlg.color = clNavy;
    bool? result;
    dlg.execute().then((r) => result = r);
    await tester.pumpAndSettle();
    // Abre na cor atual.
    expect(tester.widget<TextField>(find.byKey(const ValueKey('color-hex'))).controller!.text, '#000080');
    await tester.tap(find.byKey(const ValueKey('color-swatch-FF0000')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
    expect(dlg.color, clNavy);

    result = null;
    dlg.execute().then((r) => result = r);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(result, isFalse);
    expect(dlg.color, clNavy);
  });

  testWidgets('escrever o hexadecimal; um valor inválido desliga o OK', (tester) async {
    final dlg = await _show(tester);
    bool? result;
    dlg.execute().then((r) => result = r);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('color-hex')), 'xyz');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'OK')).onPressed, isNull);

    await tester.enterText(find.byKey(const ValueKey('color-hex')), '336699');
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
    expect(dlg.color.toARGB32(), 0xFF336699);
  });

  testWidgets('os deslizantes R, G e B acertam a cor; textos dos botões mudam-se', (tester) async {
    final dlg = await _show(tester);
    dlg
      ..okCaption = 'Apply'
      ..cancelCaption = 'Back';
    bool? result;
    dlg.execute().then((r) => result = r);
    await tester.pumpAndSettle();
    expect(find.text('Back'), findsOneWidget);
    // Toque no fim do deslizante do vermelho: R = 255.
    final r = tester.getRect(find.byKey(const ValueKey('color-slider-R')));
    await tester.tapAt(Offset(r.right - 2, r.center.dy));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byKey(const ValueKey('color-hex'))).controller!.text, '#FF0000');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
    expect(dlg.color.toARGB32(), 0xFFFF0000);
  });

  testWidgets('cabe num telemóvel estreito sem transbordar', (tester) async {
    final dlg = await _show(tester, size: const Size(320, 480));
    dlg.execute();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
  });

  testWidgets('janela baixa (520 × 360): os deslizantes e o hexadecimal estão à vista, sem rolar', (tester) async {
    final dlg = await _show(tester, size: const Size(520, 360));
    bool? result;
    dlg.execute().then((r) => result = r);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (final k in ['color-slider-R', 'color-slider-G', 'color-slider-B', 'color-hex', 'color-swatch-FF0000']) {
      expect(find.byKey(ValueKey(k)).hitTestable(), findsOneWidget, reason: '$k tem de se ver ao abrir');
    }
    final g = tester.getRect(find.byKey(const ValueKey('color-slider-G')));
    await tester.tapAt(Offset(g.right - 2, g.center.dy));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
    expect(dlg.color.toARGB32(), 0xFF00FF00);
  });

  testWidgets('telemóvel pequeno (320 × 480): a barra de rolar vê-se e chega-se aos deslizantes', (tester) async {
    final dlg = await _show(tester, size: const Size(320, 480));
    bool? result;
    dlg.execute().then((r) => result = r);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // O conteúdo não cabe todo: a barra de rolar fica sempre à vista para se saber que há mais.
    final bar = tester.widget<Scrollbar>(find.byType(Scrollbar));
    expect(bar.thumbVisibility, isTrue);
    final slider = find.byKey(const ValueKey('color-slider-B'));
    await tester.ensureVisible(slider);
    await tester.pumpAndSettle();
    expect(slider.hitTestable(), findsOneWidget);
    final b = tester.getRect(slider);
    await tester.tapAt(Offset(b.right - 2, b.center.dy));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('color-hex')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byKey(const ValueKey('color-hex'))).controller!.text, '#0000FF');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
    expect(dlg.color.toARGB32(), 0xFF0000FF);
  });

  testWidgets('IDE: está na paleta System e o código gerado leva a cor e o título', (tester) async {
    expect(radMeta['TColorDialog']?.page, 'System');
    expect(radMeta['TColorDialog']!.nonVisual, isTrue);
    expect(radMeta['TColorDialog']!.unit, isNull, reason: 'vai no runtime principal, sem pacotes');

    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1');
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

    ctl.setTool('TColorDialog');
    await tester.tapAt(tester.getTopLeft(find.byType(RadLayout).first) + const Offset(300, 200));
    await tester.pumpAndSettle();
    final c = ctl.selected!;
    expect(c.type, 'TColorDialog');
    expect(c.name, 'ColorDialog1');
    expect(tester.takeException(), isNull);

    ctl.setProp(c, c.meta.prop('Color')!, 'clRed');
    ctl.setProp(c, c.meta.prop('Title')!, 'Cor do texto');
    await tester.pumpAndSettle();
    final code = generateFormBase(ctl.active!.root);
    expect(code, contains('colorDialog1 = TColorDialog()'));
    expect(code, contains('..color = clRed'));
    expect(code, contains("..title = 'Cor do texto';"));
  });
}
