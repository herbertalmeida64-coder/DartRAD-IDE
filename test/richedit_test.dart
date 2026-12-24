// O TRichEdit (m4-importador-1-1-41): o editor de Markdown com a barra de marcas e a pré-visualização. O
// Markdown lê-se por funções simples e seguras: sem HTML, e só as ligações http, https e mailto se tocam.
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_inputs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, TRichEdit e) async {
  tester.view.physicalSize = const Size(420, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 420
    ..height = 400;
  f.add(e..setBounds(10, 10, 380, 300));
  await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

void main() {
  group('o Markdown', () {
    test('negrito, itálico e ligações; o resto fica como texto', () {
      final s = radMarkdownInline('um **forte** e *leve* e [site](https://exemplo.pt) fim');
      expect(s.map((x) => x.text).join(), 'um forte e leve e site fim');
      expect(s.where((x) => x.bold).single.text, 'forte');
      expect(s.where((x) => x.italic).single.text, 'leve');
      expect(s.where((x) => x.link != null).single.link, 'https://exemplo.pt');
    });

    test('só se tocam as ligações http, https e mailto', () {
      for (final bom in ['https://a.pt/x?y=1', 'http://a.pt', 'mailto:igreja@exemplo.pt']) {
        expect(radMarkdownLinkOk(bom), isTrue, reason: bom);
      }
      for (final mau in ['javascript:alert(1)', 'file:///C:/x', 'data:text/html;base64,AA', 'https://', '//a.pt', 'a.pt', 'mailto:', '']) {
        expect(radMarkdownLinkOk(mau), isFalse, reason: mau);
      }
      final s = radMarkdownInline('[ver](javascript:alert(1))');
      expect(s.every((x) => x.link == null), isTrue);
      expect(s.map((x) => x.text).join(), '[ver](javascript:alert(1))');
    });

    test('uma marca fora das permitidas fica como texto', () {
      final s = radMarkdownInline('**a** *b* [c](https://d.pt)', marks: {'bold'});
      expect(s.where((x) => x.bold).single.text, 'a');
      expect(s.map((x) => x.text).join(), 'a *b* [c](https://d.pt)');
    });

    test('o HTML não é interpretado: é só texto', () {
      final s = radMarkdownInline('<b>x</b><script>alert(1)</script>');
      expect(s.single.text, '<b>x</b><script>alert(1)</script>');
    });

    test('títulos, listas e parágrafos; as linhas em branco saltam-se', () {
      final b = radParseMarkdown('# Um\n\n## Dois\n- a\n* b\n3. c\ntexto');
      expect([for (final x in b) (x.heading, x.marker, x.text)], [
        (1, null, 'Um'),
        (2, null, 'Dois'),
        (0, '•', 'a'),
        (0, '•', 'b'),
        (0, '3.', 'c'),
        (0, null, 'texto'),
      ]);
      // Sem a marca permitida, a linha é um parágrafo.
      expect(radParseMarkdown('# Um', marks: {'list'}).single.heading, 0);
    });

    test('um texto enorme lê-se com tetos', () {
      final grande = List.filled(6000, '- item').join('\n');
      expect(radParseMarkdown(grande), hasLength(5000));
      expect(radParseMarkdown(List.filled(100, 'a' * 2500).join('\n')).length, lessThan(100), reason: 'o total tem teto');
      expect(radParseMarkdown('b' * 5000).single.text.length, 2000, reason: 'a linha tem teto');
    });

    test('texto hostil não congela: marcas repetidas lêem-se em milissegundos', () {
      final casos = [
        '[' * 20000,
        '[a](' * 5000,
        '**' * 10000,
        '*' * 20000,
        '[a]' * 6000,
        '[${'a' * 20000}',
      ];
      final relogio = Stopwatch()..start();
      for (final c in casos) {
        radMarkdownInline(c);
      }
      // Muitas linhas hostis: o teto do total limita o trabalho.
      radParseMarkdown(List.filled(5000, '[' * 2000).join('\n'));
      for (final b in radParseMarkdown(List.filled(5000, '[' * 2000).join('\n'))) {
        radMarkdownInline(b.text);
      }
      expect(relogio.elapsedMilliseconds, lessThan(3000));
    });
  });

  group('o componente', () {
    testWidgets('mostra a caixa e a barra; escrever corre o OnChange', (tester) async {
      var mudou = 0;
      final e = TRichEdit()
        ..markdown = 'olá'
        ..onChange = (_) => mudou++;
      await _show(tester, e);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.byIcon(Icons.format_bold), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'olá mundo');
      expect(e.markdown, 'olá mundo');
      expect(mudou, 1);
    });

    testWidgets('a barra: negrito à volta da seleção, título e lista nas linhas', (tester) async {
      final e = TRichEdit()..markdown = 'um\ndois';
      await _show(tester, e);
      final campo = tester.widget<TextField>(find.byType(TextField));
      campo.controller!.selection = const TextSelection(baseOffset: 0, extentOffset: 2);
      await tester.tap(find.byIcon(Icons.format_bold));
      await tester.pump();
      expect(e.markdown, '**um**\ndois');
      campo.controller!.selection = TextSelection(baseOffset: 0, extentOffset: e.markdown.length);
      await tester.tap(find.byIcon(Icons.format_list_bulleted));
      await tester.pump();
      expect(e.markdown, '- **um**\n- dois');
      await tester.tap(find.byIcon(Icons.format_list_bulleted));
      await tester.pump();
      expect(e.markdown, '**um**\ndois', reason: 'carregar outra vez tira o prefixo');
    });

    testWidgets('AllowedMarks esconde os botões das outras marcas', (tester) async {
      final e = TRichEdit();
      e.allowedMarks.assign(['bold', 'inventada']);
      await _show(tester, e);
      expect(find.byIcon(Icons.format_bold), findsOneWidget);
      expect(find.byIcon(Icons.format_italic), findsNothing);
      expect(find.byIcon(Icons.link), findsNothing);
    });

    testWidgets('a pré-visualização desenha o Markdown e a ligação toca-se; a perigosa não', (tester) async {
      final e = TRichEdit()
        ..markdown = '# Título\n- item **forte**\n[abrir](https://exemplo.pt) e [mau](javascript:x)'
        ..showPreview = true;
      final toques = <String>[];
      e.onLinkClick = (_) => toques.add(e.linkUrl);
      await _show(tester, e);
      expect(find.byType(TextField), findsNothing);
      final rich = tester.widgetList<RichText>(find.byType(RichText)).map((r) => r.text.toPlainText()).join('|');
      expect(rich, contains('Título'));
      expect(rich, contains('item forte'));
      expect(rich, contains('[mau](javascript:x)'));
      expect(find.text('•'), findsOneWidget);
      await tester.tapAt(tester.getTopLeft(find.textContaining('abrir', findRichText: true)) + const Offset(6, 6));
      expect(toques, ['https://exemplo.pt']);
    });

    testWidgets('ReadOnly só mostra a pré-visualização, sem barra', (tester) async {
      final e = TRichEdit()
        ..markdown = '**x**'
        ..readOnly = true;
      await _show(tester, e);
      expect(find.byType(TextField), findsNothing);
      expect(find.byIcon(Icons.format_bold), findsNothing);
    });

    testWidgets('o botão da barra troca entre a caixa e a pré-visualização', (tester) async {
      final e = TRichEdit()..markdown = 'x';
      await _show(tester, e);
      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pumpAndSettle();
      expect(e.showPreview, isTrue);
      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
    });
  });

  test('o inspetor tem o componente, as propriedades e a ajuda em pt e en', () {
    final m = radMeta['TRichEdit']!;
    expect(m.unit, 'inputs');
    expect(m.props.map((p) => p.key), containsAll(['Lines', 'ReadOnly', 'AllowedMarks', 'ShowPreview']));
    for (final lang in ['pt', 'en']) {
      for (final p in m.props.where((p) => !p.designOnly)) {
        expect(propHelp('TRichEdit', p.key, lang: lang), isNotNull, reason: '${p.key} $lang');
      }
      for (final e in m.events) {
        expect(eventHelp('TRichEdit', e, lang: lang), isNotNull, reason: '$e $lang');
      }
    }
  });
}
