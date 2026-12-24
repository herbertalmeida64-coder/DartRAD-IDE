// Testes de COMPORTAMENTO do formulário importado de lib/screens/abas_rota.dart (a barra de abas
// por baixo do título sem páginas no ecrã). Correm no portão (tool/portao.dart), na cópia da
// fixture, depois de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem,
// por isso não entram na análise nem na suíte do DartRAD.
//
// Foram escritos antes da regra, e falhavam (a barra das abas não saía).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_routed_tabs.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/abas_rota.dart';

void main() {
  for (final (name, home) in [
    ('original', () => const RoutedTabsScreen()),
    ('formulário', () => Material(child: TFormRoutedTabs().widget())),
  ]) {
    testWidgets('$name: as abas estão à vista e mudam a página', (tester) async {
      await tester.pumpWidget(MaterialApp(home: home()));
      await tester.pump(const Duration(milliseconds: 50));
      for (final t in ['Populares', 'Novos', 'Todos']) {
        expect(find.text(t), findsOneWidget, reason: '$name: a aba $t');
      }
      expect(find.byIcon(Icons.new_releases), findsOneWidget);
      expect(find.text('Página dos populares'), findsOneWidget);
      await tester.tap(find.text('Novos'));
      await tester.pumpAndSettle();
      expect(find.text('Página dos novos'), findsOneWidget, reason: '$name: a aba muda a página');
    });
  }
}
