// Testes de COMPORTAMENTO dos formulários importados de lib/screens/fundo.dart (o fundo da
// página). Correm no portão (tool/portao.dart), na cópia da fixture, depois de importada: aqui
// o pacote `padroes` e a pasta lib/forms ainda não existem, por isso não entram na análise nem
// na suíte do DartRAD.
//
// Cada teste abre o ecrã ORIGINAL e o formulário importado, no tema claro e no escuro, e
// compara a cor com que o fundo da página é pintado. Foram escritos antes da correção, e o
// primeiro falhava: o formulário saía sem Color e ficava cinzento (clBtnFace).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_plain_background.dart';
import 'package:padroes/forms/form_tinted_background.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/fundo.dart';

Widget _form(TForm form) => Material(child: form.widget());

/// A cor com que o Scaffold da página pinta o fundo (o Material que ele põe por baixo de tudo).
Future<int> _background(WidgetTester tester, Widget home, Brightness brightness) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo, brightness: brightness),
      ),
      home: home,
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  final scaffold = find.byType(Scaffold).first;
  final material = tester.widget<Material>(find.descendant(of: scaffold, matching: find.byType(Material)).first);
  final out = material.color!.toARGB32();
  await tester.pumpWidget(const SizedBox());
  return out;
}

String _hex(int c) => '#${c.toRadixString(16).padLeft(8, '0')}';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('1. sem cor no Scaffold: o fundo é a superfície do tema (${brightness.name})', (tester) async {
      final original = await _background(tester, const PlainBackgroundScreen(), brightness);
      final form = await _background(tester, _form(TFormPlainBackground()), brightness);
      expect(_hex(form), _hex(original));
    });

    testWidgets('2. com backgroundColor: o fundo é essa cor (${brightness.name})', (tester) async {
      final original = await _background(tester, const TintedBackgroundScreen(), brightness);
      final form = await _background(tester, _form(TFormTintedBackground()), brightness);
      expect(_hex(original), '#fffff8e1');
      expect(_hex(form), _hex(original));
    });
  }
}
