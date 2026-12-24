// Editor de fluxogramas, a parte de interface: teclado, aviso das ações por completar,
// confirmação ao sair com alterações e textos na língua do IDE.
import 'package:dartrad_studio/core/flow.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/flow_editor.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

CompModel _form() {
  final f = newFormModel('Form1');
  f.children.addAll([
    CompModel(type: 'TEdit', name: 'EditEmail'),
    CompModel(type: 'TButton', name: 'BtnGravar'),
    CompModel(type: 'TMemTable', name: 'MemTable1'),
  ]);
  for (final c in f.children) {
    c.parent = f;
  }
  return f;
}

/// Abre o editor; [result] recebe o que ele devolver (fica `closed` quando fecha).
Future<({FlowEditorResult? Function() result, bool Function() closed})> _open(
  WidgetTester tester,
  EventFlow flow, {
  Size size = const Size(1400, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = _form();
  FlowEditorResult? got;
  var closed = false;
  await tester.pumpWidget(
    MaterialApp(
      theme: ideTheme(),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            got = await showFlowEditor(
              context,
              form: f,
              comp: f.find('BtnGravar')!,
              event: 'OnClick',
              flow: flow,
              forms: const ['Form1', 'Form2'],
              handler: 'btnGravarClick',
            );
            closed = true;
          },
          child: const Text('abrir'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return (result: () => got, closed: () => closed);
}

EventFlow _two() => EventFlow([
  FlowStep('snackbar', {'text': flowText('Um')}),
  FlowStep('message', {'text': flowText('Dois')}),
]);

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  testWidgets('teclado: setas escolhem, Alt+setas movem, Ctrl+D duplica e Del apaga', (tester) async {
    final ed = await _open(tester, _two());
    // Clicar num cartão escolhe-o e leva o foco para o fluxograma.
    await tester.tap(find.text('"Um"'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('apagar-acao')), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byKey(const ValueKey('campo-text'))).controller!.text, 'Dois');

    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await tester.pumpAndSettle();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.text('"Dois"'), findsNWidgets(2));

    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pumpAndSettle();
    expect(find.text('"Dois"'), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    final steps = ed.result()!.flow.steps;
    expect([for (final s in steps) flowValue(s.p['text']).v], ['Dois', 'Um']);
  });

  testWidgets('uma ação por completar fica assinalada no cartão, nas propriedades e no rodapé', (tester) async {
    await _open(
      tester,
      EventFlow([
        FlowStep('dataset', {'op': 'post'}),
      ]),
    );
    expect(find.text('1 ação por completar'), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_outlined), findsNWidgets(2)); // cartão e rodapé
    expect(find.byTooltip('Falta escolher o conjunto de dados.'), findsOneWidget);

    await tester.tap(find.text('Dados (TDataSet)').last);
    await tester.pumpAndSettle();
    expect(find.text('Falta escolher o conjunto de dados.'), findsOneWidget);
    // A operação aparece com nome, não só "post".
    expect(find.text('Gravar o registo (post)'), findsOneWidget);
  });

  test('flowStepProblem segue as regras do gerador', () {
    final f = _form();
    String? p(String a, [Map<String, Object?>? params]) => flowProblemText(FlowStep(a, params), f);
    expect(p('snackbar', {'text': flowText('')}), isNull);
    expect(p('stop'), isNull);
    expect(p('set'), isNotNull);
    expect(p('set', {'comp': 'EditEmail'}), isNotNull);
    expect(p('set', {'comp': 'EditEmail', 'prop': 'Text'}), isNull);
    expect(p('validate', {'comp': 'Form1'}), isNotNull);
    expect(p('validate', {'comp': 'EditEmail'}), isNull);
    expect(p('form', {'mode': 'show'}), isNotNull);
    expect(p('form', {'form': 'Form2'}), isNull);
    expect(p('dataset', {'comp': 'EditEmail'}), isNotNull);
    expect(p('dataset', {'comp': 'MemTable1'}), isNull);
    expect(p('rest', {'comp': 'MemTable1'}), isNotNull);
    expect(p('proc', {'name': 'não serve'}), isNotNull);
    expect(p('proc', {'name': 'gravarTudo'}), isNull);
    expect(p('if', {'left': '', 'op': '=='}), isNotNull);
    expect(p('if', {'expr': 'a > b'}), isNull);
    // O que o gerador deixa em comentário é o que aqui dá aviso.
    for (final s in [FlowStep('set'), FlowStep('dataset'), FlowStep('rest'), FlowStep('proc'), FlowStep('form')]) {
      expect(flowToDart(EventFlow([s]), f), contains('//'), reason: s.action);
      expect(flowStepProblem(s, f), isNotNull, reason: s.action);
    }
  });

  testWidgets('sair com alterações pede confirmação; sem alterações fecha logo', (tester) async {
    var ed = await _open(tester, _two());
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(ed.closed(), isTrue, reason: 'sem alterações não pergunta');

    ed = await _open(tester, _two());
    await tester.tap(find.byKey(const ValueKey('acao-stop')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Descartar as alterações?'), findsOneWidget);
    await tester.tap(find.text('Continuar a editar'));
    await tester.pumpAndSettle();
    expect(ed.closed(), isFalse);

    // Esc também passa pela confirmação.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape); // tira a escolha
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Descartar as alterações?'), findsOneWidget);
    await tester.tap(find.text('Descartar'));
    await tester.pumpAndSettle();
    expect(ed.closed(), isTrue);
    expect(ed.result(), isNull);
  });

  testWidgets('em inglês e numa janela pequena: listas traduzidas e nada transborda', (tester) async {
    ideLanguage.value = 'en';
    await _open(
      tester,
      EventFlow([
        FlowStep('if', {'left': 'editEmail.text', 'op': 'vazio'}),
      ]),
      size: const Size(820, 520),
    );
    expect(find.text('Flowchart of BtnGravar.OnClick'), findsOneWidget);
    await tester.tap(find.text('Condition (If…)').last);
    await tester.pumpAndSettle();
    expect(find.text('is empty'), findsOneWidget);
    expect(find.text('vazio'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
