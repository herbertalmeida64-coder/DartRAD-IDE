// Testes de COMPORTAMENTO dos formulários importados de lib/screens/caixas_linha.dart (as
// linhas com uma caixa: CheckboxListTile e SwitchListTile). Correm no portão
// (tool/portao.dart), na cópia da fixture, depois de importada: aqui o pacote `padroes` e a
// pasta lib/forms ainda não existem, por isso não entram na análise nem na suíte do DartRAD.
//
// Cada teste abre o ecrã ORIGINAL e o formulário importado, a 400 e a 1280 px, e compara os
// textos que se veem, a altura das linhas (pelo sítio onde fica o texto que vem a seguir) e o
// que acontece ao tocar. Foram escritos antes da correção, e falhavam: a explicação não
// aparecia e as linhas eram mais baixas.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_alert_tiles.dart';
import 'package:padroes/forms/form_member_tiles.dart';
import 'package:padroes/forms/form_role_tiles.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/caixas_linha.dart';

Widget _form(TForm form) => Material(child: form.widget());

Future<void> _open(WidgetTester tester, Widget home, double width) async {
  tester.view.physicalSize = Size(width, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _close(WidgetTester tester) => tester.pumpWidget(const SizedBox());

bool _sees(String text) => find.text(text).hitTestable().evaluate().isNotEmpty;

/// O cimo de [text], a contar do corpo da página.
double _top(WidgetTester tester, String text) =>
    tester.getRect(find.text(text)).top - tester.getRect(find.byType(AppBar)).bottom;

void main() {
  for (final width in [400.0, 1280.0]) {
    final w = width.round();

    testWidgets('1. título e explicação: os dois textos, a altura das linhas e o toque, a $w px', (tester) async {
      const long = 'Pode criar estudos, marcar encontros e ver os pedidos do grupo todo.';
      Future<List<Object?>> run(Widget home) async {
        await _open(tester, home, width);
        final out = <Object?>[_sees('Líder'), _sees(long), _sees('Editor'), _sees('Escreve avisos.')];
        // A explicação cabe inteira na linha (não fica cortada): a linha de baixo começa depois.
        out.add(tester.getRect(find.text(long)).bottom <= tester.getRect(find.text('Editor')).top);
        out.add(tester.getRect(find.text('Líder')).bottom <= tester.getRect(find.text(long)).top);
        // Tocar na explicação marca a caixa, e outra vez desmarca.
        await tester.tap(find.text(long));
        await tester.pump();
        out.add(_sees('Com líder'));
        await tester.tap(find.text('Escreve avisos.'));
        await tester.pump();
        out.add(_sees('Sem editor'));
        await tester.tap(find.text(long));
        await tester.pump();
        out.add(_sees('Sem líder'));
        await _close(tester);
        return out;
      }

      Future<List<double>> heights(Widget home) async {
        await _open(tester, home, width);
        // A altura da primeira linha e a da segunda.
        final out = [
          _top(tester, 'Editor') - _top(tester, 'Líder'),
          _top(tester, 'Sem líder') - _top(tester, 'Papéis iniciais'),
        ];
        await _close(tester);
        return out;
      }

      final original = await run(const RoleTilesScreen());
      expect(original, [true, true, true, true, true, true, true, true, true]);
      expect(await run(_form(TFormRoleTiles())), original);
      final ho = await heights(const RoleTilesScreen());
      final hf = await heights(_form(TFormRoleTiles()));
      expect(hf[0], closeTo(ho[0], 8), reason: 'primeira linha: $hf contra $ho');
      expect(hf[1], closeTo(ho[1], 16), reason: 'as duas linhas: $hf contra $ho');
    });

    testWidgets('2. um interruptor com explicação e um ícone ao lado, a $w px', (tester) async {
      Future<List<Object?>> run(Widget home) async {
        await _open(tester, home, width);
        final out = <Object?>[
          _sees('Avisos novos'),
          _sees('Recebe um alerta por cada aviso.'),
          find.byIcon(Icons.notifications).evaluate().length,
          // o ícone à esquerda dos textos
          tester.getRect(find.byIcon(Icons.notifications)).right <= tester.getRect(find.text('Avisos novos')).left,
        ];
        await tester.tap(find.text('Recebe um alerta por cada aviso.'));
        await tester.pump();
        out.add(_sees('Alertas ligados'));
        await _close(tester);
        return out;
      }

      Future<double> height(Widget home) async {
        await _open(tester, home, width);
        final out = _top(tester, 'Alertas desligados');
        await _close(tester);
        return out;
      }

      final original = await run(const AlertTilesScreen());
      expect(original, [true, true, 1, true, true]);
      expect(await run(_form(TFormAlertTiles())), original);
      final ho = await height(const AlertTilesScreen());
      expect(await height(_form(TFormAlertTiles())), closeTo(ho, 8));
    });

    testWidgets('3. só com título: a altura de cada linha é a do original, a $w px', (tester) async {
      Future<List<double>> run(Widget home) async {
        await _open(tester, home, width);
        final out = [_top(tester, 'Rui') - _top(tester, 'Ana'), _top(tester, 'Rui por marcar')];
        await tester.tap(find.text('Rui'));
        await tester.pump();
        expect(_sees('Rui marcado'), isTrue);
        await _close(tester);
        return out;
      }

      final original = await run(const MemberTilesScreen());
      expect(original[0], closeTo(56, 1));
      final form = await run(_form(TFormMemberTiles()));
      expect(form[0], closeTo(original[0], 2), reason: 'altura de uma linha: $form contra $original');
      expect(form[1], closeTo(original[1], 2), reason: 'o que vem a seguir: $form contra $original');
    });
  }
}
