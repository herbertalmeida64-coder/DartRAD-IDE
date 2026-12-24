// Testes de COMPORTAMENTO dos formulários importados de lib/screens/musica_tenda.dart, casos 2
// a 5 (o ecrã largo). Correm no portão (tool/portao.dart), na cópia da fixture, depois de
// importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem, por isso não entram
// na análise nem na suíte do DartRAD.
//
// Cada teste abre o ecrã ORIGINAL e o formulário importado a 1280 px e compara onde ficam os
// mesmos textos. Foram escritos antes das correções: os três falhavam (o título em x=0, o
// conteúdo centrado com outra largura ou encostado à esquerda).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_centered_box.dart';
import 'package:padroes/forms/form_centered_tabs.dart';
import 'package:padroes/forms/form_reading_list.dart';
import 'package:padroes/forms/form_wide_title.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/musica_tenda.dart';

/// Abre [home] num ecrã de 1280×800 e devolve, para cada texto pedido, onde começa (esquerda) e
/// onde acaba (direita).
Future<Map<String, (double, double)>> _measure(WidgetTester tester, Widget home, List<String> texts) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final out = <String, (double, double)>{};
  for (final t in texts) {
    final r = tester.getRect(find.text(t).first);
    out[t] = (r.left, r.right);
  }
  // (desmonta, para o formulário a seguir começar do zero)
  await tester.pumpWidget(const SizedBox());
  return out;
}

Widget _form(TForm form) => Material(child: form.widget());

/// O meio de um texto medido (esquerda, direita).
double _mid((double, double) r) => (r.$1 + r.$2) / 2;

