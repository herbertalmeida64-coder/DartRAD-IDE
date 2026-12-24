// Animações implícitas (m7-importador-100-8, o lado do runtime): AnimationDuration e AnimationCurve
// em todos os controlos, como o duration e o curve dos widgets Animated… do Flutter. Com uma
// duração, a mudança da Opacity anima-se (o AnimatedOpacity) e a da caixa dos painéis também (o
// AnimatedContainer: cor, cantos, contorno, sombra e margem). 0 (a omissão): muda de uma vez, como
// sempre. Caso reduzido: o projeto animations (AnimatedOpacity e AnimatedContainer).
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _mostra(WidgetTester tester, TControl c) async {
  await tester.pumpWidget(MaterialApp(
    home: Material(child: Center(child: SizedBox(width: 200, height: 100, child: Builder(builder: c.build)))),
  ));
  await tester.pumpAndSettle();
}

/// A opacidade que está a ser desenhada à volta do controlo.
double _opacidade(WidgetTester tester) {
  final a = find.byType(AnimatedOpacity);
  if (a.evaluate().isNotEmpty) return tester.renderObject<RenderAnimatedOpacity>(a).opacity.value;
  final o = find.byType(Opacity);
  return o.evaluate().isEmpty ? 1 : tester.widget<Opacity>(o.first).opacity;
}

/// A cor de fundo da caixa do painel.
Color? _fundo(WidgetTester tester) {
  final boxes = tester.widgetList<DecoratedBox>(find.byType(DecoratedBox));
  for (final b in boxes) {
    final d = b.decoration;
    if (d is BoxDecoration && d.color != null) return d.color;
  }
  return null;
}

