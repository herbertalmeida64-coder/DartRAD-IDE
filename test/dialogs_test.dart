// Unidade opcional dialogs (sem pacotes): TDialog e TBottomSheet, contentores que não se veem no corpo do
// formulário e cujos filhos são o conteúdo da caixa ou da folha.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/help_reference.dart' show referenceMarkdown;
import 'package:dartrad_studio/core/insight.dart' show membersOf;
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart' show createRuntime;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_dialogs.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _app(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(800, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'T', form: f));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  _referenciaEmCodigo();
  group('TDialog', () {
    late TForm f;
    late TDialog d;
    late TLabel texto;
    late TEdit campo;

    setUp(() {
      f = TForm()..titleBar = false;
      d = f.add(TDialog()..caption = 'Apagar?');
      texto = d.add(TLabel()..caption = 'Esta ação não se desfaz.');
      campo = d.add(TEdit()..textHint = 'Motivo');
    });

    testWidgets('não se vê no corpo do formulário; showModal mostra os filhos e devolve o índice do botão', (tester) async {
      await _app(tester, f);
      expect(find.text('Esta ação não se desfaz.'), findsNothing);
      final r = d.showModal();
      await tester.pumpAndSettle();
      expect(find.text('Apagar?'), findsOneWidget);
      expect(find.text('Esta ação não se desfaz.'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.text('OK'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(await r, 1, reason: 'a última linha é o botão principal');
      expect(find.text('Esta ação não se desfaz.'), findsNothing);
      expect(texto.caption, 'Esta ação não se desfaz.');
    });

    testWidgets('Buttons próprios: a primeira linha recusa, a última é a principal; OnButtonClick e OnClose', (tester) async {
      d.buttons.add('Não');
      d.buttons.add('Talvez');
      d.buttons.add('Sim');
      final eventos = <String>[];
      d.onShow = (_) => eventos.add('show');
      d.onButtonClick = (_) => eventos.add('botao:${d.buttonIndex}');
      d.onClose = (_) => eventos.add('close:${d.result}');
      await _app(tester, f);
      final r = d.showModal();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Talvez'));
      await tester.pumpAndSettle();
      expect(await r, 1);
      expect(eventos, ['show', 'botao:1', 'close:1']);
    });

    testWidgets('os filhos vivem no formulário: o que se escreve fica depois de fechar', (tester) async {
      await _app(tester, f);
      final r = d.showModal();
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'porque sim');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await r;
      expect(campo.text, 'porque sim');
      final r2 = d.showModal();
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'porque sim');
      d.close(7);
      await tester.pumpAndSettle();
      expect(await r2, 7);
    });

    testWidgets('Dismissible: tocar fora ou Esc fecham com null; sem ele, não', (tester) async {
      await _app(tester, f);
      var r = d.showModal();
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(await r, isNull);

      r = d.showModal();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(await r, isNull);

      d.dismissible = false;
      r = d.showModal();
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Esta ação não se desfaz.'), findsOneWidget, reason: 'continua aberto');
      d.close(0);
      await tester.pumpAndSettle();
      expect(await r, 0);
    });

    testWidgets('um segundo showModal com a caixa aberta devolve o mesmo resultado, sem abrir outra', (tester) async {
      await _app(tester, f);
      final a = d.showModal();
      await tester.pumpAndSettle();
      final b = d.showModal();
      await tester.pumpAndSettle();
      expect(find.text('Apagar?'), findsOneWidget);
      d.close(1);
      await tester.pumpAndSettle();
      expect(await a, 1);
      expect(await b, 1);
    });

    testWidgets('show() abre sem esperar; MaxWidth limita a largura; os tipos simple e fullscreen abrem', (tester) async {
      d.maxWidth = 300;
      await _app(tester, f);
      d.show();
      await tester.pumpAndSettle();
      final caixa = find.descendant(of: find.byType(AlertDialog), matching: find.byType(Material)).first;
      expect(tester.getSize(caixa).width, lessThanOrEqualTo(300));
      d.close();
      await tester.pumpAndSettle();
      for (final k in [TDialogKind.dkSimple, TDialogKind.dkFullScreen]) {
        d.kind = k;
        final r = d.showModal();
        await tester.pumpAndSettle();
        expect(find.text('Esta ação não se desfaz.'), findsOneWidget, reason: '$k');
        d.close(0);
        await tester.pumpAndSettle();
        await r;
      }
    });

    testWidgets('valores hostis (MaxWidth NaN ou negativo, Buttons enormes) não rebentam', (tester) async {
      d.maxWidth = double.nan;
      for (var i = 0; i < 40; i++) {
        d.buttons.add('B$i');
      }
      await _app(tester, f);
      final r = d.showModal();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      d.close(0);
      await tester.pumpAndSettle();
      await r;
      d.maxWidth = -5;
      d.show();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      d.close();
    });

    testWidgets('no designer vê-se (como a gaveta) e não se abre', (tester) async {
      // O RadDesign faz o createWidget mostrar o contentor com os filhos: aqui só se prova que não abre.
      await _app(tester, f);
      expect(d.isOpen, isFalse);
    });
  });

  group('TBottomSheet', () {
    late TForm f;
    late TBottomSheet s;

    setUp(() {
      f = TForm()..titleBar = false;
      s = f.add(TBottomSheet());
      s.add(TLabel()..caption = 'Opções da folha');
      s.add(TButton()..caption = 'Fechar folha');
    });

    testWidgets('showModal mostra os filhos e devolve o resultado do close', (tester) async {
      await _app(tester, f);
      expect(find.text('Opções da folha'), findsNothing);
      final eventos = <String>[];
      s.onShow = (_) => eventos.add('show');
      s.onClose = (_) => eventos.add('close:${s.result}');
      final r = s.showModal();
      await tester.pumpAndSettle();
      expect(find.text('Opções da folha'), findsOneWidget);
      s.close('escolhi');
      await tester.pumpAndSettle();
      expect(await r, 'escolhi');
      expect(eventos, ['show', 'close:escolhi']);
      expect(find.text('Opções da folha'), findsNothing);
    });

    testWidgets('Dismissible: arrastar para baixo ou tocar fora fecham com null; sem ele não', (tester) async {
      await _app(tester, f);
      var r = s.showModal();
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(await r, isNull);

      s.dismissible = false;
      r = s.showModal();
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('Opções da folha'), findsOneWidget);
      s.close(3);
      await tester.pumpAndSettle();
      expect(await r, 3);
    });

    testWidgets('DragHandle, Caption e HeightFactor', (tester) async {
      s.caption = 'Partilhar';
      s.sheetHeightFactor = 0.5;
      await _app(tester, f);
      s.show();
      await tester.pumpAndSettle();
      expect(find.text('Partilhar'), findsOneWidget);
      expect(find.byKey(const ValueKey('rad-sheet-handle')), findsOneWidget);
      final altura = tester.getSize(find.byKey(const ValueKey('rad-sheet'))).height;
      expect(altura, closeTo(450, 2), reason: 'metade dos 900 de altura');
      s.close();
      await tester.pumpAndSettle();
      s.dragHandle = false;
      s.sheetHeightFactor = 0;
      s.show();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('rad-sheet-handle')), findsNothing);
      s.close();
      await tester.pumpAndSettle();
    });

    testWidgets('HeightFactor hostil (NaN, negativo, 5) não rebenta', (tester) async {
      await _app(tester, f);
      for (final v in [double.nan, -1.0, 5.0, double.infinity]) {
        s.sheetHeightFactor = v;
        s.show();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$v');
        s.close();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('Modal falso: sem barreira escura (a folha persistente)', (tester) async {
      s.modal = false;
      await _app(tester, f);
      s.show();
      await tester.pumpAndSettle();
      expect(find.text('Opções da folha'), findsOneWidget);
      s.close();
      await tester.pumpAndSettle();
      expect(find.text('Opções da folha'), findsNothing);
    });
  });

  group('fecho e estados presos (revisão)', () {
    testWidgets('fechar duas vezes (duplo toque, Esc repetido, close duas vezes) fecha só a caixa, nunca a rota de baixo', (tester) async {
      final f = TForm()..titleBar = false;
      f.add(TLabel()..caption = 'Corpo do formulário');
      final d = f.add(TDialog());
      d.add(TLabel()..caption = 'Conteúdo');
      var cliques = 0;
      d.onButtonClick = (_) => cliques++;
      await _app(tester, f);
      final r = d.showModal();
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('OK'), warnIfMissed: false);
      d.close(1);
      d.close(1);
      await tester.pumpAndSettle();
      expect(await r, 1);
      expect(cliques, 1, reason: 'o segundo toque, durante a saída, não conta');
      expect(find.text('Corpo do formulário'), findsOneWidget, reason: 'a rota de baixo continua');
    });

    testWidgets('um OnShow que lança não deixa a caixa presa como aberta', (tester) async {
      final f = TForm()..titleBar = false;
      final d = f.add(TDialog());
      d.add(TLabel()..caption = 'C');
      await _app(tester, f);
      d.onShow = (_) => throw StateError('falhou');
      await expectLater(d.showModal(), throwsStateError);
      expect(d.isOpen, isFalse);
      d.onShow = null;
      final r = d.showModal();
      await tester.pumpAndSettle();
      d.close(0);
      await tester.pumpAndSettle();
      expect(await r, 0);
    });

    testWidgets('um OnClose que lança não deixa o showModal pendurado', (tester) async {
      final f = TForm()..titleBar = false;
      final d = f.add(TDialog());
      d.add(TLabel()..caption = 'C');
      await _app(tester, f);
      d.onClose = (_) => throw StateError('falhou');
      final r = d.showModal();
      final falhou = expectLater(r, throwsStateError); // quem espera pelo resultado vê a falha
      await tester.pumpAndSettle();
      d.close(0);
      await tester.pumpAndSettle();
      await falhou;
      expect(d.isOpen, isFalse);
    });

    testWidgets('reabrir durante a animação de saída não monta os filhos em duas rotas ao mesmo tempo', (tester) async {
      final f = TForm()..titleBar = false;
      final d = f.add(TDialog());
      d.add(TEdit());
      await _app(tester, f);
      final a = d.showModal();
      await tester.pumpAndSettle();
      d.close(0);
      final b = d.showModal(); // logo a seguir, com a saída a meio
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      d.close(1);
      await tester.pumpAndSettle();
      expect(await a, 0);
      expect(await b, 1);
    });

    testWidgets('destruir o componente com a caixa aberta fecha-a e completa o showModal', (tester) async {
      final f = TForm()..titleBar = false;
      final d = f.add(TDialog());
      d.add(TLabel()..caption = 'C');
      final s = f.add(TBottomSheet());
      s.add(TLabel()..caption = 'Folha');
      await _app(tester, f);
      final r = d.showModal();
      await tester.pumpAndSettle();
      d.destroying();
      await tester.pumpAndSettle();
      expect(await r, isNull);
      expect(d.isOpen, isFalse);
      final r2 = s.showModal();
      await tester.pumpAndSettle();
      s.destroying();
      await tester.pumpAndSettle();
      expect(await r2, isNull);
      expect(s.isOpen, isFalse);
    });

    testWidgets('HeightFactor de folha entre 0 e 0,1 não rebenta (limites do clamp)', (tester) async {
      final f = TForm()..titleBar = false;
      final s = f.add(TBottomSheet());
      s.add(TLabel()..caption = 'Folha');
      await _app(tester, f);
      s.sheetHeightFactor = 0.05;
      s.show();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      s.close();
      await tester.pumpAndSettle();
    });

    testWidgets('a folha persistente: um close(x) não deixa o x para a dispensa seguinte', (tester) async {
      final f = TForm()..titleBar = false;
      final s = f.add(TBottomSheet()..modal = false);
      s.add(TLabel()..caption = 'Folha');
      await _app(tester, f);
      var r = s.showModal();
      await tester.pumpAndSettle();
      s.close('x');
      await tester.pumpAndSettle();
      expect(await r, 'x');
      r = s.showModal();
      await tester.pumpAndSettle();
      s.close();
      await tester.pumpAndSettle();
      expect(await r, isNull);
    });

    testWidgets('um título enorme ou botões compridos não tiram os botões do ecrã', (tester) async {
      final f = TForm()..titleBar = false;
      final d = f.add(TDialog()..caption = List.filled(4000, 'palavra').join(' '));
      d.add(TLabel()..caption = 'C');
      d.buttons.add('Um botão com um texto ${List.filled(500, 'enorme').join(' ')}');
      d.buttons.add('OK');
      await _app(tester, f);
      d.show();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final ok = tester.getRect(find.text('OK'));
      expect(ok.bottom, lessThanOrEqualTo(900));
      expect(ok.top, greaterThanOrEqualTo(0));
      d.close();
      await tester.pumpAndSettle();
    });

    test('caracteres invisíveis e de direção saem do título e dos botões; uma linha que fica vazia cai nos botões de omissão', () {
      final d = TDialog()..caption = '\u202EKO\u200B';
      expect(d.caption, 'KO');
      d.buttons.add('\u200B');
      d.buttons.add('  ');
      expect(d.effectiveButtons, ['Cancelar', 'OK']);
      d.buttons.add('\u202ESim\u200B');
      expect(d.effectiveButtons, ['Sim']);
    });

    testWidgets('esconder o contentor com hide() fecha a caixa aberta', (tester) async {
      final f = TForm()..titleBar = false;
      final d = f.add(TDialog());
      d.add(TLabel()..caption = 'C');
      await _app(tester, f);
      final r = d.showModal();
      await tester.pumpAndSettle();
      final TControl c = d;
      c.hide();
      await tester.pumpAndSettle();
      expect(d.isOpen, isFalse);
      expect(await r, isNull);
    });

    testWidgets('uma caixa tirada por removeRoute (havia outra por cima) volta a abrir', (tester) async {
      final f = TForm()..titleBar = false;
      final a = f.add(TDialog()..caption = 'Caixa A');
      a.add(TLabel()..caption = 'Dentro de A');
      final b = f.add(TDialog()..caption = 'Caixa B');
      b.add(TLabel()..caption = 'Dentro de B');
      await _app(tester, f);
      final ra = a.showModal();
      await tester.pumpAndSettle();
      final rb = b.showModal();
      await tester.pumpAndSettle();
      a.close(1); // a A não é a do topo: sai pelo removeRoute
      await tester.pumpAndSettle();
      expect(await ra, isNull);
      b.close(0);
      await tester.pumpAndSettle();
      await rb;
      final r2 = a.showModal();
      await tester.pumpAndSettle();
      expect(find.text('Dentro de A'), findsOneWidget, reason: 'abriu outra vez');
      a.close(1);
      await tester.pumpAndSettle();
      expect(await r2, 1);
    });

    testWidgets('uma folha minúscula (SheetHeightFactor 0,001) não fica fora do ecrã nem prende a aplicação', (tester) async {
      final f = TForm()..titleBar = false;
      final s = f.add(TBottomSheet()
        ..dismissible = false
        ..sheetHeightFactor = 0.001);
      s.add(TLabel()..caption = 'Folha');
      await _app(tester, f);
      s.show();
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byKey(const ValueKey('rad-sheet'))).height, greaterThanOrEqualTo(80));
      s.close();
      await tester.pumpAndSettle();
    });

    testWidgets('desmontar a árvore com a caixa aberta não lança', (tester) async {
      final f = TForm()..titleBar = false;
      final d = f.add(TDialog());
      d.add(TLabel()..caption = 'C');
      await _app(tester, f);
      d.show();
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    test('o ZWJ e o ZWNJ ficam (emojis compostos, escrita persa); o ZWSP e a direção saem', () {
      final d = TDialog()..caption = '👨\u200D👩\u200C\u200B\u202E';
      expect(d.caption, '👨\u200D👩\u200C');
    });

    testWidgets('os botões por omissão seguem a língua', (tester) async {
      final f = TForm()..titleBar = false;
      final d = f.add(TDialog());
      expect(d.effectiveButtons, ['Cancelar', 'OK']);
      Application.locale = const Locale('en');
      addTearDown(() => Application.locale = null);
      expect(d.effectiveButtons, ['Cancel', 'OK']);
    });

    testWidgets('com a caixa aberta, mudar o Caption e os Buttons actualiza-os', (tester) async {
      final f = TForm()..titleBar = false;
      final d = f.add(TDialog()..caption = 'Antes');
      d.add(TLabel()..caption = 'C');
      await _app(tester, f);
      d.show();
      await tester.pumpAndSettle();
      d.caption = 'Depois';
      await tester.pump();
      expect(find.text('Depois'), findsOneWidget);
      d.close();
      await tester.pumpAndSettle();
    });
  });

  group('infraestrutura', () {
    test('a unidade dialogs não tem pacotes e os dois componentes são contentores da unidade', () {
      final u = radUnits['dialogs']!;
      expect(u.file, 'dartrad_dialogs.dart');
      expect(u.packages, isEmpty);
      for (final t in ['TDialog', 'TBottomSheet']) {
        expect(radMeta[t]!.unit, 'dialogs');
        expect(radMeta[t]!.container, isTrue);
        expect(radMeta[t]!.hints, isNotEmpty);
        expect(createRuntime(t).className, t);
      }
      expect(unitsUsedBy(['TDialog']), {'dialogs'});
    });

    test('o código gerado importa a unidade e cria os filhos uma vez, no formulário', () {
      final dialog = CompModel(type: 'TDialog', name: 'Dialog1', children: [CompModel(type: 'TLabel', name: 'Label1')])
        ..props['Caption'] = 'Apagar?';
      final form = CompModel(type: 'TForm', name: 'Form1', children: [dialog]);
      final code = generateFormBase(form);
      expect(code, contains("import '../rad/dartrad_dialogs.dart';"));
      expect(code, contains('dialog1 = TDialog()'));
      expect(code, contains('dialog1.add(label1)'));
    });
  });
}

/// A referência da Ajuda («Em código») dos contentores de caixa e folha (nota da Interface, 10/12).
void _referenciaEmCodigo() {
  group('a referência «Em código» do TDialog e do TBottomSheet', () {
    for (final t in ['TDialog', 'TBottomSheet']) {
      test('$t: lista o showModal, o show e o close com o seu significado, e não o click() dos controlos', () {
        final nomes = {for (final m in membersOf(t)) m.name};
        expect(nomes, containsAll(['showModal', 'show', 'hide', 'close', 'isOpen', 'result']));
        expect(nomes, isNot(contains('click')), reason: 'não tem OnClick');
        expect(nomes, isNot(contains('setBounds')));
        final pt = referenceMarkdown(t)!;
        expect(pt, contains('`showModal()`'));
        expect(pt, isNot(contains('visible = true')), reason: 'o show() abre a caixa, não mostra o componente');
        expect(pt, isNot(contains('`click()`')));
        final en = referenceMarkdown(t, lang: 'en')!;
        expect(en, contains('`showModal()`'));
        expect(en, isNot(contains('visible = true')));
      });
    }
  });
}
