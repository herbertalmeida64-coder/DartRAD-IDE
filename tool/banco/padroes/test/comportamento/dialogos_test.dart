// Testes de COMPORTAMENTO dos formulários importados de lib/screens/dialogos.dart (um widget
// que é um AlertDialog ou um Dialog → um formulário em modo de diálogo). Correm no portão
// (tool/portao.dart), na cópia da fixture, depois de importada: aqui o pacote `padroes` e a
// pasta lib/forms ainda não existem, por isso não entram na análise nem na suíte do DartRAD.
//
// Cada teste abre o ORIGINAL com showDialog e o formulário com showModal, faz os mesmos toques
// e compara o que se vê e o que o diálogo devolve a quem o abriu.
//
// Os textos do caso 1 são curtos de propósito: o AlertDialog alarga com o texto (até 560) e o
// formulário tem a largura fixa (400). Com a letra dos testes, um texto mais comprido partia-se
// em duas linhas só no formulário.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_about_box_dialog.dart';
import 'package:padroes/forms/form_confirm_delete_dialog.dart';
import 'package:padroes/forms/form_notice_dialog.dart';
import 'package:padroes/forms/form_rename_dialog.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/dialogos.dart';

/// O que o diálogo devolveu (fica aqui quando fecha).
Object? _result;
bool _closed = false;

/// Uma página com um botão "Abrir" que abre o diálogo com [open] e guarda o que ele devolve.
Future<void> _page(WidgetTester tester, Future<Object?> Function(BuildContext context) open) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _result = null;
  _closed = false;
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: radNavigatorKey,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              _result = await open(context);
              _closed = true;
            },
            child: const Text('Abrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Abrir'));
  await tester.pumpAndSettle();
}

Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
}

Future<Object?> _original(BuildContext context, Widget dialog) =>
    showDialog<Object?>(context: context, builder: (_) => dialog);

bool _sees(String text) => find.text(text).evaluate().isNotEmpty;