void main() {
  testWidgets('2: o título de uma AppBar que não é a raiz começa onde começa no original', (tester) async {
    final original = await _measure(tester, const WideTitleScreen(), ['Música']);
    final form = await _measure(tester, _form(TFormWideTitle()), ['Música']);
    // (no original: x=16, a margem do título da AppBar)
    expect(original['Música']!.$1, 16);
    expect(form['Música']!.$1, closeTo(original['Música']!.$1, 1));
  });

  // (escrito antes de o título da AppBar que não é a raiz ter as medidas da barra: com 16 em
  // negrito numa faixa sem altura, o título ficava 3 abaixo e as abas 5 acima)
  testWidgets('2: o título de uma AppBar que não é a raiz e as abas ficam à altura do original', (tester) async {
    Future<Map<String, double>> tops(Widget home) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: home));
      await tester.pump(const Duration(milliseconds: 50));
      final out = {for (final t in ['Música', 'Esta semana']) t: tester.getRect(find.text(t)).top};
      await tester.pumpWidget(const SizedBox());
      return out;
    }

    final original = await tops(const WideTitleScreen());
    final form = await tops(_form(TFormWideTitle()));
    for (final t in original.keys) {
      expect(form[t]!, closeTo(original[t]!, 3), reason: '"$t": original ${original[t]}, formulário ${form[t]}');
    }
  });

  // (os dois da barra das abas foram escritos antes de o importador usar o TabsFill e o
  // TabBarMaxWidth do TPageControl: as abas ficavam encostadas à esquerda e falhavam)
  testWidgets('2: a TabBar do Flutter reparte a largura pelas abas', (tester) async {
    const texts = ['Esta semana', 'Arquivo'];
    final original = await _measure(tester, const WideTitleScreen(), texts);
    final form = await _measure(tester, _form(TFormWideTitle()), texts);
    // (no original: duas abas de 640, com o texto ao meio de cada uma)
    expect(_mid(original['Esta semana']!), closeTo(320, 0.5));
    expect(_mid(original['Arquivo']!), closeTo(960, 0.5));
    expect(_mid(form['Esta semana']!), closeTo(_mid(original['Esta semana']!), 1));
    expect(_mid(form['Arquivo']!), closeTo(_mid(original['Arquivo']!), 1));
  });

  // (escrito antes de o importador dar à faixa a altura da TabBar do Flutter: ficava com os 28
  // do TPageControl, e o texto da página subia 18)
  testWidgets('2: a faixa das abas da TabBar do Flutter tem a altura dela (46 com abas de texto)', (tester) async {
    Future<double> gap(Widget home) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: home));
      await tester.pump(const Duration(milliseconds: 50));
      final d = tester.getRect(find.text('Hinos desta semana')).top - tester.getRect(find.text('Esta semana')).top;
      await tester.pumpWidget(const SizedBox());
      return d;
    }

    final original = await gap(const WideTitleScreen());
    final form = await gap(_form(TFormWideTitle()));
    expect(form, closeTo(original, 1.5), reason: 'da aba ao texto da página: original $original, formulário $form');
  });

  testWidgets('5: a barra das abas de um widget da app fica ao centro, com a largura máxima', (tester) async {
    const texts = ['Esta semana', 'Arquivo'];
    final original = await _measure(tester, const CenteredTabsScreen(), texts);
    final form = await _measure(tester, _form(TFormCenteredTabs()), texts);
    // (no original: as abas de x=364 a x=916, duas de 276, com o texto ao meio de cada uma)
    expect(_mid(original['Esta semana']!), closeTo(502, 0.5));
    expect(_mid(original['Arquivo']!), closeTo(778, 0.5));
    expect(_mid(form['Esta semana']!), closeTo(_mid(original['Esta semana']!), 1));
    expect(_mid(form['Arquivo']!), closeTo(_mid(original['Arquivo']!), 1));
  });

  for (final width in [400.0, 1280.0]) {
    testWidgets('5: a faixa das abas tem as margens e a altura do widget da app, a ${width.round()} px', (
      tester,
    ) async {
      // O meio de cada aba (na horizontal), e quanto vai do meio das abas (na vertical) ao fundo
      // da faixa: o texto da página está encostado ao cimo dela, logo por baixo da faixa.
      Future<List<double>> run(Widget home) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(home: home));
        await tester.pump(const Duration(milliseconds: 50));
        final first = tester.getRect(find.text('Esta semana').first);
        final second = tester.getRect(find.text('Arquivo').first);
        final page = tester.getRect(find.text('Hinos desta semana'));
        final out = [first.center.dx, second.center.dx, page.top - first.center.dy];
        await tester.pumpWidget(const SizedBox());
        return out;
      }

      final original = await run(const CenteredTabsScreen());
      // (no original: 16 + 4 de margem de cada lado; do meio das abas ao fundo, cerca de 20 + 4 + 10)
      if (width == 400) expect(original[0], closeTo(20 + 90, 0.5));
      final form = await run(_form(TFormCenteredTabs()));
      expect(form[0], closeTo(original[0], 1), reason: 'meio da primeira aba: $form contra $original');
      expect(form[1], closeTo(original[1], 1), reason: 'meio da segunda aba: $form contra $original');
      // (o TPageControl tem 2 px de contorno por baixo da barra)
      expect(form[2], closeTo(original[2], 3), reason: 'do meio das abas ao fundo da faixa: $form contra $original');
    });
  }

  testWidgets('3: Align + ConstrainedBox(maxWidth) fica centrado com a largura máxima', (tester) async {
    const texts = ['Hino 12', '3:45', 'Hino 40', '4:10'];
    final original = await _measure(tester, const CenteredBoxScreen(), texts);
    final form = await _measure(tester, _form(TFormCenteredBox()), texts);
    // (no original: 560 de largura, de x=360 a x=920)
    expect(original['Hino 12']!.$1, 360);
    expect(original['3:45']!.$2, 920);
    expect(original['Hino 40']!.$1, 360);
    expect(original['4:10']!.$2, 920);
    // (a) escrito no ecrã
    expect(form['Hino 12']!.$1, closeTo(original['Hino 12']!.$1, 1));
    expect(form['3:45']!.$2, closeTo(original['3:45']!.$2, 1));
    // (b) dentro de um widget da app
    expect(form['Hino 40']!.$1, closeTo(original['Hino 40']!.$1, 1));
    expect(form['4:10']!.$2, closeTo(original['4:10']!.$2, 1));
  });

  testWidgets('4: um widget da app que centra por LayoutBuilder fica com a largura de leitura', (tester) async {
    const texts = ['Hinos desta semana', 'Hino 7', '2:30'];
    final original = await _measure(tester, const ReadingListScreen(), texts);
    final form = await _measure(tester, _form(TFormReadingList()), texts);
    // (no original: 720 − 2×16 = 688 de largura, de x=296 a x=984)
    expect(original['Hino 7']!.$1, 296);
    expect(original['2:30']!.$2, 984);
    expect(form['Hinos desta semana']!.$1, closeTo(original['Hinos desta semana']!.$1, 1));
    expect(form['Hino 7']!.$1, closeTo(original['Hino 7']!.$1, 1));
    expect(form['2:30']!.$2, closeTo(original['2:30']!.$2, 1));
  });
}
