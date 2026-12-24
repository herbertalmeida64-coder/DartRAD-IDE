// Testes de COMPORTAMENTO dos formulários importados de lib/screens/menus.dart (PopupMenuButton
// e MenuAnchor → TPopupMenu com um botão com DropDownMenu). Correm no portão (tool/portao.dart),
// na cópia da fixture, depois de importada: aqui o pacote `padroes` e a pasta lib/forms ainda
// não existem, por isso não entram na análise nem na suíte do DartRAD.
//
// Cada teste faz os mesmos toques no ecrã ORIGINAL e no formulário importado e compara o que
// fica escrito. Antes da regra o menu ficava num TWidgetHost, a mostrar o original, por isso
// estes testes já passavam: o que provam é que, com componentes, o formulário continua a
// fazer o mesmo. O que falhava sem a regra são os testes do importador.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_menu_anchor.dart';
import 'package:padroes/forms/form_menu_child.dart';
import 'package:padroes/forms/form_menu_host.dart';
import 'package:padroes/forms/form_menu_popup.dart';
import 'package:padroes/forms/form_menu_switch.dart';
import 'package:padroes/forms/form_menu_tap.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/menus.dart';

Widget _form(TForm form) => Material(child: form.widget());

Future<void> _open(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
}

/// Toca em [what] (o último, se houver mais do que um à vista) e espera que o menu abra ou feche.
Future<void> _tap(WidgetTester tester, Finder what) async {
  expect(what, findsWidgets);
  await tester.tap(what.last);
  await tester.pumpAndSettle();
}

bool _sees(String text) => find.text(text).evaluate().isNotEmpty;

