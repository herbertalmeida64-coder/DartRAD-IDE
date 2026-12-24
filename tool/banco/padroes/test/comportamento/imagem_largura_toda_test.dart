// Testes de COMPORTAMENTO dos formulários importados de lib/screens/imagem_largura_toda.dart (a
// imagem tema dos Estudos de uma app real). Correm no portão (tool/portao.dart), na cópia da fixture,
// depois de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem, por isso
// não entram na análise nem na suíte do DartRAD.
//
// Cada teste abre o ecrã ORIGINAL e o formulário importado a 400 e a 1280 px e compara a largura
// da imagem. Foram escritos antes da correção, e falhavam (a imagem ficava com 360).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_full_width_cover.dart';
import 'package:padroes/forms/form_series_cover.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/imagem_largura_toda.dart';

/// Abre [home] num ecrã de [width]×900, devolve o retângulo da imagem e desmonta.
Future<Rect> _image(WidgetTester tester, Widget home, double width) async {
  // (sem a cache das imagens: uma imagem já descodificada noutro teste mudava as medidas)
  imageCache.clear();
  imageCache.clearLiveImages();
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  final images = find.byType(Image);
  expect(images, findsOneWidget, reason: 'uma imagem à vista em $home');
  final out = tester.getRect(images);
  await tester.pumpWidget(const SizedBox());
  return out;
}

Widget _form(TForm form) => Material(child: form.widget());

void main() {
  for (final width in const [400.0, 1280.0]) {
    testWidgets('1: a imagem enche a coluna que não estica, a ${width.toInt()} px', (tester) async {
      final original = await _image(tester, const FullWidthCoverScreen(), width);
      final form = await _image(tester, _form(TFormFullWidthCover()), width);
      // (no original enche a coluna: bem mais do que os 360 do Width de omissão)
      expect(original.width, greaterThan(width * 0.8), reason: 'original: $original');
      expect(form.left, closeTo(original.left, 1), reason: '$form contra $original');
      expect(form.width, closeTo(original.width, 1), reason: '$form contra $original');
    });

    testWidgets('2: a imagem do cartão com FutureBuilder enche a lista, a ${width.toInt()} px', (tester) async {
      final original = await _image(tester, const SeriesCoverScreen(), width);
      final form = await _image(tester, _form(TFormSeriesCover()), width);
      expect(original.width, greaterThan(width * 0.8), reason: 'original: $original');
      expect(form.left, closeTo(original.left, 1), reason: '$form contra $original');
      expect(form.width, closeTo(original.width, 1), reason: '$form contra $original');
    });
  }

  testWidgets('2: a descrição fica numa linha a 1280 px, como no original', (tester) async {
    Future<Rect> description(Widget home) async {
      imageCache.clear();
      imageCache.clearLiveImages();
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: home));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final out = tester.getRect(find.textContaining('Quatro semanas'));
      await tester.pumpWidget(const SizedBox());
      return out;
    }

    final original = await description(const SeriesCoverScreen());
    final form = await description(_form(TFormSeriesCover()));
    expect(form.height, closeTo(original.height, 1), reason: 'linhas: $form contra $original');
  });
}