void main() {
  group('Opacity', () {
    testWidgets('por omissão (0): muda de uma vez, como sempre', (tester) async {
      final l = TLabel()..caption = 'Olá';
      expect(l.animationDuration, 0);
      expect(l.animationCurve, TAnimationCurve.acLinear);
      await _mostra(tester, l);
      l.opacity = 0.2;
      await tester.pump();
      expect(_opacidade(tester), closeTo(0.2, 1e-9));
      expect(find.byType(AnimatedOpacity), findsNothing);
    });

    testWidgets('com AnimationDuration: vai de 1 a 0 em 300 ms, a meio a meio (linear)', (tester) async {
      final l = TLabel()
        ..caption = 'Olá'
        ..animationDuration = 300;
      await _mostra(tester, l);
      l.opacity = 0;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(_opacidade(tester), closeTo(0.5, 0.02));
      await tester.pumpAndSettle();
      expect(_opacidade(tester), closeTo(0, 1e-9));
    });

    testWidgets('a curva conta: com acEaseIn, a meio ainda falta mais de metade', (tester) async {
      final l = TLabel()
        ..caption = 'Olá'
        ..animationDuration = 300
        ..animationCurve = TAnimationCurve.acEaseIn;
      await _mostra(tester, l);
      l.opacity = 0;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      // Curves.easeIn em 0,5 dá cerca de 0,315: a opacidade está em 1 - 0,315.
      expect(_opacidade(tester), closeTo(1 - Curves.easeIn.transform(0.5), 0.02));
    });
  });

  group('A caixa dos painéis (AnimatedContainer)', () {
    testWidgets('por omissão: a cor muda de uma vez', (tester) async {
      final p = TFlowPanel()..color = const Color(0xFF000000);
      await _mostra(tester, p);
      p.color = const Color(0xFFFFFFFF);
      await tester.pump();
      expect(_fundo(tester), const Color(0xFFFFFFFF));
    });

    testWidgets('com AnimationDuration: a cor passa pelo meio', (tester) async {
      final p = TFlowPanel()
        ..color = const Color(0xFF000000)
        ..borderRadius = 4
        ..animationDuration = 200;
      await _mostra(tester, p);
      p
        ..color = const Color(0xFFFFFFFF)
        ..borderRadius = 20;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final meio = _fundo(tester)!;
      expect((meio.r * 255).round(), inInclusiveRange(110, 145), reason: 'a meio do preto para o branco');
      await tester.pumpAndSettle();
      expect(_fundo(tester), const Color(0xFFFFFFFF));
    });
  });

  group('A caixa animada fica igual à de sempre (revisão)', () {
    Future<Rect> texto(WidgetTester tester, int duracao) async {
      final p = TFlowPanel()
        ..color = const Color(0xFFEEEEEE)
        ..borderColor = const Color(0xFFFF0000)
        ..borderWidth = 4
        ..margin = 6
        ..animationDuration = duracao;
      p.add(TLabel()..caption = 'Dentro');
      await _mostra(tester, p);
      return tester.getRect(find.text('Dentro'));
    }

    testWidgets('o contorno não encolhe o conteúdo (o DecoratedBox por baixo, como sem animação)',
        (tester) async {
      final sem = await texto(tester, 0);
      final com = await texto(tester, 200);
      expect(com, sem);
    });

    testWidgets('os cantos a animar não refazem os filhos: um campo não perde o foco', (tester) async {
      final p = TFlowPanel()
        ..color = const Color(0xFFEEEEEE)
        ..animationDuration = 200;
      p.add(TEdit()..width = 150);
      await _mostra(tester, p);
      await tester.tap(find.byType(TextField));
      await tester.pump();
      FocusNode foco() => tester.widget<EditableText>(find.byType(EditableText)).focusNode;
      final antes = foco();
      expect(antes.hasFocus, isTrue);
      p.borderRadius = 12;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      p.borderRadius = 0;
      await tester.pumpAndSettle();
      expect(foco(), same(antes));
      expect(foco().hasFocus, isTrue);
    });

    testWidgets('de 20 a 0, o corte segue o raio a descer (não salta logo para sem corte)', (tester) async {
      final p = TFlowPanel()
        ..color = const Color(0xFF000000)
        ..borderRadius = 20
        ..animationDuration = 200;
      await _mostra(tester, p);
      p.borderRadius = 0;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final clip = tester.widget<ClipRRect>(find.byType(ClipRRect).first);
      expect(clip.clipBehavior, isNot(Clip.none));
      expect((clip.borderRadius as BorderRadius).topLeft.x, inExclusiveRange(0, 20));
    });
  });

  group('IDE', () {
    test('no registo (em todos os controlos), com ajuda nas duas línguas e o enum no inspetor', () {
      for (final t in ['TLabel', 'TButton', 'TFlowPanel', 'TPanel']) {
        final d = radMeta[t]!.prop('AnimationDuration')!;
        expect(d.type, PType.integer, reason: t);
        expect(d.def, 0, reason: t);
        final c = radMeta[t]!.prop('AnimationCurve')!;
        expect(c.type, PType.enumeration, reason: t);
        expect(c.def, 'acLinear', reason: t);
        expect(c.enumType, 'TAnimationCurve', reason: t);
      }
      for (final p in ['AnimationDuration', 'AnimationCurve']) {
        expect(propHelp('TLabel', p, lang: 'pt'), isNotEmpty, reason: p);
        expect(propHelp('TLabel', p, lang: 'en'), isNotEmpty, reason: p);
      }
      expect(radEnumNames['TAnimationCurve'], [for (final v in TAnimationCurve.values) v.name]);
      expect(runtimeEnums['TAnimationCurve'], TAnimationCurve.values);
    });

    test('grava-se só fora da omissão: o código gerado e o .rform de antes ficam iguais', () {
      CompModel form(Map<String, Object?> props) {
        final f = newFormModel('Form1');
        final c = CompModel(type: 'TLabel', name: 'Label1')..props.addAll({'Caption': 'Olá', ...props});
        f.children.add(c);
        c.parent = f;
        return f;
      }

      final antes = form({});
      expect(generateFormBase(antes), isNot(contains('animation')));
      expect(encodeForm(antes), isNot(contains('Animation')));
      expect(generateFormBase(form({'AnimationDuration': 0, 'AnimationCurve': 'acLinear'})), generateFormBase(antes));
      final com = generateFormBase(form({'AnimationDuration': 300, 'AnimationCurve': 'acEaseInOut'}));
      expect(com, contains('..animationDuration = 300'));
      expect(com, contains('..animationCurve = TAnimationCurve.acEaseInOut'));
    });
  });
}
