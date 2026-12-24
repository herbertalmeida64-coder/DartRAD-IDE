// Testes de COMPORTAMENTO dos formulários importados de lib/screens/titulo_grande.dart (o
// título grande do Material 3 e a altura da barra de cima). Correm no portão
// (tool/portao.dart), na cópia da fixture, depois de importada: aqui o pacote `padroes` e a
// pasta lib/forms ainda não existem, por isso não entram na análise nem na suíte do DartRAD.
//
// Cada teste abre o ecrã ORIGINAL e o formulário importado, a 400 e a 1280 px, e compara onde
// ficam o título e as primeiras linhas, antes e depois de deslizar. Foram escritos antes da
// regra, e falhavam: o título saía um texto pequeno e o conteúdo começava mais acima.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_app_page_title.dart';
import 'package:padroes/forms/form_large_title.dart';
import 'package:padroes/forms/form_medium_title.dart';
import 'package:padroes/forms/form_padded_page_title.dart';
import 'package:padroes/forms/form_panel_bar.dart';
import 'package:padroes/forms/form_plain_bar.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/titulo_grande.dart';

Widget _form(TForm form) => Material(child: form.widget());

Future<void> _open(WidgetTester tester, Widget home, double width) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _close(WidgetTester tester) => tester.pumpWidget(const SizedBox());

/// Os retângulos de todos os textos [text] (pelo que está desenhado: o mesmo `const Text` pode
/// estar em dois sítios).
List<Rect> _rects(String text) => [
  for (final e in find.text(text).evaluate())
    if (e.renderObject case final RenderBox box) box.localToGlobal(Offset.zero) & box.size,
];

/// O retângulo do texto [text] que se vê (o título grande existe duas vezes: o da barra, que
/// fica transparente até a página deslizar, e o de baixo). Escolhe o de letra maior.
Rect _biggest(WidgetTester tester, String text) {
  final rects = _rects(text);
  rects.sort((a, b) => b.height.compareTo(a.height));
  return rects.first;
}

/// Aberto: o cimo, a esquerda e a altura do título grande, e o cimo das duas primeiras linhas.
/// Depois de deslizar 400: se ainda há um texto com o título na barra (cimo abaixo de 64) e
/// onde ficou a "Sexta linha".
Future<List<double>> _run(WidgetTester tester, Widget home, double width, String title) async {
  await _open(tester, home, width);
  final big = _biggest(tester, title);
  final out = [
    big.top,
    big.left,
    big.height,
    tester.getRect(find.text('Primeira linha')).top,
    tester.getRect(find.text('Segunda linha')).top,
  ];
  await tester.drag(find.text('Segunda linha'), const Offset(0, -400));
  await tester.pumpAndSettle();
  final inBar = _rects(title).where((r) => r.top >= 0 && r.bottom <= 64);
  out.addAll([inBar.isEmpty ? 0 : 1, tester.getRect(find.text('Sexta linha')).top]);
  await _close(tester);
  return out;
}

void _same(List<double> form, List<double> original, {double within = 4}) {
  const what = ['cimo do título', 'esquerda do título', 'altura do título', 'primeira linha', 'segunda linha'];
  for (var i = 0; i < 5; i++) {
    expect(form[i], closeTo(original[i], within), reason: '${what[i]}: $form contra $original');
  }
  expect(original[5], 1, reason: 'no original o título fica na barra depois de deslizar');
  expect(form[5], 1, reason: 'o título fica na barra depois de deslizar');
  expect(form[6], closeTo(original[6], within), reason: 'a sexta linha depois de deslizar: $form contra $original');
}

void main() {
  for (final width in [400.0, 1280.0]) {
    final w = width.round();

    testWidgets('1. SliverAppBar.large: o título grande e o que vem por baixo, a $w px', (tester) async {
      final original = await _run(tester, const LargeTitleScreen(), width, 'Avisos');
      final form = await _run(tester, _form(TFormLargeTitle()), width, 'Avisos');
      _same(form, original);
    });

    testWidgets('2. SliverAppBar.medium com o título num parâmetro, a $w px', (tester) async {
      final original = await _run(tester, const MediumTitleScreen(name: 'Música'), width, 'Música');
      final form = await _run(tester, _form(TFormMediumTitle()..nameValue = 'Música'), width, 'Música');
      _same(form, original);
    });

    testWidgets('3. a página é um widget da app com o título grande, a $w px', (tester) async {
      final original = await _run(tester, const AppPageTitleScreen(), width, 'Estudos');
      final form = await _run(tester, _form(TFormAppPageTitle()), width, 'Estudos');
      _same(form, original);
    });

    {
      testWidgets('5. a página da app põe os slivers numa margem: a esquerda e o espaço até ao título, a $w px', (
        tester,
      ) async {
        Future<List<double>> run(Widget home) async {
          await _open(tester, home, width);
          final big = _biggest(tester, 'Avisos');
          final first = tester.getRect(find.text('Primeira linha'));
          final second = tester.getRect(find.text('Segunda linha'));
          await _close(tester);
          return [first.left, first.top - big.bottom, second.top - first.top];
        }

        final original = await run(const PaddedPageTitleScreen());
        final form = await run(_form(TFormPaddedPageTitle()));
        const what = ['esquerda da 1.ª linha', 'do título à 1.ª linha', 'da 1.ª à 2.ª linha'];
        for (var i = 0; i < 3; i++) {
          expect(form[i], closeTo(original[i], 2), reason: '${what[i]}: $form contra $original');
        }
      });
    }

    testWidgets('4. com uma AppBar, o título e o corpo começam onde começam no original, a $w px', (tester) async {
      Future<List<double>> run(Widget home) async {
        await _open(tester, home, width);
        final title = tester.getRect(find.text('Igreja'));
        final out = [
          title.top,
          title.left,
          tester.getRect(find.text('Logo por baixo da barra')).top,
          tester.getRect(find.text('Segunda linha do corpo')).top,
        ];
        await _close(tester);
        return out;
      }

      final original = await run(const PlainBarScreen());
      final form = await run(_form(TFormPlainBar()));
      expect(original[2], 56);
      for (var i = 0; i < original.length; i++) {
        expect(form[i], closeTo(original[i], 1), reason: 'medida ${i + 1}: $form contra $original');
      }
    });

    testWidgets('6. com uma moldura da app (Scaffold com AppBar), a barra de título do formulário, a $w px', (
      tester,
    ) async {
      Future<List<double>> run(Widget home) async {
        await _open(tester, home, width);
        final title = tester.getRect(find.text('Painel'));
        final out = [
          title.top,
          title.left,
          tester.getRect(find.text('Logo por baixo da barra')).top,
          tester.getRect(find.text('Segunda linha do corpo')).top,
        ];
        await _close(tester);
        return out;
      }

      final original = await run(const PanelBarScreen());
      final form = await run(_form(TFormPanelBar()));
      for (var i = 0; i < original.length; i++) {
        expect(form[i], closeTo(original[i], 1), reason: 'medida ${i + 1}: $form contra $original');
      }
    });
  }
}
