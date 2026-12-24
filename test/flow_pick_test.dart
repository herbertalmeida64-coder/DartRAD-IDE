// A ação de fluxo «Escolher numa lista» (pick): o código gerado (pickDlg, os dois ramos, o resultado
// numa propriedade de texto), os itens sempre como literais (nunca Dart livre), o que falta, o resumo e
// as traduções. Um fluxo antigo gera o mesmo código de antes.
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:dartrad_studio/core/flow.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

CompModel _form() {
  final f = newFormModel('Form1');
  f.children.addAll([
    CompModel(type: 'TEdit', name: 'EditLivro'),
    CompModel(type: 'TLabel', name: 'LabelEstado'),
    CompModel(type: 'TCheckBox', name: 'CheckAceito'),
  ]);
  for (final c in f.children) {
    c.parent = f;
  }
  return f;
}

FlowStep _pick({
  String items = 'Génesis\nÊxodo',
  String comp = 'EditLivro',
  String prop = 'Text',
  List<FlowStep> yes = const [],
  List<FlowStep> no = const [],
}) => FlowStep(
  'pick',
  {'title': flowText('Livro'), 'items': items, 'comp': comp, 'prop': prop},
  yes,
  no,
);

bool _compiles(String body) {
  final src = 'Future<void> f(dynamic sender) async {\n$body\n}\n';
  return parseString(content: src, throwIfDiagnostics: false).errors.isEmpty;
}

void main() {
  test('a ação existe no grupo Interface, com os ramos Escolheu e Cancelou', () {
    final a = flowActions['pick'];
    expect(a, isNotNull);
    expect(a!.group, 'Interface');
    expect(a.label, 'Escolher numa lista');
    expect(a.branches, ('Escolheu', 'Cancelou'));
    expect(flowActionList.indexWhere((x) => x.id == 'pick'), flowActionList.indexWhere((x) => x.id == 'confirm') + 1);
  });

  test('gera o pickDlg, o resultado na propriedade e os dois ramos', () {
    final code = flowToDart(
      EventFlow([
        _pick(
          yes: [FlowStep('snackbar', {'text': flowText('Escolheu')})],
          no: [FlowStep('snackbar', {'text': flowText('Cancelou')})],
        ),
      ]),
      _form(),
    );
    expect(code, contains("final pick1 = await pickDlg<String>('Livro', const ['Génesis', 'Êxodo']);"));
    expect(code, contains('if (!mounted) return;'));
    expect(code, contains('if (pick1 != null) {'));
    expect(code, contains('editLivro.text = pick1;'));
    expect(code, contains("showSnackBar('Escolheu');"));
    expect(code, contains('} else {'));
    expect(code, contains("showSnackBar('Cancelou');"));
    expect(_compiles(code), isTrue, reason: code);
  });

  test('duas escolhas no mesmo fluxo não repetem a variável', () {
    final code = flowToDart(EventFlow([_pick(), _pick(comp: 'LabelEstado', prop: 'Caption')]), _form());
    expect(code, contains('final pick1 = '));
    expect(code, contains('final pick2 = '));
    expect(code, contains('labelEstado.caption = pick2;'));
    expect(_compiles(code), isTrue, reason: code);
  });

  test('os itens são sempre literais: aspas, cifrões, chavetas e linhas vazias', () {
    final code = flowToDart(
      EventFlow([_pick(items: "O'Brien\n\n\${danger}\n{editLivro.text}\nlinha \\ barra\r\n  ")]),
      _form(),
    );
    expect(code, contains(r"const ['O\'Brien', '\${danger}', '{editLivro.text}', 'linha \\ barra']"));
    expect(_compiles(code), isTrue, reason: code);
  });

  test('um fluxo sem a ação gera o mesmo que antes', () {
    final flow = EventFlow([
      FlowStep('confirm', {'title': flowText('Gravar'), 'text': flowText('Gravar?')}, [FlowStep('stop')]),
    ]);
    final code = flowToDart(flow, _form());
    expect(code, isNot(contains('pickDlg')));
    expect(code, contains("if (await confirmDlg('Gravar', 'Gravar?')) {"));
  });

  group('o que falta', () {
    test('sem itens', () {
      expect(flowStepProblem(_pick(items: ''), _form()), FlowProblem.items);
      expect(flowStepProblem(_pick(items: ' \n \n'), _form()), FlowProblem.items);
    });

    test('componente que não existe, propriedade que não existe, propriedade que não é texto', () {
      expect(flowStepProblem(_pick(comp: 'Nada'), _form()), FlowProblem.component);
      expect(flowStepProblem(_pick(prop: 'Nada'), _form()), FlowProblem.property);
      expect(flowStepProblem(_pick(comp: 'CheckAceito', prop: 'Checked'), _form()), FlowProblem.property);
    });

    test('completa não tem problema', () {
      expect(flowStepProblem(_pick(), _form()), isNull);
    });

    test('incompleta fica em comentário, com os ramos por baixo', () {
      final code = flowToDart(
        EventFlow([
          _pick(comp: 'Nada', yes: [FlowStep('snackbar', {'text': flowText('x')})]),
        ]),
        _form(),
      );
      expect(code, contains('// POR COMPLETAR:'));
      expect(code, isNot(contains('pickDlg')));
      expect(code, contains("showSnackBar('x');"));
      final en = flowToDart(EventFlow([_pick(items: '')]), _form(), lang: 'en');
      expect(en, contains('// TO BE COMPLETED:'));
      expect(en, isNot(contains('POR COMPLETAR')));
    });
  });

  test('o resumo diz o título e o destino, em português e em inglês', () {
    final s = _pick();
    expect(flowSummary(s), contains('"Livro"'));
    expect(flowSummary(s), contains('EditLivro.Text'));
    expect(flowSummary(s, lang: 'en'), isNotEmpty);
  });

  test('o fluxo guarda-se e lê-se em JSON sem perder a ação', () {
    final flow = EventFlow([_pick(yes: [FlowStep('stop')])]);
    final back = EventFlow.fromJson(flow.toJson());
    expect(back.steps.single.action, 'pick');
    expect(back.steps.single.p['items'], 'Génesis\nÊxodo');
    expect(back.steps.single.yes.single.action, 'stop');
  });
}
