// Testes de COMPORTAMENTO dos formulários importados de lib/screens/letras_tema.dart (as
// letras do tema). Correm no portão (tool/portao.dart), na cópia da fixture, depois de
// importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem, por isso não entram
// na análise nem na suíte do DartRAD.
//
// Cada teste abre o ecrã ORIGINAL e o formulário importado e compara, texto a texto, o tamanho
// da letra e se está a negrito (peso 600 ou mais). Compara-se o peso e não a largura porque a
// letra dos testes tem a mesma largura com qualquer peso; numa letra a sério, o negrito a mais
// alargava os textos (o achado veio da ferramenta de fidelidade, que mede com uma letra a
// sério). O primeiro foi escrito antes da correção, e falhava.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_theme_texts.dart';
import 'package:padroes/forms/form_weighted_texts.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/letras_tema.dart';

Widget _form(TForm form) => Material(child: form.widget());

/// Para cada texto: "tamanho da letra, negrito ou normal".
Future<List<String>> _styles(WidgetTester tester, Widget home, List<String> texts) async {
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final out = <String>[];
  for (final t in texts) {
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: find.text(t), matching: find.byType(RichText)),
    );
    final style = paragraph.text.style!;
    final bold = (style.fontWeight ?? FontWeight.w400).value >= 600;
    out.add('${style.fontSize!.round()}, ${bold ? 'negrito' : 'normal'}');
  }
  await tester.pumpWidget(const SizedBox());
  return out;
}

void main() {
  testWidgets('1. os estilos do tema não são negrito', (tester) async {
    const texts = ['Cabeçalho pequeno', 'Cabeçalho médio', 'Título grande', 'Título médio', 'Título pequeno', 'Corpo'];
    final original = await _styles(tester, const ThemeTextsScreen(), texts);
    expect(original, ['24, normal', '28, normal', '22, normal', '16, normal', '14, normal', '14, normal']);
    expect(await _styles(tester, _form(TFormThemeTexts()), texts), original);
  });

  testWidgets('2. o negrito pedido pelo código fica', (tester) async {
    const texts = ['Título carregado', 'Título seiscentos', 'Título normal', 'Solto carregado'];
    final original = await _styles(tester, const WeightedTextsScreen(), texts);
    expect(original, ['22, negrito', '16, negrito', '16, normal', '18, negrito']);
    expect(await _styles(tester, _form(TFormWeightedTexts()), texts), original);
  });

  testWidgets('3. o peso exato da letra é o do original (500 nos títulos médios e pequenos)', (tester) async {
    /// O peso de cada texto (400 quando o estilo não diz nenhum).
    Future<List<int>> weights(Widget home, List<String> texts) async {
      await tester.pumpWidget(MaterialApp(home: home));
      await tester.pump(const Duration(milliseconds: 50));
      final out = [
        for (final t in texts)
          (tester
                      .renderObject<RenderParagraph>(find.descendant(of: find.text(t), matching: find.byType(RichText)))
                      .text
                      .style!
                      .fontWeight ??
                  FontWeight.w400)
              .value,
      ];
      await tester.pumpWidget(const SizedBox());
      return out;
    }

    const plain = ['Cabeçalho médio', 'Título grande', 'Título médio', 'Título pequeno', 'Corpo'];
    final original = await weights(const ThemeTextsScreen(), plain);
    expect(original, [400, 400, 500, 500, 400]);
    expect(await weights(_form(TFormThemeTexts()), plain), original);
    const asked = ['Título carregado', 'Título seiscentos', 'Título normal', 'Solto carregado'];
    final asked0 = await weights(const WeightedTextsScreen(), asked);
    expect(asked0, [700, 600, 400, 700]);
    expect(await weights(_form(TFormWeightedTexts()), asked), asked0);
  });
}
