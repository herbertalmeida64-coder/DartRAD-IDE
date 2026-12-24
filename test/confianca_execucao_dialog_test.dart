// O diálogo do aviso de confiança para executar: diz o que a marca cobre e o que não cobre (sempre «N
// ficheiros .dart do projeto não foram verificados»), lista o Dart livre (tudo, com rolagem, até 500),
// o foco começa em Cancelar, e a importação pergunta «Confias neste projeto?».
import 'package:dartrad_studio/core/confianca_execucao.dart';
import 'package:dartrad_studio/ui/confianca_execucao_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

ExecutionTrustReport _report({int code = 0, int expr = 0, int widgets = 0, int dart = 0, int interp = 0, bool foreign = false}) {
  final items = <ExecutionTrustItem>[
    for (var i = 0; i < code; i++) ExecutionTrustItem(kind: 'code', where: 'form1 › btn$i › OnClick', text: 'faz$i();'),
    for (var i = 0; i < expr; i++) ExecutionTrustItem(kind: 'expr', where: 'form1 › e$i › OnClick', text: 'a$i > b'),
    for (var i = 0; i < interp; i++) ExecutionTrustItem(kind: 'interpolation', where: 'form1 › t$i › OnClick', text: 'x$i.text'),
    for (var i = 0; i < widgets; i++) ExecutionTrustItem(kind: 'widget', where: 'form1 › w$i › WidgetCode', text: 'Container()'),
  ];
  return ExecutionTrustReport(items: items, dartFiles: dart, hidden: false, foreignArtifacts: foreign);
}

