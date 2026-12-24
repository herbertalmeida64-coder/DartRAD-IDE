// Regra do Líder (17/12): os tamanhos Material 3 dos grupos (barra de progresso 4, indicador 40, separador 16,
// linha do TItemList 16 e os limites dos alertas) só valem com «Medidas Material 3» (m3Metrics). Um projeto
// antigo, sem a opção, fica igual ao que era; um novo (ou convertido) usa os tamanhos M3.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_visuals.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final m3 in [false, true]) {
    final tag = m3 ? 'com a opção' : 'sem a opção';

    test('$tag: barra de progresso linear', () {
      final form = TForm()..m3Metrics = m3;
      final bar = form.add(TProgressBar());
      expect(bar.height, m3 ? 4 : 25);
    });

    test('$tag: indicador de atividade', () {
      final form = TForm()..m3Metrics = m3;
      final ring = form.add(TActivityIndicator());
      expect(ring.size, m3 ? 40 : 36);
      expect(ring.width, m3 ? 40 : 75);
      expect(ring.height, m3 ? 40 : 25);
    });

    test('$tag: separador autónomo', () {
      final form = TForm()..m3Metrics = m3;
      final horizontal = form.add(TDivider());
      final vertical = form.add(TDivider()..orientation = TDividerOrientation.doVertical);
      expect(horizontal.height, m3 ? 16 : 25);
      expect(vertical.width, m3 ? 16 : 75);
    });

    test('$tag: a linha de 1 px do TItemList', () {
      final form = TForm()..m3Metrics = m3;
      final list = form.add(TItemList()..separator = TItemSeparator.isDivider);
      expect(list.separatorSize, m3 ? 16 : 8);
      list.separator = TItemSeparator.isGap;
      expect(list.separatorSize, 8);
    });

    testWidgets('$tag: o AlertDialog (showMessage) ${m3 ? 'tem' : 'não tem'} os limites 280 e 560', (tester) async {
      Application.mainForm = TForm()..m3Metrics = m3;
      addTearDown(() => Application.mainForm = null);
      await tester.pumpWidget(MaterialApp(
        navigatorKey: radNavigatorKey,
        theme: ThemeData(useMaterial3: true),
        home: const Scaffold(),
      ));
      final closed = showMessage('M');
      await tester.pumpAndSettle();
      final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
      expect(dialog.constraints, m3 ? isNotNull : isNull);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await closed;
    });
  }
}
