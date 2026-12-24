// Testes de COMPORTAMENTO dos formulários importados de lib/screens/construtores_future.dart.
// Correm no portão (tool/portao.dart), na cópia da fixture, depois de importada: aqui o pacote
// `padroes` e a pasta lib/forms ainda não existem, por isso não entram na análise nem na suíte
// do DartRAD.
//
// Foram escritos ANTES de o importador converter estes FutureBuilder: com o FutureBuilder inteiro
// num TWidgetHost passam (é o widget original a trabalhar) e, convertido, têm de continuar a
// passar. As perguntas:
//   - refaz quando o Future resolve (bem ou mal);
//   - recomeça quando o ecrã troca de Future (o "tentar de novo" com `_future = _load()`);
//   - não pede outra vez quando nada muda (nem com um setState que não tem a ver);
//   - fechado o formulário, um Future que acaba depois não rebenta.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_picture.dart';
import 'package:padroes/forms/form_verse_page.dart';
import 'package:padroes/forms/form_verse_panel.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/construtores_future.dart';

Widget _app(TForm form) => MaterialApp(home: Material(child: form.widget()));

/// O Future que acabou e o desenho que vem a seguir.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 20));
  await tester.pump(const Duration(milliseconds: 20));
}

int _n(String text) => find.text(text).evaluate().length;

