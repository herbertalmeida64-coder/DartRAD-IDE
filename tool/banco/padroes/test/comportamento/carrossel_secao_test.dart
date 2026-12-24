// Testes de COMPORTAMENTO do formulário importado de lib/screens/carrossel_secao.dart (um
// CarouselView numa coluna ao centro do cartão de uma secção). Correm no portão (tool/portao.dart),
// na cópia da fixture, depois de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não
// existem, por isso não entram na análise nem na suíte do DartRAD.
//
// Foram escritos antes da correção, e falhavam: a coluna ficava com 360 ao centro e o carrossel
// cortava o terceiro item.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_carousel_page.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/carrossel_secao.dart';

/// A largura do carrossel e se o texto "Item 2" se vê inteiro; e o meio do texto "Curto".
Future<(double, bool, double)> _measure(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final carousel = tester.getRect(find.byType(CarouselView));
  final item = tester.getRect(find.text('Item 2'));
  final short = tester.getCenter(find.text('Curto')).dx;
  await tester.pumpWidget(const SizedBox());
  return (carousel.width, item.left >= carousel.left && item.right <= carousel.right, short);
}

void main() {
  testWidgets('a 1280 px o carrossel tem a largura do cartão e o terceiro item vê-se', (tester) async {
    final original = await _measure(tester, const CarouselPageScreen());
    final form = await _measure(tester, Material(child: TFormCarouselPage().widget()));
    expect(original.$2, isTrue, reason: 'no original o "Item 2" vê-se');
    expect(form.$1, closeTo(original.$1, 12), reason: 'a largura do carrossel: ${form.$1} contra ${original.$1}');
    expect(form.$2, isTrue, reason: 'no formulário o "Item 2" vê-se');
    // (a secção só com um texto de maxLines não estica: esticada, o texto ia para a esquerda do
    // cartão, perto de x 30. Que a coluna de 360 encolha ao texto, como no original (x 640), é
    // outra diferença, só de posição na horizontal, que a fasquia não conta.)
    expect(original.$3, closeTo(640, 3));
    expect(form.$3, greaterThan(400), reason: 'o texto "Curto" não foi para a esquerda do cartão: ${form.$3}');
  });
}
