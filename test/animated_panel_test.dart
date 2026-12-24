// Fila 11/32 — um painel com animações implícitas.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderAnimatedOpacity;
import 'package:flutter_test/flutter_test.dart';

import 'support/palette_icon.dart';

const _half = Duration(milliseconds: 150);

TWinControl _panel(TForm form) => form.add(createRuntime('TAnimatedPanel') as TWinControl)
  ..setBounds(10, 20, 200, 80)
  ..color = Colors.black;

Future<void> _show(WidgetTester tester, TForm f) async {
  await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

void main() {
  checkPaletteIcon('TAnimatedPanel', 'Layout', 'animation_outlined');

  test('o painel tem exemplo, curvas, gerador e Ajuda nos dois idiomas', () {
    final meta = metaOf('TAnimatedPanel');
    expect(meta.container, isTrue);
    expect(meta.prop('Duration')!.def, 300);
    expect(meta.prop('Padding')!.def, 0);
    expect(meta.prop('Curve')!.def, 'pcLinear');
    expect(radEnumNames[meta.prop('Curve')!.enumType], ['pcLinear', 'pcEaseInOut', 'pcEaseOut', 'pcDecelerate']);
    final model = decodeForm(File('Docs/exemplos/FormAnimatedPanel.rform').readAsStringSync());
    final code = generateFormBase(model);
    expect(code, contains('TAnimatedPanel()'));
    expect(code, contains('..curve = TPanelCurve.pcEaseInOut'));
    expect(code, contains('..duration = 450'));
    expect(encodeForm(decodeForm(encodeForm(model))), encodeForm(model));
    for (final lang in ['pt', 'en']) {
      final help = referenceMarkdown(meta.type, lang: lang)!;
      expect(help, contains('AnimatedSwitcher'));
      expect(help, contains(lang == 'pt' ? '## Exemplo' : '## Example'));
    }
  });

  testWidgets('a meio dos 300 ms interpola tamanho, cor, opacidade e margem interna', (tester) async {
    final f = TForm()..titleBar = false;
    final p = _panel(f);
    p.add(TLabel()..caption = 'Dentro');
    await _show(tester, f);
    final box = find.byType(AnimatedContainer);
    final start = tester.getTopLeft(find.text('Dentro'));
    p
      ..setBounds(10, 20, 300, 160)
      ..color = Colors.white
      ..opacity = 0.4
      ..setProperty('padding', 20.0);
    await tester.pump();
    await tester.pump(_half);
    expect(tester.getSize(box), const Size(250, 120));
    expect(tester.getTopLeft(find.text('Dentro')) - start, const Offset(10, 10));
    final opacity = tester.renderObject<RenderAnimatedOpacity>(find.byType(AnimatedOpacity));
    expect(opacity.opacity.value, closeTo(0.7, 0.01));
    final colors = tester.widgetList<DecoratedBox>(find.descendant(of: box, matching: find.byType(DecoratedBox)));
    expect(colors.map((c) => (c.decoration as BoxDecoration).color), contains(Color.lerp(Colors.black, Colors.white, .5)));
    await tester.pumpAndSettle();
    expect(tester.getSize(box), const Size(300, 160));
  });

  testWidgets('Visible esbate antes de sair e volta a aparecer gradualmente', (tester) async {
    final f = TForm()..titleBar = false;
    final p = _panel(f);
    p.add(TLabel()..caption = 'Visível');
    await _show(tester, f);
    for (final show in [false, true]) {
      p.visible = show;
      await tester.pump();
      await tester.pump();
      await tester.pump(_half);
      final opacity = tester.renderObject<RenderAnimatedOpacity>(find.byType(AnimatedOpacity));
      expect(opacity.opacity.value, closeTo(.5, .01));
      await tester.pumpAndSettle();
      expect(find.text('Visível'), show ? findsOneWidget : findsNothing);
    }
  });

  testWidgets('o filho anterior permanece durante o fade e depois sai', (tester) async {
    final f = TForm()..titleBar = false;
    final p = _panel(f);
    final a = p.add(TLabel()..caption = 'Antes');
    final b = p.add(TLabel()..caption = 'Depois'..visible = false);
    await _show(tester, f);
    expect(find.text('Depois'), findsNothing);
    a.visible = false;
    b.visible = true;
    await tester.pump();
    await tester.pump(_half);
    for (final text in ['Antes', 'Depois']) {
      final fade = find.ancestor(of: find.text(text), matching: find.byType(FadeTransition));
      expect(tester.widget<FadeTransition>(fade.first).opacity.value, closeTo(.5, .01));
    }
    await tester.pumpAndSettle();
    expect(find.text('Antes'), findsNothing);
    expect(find.text('Depois'), findsOneWidget);
  });

  testWidgets('trocas rápidas mantêm uma única cópia de cada filho e o estado do irmão', (tester) async {
    final f = TForm()..titleBar = false;
    final p = _panel(f);
    p.add(TLabel()..caption = 'Fixo');
    final a = p.add(TLabel()..caption = 'Primeiro');
    final b = p.add(TLabel()..caption = 'Segundo'..visible = false);
    await _show(tester, f);
    final fixed = tester.element(find.text('Fixo'));
    for (final show in [false, true]) {
      a.visible = show;
      b.visible = !show;
      await tester.pump();
      await tester.pump(_half);
      expect(tester.element(find.text('Fixo')), same(fixed));
      expect(find.text('Primeiro'), findsOneWidget);
      expect(find.text('Segundo'), findsOneWidget);
    }
    await tester.pumpAndSettle();
    expect(find.text('Segundo'), findsNothing);
  });

  testWidgets('respeita o ritmo, a duração e o modo imediato', (tester) async {
    final f = TForm()..titleBar = false;
    final p = _panel(f) as TAnimatedPanel;
    p..curve = TPanelCurve.pcDecelerate..duration = 600;
    await _show(tester, f);
    p.width = 360;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final box = find.byType(AnimatedContainer);
    expect(tester.getSize(box).width, closeTo(320, .01));
    await tester.pumpAndSettle();
    p..duration = 0..width = 180;
    await tester.pump();
    expect(tester.getSize(box).width, 180);
    p.visible = false;
    await tester.pump();
    expect(box, findsNothing);
  });

  testWidgets('interromper a entrada liberta o espaço sem esperar por um fade inexistente', (tester) async {
    final f = TForm()..titleBar = false;
    final p = _panel(f)..visible = false;
    await _show(tester, f);
    p.visible = true;
    await tester.pump();
    p.visible = false;
    await tester.pumpAndSettle();
    expect(find.byType(AnimatedContainer), findsNothing);
  });

  testWidgets('um painel alLeft liberta espaço gradualmente para o alClient', (tester) async {
    final f = TForm()..titleBar = false;
    final p = _panel(f)..align = TAlign.alLeft;
    f.add(TLabel()..caption = 'Vizinho'..align = TAlign.alClient);
    await _show(tester, f);
    p.width = 100;
    await tester.pump();
    await tester.pump(_half);
    expect(tester.getTopLeft(find.text('Vizinho')).dx, 150);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Vizinho')).dx, 100);
  });
}
