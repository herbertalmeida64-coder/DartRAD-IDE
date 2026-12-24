// Testes de COMPORTAMENTO do formulário importado de lib/screens/barras_conteudo.dart (uma AppBar
// no meio do conteúdo). Correm no portão (tool/portao.dart), na cópia da fixture, depois de
// importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem, por isso não entram na
// análise nem na suíte do DartRAD.
//
// Foram escritos antes da regra, e falhavam (o BackButton e o botão da ação não saíam).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_inline_app_bar.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/barras_conteudo.dart';

void main() {
  for (final (name, home) in [
    ('original', () => const InlineAppBarScreen()),
    ('formulário', () => Material(child: TFormInlineAppBar().widget())),
  ]) {
    testWidgets('$name: a barra no conteúdo tem o botão de voltar, o título e a ação', (tester) async {
      await tester.pumpWidget(MaterialApp(home: home()));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(BackButtonIcon), findsOneWidget, reason: name);
      expect(find.byIcon(Icons.attach_file), findsOneWidget, reason: name);
      expect(find.text('Centrada'), findsOneWidget, reason: name);
    });
  }
}
