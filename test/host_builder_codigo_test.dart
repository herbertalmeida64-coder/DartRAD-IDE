// O inspetor do código nos hosts, fatia 3 (m5-ide-1-2-3): o código inteiro de um host importado (a
// expressão do `host1.builder = (context) => …;` da unidade) edita-se no mesmo editor do WidgetCode, com
// realce e validado pelo analisador. Só a expressão muda na unidade, num passo do mesmo desfazer; um
// código que não analisa, ou que deixaria a unidade sem o builder editável, não se grava.
import 'package:dartrad_studio/core/host_builder.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _unit = '''
import 'package:flutter/material.dart';

class Form1 extends Form1Base {
  void formCreate(TComponent sender) {
    // comentário que fica
    host1.builder = (context) => Padding(
      padding: const EdgeInsets.all(8),
      child: Text('Olá', textAlign: TextAlign.center),
    );
    ligar();
  }

  void ligar() {}
}
''';

const _novo = "Center(child: Text('Novo'))";

StudioController _ctl([String unit = _unit]) {
  final root = newFormModel('Form1');
  final h = CompModel(type: 'TWidgetHost', name: 'Host1', props: {
    'AutoSize': true,
    'Left': 10,
    'Top': 10,
    'Width': 300,
    'Height': 200,
  });
  root.children.add(h);
  h.parent = root;
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
    (root: root, code: unit),
  ]);
  return ctl;
}

String _text(StudioController ctl) => ctl.active!.code.text;

void main() {
  group('editHostBuilderCode', () {
    test('troca só a expressão do builder: o resto da unidade fica byte a byte', () {
      final b = hostBuilder(_unit, 'Host1')!;
      final r = editHostBuilderCode(_unit, b, _novo);
      expect(r.reason, isNull);
      expect(r.unit, _unit.replaceRange(b.start, b.end, _novo));
      expect(r.unit, contains('// comentário que fica'));
      expect(hostBuilder(r.unit!, 'Host1')!.code, _novo);
    });

    test('recusa o que o analisador não aceita, com o motivo, e a unidade fica igual', () {
      final b = hostBuilder(_unit, 'Host1')!;
      for (final mau in ["Text('a'", "Text('a'); ligar()", '', '   ', "Text('a') {}"]) {
        final r = editHostBuilderCode(_unit, b, mau);
        expect(r.unit, isNull, reason: mau);
        expect(r.reason, isNotNull, reason: mau);
      }
    });

    test('recusa uma função no lugar da expressão (o "(context) =>" já está na unidade)', () {
      final b = hostBuilder(_unit, 'Host1')!;
      final r = editHostBuilderCode(_unit, b, "(context) => Text('a')");
      expect(r.unit, isNull);
      expect(r.reason, contains('(context) =>'));
    });

    test('numa unidade com CRLF, o código gravado fica com CRLF', () {
      final crlf = _unit.replaceAll('\n', '\r\n');
      final b = hostBuilder(crlf, 'Host1')!;
      final r = editHostBuilderCode(crlf, b, "Column(children: [\n  Text('a'),\n])");
      expect(r.unit, isNotNull, reason: r.reason);
      expect(r.unit!.contains(RegExp(r'[^\r]\n')), isFalse, reason: 'sem LF soltos numa unidade CRLF');
      expect(hostBuilder(r.unit!, 'Host1')!.code, "Column(children: [\r\n  Text('a'),\r\n])");
    });

    test('recusa se a unidade mudou desde a leitura', () {
      final b = hostBuilder(_unit, 'Host1')!;
      final mudada = _unit.replaceFirst("'Olá'", "'Olá!'");
      final r = editHostBuilderCode(mudada, b, _novo);
      expect(r.unit, isNull);
      expect(r.reason, contains('mudou'));
    });

    test('um builder só de leitura não se edita', () {
      final u = _unit.replaceFirst('host1.builder = (context) => Padding(', 'if (true) host1.builder = (context) => Padding(');
      final b = hostBuilder(u, 'Host1')!;
      expect(b.reason, isNotNull);
      final r = editHostBuilderCode(u, b, _novo);
      expect(r.unit, isNull);
      expect(r.reason, b.reason);
    });

    test('o passo desfaz e refaz byte a byte, e recusa se o código já não estiver lá', () {
      final b = hostBuilder(_unit, 'Host1')!;
      final r = editHostBuilderCode(_unit, b, _novo);
      final step = r.step!;
      expect(undoHostCodeStep(r.unit!, step), _unit);
      expect(redoHostCodeStep(_unit, step), r.unit);
      expect(undoHostCodeStep(r.unit!.replaceFirst('Novo', 'Outro'), step), isNull);
    });
  });

  group('no IDE', () {
    test('setHostBuilderCode: só a expressão muda, num passo do desfazer, e o .rform fica', () {
      final ctl = _ctl();
      final b = hostBuilder(_text(ctl), 'Host1')!;
      final undos = ctl.active!.undoStack.length;
      final rform = encodeForm(ctl.active!.root);
      expect(ctl.setHostBuilderCode(b, _novo), isNull);
      final edited = _text(ctl);
      expect(edited, _unit.replaceRange(b.start, b.end, _novo));
      expect(ctl.active!.codeDirty, isTrue);
      expect(ctl.active!.undoStack.length, undos + 1);
      expect(encodeForm(ctl.active!.root), rform);
      ctl.undo();
      expect(_text(ctl), _unit);
      ctl.redo();
      expect(_text(ctl), edited);
    });

    test('setHostBuilderCode com código que não analisa: o motivo, e nada muda', () {
      final ctl = _ctl();
      final b = hostBuilder(_text(ctl), 'Host1')!;
      final undos = ctl.active!.undoStack.length;
      expect(ctl.setHostBuilderCode(b, "Text('a'"), isNotNull);
      expect(_text(ctl), _unit);
      expect(ctl.active!.undoStack.length, undos);
    });

    Future<StudioController> pump(WidgetTester tester, [String unit = _unit]) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final ctl = _ctl(unit);
      await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
      await tester.pumpAndSettle();
      ctl.select(ctl.active!.root.find('Host1')!);
      await tester.pumpAndSettle();
      return ctl;
    }

    Future<void> rolaAte(WidgetTester tester, Finder f) async {
      final el = find.ancestor(of: find.text('Name').first, matching: find.byType(Scrollable)).evaluate().first;
      await tester.scrollUntilVisible(f, 120, scrollable: find.byElementPredicate((e) => identical(e, el)));
    }

    testWidgets('o inspetor abre o código do host importado no editor, e o OK grava-o na unidade', (tester) async {
      final ctl = await pump(tester);
      final botao = find.text('(no código da unidade)');
      await rolaAte(tester, botao);
      // O "…" da linha do WidgetCode abre o editor.
      await tester.tap(find.descendant(
          of: find.ancestor(of: botao, matching: find.byType(Row)).first, matching: find.byIcon(Icons.more_horiz)));
      await tester.pumpAndSettle();
      expect(find.textContaining('Código do host'), findsOneWidget);
      final campo = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField));
      expect(tester.widget<TextField>(campo).controller!.text, hostBuilder(_unit, 'Host1')!.code);
      await tester.enterText(campo, _novo);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(hostBuilder(_text(ctl), 'Host1')!.code, _novo);
      expect(tester.takeException(), isNull);
    });

    testWidgets('numa unidade CRLF, o OK sem mexer não cria edição nem passo no desfazer', (tester) async {
      final crlf = _unit.replaceAll('\n', '\r\n');
      final ctl = await pump(tester, crlf);
      final undos = ctl.active!.undoStack.length;
      final botao = find.text('(no código da unidade)');
      await rolaAte(tester, botao);
      await tester.tap(find.descendant(
          of: find.ancestor(of: botao, matching: find.byType(Row)).first, matching: find.byIcon(Icons.more_horiz)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(_text(ctl), crlf);
      expect(ctl.active!.undoStack.length, undos);
    });

    testWidgets('no editor, um código que não analisa não deixa gravar', (tester) async {
      final ctl = await pump(tester);
      final botao = find.text('(no código da unidade)');
      await rolaAte(tester, botao);
      // O "…" da linha do WidgetCode abre o editor.
      await tester.tap(find.descendant(
          of: find.ancestor(of: botao, matching: find.byType(Row)).first, matching: find.byIcon(Icons.more_horiz)));
      await tester.pumpAndSettle();
      final campo = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField));
      await tester.enterText(campo, "Text('a'");
      await tester.pumpAndSettle();
      expect(find.textContaining('Não se grava'), findsOneWidget);
      final ok = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'OK'));
      expect(ok.onPressed, isNull);
      expect(_text(ctl), _unit);
    });
  });
}
