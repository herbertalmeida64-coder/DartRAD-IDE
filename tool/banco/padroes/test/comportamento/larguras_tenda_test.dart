// Testes de COMPORTAMENTO dos formulários importados de lib/screens/larguras_tenda.dart (os
// achados A, B e C de uma app real a 1280 px). Correm no portão (tool/portao.dart), na cópia da
// fixture, depois de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem,
// por isso não entram na análise nem na suíte do DartRAD.
//
// Cada teste abre o ecrã ORIGINAL e o formulário importado a 1280 px e compara onde ficam as
// mesmas coisas. Foram escritos antes das correções, e falhavam.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_centered_logo.dart';
import 'package:padroes/forms/form_login_fields.dart';
import 'package:padroes/forms/form_wide_sections.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/larguras_tenda.dart';
import 'package:padroes/widgets/largos.dart';

/// Abre [home] num ecrã de 1280×800, mede o que [what] pede e desmonta (para o ecrã a seguir
/// começar do zero).
Future<T> _measure<T>(WidgetTester tester, Widget home, T Function() what) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final out = what();
  await tester.pumpWidget(const SizedBox());
  return out;
}

Widget _form(TForm form) => Material(child: form.widget());

void main() {
  testWidgets('A: um campo de texto enche a coluna, mesmo que ela não estique os filhos', (tester) async {
    List<Rect> fields() => [for (final e in find.byType(TextField).evaluate()) tester.getRect(find.byWidget(e.widget))];
    final original = await _measure(tester, const LoginFieldsScreen(), fields);
    final form = await _measure(tester, _form(TFormLoginFields()), fields);
    // (no original: a lista tem 520 no máximo e 20 de margem; os campos vão de x=400 a x=880)
    expect(original, hasLength(2));
    expect(original.first.left, closeTo(400, 0.5));
    expect(original.first.right, closeTo(880, 0.5));
    expect(form, hasLength(2));
    for (var i = 0; i < 2; i++) {
      expect(form[i].left, closeTo(original[i].left, 1), reason: 'esquerda do campo ${i + 1}');
      expect(form[i].right, closeTo(original[i].right, 1), reason: 'direita do campo ${i + 1}');
    }
  });

  group('B: secções dentro de uma lista com largura máxima', () {
    testWidgets('o campo de uma secção vai de um lado ao outro dela', (tester) async {
      Rect field() => tester.getRect(find.byType(TextField));
      final original = await _measure(tester, const WideSectionsScreen(), field);
      final form = await _measure(tester, _form(TFormWideSections()), field);
      // (no original: 820 ao centro, menos os 12 de margem do cartão: de x=242 a x=1038)
      expect(original.left, closeTo(242, 0.5));
      expect(original.right, closeTo(1038, 0.5));
      // (limite conhecido: a margem de dentro dos widgets da app não entra no índice das
      // larguras; a lista fica com 16 de margem em vez dos 12 do cartão: 4 de cada lado)
      expect(form.left, closeTo(original.left, 5));
      expect(form.right, closeTo(original.right, 5));
    });

    testWidgets('cada secção é um cartão (o widget da app devolve um Card), de um lado ao outro', (tester) async {
      // No original, os Card; no formulário, as caixas pintadas com cor e sombra.
      List<Rect> cards() => [for (final e in find.byType(Card).evaluate()) tester.getRect(find.byWidget(e.widget))];
      List<Rect> panels() => [
        for (final e in find.byType(DecoratedBox).evaluate())
          if ((e.widget as DecoratedBox).decoration case final BoxDecoration d
              when d.color != null && (d.boxShadow?.isNotEmpty ?? false))
            tester.getRect(find.byWidget(e.widget)),
      ];
      final original = await _measure(tester, const WideSectionsScreen(), cards);
      final form = await _measure(tester, _form(TFormWideSections()), panels);
      expect(original, hasLength(2));
      expect(form, hasLength(2), reason: 'antes saía uma coluna sem cor nem sombra');
      for (var i = 0; i < 2; i++) {
        // (o Card mede-se com a margem dele: 4 de cada lado por omissão; aqui só em baixo)
        expect(form[i].left, closeTo(original[i].left, 5), reason: 'cartão ${i + 1}: $form contra $original');
        expect(form[i].right, closeTo(original[i].right, 5), reason: 'cartão ${i + 1}: $form contra $original');
      }
      // O segundo fica por baixo do primeiro, sem se tocarem.
      expect(form[1].top, greaterThan(form[0].bottom));
    });

    testWidgets('a pílula da direita de cada linha tem a largura do texto e encosta ao fim', (tester) async {
      List<Rect> pills() => [
        for (final t in ['ver Correio', 'ver Avisos']) tester.getRect(find.widgetWithText(StatePill, t)),
      ];
      final original = await _measure(tester, const WideSectionsScreen(), pills);
      final form = await _measure(tester, _form(TFormWideSections()), pills);
      for (var i = 0; i < 2; i++) {
        expect(form[i].width, closeTo(original[i].width, 1), reason: 'largura da pílula ${i + 1}');
        // (a linha do formulário tem 12 de margem e a do original 0, mais os 4 da lista)
        expect(form[i].right, closeTo(original[i].right, 17), reason: 'direita da pílula ${i + 1}');
      }
    });

    testWidgets('a pílula por baixo do título tem a largura do texto e fica à esquerda', (tester) async {
      List<Rect> pills() => [
        for (final t in ['ativo', 'parado']) tester.getRect(find.widgetWithText(StatePill, t)),
      ];
      final original = await _measure(tester, const WideSectionsScreen(), pills);
      final form = await _measure(tester, _form(TFormWideSections()), pills);
      for (var i = 0; i < 2; i++) {
        expect(form[i].width, closeTo(original[i].width, 1), reason: 'largura da pílula ${i + 1}');
        expect(form[i].left, closeTo(original[i].left, 17), reason: 'esquerda da pílula ${i + 1}');
      }
    });
  });

  testWidgets('C: um widget com tamanho próprio dentro de um Center fica com o tamanho dele', (tester) async {
    (Rect, Rect) logoAndName() =>
        (tester.getRect(find.byType(RoundLogo)), tester.getRect(find.text('Igreja do Bairro')));
    final original = await _measure(tester, const CenteredLogoScreen(), logoAndName);
    final form = await _measure(tester, _form(TFormCenteredLogo()), logoAndName);
    // (no original: 150×150 ao centro, e o nome 8 por baixo)
    expect(original.$1.size, const Size(150, 150));
    expect(form.$1.size, original.$1.size);
    expect(form.$1.center.dx, closeTo(original.$1.center.dx, 1));
    expect(form.$2.top, closeTo(original.$2.top, 1));
  });
}
