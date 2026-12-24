// Atrito 15 de uma app real: a seta de voltar no TScrollHeader (a prop BackButton). Por omissão não há seta;
// ligada, aparece quando há um ecrã por baixo e volta como o Voltar do sistema.
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TForm _pagina({required bool voltar, TScrollHeaderKind kind = TScrollHeaderKind.shSmall}) {
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 600;
  final sb = f.add(TScrollBox()
    ..name = 'Rolo'
    ..align = TAlign.alClient
    ..padding = 0
    ..gap = 0);
  sb.add(TScrollHeader()
    ..caption = 'Detalhe'
    ..kind = kind
    ..backButton = voltar);
  sb.add(TScrollSection()..add(TLabel()..caption = 'Conteúdo'));
  return f;
}

/// Um ecrã de partida com um botão que abre a página [f] por cima.
Future<void> _abrir(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(400, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TFormView(form: f))),
          child: const Text('Abrir'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('Abrir'));
  await tester.pumpAndSettle();
}

void main() {
  test('BackButton está no catálogo e é falso por omissão', () {
    final meta = metaOf('TScrollHeader');
    final p = meta.props.firstWhere((p) => p.key == 'BackButton');
    expect(p.def, false);
    expect(TScrollHeader().backButton, isFalse);
  });

  testWidgets('sem BackButton não há seta', (tester) async {
    await _abrir(tester, _pagina(voltar: false));
    expect(find.byType(BackButton), findsNothing);
  });

  for (final kind in TScrollHeaderKind.values) {
    testWidgets('com BackButton ($kind) a seta aparece e volta ao ecrã de partida', (tester) async {
      await _abrir(tester, _pagina(voltar: true, kind: kind));
      expect(find.byType(BackButton), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Abrir'), findsOneWidget);
      expect(find.text('Detalhe'), findsNothing);
    });
  }

  testWidgets('no primeiro ecrã (nada por baixo) a seta não aparece', (tester) async {
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: TFormView(form: _pagina(voltar: true))));
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsNothing);
  });
}
