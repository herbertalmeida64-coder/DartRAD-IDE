// Testes de COMPORTAMENTO dos formulários importados de lib/screens/imagens_vazias.dart (uma
// imagem que não ocupa lugar quando falha). Correm no portão (tool/portao.dart), na cópia da
// fixture, depois de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem,
// por isso não entram na análise nem na suíte do DartRAD.
//
// Cada teste abre o ecrã ORIGINAL e o formulário importado, espera que a imagem falhe e compara
// onde fica o texto que vem a seguir. Foram escritos antes da regra, e falhavam: a TImage
// ficava com 160 de altura.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_broken_bytes.dart';
import 'package:padroes/forms/form_missing_photo.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/imagens_vazias.dart';

Widget _form(TForm form) => Material(child: form.widget());

/// O que vai do fundo de [before] ao cimo de [after], depois de a imagem falhar.
Future<double> _gap(WidgetTester tester, Widget home, String before, String after) async {
  await tester.pumpWidget(MaterialApp(home: home));
  // A imagem descodifica-se (ou pede-se à rede) fora do relógio dos testes.
  // (duas voltas: a falha chega, o formulário redesenha-se e só então a imagem sai do sítio)
  for (var i = 0; i < 2; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1000)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }
  final out = tester.getRect(find.text(after)).top - tester.getRect(find.text(before)).bottom;
  await tester.pumpWidget(const SizedBox());
  return out;
}

void main() {
  testWidgets('1. bytes que não são uma imagem: não fica o lugar dela', (tester) async {
    final original = await _gap(tester, const BrokenBytesScreen(), 'Antes da capa', 'Depois da capa');
    expect(original, closeTo(0, 0.5));
    final form = await _gap(tester, _form(TFormBrokenBytes()), 'Antes da capa', 'Depois da capa');
    expect(form, closeTo(original, 1));
  });

  testWidgets('2. uma imagem da internet que não chega: não fica o lugar dela', (tester) async {
    final original = await _gap(tester, const MissingPhotoScreen(), 'Antes da fotografia', 'Depois da fotografia');
    expect(original, closeTo(0, 0.5));
    final form = await _gap(tester, _form(TFormMissingPhoto()), 'Antes da fotografia', 'Depois da fotografia');
    expect(form, closeTo(original, 1));
  });
}
