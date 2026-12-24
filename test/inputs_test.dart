// Unidade opcional inputs (sem pacotes): TRadioButton, TNumberBox, TSearchBox.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart' show createRuntime;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_inputs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _app(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(500, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'T', form: f));
  await tester.pump(const Duration(milliseconds: 100));
}

TMemTable _tabela() => TMemTable()
  ..setRows([
    {'nome': 'Ana Sousa', 'cidade': 'Évora'},
    {'nome': 'Bruno Lima', 'cidade': 'Porto'},
    {'nome': 'Carlos Évora', 'cidade': 'Faro'},
  ]);

void main() {
  group('TRadioButton', () {
    test('marcar um desmarca os outros do grupo e avisa os dois', () {
      final f = TForm();
      final a = f.add(TRadioButton()..groupName = 'g');
      final b = f.add(TRadioButton()..groupName = 'g');
      final c = f.add(TRadioButton()..groupName = 'outro');
      final avisos = <String>[];
      a.onChange = (_) => avisos.add('a');
      b.onChange = (_) => avisos.add('b');
      a.checked = true;
      c.checked = true;
      expect([a.checked, b.checked, c.checked], [true, false, true]);
      avisos.clear();
      b.checked = true;
      expect([a.checked, b.checked, c.checked], [false, true, true]);
      expect(avisos, unorderedEquals(['a', 'b']));
    });

    test('sem GroupName o grupo é o pai', () {
      final f = TForm();
      final p1 = f.add(TPanel());
      final p2 = f.add(TPanel());
      final a = p1.add(TRadioButton());
      final b = p1.add(TRadioButton());
      final c = p2.add(TRadioButton());
      a.checked = true;
      c.checked = true;
      expect([a.checked, c.checked], [true, true]);
      b.checked = true;
      expect([a.checked, b.checked, c.checked], [false, true, true]);
    });

    test('desmarcar o marcado não escolhe outro; o evento só dispara se mudou', () {
      final f = TForm();
      final a = f.add(TRadioButton()..groupName = 'g');
      var n = 0;
      a.onChange = (_) => n++;
      a.checked = true;
      a.checked = true;
      expect(n, 1);
      a.checked = false;
      expect(a.checked, isFalse);
      expect(n, 2);
    });

    testWidgets('tocar marca e dispara OnClick; dois marcados no desenho mostram só o último', (tester) async {
      final f = TForm()..titleBar = false;
      final a = f.add(TRadioButton()
        ..caption = 'A'
        ..groupName = 'g');
      final b = f.add(TRadioButton()
        ..caption = 'B'
        ..groupName = 'g'
        ..top = 40);
      var cliques = 0;
      b.onClick = (_) => cliques++;
      a.setProperty('checked', true);
      b.setProperty('checked', true); // como o .rform: sem passar pelo setter da exclusividade
      await _app(tester, f);
      expect(find.byType(Radio<String>), findsNWidgets(2));
      final marcados = tester.widgetList<Radio<String>>(find.byType(Radio<String>)).where((r) => r.value == 'on').length;
      expect(marcados, 2, reason: 'cada Radio tem o seu valor');
      final grupos = tester.widgetList<RadioGroup<String>>(find.byType(RadioGroup<String>)).map((g) => g.groupValue).toList();
      expect(grupos.where((v) => v == 'on'), hasLength(1), reason: 'só o último fica marcado');
      await tester.tap(find.text('A'));
      await tester.pump();
      expect(a.checked, isTrue);
      expect(b.checked, isFalse);
      await tester.tap(find.text('B'));
      expect(cliques, 1);
    });
  });

  group('TNumberBox', () {
    test('Value prende-se a MinValue e MaxValue e arredonda às casas', () {
      final n = TNumberBox()
        ..minValue = 0
        ..maxValue = 10
        ..decimal = 1;
      n.value = 12;
      expect(n.value, 10);
      n.value = -3;
      expect(n.value, 0);
      n.value = 2.26;
      expect(n.value, 2.3);
      n.mode = TNumberMode.nbmInteger;
      n.value = 2.6;
      expect(n.value, 3);
    });

    test('valores hostis (NaN, infinito) não passam', () {
      final n = TNumberBox()..value = 4;
      n.value = double.nan;
      expect(n.value, 4);
      n.value = double.infinity;
      expect(n.value, 4);
      n.increment = double.nan;
      n.stepUp();
      expect(n.value, 5, reason: 'um Increment inválido vale 1');
    });

    test('stepUp e stepDown respeitam os limites e o Increment', () {
      final n = TNumberBox()
        ..minValue = 0
        ..maxValue = 3
        ..increment = 2;
      n.stepUp();
      expect(n.value, 2);
      n.stepUp();
      expect(n.value, 3);
      n.stepDown();
      expect(n.value, 1);
      n.stepDown();
      expect(n.value, 0);
    });

    test('Min e Max trocados não rebentam e os limites inválidos são ignorados', () {
      final n = TNumberBox()
        ..minValue = 10
        ..maxValue = 0;
      n.value = 5;
      expect(n.value, 5);
      n.minValue = double.nan;
      expect(n.minValue, 10);
    });

    test('radParseNumberText não tem retrocesso: 50 000 dígitos e um «x» respondem depressa', () {
      final t = Stopwatch()..start();
      expect(radParseNumberText('${'1' * 50000}x'), isNull);
      expect(radParseNumberText('1' * 50000), isNull, reason: 'comprimento acima do teto');
      expect(t.elapsedMilliseconds, lessThan(500));
    });

    test('radParseNumberText aceita vírgula e ponto como separador decimal', () {
      expect(radParseNumberText('12,5'), 12.5);
      expect(radParseNumberText('12.5'), 12.5);
      expect(radParseNumberText('-3'), -3);
      expect(radParseNumberText(''), isNull);
      expect(radParseNumberText('-'), isNull);
      expect(radParseNumberText('1e5'), isNull);
      expect(radParseNumberText('NaN'), isNull);
      expect(radParseNumberText('1,2,3'), isNull);
    });

    testWidgets('escrever actualiza o Value e dispara o OnChange; letras não entram', (tester) async {
      final f = TForm()..titleBar = false;
      final n = f.add(TNumberBox()
        ..width = 200
        ..maxValue = 100);
      var avisos = 0;
      n.onChange = (_) => avisos++;
      await _app(tester, f);
      await tester.enterText(find.byType(TextField), '12,5abc');
      await tester.pump();
      expect(n.value, 12.5);
      expect(avisos, greaterThan(0));
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '12,5');
    });

    testWidgets('fora dos limites prende-se ao limite e mostra o erro até se corrigir; os botões mexem no valor', (tester) async {
      final f = TForm()..titleBar = false;
      final n = f.add(TNumberBox()
        ..width = 200
        ..height = 60
        ..maxValue = 10
        ..increment = 3);
      await _app(tester, f);
      await tester.enterText(find.byType(TextField), '50');
      await tester.pump();
      expect(n.value, 10);
      expect(find.textContaining('10'), findsWidgets);
      expect(tester.widget<TextField>(find.byType(TextField)).decoration!.errorText, isNotNull);
      await tester.enterText(find.byType(TextField), '7');
      await tester.pump();
      expect(n.value, 7);
      expect(tester.widget<TextField>(find.byType(TextField)).decoration!.errorText, isNull);
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
      expect(n.value, 10);
      await tester.tap(find.byIcon(Icons.remove));
      await tester.pump();
      expect(n.value, 7);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '7');
    });

    test('MinValue e MaxValue novos prendem o Value de agora', () {
      final n = TNumberBox()..value = 50;
      n.maxValue = 20;
      expect(n.value, 20);
      n.minValue = 30;
      expect(n.value, inInclusiveRange(20, 30), reason: 'min acima de max: os limites trocam-se, o valor fica dentro');
    });

    test('-0 não aparece; o modo inteiro com Increment fraccionário anda de 1 em 1', () {
      final n = TNumberBox()..mode = TNumberMode.nbmInteger;
      n.value = -0.4;
      expect(n.value.isNegative, isFalse);
      n.value = 5;
      n.increment = 0.5;
      n.stepDown();
      expect(n.value, 4);
    });

    testWidgets('setProperty (o designer e o .rform) passa pelos setters: o campo mostra o valor e respeita os limites', (tester) async {
      final f = TForm()..titleBar = false;
      final n = f.add(TNumberBox()..width = 200);
      await _app(tester, f);
      n.setProperty('maxValue', 9);
      n.setProperty('value', 50);
      await tester.pump();
      expect(n.value, 9);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '9');
    });

    testWidgets('Enter e perder o foco repõem o texto na forma do valor; apagar tudo limpa o erro', (tester) async {
      final f = TForm()..titleBar = false;
      final n = f.add(TNumberBox()
        ..width = 200
        ..maxValue = 10);
      f.add(TEdit()
        ..top = 80
        ..width = 100);
      await _app(tester, f);
      await tester.enterText(find.byType(TextField).first, '50');
      await tester.pump();
      expect(tester.widget<TextField>(find.byType(TextField).first).decoration!.errorText, isNotNull);
      await tester.enterText(find.byType(TextField).first, '');
      await tester.pump();
      expect(tester.widget<TextField>(find.byType(TextField).first).decoration!.errorText, isNull);
      await tester.enterText(find.byType(TextField).first, '50');
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pump();
      expect(tester.widget<TextField>(find.byType(TextField).first).controller!.text, '10');
      expect(n.value, 10);
      await tester.enterText(find.byType(TextField).first, '3,');
      await tester.pump();
      await tester.tap(find.byType(TextField).last);
      await tester.pump();
      expect(tester.widget<TextField>(find.byType(TextField).first).controller!.text, '3', reason: 'perdeu o foco');
    });

    testWidgets('colar 1.234,56 dá 1234,56 (o último separador é o decimal)', (tester) async {
      final f = TForm()..titleBar = false;
      final n = f.add(TNumberBox()
        ..width = 220
        ..maxValue = 1e7);
      await _app(tester, f);
      await tester.enterText(find.byType(TextField), '1.234,56');
      await tester.pump();
      expect(n.value, 1234.56);
    });

    testWidgets('Prefix, Suffix e ShowButtons', (tester) async {
      final f = TForm()..titleBar = false;
      f.add(TNumberBox()
        ..width = 220
        ..prefix = '€'
        ..suffix = 'kg'
        ..showButtons = false);
      await _app(tester, f);
      expect(find.text('€'), findsOneWidget);
      expect(find.text('kg'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsNothing);
    });
  });

  group('TSearchBox', () {
    testWidgets('OnChange a cada tecla, OnSearch depois do SearchDelay e o botão de limpar', (tester) async {
      final f = TForm()..titleBar = false;
      final s = f.add(TSearchBox()
        ..width = 300
        ..searchDelay = 200);
      final eventos = <String>[];
      s.onChange = (_) => eventos.add('change:${s.text}');
      s.onSearch = (_) => eventos.add('search:${s.searchText}');
      s.onClear = (_) => eventos.add('clear');
      await _app(tester, f);
      await tester.enterText(find.byType(TextField), 'ab');
      await tester.pump(const Duration(milliseconds: 100));
      expect(eventos, ['change:ab']);
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.pump(const Duration(milliseconds: 150));
      expect(eventos.where((e) => e.startsWith('search')), isEmpty, reason: 'o atraso recomeça a cada tecla');
      await tester.pump(const Duration(milliseconds: 100));
      expect(eventos.last, 'search:abc');
      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();
      expect(s.text, '');
      expect(eventos, containsAllInOrder(['clear', 'search:']));
    });

    testWidgets('Enter pesquisa já; FilterDataSet filtra os registos pelos FilterFields', (tester) async {
      final f = TForm()..titleBar = false;
      final tabela = _tabela();
      final s = f.add(TSearchBox()
        ..width = 300
        ..searchDelay = 5000);
      s.filterDataSet = tabela;
      s.filterFields.add('nome');
      await _app(tester, f);
      await tester.enterText(find.byType(TextField), 'evora');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      expect(tabela.recordCount, 1, reason: 'só o nome conta: Carlos Évora');
      s.filterFields.clear();
      await tester.enterText(find.byType(TextField), 'evora');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      expect(tabela.recordCount, 2);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();
      expect(tabela.recordCount, 3);
    });

    testWidgets('Suggestions: escrever mostra as que contêm o texto e escolher uma pesquisa-a', (tester) async {
      final f = TForm()..titleBar = false;
      final s = f.add(TSearchBox()
        ..width = 300
        ..searchDelay = 5000);
      s.suggestions.add('Maçãs');
      s.suggestions.add('Pêras');
      s.suggestions.add('Banana');
      String? pesquisado;
      s.onSearch = (_) => pesquisado = s.searchText;
      await _app(tester, f);
      await tester.enterText(find.byType(TextField), 'ma');
      await tester.pump();
      await tester.pump();
      expect(find.text('Maçãs'), findsOneWidget);
      expect(find.text('Pêras'), findsNothing);
      await tester.tap(find.text('Maçãs'));
      await tester.pump();
      expect(s.text, 'Maçãs');
      expect(pesquisado, 'Maçãs');
    });

    testWidgets('setProperty(text) mostra o texto; sugestões acrescentadas em execução não refazem o campo', (tester) async {
      final f = TForm()..titleBar = false;
      final s = f.add(TSearchBox()..width = 300);
      s.setProperty('text', 'olá');
      await _app(tester, f);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'olá');
      final antes = tester.state<EditableTextState>(find.byType(EditableText));
      s.suggestions.add('Maçãs');
      await tester.pump();
      expect(tester.state<EditableTextState>(find.byType(EditableText)), same(antes));
    });

    testWidgets('destruir a caixa cancela a pesquisa pendente e tira o filtro que ela pôs', (tester) async {
      final f = TForm()..titleBar = false;
      final tabela = _tabela();
      final s = f.add(TSearchBox()
        ..width = 300
        ..searchDelay = 200);
      s.filterDataSet = tabela;
      var pesquisas = 0;
      s.onSearch = (_) => pesquisas++;
      await _app(tester, f);
      await tester.enterText(find.byType(TextField), 'ana');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      expect(tabela.recordCount, 1);
      await tester.enterText(find.byType(TextField), 'bruno');
      await tester.pump();
      pesquisas = 0;
      s.destroying();
      await tester.pump(const Duration(seconds: 1));
      expect(pesquisas, 0, reason: 'o Timer morreu');
      expect(tabela.recordCount, 3, reason: 'o filtro da caixa sai com ela');
    });

    testWidgets('20 000 sugestões grandes não travam a escrita (para às 6 e guarda as dobradas)', (tester) async {
      final f = TForm()..titleBar = false;
      final s = f.add(TSearchBox()..width = 300);
      for (var i = 0; i < 20000; i++) {
        s.suggestions.add('Sugestão número $i ${'x' * 200}');
      }
      await _app(tester, f);
      final t = Stopwatch()..start();
      await tester.enterText(find.byType(TextField), 'sugestao');
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'sugestao numero 1');
      await tester.pump();
      expect(t.elapsedMilliseconds, lessThan(3000));
    });

    testWidgets('o estilo Cupertino desenha a caixa do iOS', (tester) async {
      final f = TForm()..titleBar = false;
      f.add(TSearchBox()
        ..width = 300
        ..style = TSearchStyle.ssCupertino);
      await _app(tester, f);
      expect(find.byType(TextField), findsNothing);
    });
  });

  group('infraestrutura', () {
    test('a unidade inputs não tem pacotes e os três componentes pertencem a ela', () {
      final u = radUnits['inputs']!;
      expect(u.file, 'dartrad_inputs.dart');
      expect(u.packages, isEmpty);
      for (final t in ['TRadioButton', 'TNumberBox', 'TSearchBox']) {
        expect(radMeta[t]!.unit, 'inputs');
        expect(radMeta[t]!.hints, isNotEmpty);
        expect(createRuntime(t).className, t);
      }
      expect(unitsUsedBy(['TNumberBox']), {'inputs'});
    });

    test('o código gerado importa a unidade e liga o FilterDataSet', () {
      final form = CompModel(type: 'TForm', name: 'Form1')
        ..children.addAll([
          CompModel(type: 'TMemTable', name: 'MemTable1'),
          CompModel(type: 'TSearchBox', name: 'SearchBox1')..props['FilterDataSet'] = 'MemTable1',
        ]);
      final code = generateFormBase(form);
      expect(code, contains("import '../rad/dartrad_inputs.dart';"));
      expect(code, contains('searchBox1.filterDataSet = memTable1'));
    });
  });
}
