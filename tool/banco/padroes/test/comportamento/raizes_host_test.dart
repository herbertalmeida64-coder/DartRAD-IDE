// Testes de COMPORTAMENTO dos formulários importados de lib/screens/raizes_host.dart. Correm no
// portão (tool/portao.dart), na cópia da fixture, depois de importada: aqui o pacote `padroes` e
// a pasta lib/forms ainda não existem, por isso não entram na análise nem na suíte do DartRAD.
//
// Foram escritos ANTES de o importador converter cada caso, com os filhos ainda num TWidgetHost
// (o código original a trabalhar), e convertidos em componentes têm de passar todos. As perguntas:
//   - os filhos são os mesmos e vêm pela mesma ordem do ecrã ORIGINAL (aberto ao lado);
//   - tocar num filho chama o código dele, com o item ou o índice certo;
//   - quando os dados mudam, a lista acompanha (um item a mais, um a menos);
//   - no caso 1, o espaço entre os filhos e a margem esquerda são os do original;
//   - no caso 5 (que fica num host de propósito), os botões estão lado a lado, com a legenda.
// Antes da conversão passavam todos menos o primeiro: no caso 1 a coluna do host centrava os
// filhos (x=36 em vez dos 16 do original, que os encosta à esquerda).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_indexed_links.dart';
import 'package:padroes/forms/form_mapped_tiles.dart';
import 'package:padroes/forms/form_prelude_builder.dart';
import 'package:padroes/forms/form_spaced_fields.dart';
import 'package:padroes/forms/form_wrapped_links.dart';
import 'package:padroes/forms/form_wrapped_tags.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/raizes_host.dart';

