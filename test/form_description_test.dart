import 'dart:async';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:dartrad_studio/assistant/anthropic_client.dart' show CancelToken;
import 'package:dartrad_studio/assistant/form_from_description.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/form_description_dialog.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _good = r'''
Aqui está o formulário:
```json
{
  "caption": "Inscrição",
  "componentes": [
    {"tipo": "TScrollBox", "nome": "ScrollCorpo", "propriedades": {"Align": "alClient"}, "filhos": [
      {"tipo": "TLabel", "nome": "LabelTitulo", "propriedades": {"Caption": "Inscrição no retiro {2026}", "Font.Size": 20, "Font.Bold": true}},
      {"tipo": "TEdit", "nome": "EditEmail", "propriedades": {"TextHint": "Email", "KeyboardType": "ktEmail"}},
      {"tipo": "TComboBox", "nome": "ComboPessoas", "propriedades": {"Items": ["1", "2", "3"], "Label": "Pessoas"}},
      {"tipo": "TButton", "nome": "BtnInscrever", "propriedades": {"Caption": "Inscrever"}}
    ]}
  ],
  "eventos": [
    {"componente": "BtnInscrever", "evento": "OnClick", "codigo": "if (!editEmail.text.contains('@')) {\n  editEmail.errorText = 'Email inválido';\n  return;\n}\nif (!await confirmDlg('Inscrição', 'Confirmar?')) return;\nif (!mounted) return;\nshowSnackBar('Inscrito');"},
    {"componente": "Form", "evento": "OnCreate", "codigo": "comboPessoas.itemIndex = 0;"}
  ]
}
```
Espero que ajude.''';

void main() {
  test('resposta boa: árvore, propriedades, eventos em esqueleto e código que compila', () {
    final r = parseFormSpec(_good, formName: 'FormInscricao');
    expect(r.warnings, isEmpty);
    expect(r.root.props['Caption'], 'Inscrição');
    final box = r.root.find('ScrollCorpo')!;
    expect(box.props['Align'], 'alClient');
    expect([for (final k in box.children) k.name], ['LabelTitulo', 'EditEmail', 'ComboPessoas', 'BtnInscrever']);
    expect(r.root.find('LabelTitulo')!.props['Font.Size'], 20);
    expect(r.root.find('ComboPessoas')!.props['Items'], ['1', '2', '3']);
    expect(r.root.find('BtnInscrever')!.events['OnClick'], 'btnInscreverClick');
    expect(r.root.events['OnCreate'], 'formCreate');
    // Só o esqueleto (lala-1-1-7): os procedimentos ficam vazios, o corpo que veio fica de fora.
    expect(r.code, contains('void btnInscreverClick(TComponent sender) {'));
    expect(r.code, isNot(contains('Email inválido')));
    expect(r.code, contains('void formCreate(TComponent sender) {'));
    expect(r.code, isNot(contains('comboPessoas.itemIndex')));
    expect(parseString(content: r.code, throwIfDiagnostics: false).errors, isEmpty);
    // O código gerado liga os eventos aos procedimentos que estão na unidade.
    final g = generateFormBase(r.root);
    expect(g, contains('btnInscrever.onClick = btnInscreverClick;'));
    expect(findHandler(r.code, 'btnInscreverClick'), isNotNull);
    expect(formSpecOutline(r.root), contains('  BtnInscrever: TButton "Inscrever" [OnClick]'));
  });

  test('resposta com erros: o que não serve fica de fora, com avisos', () {
    const bad = '''
{"caption": "X", "componentes": [
  {"tipo": "TTextField", "nome": "Campo", "filhos": [{"tipo": "TEdit", "nome": "EditA"}]},
  {"tipo": "TLabel", "nome": "EditA", "propriedades": {"Caption": "dup", "Cor": "vermelho", "Align": "alMeio"}},
  {"tipo": "TButton", "nome": "class", "filhos": [{"tipo": "TLabel", "nome": "Dentro"}]},
  {"tipo": "TDBText", "nome": "DbText1", "propriedades": {"DataSource": "NaoExiste", "DataField": "nome"}},
  {"tipo": "TMainMenu", "nome": "Menu"}
],
"eventos": [
  {"componente": "Fantasma", "evento": "OnClick", "codigo": "x();"},
  {"componente": "EditA", "evento": "OnVoar", "codigo": ""},
  {"componente": "Button1", "evento": "Click", "codigo": "showMessage('sem fecho';"}
]}''';
    final r = parseFormSpec(bad, formName: 'Form2');
    final names = [for (final c in r.root.descendants) '${c.name}:${c.type}'];
    // Tudo solto (sem Align válido) vai para um TScrollBox.
    expect(r.root.children.single.type, 'TScrollBox');
    expect(names, containsAll(['EditA:TEdit', 'Label1:TLabel', 'Button1:TButton', 'Dentro:TLabel', 'DbText1:TDBText']));
    expect(r.root.find('Dentro')!.parent!.type, 'TScrollBox'); // o botão não é contentor
    expect(r.root.find('DbText1')!.props.containsKey('DataSource'), isFalse);
    expect(r.root.find('Label1')!.props.containsKey('Align'), isFalse);
    final w = r.warnings.join('\n');
    expect(w, contains('Tipo "TTextField" não existe'));
    // Um menu não desaparece em silêncio: o validador diz onde se faz (m5-ide-1-3-66b).
    expect(w, contains('O menu acrescenta-se no editor: largue um TMainMenu e faça duplo clique nele.'));
    expect(w, isNot(contains('Tipo "TMainMenu"')));
    expect(w, contains('não tem a propriedade "Cor"'));
    expect(w, contains('Label1.Align'));
    expect(w, contains('Nome "class"'));
    expect(w, contains('não há um TDataSource com esse nome'));
    expect(w, contains('"Fantasma": esse componente não existe'));
    expect(w, contains('não tem o evento "OnVoar"'));
    expect(w, isNot(contains('não compila')));
    // O procedimento existe (o evento está ligado) e está vazio: a unidade compila.
    expect(r.root.find('Button1')!.events['OnClick'], 'button1Click');
    expect(findHandler(r.code, 'button1Click'), isNotNull);
    expect(parseString(content: r.code, throwIfDiagnostics: false).errors, isEmpty);
  });

  test('Align do modelo respeitado; TPageControl sem páginas ganha uma', () {
    const spec = '''
{"componentes": [
  {"tipo": "TPanel", "nome": "PanelTopo", "propriedades": {"Align": "alTop", "Height": 56}},
  {"tipo": "TPageControl", "nome": "Paginas", "propriedades": {"Align": "alClient"}, "filhos": [
    {"tipo": "TLabel", "nome": "LabelSolta"},
    {"tipo": "TTabSheet", "nome": "TabDados", "propriedades": {"Caption": "Dados", "Icon": "person"}}
  ]},
  {"tipo": "TButton", "nome": "BtnSemSitio"},
  {"tipo": "TTimer", "nome": "Timer1", "propriedades": {"Interval": 500}}
]}''';
    final r = parseFormSpec(spec, formName: 'Form3');
    expect(r.root.find('PanelTopo')!.parent, same(r.root));
    final pages = r.root.find('Paginas')!;
    expect([for (final k in pages.children) k.type], ['TTabSheet', 'TTabSheet']);
    expect(r.root.find('LabelSolta')!.parent!.type, 'TTabSheet');
    expect(r.root.find('TabDados')!.props['Icon'], 'person');
    final b = r.root.find('BtnSemSitio')!;
    expect((b.props['Left'], b.props['Top']), (16, 16));
    expect(r.root.find('Timer1')!.props['Interval'], 500);
  });

  test('JSON: chavetas dentro de textos, resposta cortada, nada de JSON', () {
    expect(extractJsonObject('ok {"a": "}{", "b": {"c": 1}} fim'), '{"a": "}{", "b": {"c": 1}}');
    expect(() => parseFormSpec('{"componentes": [', formName: 'Form4'), throwsA(isA<FormSpecError>()));
    expect(() => parseFormSpec('Não sei fazer isso.', formName: 'Form4'), throwsA(isA<FormSpecError>()));
  });

  test('o pedido cabe no contexto de um modelo local e fala dos componentes certos', () {
    final p = formSpecSystemPrompt();
    expect(p.length, lessThan(20000));
    expect(p, contains('TScrollBox [contentor]'));
    expect(p, contains('TChart'));
    expect(p, isNot(contains('TMenuItem:')));
    expect(
      formSpecUserPrompt('  Um ecrã de login ', 'FormLogin'),
      startsWith('Formulário FormLogin. Descrição:\nUm ecrã de login\n'),
    );
  });

  testWidgets('diálogo: gera, mostra o resumo e os avisos, e cria o formulário', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    String? asked;
    Future<String> fake(String system, String user, {void Function(String)? onText, CancelToken? cancel}) async {
      asked = user;
      onText?.call('{"caption": ');
      return _good;
    }

    FormSpecResult? got;
    await tester.pumpWidget(
      MaterialApp(
        theme: ideTheme(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => got = await showFormFromDescriptionDialog(
              context,
              defaultName: ctl.nextFormName(),
              existing: ctl.project!.forms,
              engine: 'LaLa',
              generate: fake,
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Form2'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('descricao')), 'Inscrição no retiro');
    await tester.pump();
    await tester.tap(find.text('Gerar'));
    await tester.pumpAndSettle();
    expect(asked, contains('Inscrição no retiro'));
    expect(find.textContaining('BtnInscrever: TButton'), findsOneWidget);
    await tester.tap(find.text('Criar formulário'));
    await tester.pumpAndSettle();
    expect(got, isNotNull);
    expect(ctl.addFormFrom(got!.root, got!.code), isNull);
    expect(ctl.project!.forms, ['Form1', 'Form2']);
    expect(ctl.active!.root.find('EditEmail'), isNotNull);
    expect(ctl.active!.code.text, contains('btnInscreverClick'));
    expect(ctl.addFormFrom(newFormModel('form2'), ''), isNotNull); // repetido
  });

  Future<void> abrirDialogo(WidgetTester tester, GenerateOnce fake) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ideTheme(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showFormFromDescriptionDialog(
              context,
              defaultName: 'Form2',
              existing: const ['Form1'],
              engine: 'LaLa',
              generate: fake,
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('descricao')), 'Um login');
    await tester.pump();
    await tester.tap(find.text('Gerar'));
    await tester.pump();
  }

  // m5-ide-1-3-d8: o botão nunca volta a «Gerar» em silêncio.
  testWidgets('Parar: volta a «Gerar» a dizer que foi interrompido', (tester) async {
    final done = Completer<String>();
    await abrirDialogo(tester, (s, u, {onText, cancel}) => done.future);
    expect(find.text('Parar'), findsOneWidget);
    await tester.tap(find.text('Parar'));
    done.complete(''); // a ponte fecha a ligação e o pedido acaba sem texto
    await tester.pumpAndSettle();
    expect(find.text('Gerar'), findsOneWidget);
    expect(find.text('Interrompido.'), findsOneWidget);
  });

  testWidgets('enquanto gera, mostra o tempo decorrido e o aviso do modelo local', (tester) async {
    final done = Completer<String>();
    await abrirDialogo(tester, (s, u, {onText, cancel}) => done.future);
    await tester.pump(const Duration(seconds: 65));
    expect(find.byKey(const ValueKey('tempo-decorrido')), findsOneWidget);
    expect(find.textContaining('1:0'), findsOneWidget);
    expect(find.textContaining('vários minutos'), findsOneWidget);
    done.complete('{"caption":"X","componentes":[]}');
    await tester.pumpAndSettle();
  });

  testWidgets('a resposta acaba sem formulário nem erro: o botão não volta calado', (tester) async {
    await abrirDialogo(tester, (s, u, {onText, cancel}) async {
      cancel!.cancel(); // algo cancela o pedido sem ser o utilizador (ligação fechada)
      return '';
    });
    await tester.pumpAndSettle();
    expect(find.text('Gerar'), findsOneWidget);
    expect(find.byType(IdeErrorText), findsOneWidget);
  });

  testWidgets('fim sem conteúdo (resposta vazia): mostra o erro, não o botão calado', (tester) async {
    await abrirDialogo(tester, (s, u, {onText, cancel}) async => '');
    await tester.pumpAndSettle();
    expect(find.text('Gerar'), findsOneWidget);
    expect(find.byType(IdeErrorText), findsOneWidget);
  });
}
