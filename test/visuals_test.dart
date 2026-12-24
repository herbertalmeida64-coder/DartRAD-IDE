// Unidade opcional visuals (sem pacotes): TActivityIndicator, TRichLabel, TDivider.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart' show createRuntime;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_visuals.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _app(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(500, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'T', form: f));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  group('radParseSpans', () {
    test('texto;opções: b, i, u, s, color, size e link', () {
      final r = radParseSpans(['Olá, ;b', 'mundo;b;i;u;s;color=clRed;size=18', 'termos;link=https://x.pt/t']);
      expect(r.problems, isEmpty);
      expect(r.items, hasLength(3));
      expect(r.items[0].bold, isTrue);
      expect(r.items[1].italic && r.items[1].underline && r.items[1].strike, isTrue);
      expect(r.items[1].color, clRed);
      expect(r.items[1].size, 18);
      expect(r.items[2].link, 'https://x.pt/t');
    });

    test('\n muda de linha e uma opção desconhecida fica nos problemas', () {
      final r = radParseSpans(['a\nb;b', 'c;xx']);
      expect(r.items[0].text, 'a\nb');
      expect(r.problems, hasLength(1));
      expect(r.items, hasLength(2));
    });
  });

  testWidgets('TRichLabel mostra os trechos e o toque no link dispara o OnLinkClick', (tester) async {
    final f = TForm()..titleBar = false;
    final r = f.add(TRichLabel()..width = 300);
    r.spans.add('Veja os ');
    r.spans.add('termos;link=https://exemplo.pt/termos');
    String? got;
    r.onLinkClick = (_) => got = r.linkUrl;
    await _app(tester, f);
    final rich = tester.widgetList<RichText>(find.byType(RichText)).firstWhere((w) => w.text.toPlainText().contains('termos'));
    TextSpan? link;
    rich.text.visitChildren((s) {
      if (s is TextSpan && s.text == 'termos') link = s;
      return true;
    });
    (link!.recognizer! as TapGestureRecognizer).onTap!();
    expect(got, 'https://exemplo.pt/termos');
  });

  testWidgets('TDivider horizontal e vertical, com Caption', (tester) async {
    final f = TForm()..titleBar = false;
    f.add(TDivider()
      ..width = 200
      ..caption = 'ou');
    f.add(TDivider()
      ..orientation = TDividerOrientation.doVertical
      ..height = 50);
    await _app(tester, f);
    expect(find.text('ou'), findsOneWidget);
    expect(find.byType(VerticalDivider), findsOneWidget);
  });

  testWidgets('TActivityIndicator roda, para com Animate=False e mostra a percentagem', (tester) async {
    final f = TForm()..titleBar = false;
    final a = f.add(TActivityIndicator());
    await _app(tester, f);
    expect(tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator)).value, isNull);
    a.position = 40;
    await tester.pump();
    expect(tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator)).value, closeTo(0.4, 1e-9));
    a.position = -1;
    a.animate = false;
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  group('valores hostis', () {
    test('size= só aceita finito entre 1 e 200; o resto vai para os problemas', () {
      for (final s in ['NaN', 'Infinity', '-5', '0', '1e999', '500']) {
        final r = radParseSpans(['x;size=$s']);
        expect(r.items.single.size, isNull, reason: s);
        expect(r.problems, hasLength(1), reason: s);
      }
      expect(radParseSpans(['x;size=200']).items.single.size, 200);
    });

    test(r'\; escreve um ponto e vírgula no texto e no endereço', () {
      final r = radParseSpans([r'a\;b;b', r'x;link=https://e.pt/?a=1\;b=2']);
      expect(r.items[0].text, 'a;b');
      expect(r.items[0].bold, isTrue);
      expect(r.items[1].link, 'https://e.pt/?a=1;b=2');
      expect(r.problems, isEmpty);
    });

    testWidgets('TActivityIndicator com Position, Size e StrokeWidth hostis não rebenta', (tester) async {
      final f = TForm()..titleBar = false;
      final a = f.add(TActivityIndicator());
      await _app(tester, f);
      for (final v in [double.nan, double.infinity, -1.0, 1e12]) {
        a.position = v;
        a.size = v;
        a.strokeWidth = v;
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$v');
      }
      a.position = 150;
      a.size = 36;
      a.strokeWidth = 4;
      await tester.pump();
      expect(tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator)).value, 1.0);
    });

    testWidgets('TDivider com Thickness, Indent e EndIndent hostis e legenda comprida não rebenta', (tester) async {
      final f = TForm()..titleBar = false;
      final d = f.add(TDivider()
        ..width = 120
        ..caption = 'uma legenda muito mais comprida do que a linha toda' * 3);
      await _app(tester, f);
      for (final v in [double.nan, double.infinity, -3.0, 1e12]) {
        d.thickness = v;
        d.indent = v;
        d.endIndent = v;
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$v');
      }
    });

    testWidgets('dois builds seguidos e o destroying não deixam recognizers usados depois de descartados', (tester) async {
      final f = TForm()..titleBar = false;
      final r = f.add(TRichLabel()..width = 300);
      r.spans.add('x;link=https://a.pt');
      await _app(tester, f);
      r.spans.add('y;link=https://b.pt');
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);
      r.destroying();
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    });
  });

  group('ligações e texto escondido', () {
    test('só os esquemas de Application.defaultUrlSchemes servem; o resto fica sem link e vai para os problemas', () {
      for (final u in [
        'javascript:alert(1)',
        'file:///C:/Windows/System32/calc.exe',
        'ms-settings:',
        r'\servidor\partilha\x.exe',
        'https://bom.pt\u200B.mau.pt',
        'https://x.pt/\u202Eabc',
        'semesquema',
      ]) {
        final r = radParseSpans(['x;link=$u']);
        expect(r.items.single.link, isNull, reason: u);
        expect(r.items.single.text, 'x', reason: 'o trecho continua a ver-se');
        expect(r.problems, hasLength(1), reason: u);
      }
      for (final u in ['https://e.pt/a?b=1', 'mailto:a@b.pt', 'tel:+351123456789']) {
        expect(radParseSpans(['x;link=$u']).items.single.link, u);
      }
    });

    test('um escape % que não é UTF-8 válido, tel/geo com autoridade e «;» a separar parâmetros recusam-se sem lançar', () {
      for (final u in [
        'mailto:a@b.pt?%E2%28=1',
        'mailto:a@b.pt?%FF=1',
        'mailto:a@b.pt?subject=x&%C0=1',
        'geo://u:p@h/0,0',
        'tel://u@h/123',
        r'mailto:a@b.pt?subject=x\;attach=C:/x', // o \; é o «;» escrito num Spans
      ]) {
        expect(radParseSpans(['x;link=$u']).items.single.link, isNull, reason: u);
      }
    });

    test('as mesmas recusas do radLinkUri: userinfo, sem anfitrião, vazio, anexo, espaço/tab/CR e invisíveis raros', () {
      for (final u in [
        'https://bom.pt@mau.pt',
        'https:mau.pt',
        'https://',
        'mailto:',
        'tel:',
        'geo:',
        'mailto:a@b.pt?attach=C:/x/id_rsa',
        'mailto:a@b.pt?Attachment=C:/x',
        'https://a.pt/\tx',
        'https://a.pt/\rx',
        'https://a.pt/\u0085x',
        'https://a.pt/\u00ADx',
        'https://a.pt/\u061Cx',
        'https://a.pt/\u2060x',
        'https://a.pt/\u206Ax',
        'https://a.pt/\uFFF9x',
        'https://a.pt/\u{E0041}x',
      ]) {
        expect(radParseSpans(['x;link=$u']).items.single.link, isNull, reason: u);
      }
      // O nome do parâmetro descodifica-se como no radLinkUri (att%61ch): senão passava o anexo.
      for (final u in ['mailto:a@b.pt?%20attach=C:/x', 'mailto:a@b.pt?attach%20=C:/x', 'mailto:a@b.pt?att%61ch=C:/x', 'mailto:a@b.pt?%41ttachment=C:/x', 'mailto:a@b.pt?x=1&%61ttach%6dent=y']) {
        expect(radParseSpans(['x;link=$u']).items.single.link, isNull, reason: u);
      }
      expect(radParseSpans(['x;link=https://a.pt/p?q=1#f']).items.single.link, isNotNull);
      expect(radParseSpans(['x;link=mailto:a@b.pt?subject=ola']).items.single.link, isNotNull);
    });

    test('caracteres de direção e invisíveis no texto, alfa quase zero e letra minúscula avisam', () {
      expect(radParseSpans(['a\u202Eb']).problems, hasLength(1));
      expect(radParseSpans(['a\u200Bb']).problems, hasLength(1));
      expect(radParseSpans(['x;color=#10FF0000']).problems, hasLength(1));
      expect(radParseSpans(['x;size=2']).problems, hasLength(1));
      expect(radParseSpans(['x;color=#FF0000;size=14']).problems, isEmpty);
    });

    test('tetos: 500 trechos e 200 ligações; o resto entra como texto simples', () {
      final muitos = radParseSpans([for (var i = 0; i < 600; i++) 'a$i']);
      expect(muitos.items, hasLength(500));
      expect(muitos.problems, hasLength(1));
      final links = radParseSpans([for (var i = 0; i < 300; i++) 'a$i;link=https://e.pt/$i']);
      expect(links.items.where((s) => s.link != null), hasLength(200));
      expect(links.items, hasLength(300));
      expect(links.problems, hasLength(1));
    });

    test('teto de 1000 linhas, vazias incluídas: o resto nem se lê', () {
      final r = radParseSpans([for (var i = 0; i < 1200; i++) i.isEven ? '' : 'a$i']);
      expect(r.items, hasLength(500), reason: 'as primeiras 1000 linhas dão 500 trechos');
      expect(r.problems.where((p) => p.contains('1000')), hasLength(1));
      final com = radParseSpans([for (var i = 0; i < 1500; i++) '']);
      expect(com.items, isEmpty);
      expect(com.problems, hasLength(1));
    });

    testWidgets('os problemas dos Spans aparecem no designer', (tester) async {
      final r = TRichLabel()..spans.add('x;link=javascript:alert(1)');
      expect(r.spanProblems, hasLength(1));
    });
  });

  group('infraestrutura', () {
    test('a unidade visuals não tem pacotes e os três componentes pertencem a ela', () {
      final u = radUnits['visuals']!;
      expect(u.file, 'dartrad_visuals.dart');
      expect(u.packages, isEmpty);
      expect(unitsUsedBy(['TActivityIndicator']), {'visuals'});
      for (final t in ['TActivityIndicator', 'TRichLabel', 'TDivider']) {
        expect(radMeta[t]!.unit, 'visuals');
        expect(radMeta[t]!.hints, isNotEmpty);
        expect(createRuntime(t).className, t);
      }
    });

    test('o código gerado importa a unidade', () {
      final form = CompModel(type: 'TForm', name: 'Form1')..children.add(CompModel(type: 'TDivider', name: 'Divider1'));
      expect(generateFormBase(form), contains("import '../rad/dartrad_visuals.dart';"));
    });
  });
}