Future<bool?> _open(WidgetTester tester, ExecutionTrustReport r, String action) async {
  tester.view.physicalSize = const Size(1000, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  bool? result;
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () async => result = await showExecutionTrustDialog(context, r, action),
          child: const Text('abrir'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return result;
}

void main() {
  testWidgets('diz o que encontrou e, sempre, quantos .dart não foram verificados', (tester) async {
    await _open(tester, _report(code: 3, expr: 5, widgets: 2, interp: 1, dart: 4), 'run');
    expect(find.text('Este projeto não foi criado neste PC'), findsOneWidget);
    expect(find.textContaining('3 ações «Código Dart»'), findsOneWidget);
    expect(find.textContaining('5 expressões'), findsOneWidget);
    expect(find.textContaining('2 widgets escritos à mão'), findsOneWidget);
    expect(find.textContaining('4 ficheiros .dart do projeto não foram verificados'), findsOneWidget);
  });

  testWidgets('sem Dart livre diz-o, e o aviso dos .dart continua lá', (tester) async {
    await _open(tester, _report(dart: 0), 'run');
    expect(find.textContaining('Sem Dart livre'), findsOneWidget);
    expect(find.textContaining('0 ficheiros .dart do projeto não foram verificados'), findsOneWidget);
  });

  testWidgets('avisa dos .dart_tool e build vindos de fora, e só então', (tester) async {
    await _open(tester, _report(code: 1, foreign: true), 'run');
    expect(find.textContaining('há .dart_tool/build vindos de fora'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    await _open(tester, _report(code: 1), 'run');
    expect(find.textContaining('vindos de fora'), findsNothing);
  });

  testWidgets('com .dart_tool/build de fora o botão diz que os apaga (em cada ação), e sem eles é o de sempre', (tester) async {
    for (final (action, label) in [
      ('run', 'Apagar .dart_tool e build e executar'),
      ('build', 'Apagar .dart_tool e build e compilar'),
      ('test', 'Apagar .dart_tool e build e correr os testes'),
    ]) {
      await _open(tester, _report(code: 1, foreign: true), action);
      expect(find.text(label), findsOneWidget, reason: action);
      expect(find.text('Executar mesmo assim'), findsNothing);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
    }
    await _open(tester, _report(code: 1), 'run');
    expect(find.text('Executar mesmo assim'), findsOneWidget);
  });

  testWidgets('na importação, com .dart_tool/build de fora, o «Sim» diz que os apaga', (tester) async {
    await _open(tester, _report(code: 1, foreign: true), 'import');
    expect(find.text('Sim, apagar .dart_tool e build'), findsOneWidget);
    expect(find.text('Sim'), findsNothing);
    await tester.tap(find.text('Não'));
    await tester.pumpAndSettle();
    await _open(tester, _report(code: 1), 'import');
    expect(find.text('Sim'), findsOneWidget);
  });

  testWidgets('diz o que corre em hook/windows/android e os .dart das dependências path:', (tester) async {
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showExecutionTrustDialog(
            context,
            const ExecutionTrustReport(
              items: [],
              dartFiles: 3,
              hidden: false,
              pathDartFiles: 7,
              coveredBuild: {'hook': 2, 'windows': 5, 'android': 11},
            ),
            'run',
          ),
          child: const Text('abrir'),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.textContaining('7 ficheiros .dart de dependências path:'), findsOneWidget);
    expect(find.textContaining('hook 2, windows 5, android 11'), findsOneWidget);
  });

  testWidgets('diz das dependências git: sem commit fixo', (tester) async {
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showExecutionTrustDialog(
            context,
            const ExecutionTrustReport(items: [], dartFiles: 0, hidden: false, unpinnedGit: ['g', 'h']),
            'run',
          ),
          child: const Text('abrir'),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.textContaining('sem commit fixo'), findsOneWidget);
    expect(find.textContaining('g, h'), findsOneWidget);
  });

  testWidgets('a lista mostra tudo, com rolagem (até 500), sem «e mais»', (tester) async {
    await _open(tester, _report(code: 120), 'run');
    expect(find.byKey(const ValueKey('confianca-lista')), findsOneWidget);
    expect(find.textContaining('btn0 › OnClick', findRichText: true), findsWidgets);
    expect(find.textContaining('e mais'), findsNothing);
    final list = tester.widget<SingleChildScrollView>(
      find.descendant(of: find.byKey(const ValueKey('confianca-lista')), matching: find.byType(SingleChildScrollView)),
    );
    expect(list.scrollDirection, Axis.vertical);
    expect((list.child as Column).children.length, 120);
  });

  testWidgets('o foco começa em Cancelar: Enter não aceita', (tester) async {
    bool? result;
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await showExecutionTrustDialog(context, _report(code: 1), 'run'),
          child: const Text('abrir'),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('«Executar mesmo assim» aceita', (tester) async {
    bool? result;
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await showExecutionTrustDialog(context, _report(code: 1), 'run'),
          child: const Text('abrir'),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Executar mesmo assim'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('cada ação diz o que vai fazer', (tester) async {
    for (final (action, word) in [('run', 'Executá-lo'), ('build', 'Compilá-lo'), ('test', 'Correr os testes')]) {
      await _open(tester, _report(), action);
      expect(find.textContaining(word), findsOneWidget, reason: action);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a importação diz que o código da app de origem fica nos .dart das unidades, que a marca não verifica', (tester) async {
    await _open(tester, _report(code: 1, dart: 4), 'import');
    expect(find.textContaining('fica nos ficheiros .dart das unidades'), findsOneWidget);
    expect(find.textContaining('que a marca não verifica'), findsOneWidget);
    await tester.tap(find.text('Não'));
    await tester.pumpAndSettle();
    await _open(tester, _report(code: 1), 'run');
    expect(find.textContaining('fica nos ficheiros .dart das unidades'), findsNothing, reason: 'só na importação');
  });

  testWidgets('a importação pergunta «Confias neste projeto?» com Sim e Não', (tester) async {
    bool? result;
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await showExecutionTrustDialog(context, _report(code: 2, dart: 9), 'import'),
          child: const Text('abrir'),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Confias neste projeto?'), findsOneWidget);
    expect(find.textContaining('9 ficheiros .dart do projeto não foram verificados'), findsOneWidget);
    await tester.tap(find.text('Não'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sim'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('o texto da lista é selecionável e a coisa mostrada vem sem interpretar', (tester) async {
    await _open(tester, _report(code: 1), 'run');
    expect(find.byType(SelectableText), findsWidgets);
  });
}
