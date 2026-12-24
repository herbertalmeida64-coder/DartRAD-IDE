// Testes de COMPORTAMENTO dos formulários importados de lib/screens/linhas_painel.dart (as linhas
// das execuções das Integrações de uma app real). Correm no portão (tool/portao.dart), na cópia da
// fixture, depois de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não existem,
// por isso não entram na análise nem na suíte do DartRAD.
//
// Cada teste abre o ecrã ORIGINAL e o formulário importado e compara a distância de cada texto
// ao de cima. Foram escritos antes da correção, e falhavam.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_min_height_row.dart';
import 'package:padroes/forms/form_panel_tile_rows.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/linhas_painel.dart';

/// Abre [home] num ecrã de [width]×1000 e devolve o topo de cada um dos [texts].
Future<List<double>> _tops(WidgetTester tester, Widget home, double width, List<String> texts) async {
  tester.view.physicalSize = Size(width, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final out = [for (final t in texts) tester.getTopLeft(find.text(t)).dy];
  await tester.pumpWidget(const SizedBox());
  return out;
}

Widget _form(TForm form) => Material(child: form.widget());

void main() {
  const rows = ['sync_public', 'send_push', 'cleanup', 'Fim da lista'];
  for (final width in const [400.0, 1280.0]) {
    testWidgets('1: as linhas de ListTile com a altura do Material 3, a ${width.toInt()} px', (tester) async {
      final original = await _tops(tester, const PanelTileRowsScreen(), width, rows);
      final form = await _tops(tester, _form(TFormPanelTileRows()), width, rows);
      for (var i = 1; i < rows.length; i++) {
        // (2 px: o original centra o conteúdo na altura mínima com frações de píxel, da altura
        // da pílula; a fasquia de fidelidade é de 5)
        expect(
          form[i] - form[i - 1],
          closeTo(original[i] - original[i - 1], 2),
          reason: '${rows[i]}: $form contra $original',
        );
      }
    });
  }

  testWidgets('2: o ConstrainedBox(minHeight: 72) dá a altura à linha', (tester) async {
    const texts = ['Linha de 72', 'Depois da linha'];
    final original = await _tops(tester, const MinHeightRowScreen(), 400, texts);
    final form = await _tops(tester, _form(TFormMinHeightRow()), 400, texts);
    expect(form[1] - form[0], closeTo(original[1] - original[0], 1), reason: '$form contra $original');
  });
}
