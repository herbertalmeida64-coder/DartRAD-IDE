// Testes de COMPORTAMENTO do formulário importado de lib/screens/navegacao_lista.dart (a barra de
// navegação com os destinos de um `for` e o botão flutuante com texto numa variável). Correm no
// portão (tool/portao.dart), na cópia da fixture, depois de importada: aqui o pacote `padroes` e a
// pasta lib/forms ainda não existem, por isso não entram na análise nem na suíte do DartRAD.
//
// Foram escritos antes da regra, e falhavam (a barra não saía; o botão saía pela direita).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_list_nav_shell.dart';
import 'package:padroes/forms/form_wrapped_scaffold.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/navegacao_lista.dart';

void main() {
  for (final (name, home) in [
    ('original', () => const WrappedScaffoldScreen()),
    ('formulário', () => Material(child: TFormWrappedScaffold().widget())),
  ]) {
    testWidgets('$name: o Scaffold dentro de um widget da app tem a barra de título e o botão', (tester) async {
      await tester.pumpWidget(MaterialApp(home: home()));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Fotografias'), findsOneWidget, reason: name);
      expect(find.byIcon(Icons.search), findsOneWidget, reason: name);
    });
  }

  for (final (name, home) in [
    ('original', () => const ListNavShellScreen()),
    ('formulário', () => Material(child: TFormListNavShell().widget())),
  ]) {
    testWidgets('$name: os destinos à vista e o botão flutuante dentro da janela', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: home()));
      await tester.pump(const Duration(milliseconds: 50));
      for (final t in ['Início', 'Agenda', 'Mais']) {
        expect(find.text(t), findsOneWidget, reason: '$name: o destino $t');
      }
      final fab = tester.getRect(find.text('Novo atendimento'));
      expect(fab.right, lessThanOrEqualTo(400), reason: '$name: o texto do botão vê-se ($fab)');
      expect(fab.left, greaterThanOrEqualTo(0));
    });

    // (escrito antes de o importador desligar o MoveToTopWhenWide: a 1280 px a barra subia para o
    // cimo da janela, e a NavigationBar do Flutter fica sempre em baixo)
    testWidgets('$name: a 1280 px a barra de navegação continua em baixo', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: home()));
      await tester.pump(const Duration(milliseconds: 50));
      final at = tester.getRect(find.text('Início'));
      expect(at.top, greaterThan(800), reason: '$name: o destino Início ($at)');
    });
  }
}