Future<void> _open(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _tap(WidgetTester tester, Finder what) async {
  await tester.tap(what);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

/// O retângulo de cada texto.
Map<String, Rect> _rects(WidgetTester tester, List<String> texts) => {
  for (final t in texts) t: tester.getRect(find.text(t).first),
};

/// Abre [home], mede os textos e desmonta (para o ecrã a seguir começar do zero).
Future<Map<String, Rect>> _measure(WidgetTester tester, Widget home, List<String> texts) async {
  await _open(tester, home);
  final out = _rects(tester, texts);
  await tester.pumpWidget(const SizedBox());
  return out;
}

/// Os textos de cima para baixo.
List<String> _order(Map<String, Rect> rects) =>
    rects.keys.toList()..sort((a, b) => rects[a]!.top.compareTo(rects[b]!.top));

Widget _form(TForm form) => Material(child: form.widget());

int _n(String text) => find.text(text).evaluate().length;

void main() {
  group('1: ...[A, B].expand((w) => [w, SizedBox(height: 24)])', () {
    const texts = ['Preenche os teus dados.', 'Nome e apelido', 'Receber novidades', 'Sem novidades', 'Data'];

    testWidgets('os mesmos filhos, pela mesma ordem, com o espaço e a margem do original', (tester) async {
      final original = await _measure(tester, const SpacedFieldsScreen(), texts);
      final form = await _measure(tester, _form(TFormSpacedFields()), texts);
      expect(_order(original), texts);
      expect(_order(form), texts);
      // (no original: 24 px entre o fim de um texto e o princípio do seguinte)
      double gap(Map<String, Rect> r) => r['Nome e apelido']!.top - r['Preenche os teus dados.']!.bottom;
      expect(gap(original), closeTo(24, 0.5));
      expect(gap(form), closeTo(gap(original), 1));
      // (e todos encostados à esquerda, na margem de 16 da página)
      expect(original['Nome e apelido']!.left, 16);
      for (final t in ['Preenche os teus dados.', 'Nome e apelido', 'Sem novidades', 'Data']) {
        expect(form[t]!.left, closeTo(original[t]!.left, 1), reason: 'x de "$t"');
      }
    });

    testWidgets('a linha com a coluna e o botão cabe: a coluna à esquerda, o botão encostado à direita', (
      tester,
    ) async {
      const pair = ['5 de dezembro', 'Mudar'];
      final original = await _measure(tester, const SpacedFieldsScreen(), pair);
      final form = await _measure(tester, _form(TFormSpacedFields()), pair);
      expect(form['5 de dezembro']!.left, closeTo(original['5 de dezembro']!.left, 1));
      // (o botão encosta à direita, dentro da página; o texto acaba até 8 px mais à frente, porque
      // o TButton tem menos margem dos lados do que o TextButton do Flutter)
      expect(form['Mudar']!.right, lessThanOrEqualTo(384));
      expect(form['Mudar']!.right, closeTo(original['Mudar']!.right, 8));
    });

    testWidgets('o interruptor de um dos filhos muda o texto de outro', (tester) async {
      await _open(tester, _form(TFormSpacedFields()));
      expect(_n('Sem novidades'), 1);
      await _tap(tester, find.byType(Switch));
      expect(_n('Sem novidades'), 0);
      expect(_n('Vais receber novidades'), 1);
    });
  });

  group('2: children: itens.map((x) => Tile(x)).toList()', () {
    const texts = ['Contador', 'MethodChannel', 'Imagem', 'BasicMessageChannel', 'Acelerómetro', 'EventChannel'];

    testWidgets('um filho por item, pela ordem do original', (tester) async {
      final original = await _measure(tester, const MappedTilesScreen(), texts);
      final form = await _measure(tester, _form(TFormMappedTiles()), texts);
      expect(_order(original), texts);
      expect(_order(form), texts);
    });

    testWidgets('tocar num item chama o código dele, com esse item', (tester) async {
      await _open(tester, _form(TFormMappedTiles()));
      expect(_n('Aberto: nenhum'), 1);
      await _tap(tester, find.text('Imagem'));
      expect(_n('Aberto: Imagem'), 1);
      await _tap(tester, find.text('Acelerómetro'));
      expect(_n('Aberto: Acelerómetro'), 1);
    });

    testWidgets('um item a mais na coleção: aparece no fim da lista', (tester) async {
      await _open(tester, _form(TFormMappedTiles()));
      expect(_n('Bateria'), 0);
      await _tap(tester, find.text('Juntar um'));
      expect(_n('Bateria'), 1);
      expect(_order(_rects(tester, [...texts, 'Bateria', 'MethodChannel 2'])), [
        ...texts,
        'Bateria',
        'MethodChannel 2',
      ]);
      // (e o novo também sabe quem é)
      await _tap(tester, find.text('Bateria'));
      expect(_n('Aberto: Bateria'), 1);
    });
  });

  group('3: ListView.builder com variáveis antes do return', () {
    const texts = [
      'A1 — Total difere',
      'B4, B9',
      'A2 — Linha sem código',
      'sem células',
      'A3 — Unidade em falta',
      'D7',
    ];

    testWidgets('um item por elemento, com o que as variáveis calculam, pela ordem do original', (tester) async {
      final original = await _measure(tester, const PreludeBuilderScreen(), ['3 achados', ...texts]);
      final form = await _measure(tester, _form(TFormPreludeBuilder()), ['3 achados', ...texts]);
      expect(_order(original), ['3 achados', ...texts]);
      expect(_order(form), ['3 achados', ...texts]);
    });

    testWidgets('um item a menos na coleção: sai da lista e os outros ficam', (tester) async {
      await _open(tester, _form(TFormPreludeBuilder()));
      expect(_n('A1 — Total difere'), 1);
      await _tap(tester, find.text('Resolver o primeiro'));
      expect(_n('2 achados'), 1);
      expect(_n('A1 — Total difere'), 0);
      expect(_n('B4, B9'), 0);
      expect(_order(_rects(tester, texts.sublist(2))), texts.sublist(2));
    });
  });

  group('4: for (var i = 0; i < n; i++) numa lista de filhos', () {
    const texts = ['Hinos de domingo', '1. Hino 12', '2. Hino 40', '3. Hino 7', 'Nenhum aberto'];

    testWidgets('um filho por índice, pela ordem do original', (tester) async {
      final original = await _measure(tester, const IndexedLinksScreen(), texts);
      final form = await _measure(tester, _form(TFormIndexedLinks()), texts);
      expect(_order(original), texts);
      expect(_order(form), texts);
    });

    testWidgets('cada botão sabe o índice dele', (tester) async {
      await _open(tester, _form(TFormIndexedLinks()));
      await _tap(tester, find.text('2. Hino 40'));
      expect(_n('Aberto: Hino 40'), 1);
      await _tap(tester, find.text('3. Hino 7'));
      expect(_n('Aberto: Hino 7'), 1);
    });
  });

  group('5: num Wrap, for (var i…) com um item que é um de dois botões', () {
    const texts = ['Ouvir A', 'Ouvir B', 'Abrir C'];

    testWidgets('os botões têm a legenda e ficam lado a lado, como no original', (tester) async {
      final original = await _measure(tester, const WrappedLinksScreen(), texts);
      final form = await _measure(tester, _form(TFormWrappedLinks()), texts);
      // (os dois primeiros cabem numa linha de 400; o terceiro passa para a de baixo)
      expect(original['Ouvir B']!.top, original['Ouvir A']!.top);
      for (final t in texts.skip(1)) {
        final was = original[t]!.topLeft - original[texts.first]!.topLeft;
        final now = form[t]!.topLeft - form[texts.first]!.topLeft;
        expect(now.dx, closeTo(was.dx, 1), reason: 'x de "$t" em relação ao primeiro');
        expect(now.dy, closeTo(was.dy, 1), reason: 'y de "$t" em relação ao primeiro');
      }
    });

    testWidgets('tocar num botão marca-o: o texto de baixo diz qual', (tester) async {
      for (final home in [const WrappedLinksScreen(), _form(TFormWrappedLinks())]) {
        await _open(tester, home);
        expect(_n('Nada a tocar'), 1);
        await _tap(tester, find.text('Ouvir B'));
        expect(_n('A tocar: B'), 1);
        expect(_n('Nada a tocar'), 0);
        // (o botão marcado troca de ícone)
        expect(find.byIcon(Icons.graphic_eq), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  group('6: num Wrap, for (final x in xs) com um item que é um de dois botões', () {
    const texts = ['Ouvir A', 'Ouvir B', 'Abrir C'];

    testWidgets('os botões têm a legenda e ficam lado a lado, como no original', (tester) async {
      final original = await _measure(tester, const WrappedTagsScreen(), texts);
      final form = await _measure(tester, _form(TFormWrappedTags()), texts);
      expect(original['Ouvir B']!.top, original['Ouvir A']!.top);
      for (final t in texts.skip(1)) {
        final was = original[t]!.topLeft - original[texts.first]!.topLeft;
        final now = form[t]!.topLeft - form[texts.first]!.topLeft;
        expect(now.dx, closeTo(was.dx, 1), reason: 'x de "$t" em relação ao primeiro');
        expect(now.dy, closeTo(was.dy, 1), reason: 'y de "$t" em relação ao primeiro');
      }
    });

    testWidgets('tocar num botão marca-o: o texto de baixo diz qual', (tester) async {
      for (final home in [const WrappedTagsScreen(), _form(TFormWrappedTags())]) {
        await _open(tester, home);
        expect(_n('Nada a tocar'), 1);
        await _tap(tester, find.text('Ouvir B'));
        expect(_n('A tocar: B'), 1);
        expect(find.byIcon(Icons.graphic_eq), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }
    });
  });
}