void main() {
  group('FutureBuilder 1: variável no ramo do erro e "tentar de novo" a trocar o Future', () {
    late VerseService svc;

    Future<void> open(WidgetTester tester) async {
      svc = VerseService();
      await tester.pumpWidget(_app(TFormVersePage()..service = svc));
      await _settle(tester);
    }

    testWidgets('à espera, depois os dados', (tester) async {
      await open(tester);
      expect(svc.calls, 1);
      expect(_n('A carregar o versículo'), 1);
      expect(_n('João 3:16'), 0);

      svc.complete('Porque Deus amou o mundo');
      await _settle(tester);
      expect(_n('A carregar o versículo'), 0, reason: 'o Future resolveu e o ecrã não se refez');
      expect(_n('João 3:16'), 1);
      expect(_n('Porque Deus amou o mundo'), 1);
      expect(_n('5 palavras'), 1);
    });

    testWidgets('o erro (com a variável do ramo) e o "tentar de novo", que pede outra vez', (tester) async {
      await open(tester);
      svc.fail(const VerseException('sem rede'));
      await _settle(tester);
      expect(_n('A carregar o versículo'), 0);
      expect(_n('sem rede'), 1);

      await tester.tap(find.text('Tentar de novo'));
      await _settle(tester);
      expect(svc.calls, 2, reason: 'o Future foi trocado e o ecrã não recomeçou');
      expect(_n('A carregar o versículo'), 1);
      expect(_n('sem rede'), 0);

      // um erro que não é da app
      svc.fail(StateError('outro'));
      await _settle(tester);
      expect(_n('Erro: Bad state: outro'), 1);

      await tester.tap(find.text('Tentar de novo'));
      await _settle(tester);
      svc.complete('No princípio');
      await _settle(tester);
      expect(svc.calls, 3);
      expect(_n('No princípio'), 1);
      expect(_n('2 palavras'), 1);
      expect(_n('Tentar de novo'), 0);
    });

    testWidgets('nada mudou: não pede outra vez, nem com um setState que não tem a ver', (tester) async {
      await open(tester);
      svc.complete('Porque Deus amou o mundo');
      await _settle(tester);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(svc.calls, 1, reason: 'pediu outra vez sem ninguém ter trocado o Future');

      await tester.tap(find.text('Toques: 0'));
      await _settle(tester);
      expect(_n('Toques: 1'), 1);
      expect(svc.calls, 1, reason: 'um setState que não trocou o Future fez pedir outra vez');
      expect(_n('Porque Deus amou o mundo'), 1);
      expect(_n('A carregar o versículo'), 0);
    });

    testWidgets('fechado o formulário, o Future que acaba depois não rebenta', (tester) async {
      await open(tester);
      await tester.pumpWidget(const SizedBox());
      await _settle(tester);
      svc.complete('tarde demais');
      await _settle(tester);
      expect(tester.takeException(), isNull);
    });
  });

  group('FutureBuilder 2: variáveis do snapshot e o snapshot inteiro passado a um método', () {
    late VerseService svc;

    Future<void> open(WidgetTester tester) async {
      svc = VerseService();
      await tester.pumpWidget(_app(TFormVersePanel()..service = svc));
      await _settle(tester);
    }

    testWidgets('o cabeçalho e o conteúdo acompanham o Future', (tester) async {
      await open(tester);
      expect(svc.calls, 1);
      expect(_n('Salmo 23'), 1);
      expect(_n('A carregar o painel'), 1);

      svc.complete('O Senhor');
      await _settle(tester);
      expect(_n('A carregar o painel'), 0, reason: 'o Future resolveu e o conteúdo não se refez');
      expect(_n('Texto: O Senhor'), 1);
      expect(_n('Salmo 23 · 8 letras'), 1, reason: 'a variável do builder não acompanhou os dados');
      expect(_n('Salmo 23'), 0);
    });

    testWidgets('o erro e o "repetir" (dentro do método), que pede outra vez', (tester) async {
      await open(tester);
      svc.fail(const VerseException('sem rede'));
      await _settle(tester);
      expect(_n('Falhou: VerseException(sem rede)'), 1);
      expect(_n('Salmo 23'), 1);

      await tester.tap(find.text('Repetir'));
      await _settle(tester);
      expect(svc.calls, 2, reason: 'o Future foi trocado e o ecrã não recomeçou');
      expect(_n('A carregar o painel'), 1);
      expect(_n('Repetir'), 0);

      svc.complete('é o meu pastor');
      await _settle(tester);
      expect(_n('Texto: é o meu pastor'), 1);
      expect(_n('Salmo 23 · 14 letras'), 1);

      await tester.pump(const Duration(seconds: 1));
      expect(svc.calls, 2, reason: 'pediu outra vez sem ninguém ter trocado o Future');
    });
  });

  group('FutureBuilder 3: o Future começa por não existir e é um botão que o cria', () {
    late VerseService svc;

    Future<void> open(WidgetTester tester) async {
      svc = VerseService();
      await tester.pumpWidget(_app(TFormPicture()..service = svc));
      await _settle(tester);
    }

    testWidgets('sem Future não pede nada; com ele, espera e mostra', (tester) async {
      await open(tester);
      expect(svc.calls, 0, reason: 'pediu sem ninguém ter carregado no botão');
      expect(_n('Sem imagem'), 1);
      expect(_n('A pedir a imagem'), 0);

      await tester.tap(find.text('Pedir imagem'));
      await _settle(tester);
      expect(svc.calls, 1);
      expect(_n('Sem imagem'), 0);
      expect(_n('A pedir a imagem'), 1, reason: 'o Future passou a existir e o ecrã não recomeçou');

      svc.complete('gato');
      await _settle(tester);
      expect(_n('A pedir a imagem'), 0);
      expect(_n('Imagem: gato'), 1);

      // pedir outra: enquanto espera já não mostra a anterior
      await tester.tap(find.text('Pedir imagem'));
      await _settle(tester);
      expect(svc.calls, 2);
      expect(_n('Imagem: gato'), 0);
      expect(_n('A pedir a imagem'), 1);
      svc.complete('cão');
      await _settle(tester);
      expect(_n('Imagem: cão'), 1);
    });

    testWidgets('o erro fica à vista até o pedido seguinte acabar', (tester) async {
      await open(tester);
      await tester.tap(find.text('Pedir imagem'));
      await _settle(tester);
      svc.fail(const VerseException('sem câmara'));
      await _settle(tester);
      expect(_n('sem câmara'), 1);
      expect(_n('A pedir a imagem'), 0);

      // (o snapshot de um FutureBuilder guarda o erro enquanto espera pelo Future seguinte, e
      // este builder vê o erro antes de ver se acabou)
      await tester.tap(find.text('Pedir imagem'));
      await _settle(tester);
      expect(svc.calls, 2);
      expect(_n('sem câmara'), 1);
      expect(_n('A pedir a imagem'), 0);

      svc.complete('gato');
      await _settle(tester);
      expect(_n('sem câmara'), 0);
      expect(_n('Imagem: gato'), 1);
    });
  });
}
