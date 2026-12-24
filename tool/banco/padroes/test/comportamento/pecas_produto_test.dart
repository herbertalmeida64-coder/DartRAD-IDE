// Testes de COMPORTAMENTO dos formulários importados de lib/screens/pecas_produto.dart (as peças
// que o Produto juntou a 05/12). Correm no portão (tool/portao.dart), na cópia da fixture, depois
// de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem, por isso não
// entram na análise nem na suíte do DartRAD.
//
// Cada teste abre o ecrã ORIGINAL e o formulário importado a 400 px, compara onde ficam os
// textos e os ícones, e faz os mesmos toques. Foram escritos antes de o importador ligar as
// peças, e falhavam: os ícones e os botões não apareciam, e os cartões ficavam encostados.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_actions2.dart';
import 'package:padroes/forms/form_cards.dart';
import 'package:padroes/forms/form_favorite_tile.dart';
import 'package:padroes/forms/form_field_icons.dart';
import 'package:padroes/forms/form_toggle_icon.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/pecas_produto.dart';

Widget _form(TForm form) => Material(child: form.widget());

Future<void> _open(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
}

void _near(Offset form, Offset original, String what, [double tolerance = 1]) {
  expect(form.dx, closeTo(original.dx, tolerance), reason: '$what à esquerda: $form contra $original');
  expect(form.dy, closeTo(original.dy, tolerance), reason: '$what em cima: $form contra $original');
}

void main() {
  mainToggle();
  testWidgets('1. os botões de ícone das actions ficam na barra de título e respondem', (tester) async {
    Future<List<Object>> run(Widget home) async {
      await _open(tester, home);
      final search = tester.getTopLeft(find.byIcon(Icons.search));
      final settings = tester.getTopLeft(find.byIcon(Icons.settings));
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pump();
      final last = find.text('Última: definições').evaluate().length;
      await tester.pumpWidget(const SizedBox());
      return [search, settings, last];
    }

    final original = await run(const ActionsScreen());
    final form = await run(_form(TFormActions2()));
    _near(form[0] as Offset, original[0] as Offset, 'procurar');
    _near(form[1] as Offset, original[1] as Offset, 'definições');
    expect(form[2], 1, reason: 'o toque no botão da barra corre o que o original fazia');
  });

  testWidgets('2. os ícones dos campos: o do início, o botão de limpar e o olho', (tester) async {
    Future<List<Object>> run(Widget home) async {
      await _open(tester, home);
      final at = [
        tester.getTopLeft(find.byIcon(Icons.search)),
        tester.getTopLeft(find.byIcon(Icons.clear)),
        tester.getTopLeft(find.byIcon(Icons.visibility)),
        tester.getTopLeft(find.text('Fim dos campos')),
      ];
      // (o campo começa com o texto do controller, TextEditingController(text: 'Ana'))
      expect(find.text('Ana'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pump();
      final cleared = find.text('Ana').evaluate().isEmpty;
      await tester.pumpWidget(const SizedBox());
      return [...at, cleared];
    }

    final original = await run(const FieldIconsScreen());
    final form = await run(_form(TFormFieldIcons()));
    for (final (i, what) in ['ícone do início', 'botão de limpar', 'olho', 'texto de baixo'].indexed) {
      _near(form[i] as Offset, original[i] as Offset, what, 2);
    }
    expect(original[4], isTrue);
    expect(form[4], isTrue, reason: 'o botão de limpar limpa o campo');
  });

  testWidgets('3. o botão de favorito à direita da linha troca o ícone e não é o toque da linha', (tester) async {
    Future<List<Object>> run(Widget home) async {
      await _open(tester, home);
      final at = tester.getTopLeft(find.byIcon(Icons.favorite_border));
      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pump();
      final after = [find.byIcon(Icons.favorite).evaluate().length, find.text('Favorito: sim').evaluate().length];
      await tester.pumpWidget(const SizedBox());
      return [at, ...after];
    }

    final original = await run(const FavoriteTileScreen());
    final form = await run(_form(TFormFavoriteTile()));
    _near(form[0] as Offset, original[0] as Offset, 'coração');
    expect(form.sublist(1), original.sublist(1));
  });

  testWidgets('4. dois cartões seguidos têm os 4 px de margem do Card', (tester) async {
    Future<List<Offset>> run(Widget home) async {
      await _open(tester, home);
      final out = [
        for (final t in ['Primeiro cartão', 'Segundo cartão', 'Fim dos cartões']) tester.getTopLeft(find.text(t)),
      ];
      await tester.pumpWidget(const SizedBox());
      return out;
    }

    final original = await run(const CardsScreen());
    final form = await run(_form(TFormCards()));
    for (var i = 0; i < original.length; i++) {
      _near(form[i], original[i], 'texto ${i + 1}');
    }
  });
}

void mainToggle() {
  testWidgets('5. o ícone e a dica que dependem do estado mudam com o toque', (tester) async {
    Future<List<Object?>> run(Widget home) async {
      await _open(tester, home);
      final at = [tester.getTopLeft(find.byIcon(Icons.table_rows)), tester.getTopLeft(find.byIcon(Icons.light_mode))];
      String? tip(IconData icon) {
        final t = find.ancestor(of: find.byIcon(icon), matching: find.byType(Tooltip));
        return t.evaluate().isEmpty ? null : tester.widget<Tooltip>(t.first).message;
      }

      final before = [tip(Icons.table_rows), tip(Icons.light_mode)];
      await tester.tap(find.byIcon(Icons.table_rows));
      await tester.tap(find.byIcon(Icons.light_mode));
      await tester.pump();
      final after = [
        find.byIcon(Icons.bar_chart).evaluate().length,
        find.byIcon(Icons.dark_mode).evaluate().length,
        tip(Icons.bar_chart),
      ];
      await tester.pumpWidget(const SizedBox());
      return [...at, ...before, ...after];
    }

    final original = await run(const ToggleIconScreen());
    expect(original.sublist(2), ['Ver tabela', 'Trocar o tema', 1, 1, 'Ver gráfico']);
    final form = await run(_form(TFormToggleIcon()));
    _near(form[0]! as Offset, original[0]! as Offset, 'botão da tabela');
    _near(form[1]! as Offset, original[1]! as Offset, 'botão do tema');
    expect(form.sublist(2), original.sublist(2));
  });
}
