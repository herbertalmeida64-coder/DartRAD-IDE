// Testes de COMPORTAMENTO dos formulários importados de lib/screens/slivers_listas.dart (listas
// de slivers dentro de uma página que já rola). Correm no portão (tool/portao.dart), na cópia
// da fixture, depois de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não
// existem, por isso não entram na análise nem na suíte do DartRAD.
//
// Cada teste abre o ecrã ORIGINAL e o formulário importado, a 400 e a 1280 px de largura, e
// compara onde fica cada texto de cada cartão (o cimo, a contar do corpo da página, e a
// altura) e a altura de cada cartão. Foram escritos antes da correção, e falhavam: cada lista
// ficava numa faixa fina e o título de baixo por cima da primeira.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_centered_list_page.dart';
import 'package:padroes/forms/form_fill_remaining_list.dart';
import 'package:padroes/forms/form_loaded_list_page.dart';
import 'package:padroes/forms/form_sliver_notices.dart';
import 'package:padroes/forms/form_sliver_padded_notices.dart';
import 'package:padroes/forms/form_titled_list_page.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/slivers_listas.dart';

/// Mais alto do que o desenho do formulário (800), para o formulário não deslizar com a altura
/// do desenho (AutoScroll) e as medidas serem as do ecrã.
const _tall = 1400.0;

Widget _form(TForm form) => Material(child: form.widget());

/// Abre [home] com [width] de largura e devolve, para cada texto de [texts]: o cimo a contar
/// do corpo da página, a altura e a esquerda. -1 em tudo se o texto não se vê inteiro no ecrã.
Future<List<double>> _measure(WidgetTester tester, Widget home, double width, List<String> texts) async {
  tester.view.physicalSize = Size(width, _tall);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final bodyTop = tester.getRect(find.byType(AppBar)).bottom;
  final out = <double>[];
  for (final t in texts) {
    final f = find.text(t);
    if (f.evaluate().length != 1) {
      out.addAll([-1, -1, -1]);
      continue;
    }
    final r = tester.getRect(f);
    // O que se vê mesmo: o texto cortado por uma área mais pequena do que ele conta como falta.
    final hit = find.text(t).hitTestable();
    final visible = hit.evaluate().isNotEmpty && r.top >= bodyTop && r.bottom <= _tall;
    out.addAll(visible ? [r.top - bodyTop, r.height, r.left] : [-1, -1, -1]);
  }
  await tester.pumpWidget(const SizedBox());
  return out;
}

void _same(List<double> form, List<double> original, List<String> texts, double width) {
  expect(original.every((v) => v >= 0), isTrue, reason: 'o original mostra tudo a $width: $original');
  for (var i = 0; i < original.length; i++) {
    final what = const ['cimo', 'altura', 'esquerda'][i % 3];
    expect(
      form[i],
      closeTo(original[i], 2),
      reason: 'a $width px, $what de "${texts[i ~/ 3]}": ${form[i]} contra ${original[i]}',
    );
  }
}

const _nowTexts = [
  'Culto de domingo',
  'Reunião de todos os grupos no salão grande, às dez da manhã.',
  'Ensaio do coro',
  'Quarta-feira à noite.',
  'Bazar de Natal',
  'Traz o que puderes dar e chama os vizinhos para virem também.',
];

const _beforeTexts = [
  'Retiro de jovens',
  'Foi no último fim de semana do mês passado, na serra.',
  'Limpeza do adro',
  'Obrigado a todos.',
  'Festa da colheita',
  'As fotografias estão na entrada, ao lado do quadro dos avisos.',
];

