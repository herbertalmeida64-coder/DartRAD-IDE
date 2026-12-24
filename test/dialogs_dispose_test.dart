// Os diálogos de dialogs.dart que criam controladores numa função libertam-nos quando o
// diálogo sai do ecrã (4.3.5 das sugestões de design): antes ficavam por libertar a cada abertura.
import 'package:dartrad_studio/ui/dialogs.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Abre o diálogo, guarda os controladores dos campos de texto, fecha-o e confirma que
  /// foram todos libertados (um ChangeNotifier libertado recusa novos ouvintes).
  Future<void> check(WidgetTester tester, int fields, Future<Object?> Function(BuildContext) open) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        theme: ideTheme(),
        home: Builder(
          builder: (c) {
            ctx = c;
            return const Scaffold();
          },
        ),
      ),
    );
    final closed = open(ctx);
    await tester.pumpAndSettle();
    final ctls = [for (final t in tester.widgetList<TextField>(find.byType(TextField))) t.controller!];
    expect(ctls.length, fields);
    // Enquanto está aberto estão vivos.
    for (final c in ctls) {
      void l() {}
      c.addListener(l);
      c.removeListener(l);
    }
    Navigator.of(tester.element(find.byType(AlertDialog))).pop();
    await tester.pumpAndSettle();
    await closed;
    expect(find.byType(AlertDialog), findsNothing);
    for (final c in ctls) {
      expect(() => c.addListener(() {}), throwsFlutterError, reason: 'controlador por libertar');
    }
    expect(tester.takeException(), isNull);
  }

  testWidgets('showTextPrompt', (t) => check(t, 1, (c) => showTextPrompt(c, title: 'Nome', label: 'Nome')));
  testWidgets('showStringListEditor', (t) => check(t, 1, (c) => showStringListEditor(c, 'Items', ['a', 'b'])));
  testWidgets('showColorDialog', (t) => check(t, 1, (c) => showColorDialog(c, '#336699')));
  testWidgets('showIconPicker', (t) => check(t, 1, (c) => showIconPicker(c, 'home')));
  testWidgets('showToolOptions', (t) => check(t, 1, (c) => showToolOptions(c, flutterPath: 'flutter', language: 'pt')));
  testWidgets(
    'showProjectOptions',
    (t) => check(
      t,
      6,
      (c) => showProjectOptions(c, title: 'Loja', style: 'material', mainForm: 'Form1', forms: const ['Form1']),
    ),
  );
}
