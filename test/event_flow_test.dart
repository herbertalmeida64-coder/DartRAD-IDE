import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flow.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/flow_editor.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

CompModel _form() {
  final f = newFormModel('Form1');
  f.children.addAll([
    CompModel(type: 'TEdit', name: 'EditEmail'),
    CompModel(type: 'TLabel', name: 'LabelEstado'),
    CompModel(type: 'TCheckBox', name: 'CheckAceito'),
    CompModel(type: 'TButton', name: 'BtnGravar'),
    CompModel(type: 'TMemTable', name: 'MemTable1'),
    CompModel(type: 'TRESTRequest', name: 'RestRequest1'),
  ]);
  for (final c in f.children) {
    c.parent = f;
  }
  return f;
}

/// Um fluxograma com todas as ações.
EventFlow _all() => EventFlow([
  FlowStep('validate', {'comp': 'EditEmail', 'rule': 'email', 'message': flowText('Email inválido')}),
  FlowStep(
    'if',
    {'left': 'checkAceito.checked', 'op': 'falso'},
    [
      FlowStep('message', {'text': flowText('Aceita os termos, {editEmail.text}')}),
      FlowStep('stop'),
    ],
  ),
  FlowStep(
    'confirm',
    {'title': flowText('Gravar'), 'text': flowText("Gravar o 'registo'?")},
    [
      FlowStep('set', {'comp': 'LabelEstado', 'prop': 'Caption', 'value': flowText('A gravar…')}),
      FlowStep('set', {'comp': 'LabelEstado', 'prop': 'Visible', 'value': true}),
      FlowStep('set', {'comp': 'LabelEstado', 'prop': 'Font.Size', 'value': 18}),
      FlowStep('set', {'comp': 'LabelEstado', 'prop': 'Alignment', 'value': 'taCenter'}),
      FlowStep('set', {'comp': 'BtnGravar', 'prop': 'Enabled', 'value': flowExpr('!checkAceito.checked')}),
      FlowStep('dataset', {'comp': 'MemTable1', 'op': 'insert'}),
      FlowStep('dataset', {'comp': 'MemTable1', 'op': 'post'}),
      FlowStep(
        'rest',
        {'comp': 'RestRequest1'},
        [
          FlowStep('snackbar', {'text': flowText('Gravado')}),
          FlowStep('form', {'form': 'Form2', 'mode': 'modal'}),
        ],
        [
          FlowStep('message', {'text': flowExpr("'Erro: \${restRequest1.lastError}'")}),
        ],
      ),
      FlowStep('wait', {'ms': 300}),
      FlowStep('proc', {'name': 'depoisDeGravar'}),
      FlowStep('code', {'code': 'labelEstado.caption = intToStr(memTable1.recordCount);'}),
    ],
    [FlowStep('close')],
  ),
]);