void main() {
  for (final width in [400.0, 1280.0]) {
    testWidgets('1. duas listas de slivers e um título entre elas, a ${width.round()} px', (tester) async {
      const texts = ['Atuais', ..._nowTexts, 'Anteriores', ..._beforeTexts];
      final original = await _measure(tester, const SliverNoticesScreen(), width, texts);
      final form = await _measure(tester, _form(TFormSliverNotices()), width, texts);
      _same(form, original, texts, width);
      // O título de baixo fica por baixo do último cartão da primeira lista.
      final lastNow = texts.indexOf(_nowTexts.last) * 3;
      final title = texts.indexOf('Anteriores') * 3;
      expect(form[title], greaterThan(form[lastNow] + form[lastNow + 1]));
    });

    testWidgets('2. a lista num SliverPadding, com cartões, a ${width.round()} px', (tester) async {
      const texts = [..._nowTexts, 'Fim dos avisos'];
      final original = await _measure(tester, const SliverPaddedNoticesScreen(), width, texts);
      final form = await _measure(tester, _form(TFormSliverPaddedNotices()), width, texts);
      _same(form, original, texts, width);
    });
  }

  testWidgets('3. o ListView de um SliverFillRemaining vê-se todo, sem área que rola por dentro', (tester) async {
    const texts = ['Galeria', 'Botão', 'Caixa', 'Data', 'Lista', 'Rádio', 'Texto'];
    Future<List<Object>> run(Widget home) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: home));
      await tester.pump(const Duration(milliseconds: 50));
      // (hitTestable: um texto cortado por uma área que rola não se toca)
      final out = <Object>[
        for (final t in texts) find.text(t).hitTestable().evaluate().length,
        for (final t in texts) tester.getTopLeft(find.text(t)).dy,
      ];
      await tester.pumpWidget(const SizedBox());
      return out;
    }

    final original = await run(const FillRemainingListScreen());
    expect(original.sublist(0, texts.length), everyElement(1));
    final form = await run(_form(TFormFillRemainingList()));
    expect(form.sublist(0, texts.length), original.sublist(0, texts.length), reason: 'à vista: $form');
    for (var i = texts.length; i < original.length; i++) {
      expect(form[i] as double, closeTo(original[i] as double, 1), reason: '"${texts[i - texts.length]}" em cima');
    }
  });

  testWidgets('4. o ListView centrado com largura máxima, como página, vê-se todo', (tester) async {
    const texts = ['URL', 'Token', 'Guardar', 'Onde está o token?'];
    Future<List<Object>> run(Widget home) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: home));
      await tester.pump(const Duration(milliseconds: 50));
      final out = <Object>[for (final t in texts) find.text(t).hitTestable().evaluate().length];
      await tester.pumpWidget(const SizedBox());
      return out;
    }

    // (no original, os rótulos de um campo vazio não se tocam: o campo apanha o toque; o botão e
    // o texto sim)
    final original = await run(const CenteredListPageScreen());
    expect(original.sublist(2), [1, 1]);
    expect(await run(_form(TFormCenteredListPage())), original);
  });

  testWidgets('5. a lista de uma secção da app que é a página vê-se toda', (tester) async {
    const texts = ['Nova senha', 'Confirmar', 'Biometria', 'Guardar'];
    Future<List<Object>> run(Widget home) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: home));
      await tester.pump(const Duration(milliseconds: 50));
      final out = <Object>[for (final t in texts) find.text(t).hitTestable().evaluate().length];
      await tester.pumpWidget(const SizedBox());
      return out;
    }

    final original = await run(const TitledListPageScreen());
    expect(original, everyElement(1));
    expect(await run(_form(TFormTitledListPage())), original);
  });

  testWidgets('6. a lista que um carregador mostra por baixo de uma secção vê-se toda', (tester) async {
    const texts = ['Correio', 'Pagamentos', 'Mapas', 'Avisos'];
    Future<List<Object>> run(Widget home) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: home));
      // (o carregamento é um Future: deixa-o acabar)
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));
      final out = <Object>[for (final t in texts) find.text(t).hitTestable().evaluate().length];
      await tester.pumpWidget(const SizedBox());
      return out;
    }

    final original = await run(const LoadedListPageScreen());
    expect(original, everyElement(1));
    expect(await run(_form(TFormLoadedListPage())), original);
  });
}