void main() {
  testWidgets('1. os três pontos: escolher um item corre o onSelected com o value dele', (tester) async {
    Future<List<Object>> run(Widget home) async {
      await _open(tester, home);
      final out = <Object>[];
      await _tap(tester, find.byIcon(Icons.more_vert));
      // O menu aberto: os dois itens, e o de administrador ainda não.
      out.addAll([_sees('Editar'), _sees('Apagar'), _sees('Arquivar')]);
      await _tap(tester, find.text('Apagar'));
      out.addAll([_sees('Última: apagar'), _sees('Editar')]);
      await _tap(tester, find.text('Sou administrador'));
      await _tap(tester, find.byIcon(Icons.more_vert));
      out.add(_sees('Arquivar'));
      await _tap(tester, find.text('Arquivar'));
      out.add(_sees('Última: arquivar'));
      await _close(tester);
      return out;
    }

    final original = await run(const MenuPopupScreen());
    expect(original, [true, true, false, true, false, true, true]);
    expect(await run(_form(TFormMenuPopup())), original);
  });

  testWidgets('2. ícone próprio, itens com onTap e um item desligado', (tester) async {
    Future<List<Object>> run(Widget home) async {
      await _open(tester, home);
      final out = <Object>[];
      await _tap(tester, find.byIcon(Icons.sort));
      out.addAll([_sees('Por nome'), _sees('Por data'), _sees('Por tamanho')]);
      out.addAll([
        find.byIcon(Icons.sort_by_alpha).evaluate().isNotEmpty,
        find.byIcon(Icons.schedule).evaluate().isNotEmpty,
      ]);
      // O desligado não faz nada (o menu fica aberto).
      await tester.tap(find.text('Por tamanho'), warnIfMissed: false);
      await tester.pumpAndSettle();
      out.addAll([_sees('Ordem: nenhuma'), _sees('Por nome')]);
      await _tap(tester, find.text('Por data'));
      out.addAll([_sees('Ordem: data'), _sees('Por nome')]);
      await _tap(tester, find.byIcon(Icons.sort));
      await _tap(tester, find.text('Por nome'));
      out.add(_sees('Ordem: nome'));
      await _close(tester);
      return out;
    }

    final original = await run(const MenuTapScreen());
    expect(original, [true, true, true, true, true, true, true, true, false, true]);
    expect(await run(_form(TFormMenuTap())), original);
  });

  testWidgets('3. um texto no lugar do ícone e o onSelected num método', (tester) async {
    Future<List<Object>> run(Widget home) async {
      await _open(tester, home);
      final out = <Object>[];
      await _tap(tester, find.text('Opções'));
      out.addAll([_sees('Um'), _sees('Dois')]);
      await _tap(tester, find.text('Dois'));
      out.addAll([_sees('Escolha: 2'), _sees('Um')]);
      await _tap(tester, find.text('Opções'));
      await _tap(tester, find.text('Um'));
      out.add(_sees('Escolha: 1'));
      await _close(tester);
      return out;
    }

    final original = await run(const MenuChildScreen());
    expect(original, [true, true, true, false, true]);
    expect(await run(_form(TFormMenuChild())), original);
  });

  testWidgets('4. MenuAnchor: o botão abre o menu; item com ícone, desligado e dentro de outro', (tester) async {
    Future<List<Object>> run(Widget home) async {
      await _open(tester, home);
      final out = <Object>[];
      await _tap(tester, find.text('Mostrar menu'));
      out.addAll([_sees('Pessoas'), _sees('Desligado'), _sees('Mais')]);
      out.add(find.byIcon(Icons.people_alt_outlined).evaluate().isNotEmpty);
      await _tap(tester, find.text('Pessoas'));
      out.addAll([_sees('Escolhido: Pessoas'), _sees('Desligado')]);
      // O item dentro de outro: abre-se o de fora e escolhe-se o de dentro.
      await _tap(tester, find.text('Mostrar menu'));
      await _tap(tester, find.text('Mais'));
      out.add(_sees('Dentro'));
      await _tap(tester, find.text('Dentro'));
      out.add(_sees('Escolhido: Dentro'));
      // O segundo menu, no botão de ícone.
      await _tap(tester, find.byIcon(Icons.more_horiz));
      out.add(_sees('Partilhar'));
      await _tap(tester, find.text('Partilhar'));
      out.addAll([_sees('Escolhido: Partilhar'), _sees('Partilhar')]);
      await _close(tester);
      return out;
    }

    final original = await run(const MenuAnchorScreen());
    expect(original, [true, true, true, true, true, false, true, true, true, true, false]);
    expect(await run(_form(TFormMenuAnchor())), original);
  });

  testWidgets('5. o onSelected é um switch-expressão: cada item corre o seu ramo', (tester) async {
    Future<List<Object>> run(Widget home) async {
      await _open(tester, home);
      final out = <Object>[];
      await _tap(tester, find.byIcon(Icons.more_vert));
      await _tap(tester, find.text('Juntar linha'));
      out.add(_sees('Linhas: 2'));
      await _tap(tester, find.byIcon(Icons.more_vert));
      await _tap(tester, find.text('Limpar tudo'));
      out.add(_sees('Linhas: 0'));
      await _close(tester);
      return out;
    }

    final original = await run(const MenuSwitchScreen());
    expect(original, [true, true]);
    expect(await run(_form(TFormMenuSwitch())), original);
  });

  testWidgets('6. o que não tem equivalente fica num host e funciona como no original', (tester) async {
    Future<List<Object>> run(Widget home) async {
      await _open(tester, home);
      final out = <Object>[];
      await _tap(tester, find.byIcon(Icons.format_size));
      out.addAll([_sees('Pequeno'), _sees('Grande')]);
      await _tap(tester, find.text('Grande'));
      out.add(_sees('Tamanho: Grande'));
      await _tap(tester, find.byIcon(Icons.format_bold));
      await _tap(tester, find.text('Negrito'));
      out.add(_sees('Tamanho: Grande, a negrito'));
      await _tap(tester, find.byIcon(Icons.palette_outlined));
      await _tap(tester, find.text('Enorme'));
      out.add(_sees('Tamanho: Enorme, a negrito'));
      await _close(tester);
      return out;
    }

    final original = await run(const MenuHostScreen());
    expect(original, [true, true, true, true, true]);
    expect(await run(_form(TFormMenuHost())), original);
  });
}
