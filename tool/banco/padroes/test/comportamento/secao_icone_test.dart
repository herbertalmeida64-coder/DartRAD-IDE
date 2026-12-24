// Testes de COMPORTAMENTO do formulário importado de lib/screens/secao_icone.dart (o ícone ao
// lado do título de uma secção da app). Correm no portão (tool/portao.dart), na cópia da
// fixture, depois de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem,
// por isso não entram na análise nem na suíte do DartRAD.
//
// Abre o ecrã ORIGINAL e o formulário importado a 400 px e compara onde ficam o título e o ícone,
// e a dica do ícone. Foi escrito antes da correção, e falhava: o ícone não aparecia.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_info_section.dart';
import 'package:padroes/forms/form_info_section2.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/secao_icone.dart';

Widget _form(TForm form) => Material(child: form.widget());

/// (meio do título, meio do ícone, dica do ícone)
Future<(Offset, Offset, String?)> _measure(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final title = tester.getCenter(find.text('Botões comuns'));
  final icon = find.byIcon(Icons.info_outline);
  expect(icon, findsOneWidget, reason: 'o ícone ao lado do título');
  final at = tester.getCenter(icon);
  final tip = find.ancestor(of: icon, matching: find.byType(Tooltip));
  final message = tip.evaluate().isEmpty ? null : tester.widget<Tooltip>(tip.first).message;
  await tester.pumpWidget(const SizedBox());
  return (title, at, message);
}

void main() {
  testWidgets('o título fica ao centro, com o ícone e a dica ao lado', (tester) async {
    final original = await _measure(tester, const InfoSectionScreen());
    final form = await _measure(tester, _form(TFormInfoSection2()));
    expect(original.$3, 'Usa o TextButton ou o FilledButton');
    expect(form.$3, original.$3);
    expect(form.$1.dx, closeTo(original.$1.dx, 3), reason: 'meio do título: ${form.$1} contra ${original.$1}');
    expect(form.$2.dx, closeTo(original.$2.dx, 3), reason: 'meio do ícone: ${form.$2} contra ${original.$2}');
    expect(form.$2.dy, closeTo(form.$1.dy, 3), reason: 'o ícone na linha do título');
  });

  // (escrito antes de a margem do ícone, numa linha, encolher ao conteúdo: com 360 de largura
  // apertava o título, que partia em duas linhas, e o ícone descia 12)
  testWidgets('a secção aberta sozinha: o título numa linha, com o ícone nela', (tester) async {
    Future<(Rect, Offset)> run(Widget home) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: home));
      await tester.pump(const Duration(milliseconds: 50));
      final title = tester.getRect(find.text('Botões comuns'));
      final icon = tester.getCenter(find.byIcon(Icons.info_outline));
      await tester.pumpWidget(const SizedBox());
      return (title, icon);
    }

    final original = await run(
      const Scaffold(body: InfoSection(label: 'Botões comuns', child: Text('Conteúdo'))),
    );
    final form = TFormInfoSection()
      ..label = 'Botões comuns'
      ..child = const Text('Conteúdo');
    final converted = await run(_form(form));
    expect(converted.$1.height, closeTo(original.$1.height, 3), reason: 'o título numa linha: ${converted.$1}');
    expect(converted.$2.dy, closeTo(original.$2.dy, 3), reason: 'o ícone: ${converted.$2} contra ${original.$2}');
  });

  testWidgets('o filho fica dentro de um cartão com a cor do Card', (tester) async {
    /// A cor pintada mais perto do texto do conteúdo (a do cartão), e onde o texto começa.
    Future<(int?, Offset)> card(Widget home) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: home));
      await tester.pump(const Duration(milliseconds: 50));
      final content = find.text('Conteúdo da secção');
      Color? painted(Widget w) => switch (w) {
        Material(type: != MaterialType.transparency, :final color?) => color,
        DecoratedBox(decoration: BoxDecoration(:final color?)) => color,
        Container(decoration: BoxDecoration(:final color?)) => color,
        ColoredBox(:final color) => color,
        _ => null,
      };
      final box = find.ancestor(of: content, matching: find.byWidgetPredicate((w) => painted(w) != null)).first;
      final color = painted(tester.widget(box));
      // (a cor do tema resolvida, para comparar as duas)
      final resolved = color == null ? null : Color(color.toARGB32());
      final at = tester.getTopLeft(content);
      await tester.pumpWidget(const SizedBox());
      return (resolved?.toARGB32(), at);
    }

    final original = await card(const InfoSectionScreen());
    final form = await card(_form(TFormInfoSection2()));
    expect(form.$1, original.$1, reason: 'a cor do cartão');
    // (a margem de 4 do Card à volta espera pela propriedade Margin do runtime)
    expect(
      form.$2.dx,
      closeTo(original.$2.dx, 5),
      reason: 'o texto dentro do cartão: ${form.$2} contra ${original.$2}',
    );
    // (e na vertical: a Column da secção não tem espaço entre a linha do título e o cartão; com
    // o Gap de 8 o conteúdo descia 8 px — a causa dos 15 ecrãs do material_3_demo em e41fbfb)
    expect(form.$2.dy, closeTo(original.$2.dy, 1), reason: 'o texto dentro do cartão, em cima');
  });
}