void main() {
  testWidgets('1. título, texto e dois botões: devolve true ou false a quem o abriu', (tester) async {
    Future<List<Object?>> run(Future<Object?> Function(BuildContext) open) async {
      final out = <Object?>[];
      await _page(tester, open);
      out.addAll([_sees('Apagar conta?'), _sees('Não se pode desfazer.'), _sees('Cancelar'), _sees('Apagar')]);
      // Um diálogo, não uma página: o título abaixo do cimo do ecrã e os botões acima do fundo,
      // o Cancelar à esquerda do Apagar e os dois por baixo do texto.
      final title = tester.getRect(find.text('Apagar conta?'));
      final body = tester.getRect(find.text('Não se pode desfazer.'));
      final cancel = tester.getRect(find.text('Cancelar'));
      final ok = tester.getRect(find.text('Apagar'));
      out.addAll([
        title.top > 100,
        ok.bottom < 500,
        cancel.right < ok.left,
        title.bottom <= body.top && body.bottom <= ok.top,
        (cancel.center.dy - ok.center.dy).abs() < 2,
      ]);
      await tester.tap(find.text('Apagar'));
      await tester.pumpAndSettle();
      out.addAll([_closed, _result, _sees('Apagar conta?')]);
      await _end(tester);
      // Outra vez, a desistir.
      await _page(tester, open);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      out.addAll([_closed, _result]);
      await _end(tester);
      return out;
    }

    final original = await run((c) => _original(c, const ConfirmDeleteDialog()));
    expect(original, [true, true, true, true, true, true, true, true, true, true, true, false, true, false]);
    expect(await run((_) => TFormConfirmDeleteDialog().showModal()), original);
  });

  testWidgets('1b. o diálogo tem a altura do conteúdo, perto da do original', (tester) async {
    Future<List<double>> run(Future<Object?> Function(BuildContext) open) async {
      await _page(tester, open);
      final title = tester.getRect(find.text('Apagar conta?'));
      final ok = tester.getRect(find.text('Apagar'));
      final out = [ok.bottom - title.top, (title.top + ok.bottom) / 2];
      await _end(tester);
      return out;
    }

    final original = await run((c) => _original(c, const ConfirmDeleteDialog()));
    final form = await run((_) => TFormConfirmDeleteDialog().showModal());
    // Do cimo do título ao fundo dos botões, e o meio disso (os dois ao centro do ecrã).
    expect(form[0], closeTo(original[0], 40), reason: 'altura: $form contra $original');
    expect(form[1], closeTo(original[1], 20), reason: 'ao centro: $form contra $original');
  });

  testWidgets('2. com estado: o campo, a validação, o título pelo parâmetro e o valor devolvido', (tester) async {
    Future<List<Object?>> run(Future<Object?> Function(BuildContext) open, String title) async {
      final out = <Object?>[];
      await _page(tester, open);
      out.addAll([_sees(title), _sees('Escreve um nome.')]);
      // A largura vem do SizedBox(width: 320) à volta do conteúdo (a do campo todo: lá dentro,
      // o TEdit tem margens que o TextField sem contorno do original não tem).
      out.add(tester.getSize(find.byType(TextField)).width.round() ~/ 10);
      // Vazio não se guarda: aparece o erro e o diálogo fica.
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      out.addAll([_sees('Escreve um nome.'), _closed]);
      await tester.enterText(find.byType(EditableText), '  Ana ');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      out.addAll([_closed, _result]);
      await _end(tester);
      // Desistir devolve nada.
      await _page(tester, open);
      await tester.tap(find.text('Desistir'));
      await tester.pumpAndSettle();
      out.addAll([_closed, _result]);
      await _end(tester);
      return out;
    }

    final original = await run((c) => _original(c, const RenameDialog(isNew: true)), 'Novo nome');
    expect(original, [true, false, 32, true, false, true, 'Ana', true, null]);
    expect(await run((_) => (TFormRenameDialog()..isNew = true).showModal(), 'Novo nome'), original);
    final rename = await run((c) => _original(c, const RenameDialog(isNew: false)), 'Mudar o nome');
    expect(await run((_) => (TFormRenameDialog()..isNew = false).showModal(), 'Mudar o nome'), rename);
  });

  testWidgets('3. Dialog(child: …): o conteúdo com as margens dele e o botão lá dentro', (tester) async {
    Future<List<Object?>> run(Future<Object?> Function(BuildContext) open) async {
      final out = <Object?>[];
      await _page(tester, open);
      out.addAll([_sees('Sobre a aplicação'), _sees('Versão 1.0, feita à mão.'), _sees('Fechar')]);
      final title = tester.getRect(find.text('Sobre a aplicação'));
      final close = tester.getRect(find.text('Fechar'));
      out.addAll([title.top > 100, close.bottom < 500, title.bottom < close.top]);
      await tester.tap(find.text('Fechar'));
      await tester.pumpAndSettle();
      out.addAll([_closed, _result, _sees('Sobre a aplicação')]);
      await _end(tester);
      return out;
    }

    final original = await run((c) => _original(c, const AboutBoxDialog()));
    expect(original, [true, true, true, true, true, true, true, null, false]);
    expect(await run((_) => TFormAboutBoxDialog().showModal()), original);
  });

  // (o achado da medida do banco todo, desktop_photo_search_material: aberto como página, com
  // form.widget(), a linha dos botões ficava com o Height de omissão do TFlowPanel e os botões
  // espremidos em 9 px no fundo do ecrã)
  testWidgets('1c. aberto como página, fora do showModal, os botões têm a altura toda', (tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: Material(child: TFormConfirmDeleteDialog().widget())));
    await tester.pump(const Duration(milliseconds: 50));
    for (final t in ['Cancelar', 'Apagar']) {
      final button = tester.getRect(
        find.ancestor(of: find.text(t), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)),
      );
      expect(button.height, greaterThanOrEqualTo(40), reason: '"$t": $button');
      expect(button.bottom, lessThanOrEqualTo(1000), reason: '"$t" à vista: $button');
    }
    await _end(tester);
  });

  testWidgets('4. actionsAlignment: o botão fica ao centro do diálogo', (tester) async {
    Future<List<double>> run(Future<Object?> Function(BuildContext) open) async {
      await _page(tester, open);
      final out = [tester.getRect(find.text('Percebi')).center.dx];
      await tester.tap(find.text('Percebi'));
      await tester.pumpAndSettle();
      expect(_closed, isTrue);
      await _end(tester);
      return out;
    }

    final original = await run((c) => _original(c, const NoticeDialog()));
    expect(original[0], closeTo(400, 0.5));
    final form = await run((_) => TFormNoticeDialog().showModal());
    expect(form[0], closeTo(original[0], 2));
  });
}
