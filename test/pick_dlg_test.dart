// O diálogo de escolha numa lista (pickDlg): um toque numa linha escolhe e fecha; cancelar, Esc e tocar
// fora dão null; a linha marcada tem visto; com mais de 12 itens (ou search: true) há pesquisa sem
// acentos nem maiúsculas; sem itens diz «Sem opções».
import 'package:dartrad_studio/core/help_reference.dart' show referenceMarkdown;
import 'package:dartrad_studio/core/insight.dart' show globals;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _app(WidgetTester tester) async {
  tester.view.physicalSize = const Size(500, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()..titleBar = false;
  await tester.pumpWidget(RadApp(title: 'T', form: f));
  await tester.pumpAndSettle();
}

void main() {
  _docs();
  testWidgets('um toque numa linha escolhe e fecha', (tester) async {
    await _app(tester);
    String? got;
    var done = false;
    pickDlg<String>('Livro', ['Génesis', 'Êxodo', 'Levítico']).then((v) {
      got = v;
      done = true;
    });
    await tester.pumpAndSettle();
    expect(find.text('Livro'), findsOneWidget);
    expect(find.text('Êxodo'), findsOneWidget);
    await tester.tap(find.text('Êxodo'));
    await tester.pumpAndSettle();
    expect(done, isTrue);
    expect(got, 'Êxodo');
    expect(find.text('Livro'), findsNothing, reason: 'o diálogo fechou');
  });

  testWidgets('cancelar dá null', (tester) async {
    await _app(tester);
    String? got = 'x';
    var done = false;
    pickDlg<String>('Livro', ['A', 'B']).then((v) {
      got = v;
      done = true;
    });
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(done, isTrue);
    expect(got, isNull);
  });

  testWidgets('o rótulo do botão de cancelar muda', (tester) async {
    await _app(tester);
    pickDlg<String>('Book', ['A'], cancel: 'Cancel');
    await tester.pumpAndSettle();
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Cancelar'), findsNothing);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('Esc dá null', (tester) async {
    await _app(tester);
    String? got = 'x';
    var done = false;
    pickDlg<String>('Livro', ['A', 'B']).then((v) {
      got = v;
      done = true;
    });
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(done, isTrue);
    expect(got, isNull);
  });

  testWidgets('tocar fora dá null', (tester) async {
    await _app(tester);
    String? got = 'x';
    var done = false;
    pickDlg<String>('Livro', ['A', 'B']).then((v) {
      got = v;
      done = true;
    });
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(done, isTrue);
    expect(got, isNull);
  });

  testWidgets('a linha marcada tem visto, as outras não', (tester) async {
    await _app(tester);
    pickDlg<String>('Livro', ['A', 'B', 'C'], selected: 'B');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check), findsOneWidget);
    final tile = find.ancestor(of: find.text('B'), matching: find.byType(ListTile));
    expect(find.descendant(of: tile, matching: find.byIcon(Icons.check)), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
  });

  testWidgets('devolve o objeto, com o rótulo à medida', (tester) async {
    await _app(tester);
    final itens = [(id: 1, nome: 'Um'), (id: 2, nome: 'Dois')];
    ({int id, String nome})? got;
    pickDlg<({int id, String nome})>('Número', itens, label: (i) => '${i.id}. ${i.nome}').then((v) => got = v);
    await tester.pumpAndSettle();
    expect(find.text('2. Dois'), findsOneWidget);
    await tester.tap(find.text('2. Dois'));
    await tester.pumpAndSettle();
    expect(got?.id, 2);
  });

  testWidgets('sem itens: «Sem opções» e só o Cancelar', (tester) async {
    await _app(tester);
    String? got = 'x';
    pickDlg<String>('Livro', const []).then((v) => got = v);
    await tester.pumpAndSettle();
    expect(find.text('Sem opções'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(got, isNull);
  });

  group('a pesquisa', () {
    final muitos = ['Génesis', 'Êxodo', 'Capítulo um', 'Capítulo dois', ...List.generate(10, (i) => 'Item $i')];

    testWidgets('liga-se sozinha com mais de 12 itens e não existe com poucos', (tester) async {
      await _app(tester);
      pickDlg<String>('Livro', muitos);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      pickDlg<String>('Livro', ['A', 'B']);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
    });

    testWidgets('search: true liga-a com poucos itens, e search: false desliga-a com muitos', (tester) async {
      await _app(tester);
      pickDlg<String>('Livro', ['A', 'B'], search: true);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      pickDlg<String>('Livro', muitos, search: false);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
    });

    testWidgets('filtra por contém, sem acentos nem maiúsculas', (tester) async {
      await _app(tester);
      String? got;
      pickDlg<String>('Livro', muitos).then((v) => got = v);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'CAPITULO');
      await tester.pumpAndSettle();
      expect(find.text('Capítulo um'), findsOneWidget);
      expect(find.text('Capítulo dois'), findsOneWidget);
      expect(find.text('Génesis'), findsNothing);
      await tester.enterText(find.byType(TextField), 'genes');
      await tester.pumpAndSettle();
      expect(find.text('Génesis'), findsOneWidget);
      expect(find.text('Êxodo'), findsNothing);
      await tester.tap(find.text('Génesis'));
      await tester.pumpAndSettle();
      expect(got, 'Génesis');
    });

    testWidgets('sem resultados diz «Sem opções»', (tester) async {
      await _app(tester);
      pickDlg<String>('Livro', muitos);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Sem opções'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
    });

    testWidgets('Enter com a caixa vazia não escolhe nada; com texto, escolhe o primeiro resultado', (tester) async {
      await _app(tester);
      String? got;
      var done = false;
      pickDlg<String>('Livro', muitos).then((v) {
        got = v;
        done = true;
      });
      await tester.pumpAndSettle();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(done, isFalse, reason: 'um Enter distraído não escolhe o primeiro item');
      await tester.enterText(find.byType(TextField), 'capitulo d');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(done, isTrue);
      expect(got, 'Capítulo dois');
    });
  });

  testWidgets('o item marcado aparece à vista numa lista comprida', (tester) async {
    await _app(tester);
    final itens = [for (var i = 0; i < 80; i++) 'Item $i'];
    pickDlg<String>('Livro', itens, selected: 'Item 70');
    await tester.pumpAndSettle();
    expect(find.text('Item 70'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
  });

  testWidgets('o texto de «sem opções» muda', (tester) async {
    await _app(tester);
    pickDlg<String>('Book', const [], emptyText: 'No options');
    await tester.pumpAndSettle();
    expect(find.text('No options'), findsOneWidget);
    expect(find.text('Sem opções'), findsNothing);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
  });
}

// A Ajuda e o Code Insight conhecem o pickDlg e a ação de fluxo.
void _docs() {
  test('o pickDlg está nos globals do Code Insight e na página das rotinas, em pt e en', () {
    expect({for (final g in globals) g.name}, contains('pickDlg'));
    for (final lang in ['pt', 'en']) {
      final page = referenceMarkdown('rotinas', lang: lang)!;
      expect(RegExp(r'\| `pickDlg[^`]*` \| `[^`]+` \| \S').hasMatch(page), isTrue, reason: lang);
    }
  });
}
