// Testes de COMPORTAMENTO da m4-importador-1-1-49 (lib/screens/args_vivos.dart): o pai muda por dentro
// um objeto que passa ao filho e faz setState. Correm no portão, na cópia da fixture, depois de
// importada (o pacote `padroes` e a pasta lib/forms ainda não existem aqui).
//
// Cada teste corre o ecrã ORIGINAL e o formulário importado com os mesmos gestos: escrever no campo do
// filho, carregar em «Mais» e ver o texto do filho e o campo. Escritos antes da correção: o a) falhava
// (o cartão ficava em «vai em 0»).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_campo_vivo.dart';
import 'package:padroes/forms/form_mostra_vivo.dart';
import 'package:padroes/forms/form_vivos_cartao.dart';
import 'package:padroes/forms/form_vivos_fixo.dart';
import 'package:padroes/forms/form_vivos_lista.dart';
import 'package:padroes/forms/form_vivos_moldura.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/args_vivos.dart';

Widget _form(TForm form) => Material(child: form.widget());

/// Abre [home], escreve [nota] no primeiro campo, carrega no botão [botao] e devolve se [depois] se
/// vê e se a nota ficou no campo.
Future<(bool, bool)> _gestos(WidgetTester tester, Widget home, String botao, String depois, String nota) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  await tester.enterText(find.byType(TextField).first, nota);
  await tester.pump();
  await tester.tap(find.text(botao).first);
  await tester.pump(const Duration(milliseconds: 50));
  final out = (find.text(depois).evaluate().isNotEmpty, find.text(nota).evaluate().isNotEmpty);
  await tester.pumpWidget(const SizedBox());
  return out;
}

void main() {
  testWidgets('a) o cartão que lê o objeto mudado no lugar mostra o valor novo, e o campo dele fica', (tester) async {
    final original = await _gestos(tester, const VivosCartaoScreen(), 'Mais', 'Cartão vai em 1', 'olá');
    expect(original, (true, true));
    final form = await _gestos(tester, _form(TFormVivosCartao()), 'Mais', 'Cartão vai em 1', 'olá');
    expect(form.$1, isTrue, reason: 'o texto do cartão passa a 1');
    expect(form.$2, isTrue, reason: 'o que se escreveu no campo do cartão fica');
  });

  testWidgets('b) a moldura (filho com estado) mostra o valor novo e guarda o que se escreveu', (tester) async {
    final original = await _gestos(tester, const VivosMolduraScreen(), 'Mais', 'Moldura vai em 1', 'nota');
    expect(original, (true, true));
    final form = await _gestos(tester, _form(TFormVivosMoldura()), 'Mais', 'Moldura vai em 1', 'nota');
    expect(form.$1, isTrue, reason: 'o texto da moldura passa a 1');
    expect(form.$2, isTrue, reason: 'o campo da moldura não é recriado');
  });

  testWidgets('c) com argumentos que não mudam, o filho fica como está (o campo também)', (tester) async {
    final original = await _gestos(tester, const VivosFixoScreen(), 'Carregado 0', 'Sempre 7', 'fica');
    expect(original, (true, true));
    final form = await _gestos(tester, _form(TFormVivosFixo()), 'Carregado 0', 'Sempre 7', 'fica');
    expect(form, (true, true));
  });

  testWidgets('d) numa lista, o item mudado por dentro mostra o valor novo', (tester) async {
    Future<bool> feita(Widget home) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: home));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Feita').first);
      await tester.pump(const Duration(milliseconds: 50));
      final out = find.text('Lavar: feita').evaluate().isNotEmpty && find.text('Pintar: por fazer').evaluate().isNotEmpty;
      await tester.pumpWidget(const SizedBox());
      return out;
    }

    expect(await feita(const VivosListaScreen()), isTrue);
    expect(await feita(_form(TFormVivosLista())), isTrue, reason: 'o item da lista refresca-se');
  });

  // e) e f): o cartão e a moldura abertos sozinhos (os formulários do MostraVivo e do CampoVivo), com um
  // Contador que já vai em 1: o texto lê o objeto que lhes deram.
  Future<bool> sozinho(WidgetTester tester, Widget home, String texto) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: home));
    await tester.pump(const Duration(milliseconds: 50));
    final out = find.text(texto).evaluate().isNotEmpty;
    await tester.pumpWidget(const SizedBox());
    return out;
  }

  testWidgets('e) o FormMostraVivo com um Contador em 1 mostra «Cartão vai em 1»', (tester) async {
    final c = Contador()..n = 1;
    expect(await sozinho(tester, Material(child: MostraVivo(c: c)), 'Cartão vai em 1'), isTrue);
    expect(await sozinho(tester, _form(TFormMostraVivo()..c = c), 'Cartão vai em 1'), isTrue);
  });

  testWidgets('f) o FormCampoVivo com um Contador em 1 mostra «Moldura vai em 1»', (tester) async {
    final c = Contador()..n = 1;
    expect(await sozinho(tester, Material(child: CampoVivo(c: c)), 'Moldura vai em 1'), isTrue);
    expect(await sozinho(tester, _form(TFormCampoVivo()..c = c), 'Moldura vai em 1'), isTrue);
  });
}
