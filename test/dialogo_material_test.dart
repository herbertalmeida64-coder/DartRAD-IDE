// m5-ide-1-3-17. AlertDialog.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (length, width, wanted) in [(2, null, 280), (120, null, 560), (120, 600.0, 600)]) {
    testWidgets('showMessage, $length letras e largura $width', (tester) async {
      final text = 'M' * length;
      Application.mainForm = TForm()..m3Metrics = true;
      addTearDown(() => Application.mainForm = null);
      await tester.pumpWidget(MaterialApp(
        navigatorKey: radNavigatorKey,
        theme: ThemeData(
          useMaterial3: true,
          dialogTheme: DialogThemeData(constraints: width == null ? null : BoxConstraints.tightFor(width: width)),
        ),
        home: const Scaffold(),
      ));
      final closed = showMessage(text);
      await tester.pumpAndSettle();
      final face = find.byWidgetPredicate((w) => w is Material && w.type == MaterialType.card);
      final rect = tester.getRect(face);
      expect(rect.width, wanted);
      expect(tester.getRect(find.text(text)).left - rect.left, closeTo(24, 0.1));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await closed;
    });
  }
}