void main() {
  test('gerador: todas as ações dão Dart sem erros de sintaxe', () {
    final f = _form();
    final code = flowToDart(_all(), f);
    expect(code, contains(r"if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(editEmail.text.trim())) {"));
    expect(code, contains("      editEmail.errorText = 'Email inválido';"));
    expect(code, contains('if (checkAceito.checked != true) {'));
    expect(code, contains(r"await showMessage('Aceita os termos, ${editEmail.text}');"));
    expect(code, contains(r"if (await confirmDlg('Gravar', 'Gravar o \'registo\'?')) {"));
    expect(code, contains("labelEstado.caption = 'A gravar…';"));
    expect(code, contains('labelEstado.visible = true;'));
    expect(code, contains('labelEstado.fontSize = 18'));
    expect(code, contains('labelEstado.alignment = TAlignment.taCenter;'));
    expect(code, contains('btnGravar.enabled = !checkAceito.checked;'));
    expect(code, contains('memTable1.insert();'));
    expect(code, contains('await memTable1.post();'));
    expect(code, contains('await restRequest1.execute();'));
    expect(code, contains('await TForm2().showModal();'));
    expect(code, contains('await Future<void>.delayed(const Duration(milliseconds: 300));'));
    expect(code, contains('await depoisDeGravar(sender);'));
    expect(code, contains('close();'));
    final src = 'class X {\n  Future<void> h(dynamic sender) async {\n$code  }\n}\n';
    expect(parseString(content: src, throwIfDiagnostics: false).errors, isEmpty);
  });

  test('condições e textos', () {
    expect(
      flowCondition({'left': 'editIdade.text', 'op': '>=', 'right': flowText('18')}),
      "(num.tryParse(editIdade.text.toString().replaceAll(',', '.')) ?? 0) >= (num.tryParse('18'.replaceAll(',', '.')) ?? 0)",
    );
    expect(flowCondition({'left': 'editNome.text', 'op': 'vazio'}), 'editNome.text.toString().trim().isEmpty');
    expect(
      flowCondition({'left': 'a + b', 'op': 'contém', 'right': flowExpr('c')}),
      '(a + b).toString().contains(c.toString())',
    );
    expect(flowCondition({'left': 'combo1.itemIndex', 'op': '==', 'right': flowExpr('2')}), 'combo1.itemIndex == 2');
    expect(flowCondition({'expr': 'a && b', 'left': 'x'}), 'a && b');
    expect(flowCondition({}), 'true');
    expr(String s) => flowTextLiteral(s);
    expect(expr(r'Custa $5 {a.b}!'), r"'Custa \$5 ${a.b}!'");
    expect(expr('linha\nnova'), r"'linha\nnova'");
  });

  test('componentes que já não existem ficam como comentário', () {
    final code = flowToDart(
      EventFlow([
        FlowStep('set', {'comp': 'Fantasma', 'prop': 'Caption'}),
        FlowStep('dataset', {'comp': 'LabelEstado', 'op': 'first'}),
        FlowStep('form'),
      ]),
      _form(),
    );
    expect(code, contains('// POR COMPLETAR: Mudar propriedade: o componente "Fantasma"'));
    expect(code, contains('// POR COMPLETAR: Dados: o conjunto de dados "LabelEstado" não existe.'));
    expect(code, contains('// POR COMPLETAR: Abrir formulário: falta escolher o formulário.'));
  });

  test('uma ação por completar não faz desaparecer os ramos: ficam em comentário', () {
    final flow = EventFlow([
      FlowStep(
        'rest',
        {},
        [
          FlowStep('snackbar', {'text': flowText('Gravado')}),
          // Uma ação por completar dentro de um ramo já comentado.
          FlowStep('form'),
        ],
        [
          FlowStep('message', {'text': flowText('Falhou')}),
          FlowStep('if', {'left': 'checkAceito.checked', 'op': 'verdadeiro'}, [FlowStep('stop')]),
        ],
      ),
      FlowStep('snackbar', {'text': flowText('fim')}),
    ]);
    final code = flowToDart(flow, _form());
    expect(code, contains('    // POR COMPLETAR: Pedido REST: o TRESTRequest "" não existe.'));
    expect(code, contains('    // if (ok) {'));
    expect(code, contains("    //   showSnackBar('Gravado');"));
    expect(code, contains('    //   // POR COMPLETAR: Abrir formulário: falta escolher o formulário.'));
    expect(code, contains('    // } else {'));
    expect(code, contains("    //   await showMessage('Falhou');"));
    expect(code, contains('    //   if (checkAceito.checked == true) {'));
    expect(code, contains('    //     return;'));
    // O que vem depois continua a ser código, e o conjunto compila.
    expect(code, contains("    showSnackBar('fim');"));
    final unit = 'class X {\n  Future<void> f() async {\n$code  }\n}\n';
    expect(parseString(content: unit, throwIfDiagnostics: false).errors, isEmpty);
    // Nenhuma linha do ramo ficou como código vivo.
    expect(code.split('\n').where((l) => l.contains('Gravado') || l.contains('Falhou')), everyElement(contains('//')));
  });

  test('flowStepProblem é a regra do gerador: o que tem problema fica POR COMPLETAR', () {
    final f = _form();
    final incomplete = [
      FlowStep('set'),
      FlowStep('set', {'comp': 'EditEmail'}),
      FlowStep('validate', {'comp': 'Form1'}),
      FlowStep('form', {'mode': 'show'}),
      FlowStep('dataset', {'comp': 'EditEmail'}),
      FlowStep('dataset', {'comp': 'MemTable1', 'op': 'não há'}),
      FlowStep('rest', {'comp': 'MemTable1'}),
      FlowStep('proc', {'name': 'não serve'}),
    ];
    for (final s in incomplete) {
      expect(flowStepProblem(s, f), isNotNull, reason: s.action);
      expect(flowStepProblem(s, f)!.blocksCode, isTrue, reason: s.action);
      expect(flowToDart(EventFlow([s]), f), contains('// POR COMPLETAR: '), reason: s.action);
    }
    // Uma condição sem valor avisa, mas gera código (é sempre verdadeira).
    final cond = FlowStep('if', {'left': '', 'op': '=='}, [FlowStep('stop')]);
    expect(flowStepProblem(cond, f), FlowProblem.condition);
    expect(flowStepProblem(cond, f)!.blocksCode, isFalse);
    expect(flowToDart(EventFlow([cond]), f), isNot(contains('POR COMPLETAR')));
    // Completas: sem problema e sem comentário.
    for (final s in _all().all) {
      expect(flowStepProblem(s, f), isNull, reason: s.action);
    }
    expect(flowToDart(_all(), f), isNot(contains('POR COMPLETAR')));
  });

  test('relinkFlow: renomear troca nomes e expressões; apagar tira a referência', () {
    final f = EventFlow([
      FlowStep('set', {
        'comp': 'EditEmail',
        'prop': 'Text',
        'value': flowText('Olá {editEmail.text} e editEmail fora'),
      }),
      FlowStep('if', {'left': 'editEmail.text', 'op': 'vazio', 'expr': ''}),
      FlowStep('code', {'code': 'editEmail.clear();'}),
    ]);
    expect(
      relinkFlow(f, (n) => n == 'EditEmail' ? 'EditMail' : n, oldField: 'editEmail', newField: 'editMail'),
      isTrue,
    );
    expect(f.steps[0].p['comp'], 'EditMail');
    expect((f.steps[0].p['value'] as Map)['v'], 'Olá {editMail.text} e editEmail fora');
    expect(f.steps[1].p['left'], 'editMail.text');
    expect(f.steps[2].p['code'], 'editMail.clear();');
    relinkFlow(f, (n) => n == 'EditMail' ? '' : n);
    expect(f.steps[0].p.containsKey('comp'), isFalse);
  });

  test('código gerado: procedimento no .g.dart, procedimentos chamados e imports', () {
    final f = _form();
    final btn = f.find('BtnGravar')!
      ..events['OnClick'] = 'btnGravarClick'
      ..flows['OnClick'] = _all().toJson();
    f.find('EditEmail')!.events['OnChange'] = 'editEmailChange';
    final g = generateFormBase(f);
    expect(g, contains("import 'form2.dart';"));
    expect(g, contains('btnGravar.onClick = btnGravarClick;'));
    expect(g, contains('  void editEmailChange(TComponent sender);'));
    expect(g, isNot(contains('  void btnGravarClick(TComponent sender);')));
    expect(g, contains('  Future<void> depoisDeGravar(TComponent sender);'));
    expect(g, contains('  // Fluxograma de BtnGravar.OnClick'));
    expect(g, contains('  Future<void> btnGravarClick(TComponent sender) async {'));
    expect(parseString(content: g, throwIfDiagnostics: false).errors, isEmpty);
    // O .rform guarda o fluxograma.
    final back = decodeForm(encodeForm(f));
    expect(back.find('BtnGravar')!.flows['OnClick'], btn.flows['OnClick']);
  });

  group('controlador', () {
    StudioController ctl0() {
      final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
      ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1', 'Form2'], mainForm: 'Form1'), [
        (root: _form(), code: initialUserUnit('Form1')),
      ]);
      return ctl;
    }

    test('setFlow: nome do procedimento, esqueletos, renomear, passar a código, desfazer', () {
      final ctl = ctl0();
      final d = ctl.active!;
      final btn = d.root.find('BtnGravar')!;
      // Já há um btnGravarClick escrito à mão: o do fluxograma leva "Fluxo".
      d.code.text = ensureHandler(d.code.text, 'TForm1', 'btnGravarClick').code;
      ctl.setFlow(btn, 'OnClick', _all());
      expect(btn.events['OnClick'], 'btnGravarClickFluxo');
      expect(d.code.text, contains('Future<void> depoisDeGravar(TComponent sender) async {'));
      expect(generateFormBase(d.root), contains('Future<void> btnGravarClickFluxo(TComponent sender) async {'));

      expect(ctl.rename(d.root.find('EditEmail')!, 'EditMail'), isNull);
      final f = EventFlow.fromJson(btn.flows['OnClick']);
      expect(f.steps.first.p['comp'], 'EditMail');
      expect(flowToDart(f, d.root), contains('editMail.errorText'));

      ctl.select(d.root.find('MemTable1'));
      ctl.deleteSelected();
      expect(
        flowToDart(EventFlow.fromJson(btn.flows['OnClick']), d.root),
        contains('// POR COMPLETAR: Dados: o conjunto de dados ""'),
      );

      ctl.undo();
      expect(d.root.find('MemTable1'), isNotNull);
      final btn2 = d.root.find('BtnGravar')!; // o desfazer refaz a árvore

      ctl.flowToCode(btn2, 'OnClick');
      expect(btn2.flows, isEmpty);
      expect(btn2.events['OnClick'], 'btnGravarClickFluxo');
      expect(d.code.text, contains('Future<void> btnGravarClickFluxo(TComponent sender) async {\n    if (!RegExp('));
      expect(parseString(content: d.code.text, throwIfDiagnostics: false).errors, isEmpty);
      expect(generateFormBase(d.root), contains('  void btnGravarClickFluxo(TComponent sender);'));
    });

    test('removeFlow tira o fluxograma e a ligação; editEvent de um evento em fluxograma abre o editor', () async {
      final ctl = ctl0();
      final d = ctl.active!;
      final btn = d.root.find('BtnGravar')!;
      ctl.setFlow(
        btn,
        'OnClick',
        EventFlow([
          FlowStep('snackbar', {'text': flowText('Olá')}),
        ]),
      );
      expect(btn.events['OnClick'], 'btnGravarClick');
      var opened = 0;
      ctl.flowEditor = (c, e, f) async {
        opened++;
        expect(f.steps.single.action, 'snackbar');
        return FlowEditorResult(f, remove: true);
      };
      ctl.editEvent(btn, 'OnClick');
      await Future<void>.delayed(Duration.zero);
      expect(opened, 1);
      expect(btn.flows, isEmpty);
      expect(btn.events.containsKey('OnClick'), isFalse);
    });
  });

  testWidgets('editor: paleta, ramos e OK devolvem o fluxograma', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final f = _form();
    FlowEditorResult? got;
    await tester.pumpWidget(
      MaterialApp(
        theme: ideTheme(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => got = await showFlowEditor(
              context,
              form: f,
              comp: f.find('BtnGravar')!,
              event: 'OnClick',
              flow: EventFlow(),
              forms: const ['Form1', 'Form2'],
              handler: 'btnGravarClick',
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Fluxograma de BtnGravar.OnClick'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('acao-confirm')));
    await tester.pumpAndSettle();
    // O ramo Sim: tocar no + dele e depois numa ação.
    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('acao-snackbar')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('campo-text')), 'Gravado, {editEmail.text}');
    await tester.pumpAndSettle();
    expect(find.textContaining(r"showSnackBar('Gravado, ${editEmail.text}');"), findsOneWidget);
    expect(find.textContaining('Erro de sintaxe'), findsNothing);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    final flow = got!.flow;
    expect(flow.steps.single.action, 'confirm');
    expect(flow.steps.single.yes.single.action, 'snackbar');
    expect(flowValue(flow.steps.single.yes.single.p['text']).v, 'Gravado, {editEmail.text}');
    expect(got!.remove || got!.toCode, isFalse);
  });
}
