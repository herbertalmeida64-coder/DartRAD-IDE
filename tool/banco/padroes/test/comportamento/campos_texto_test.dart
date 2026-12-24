// Testes de COMPORTAMENTO dos formulários importados de lib/screens/campos_texto.dart (o texto
// inicial de um campo e a dica de uma decoração feita por uma função da app). Correm no portão
// (tool/portao.dart), na cópia da fixture, depois de importada: aqui o pacote `padroes` e a
// pasta lib/forms ainda não existem, por isso não entram na análise nem na suíte do DartRAD.
//
// Foram escritos antes da correção, e falhavam (o campo vazio, a dica em falta).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_clear_button.dart';
import 'package:padroes/forms/form_controller_text.dart';
import 'package:padroes/forms/form_decorated_field.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/campos_texto.dart';

Future<bool> _shows(WidgetTester tester, Widget home, String text) async {
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final out = find.text(text).evaluate().isNotEmpty;
  await tester.pumpWidget(const SizedBox());
  return out;
}

Widget _form(TForm form) => Material(child: form.widget());

void main() {
  testWidgets('1: o campo abre com o texto com que o controller começa', (tester) async {
    expect(await _shows(tester, const ControllerTextScreen(), 'Ana'), isTrue);
    expect(await _shows(tester, _form(TFormControllerText()), 'Ana'), isTrue, reason: 'o campo abria vazio');
  });

  testWidgets('3: o botão de limpar (um widget do ficheiro) está no campo e limpa-o', (tester) async {
    for (final home in [const ClearButtonScreen(), _form(TFormClearButton())]) {
      await tester.pumpWidget(MaterialApp(home: home));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byIcon(Icons.clear), findsOneWidget, reason: '$home');
      expect(find.text('Apagar isto'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pump();
      expect(find.text('Apagar isto'), findsNothing, reason: '$home: o botão limpa o campo');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('2: a dica da decoração feita por uma função da app', (tester) async {
    expect(await _shows(tester, const DecoratedFieldScreen(), 'Escreve a chave'), isTrue);
    expect(await _shows(tester, _form(TFormDecoratedField()), 'Escreve a chave'), isTrue, reason: 'a dica perdia-se');
  });
}
