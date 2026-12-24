// m4-importador-1-3-4, fatia A (sim do Líder e FECHADO da Segurança com condições, 18/12/2026): no L4, uma variável
// do builder declarada DEPOIS de um `if (…) return X;` passa a um campo do formulário, atribuído no _updateTexts só
// com as guardas de cima negadas, cada uma entre parênteses e pela barreira do texto-fonte: a conta corre exatamente
// quando o Flutter a corria (`10 ~/ n` só com n != 0). As guardas têm de ser PURAS (leituras a partir do estado e dos
// parâmetros do builder, literais, operadores; das chamadas só isEmpty, isNotEmpty, length, contains, startsWith,
// endsWith e toString). Depois de converter varre-se o resto do formulário: a variável só pode aparecer na
// declaração, na atribuição, na cadeia que escolhe o ramo, nas linhas embrulhadas do ramo e nos eventos do ramo;
// noutro sítio (o OnCreate, o molde de um item, um cartão) o builder inteiro volta ao host, sem deixar nada.
@Timeout(Duration(minutes: 3))
library;

import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_types.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart' as rt;
import 'package:flutter/material.dart' as m;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _pkg = 'amostra';

/// Um Bloc mínimo: o importador lê o BlocBuilder pelo nome; o analisador precisa dos tipos.
const _bloc = '''
import 'package:flutter/widgets.dart';

class Cubit<S> {
  Cubit(this.state);
  S state;
  Stream<S> get stream => const Stream.empty();
}

class BlocBuilder<B, S> extends StatelessWidget {
  const BlocBuilder({super.key, required this.builder});
  final Widget Function(BuildContext context, S state) builder;
  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}

class CounterCubit extends Cubit<int> {
  CounterCubit() : super(0);
}

class SelectState {
  const SelectState({this.isSelecting = false, this.selected = const []});
  final bool isSelecting;
  final List<String> selected;
}

class SelectBloc extends Cubit<SelectState> {
  SelectBloc() : super(const SelectState());
}
''';

String _screen(String body, {String fields = ''}) => '''
import 'package:flutter/material.dart';
import 'package:$_pkg/bloc.dart';

// (o parâmetro tem outro nome: o do parâmetro do builder só pode aparecer dentro dele, ver o _onlyInside)
int calc(int x) => x;

class Painel extends StatelessWidget {
  const Painel({super.key});
$fields
  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Column(children: [
      $body,
    ]));
  }
}
''';

ImportedScreen _import(String body, {String fields = ''}) =>
    importFlutterSource(_screen(body, fields: fields), sourceImport: 'package:$_pkg/ecra.dart').screens.single;

bool _host(ImportedScreen s) => s.code.contains('=> BlocBuilder<');

/// O _updateTexts do código gerado.
MethodDeclaration _updateTexts(String code) {
  final f = _Metodo('_updateTexts');
  parseString(content: code, throwIfDiagnostics: false).unit.accept(f);
  return f.found ?? fail('sem _updateTexts:\n$code');
}

class _Metodo extends RecursiveAstVisitor<void> {
  _Metodo(this.name);
  final String name;
  MethodDeclaration? found;

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (node.name.lexeme == name) found ??= node;
  }
}

/// Cada uso de [name] no _updateTexts: (é atribuição, as condições dos ifs que o envolvem, de fora para dentro).
List<(bool, List<String>)> _usos(String code, String name) {
  final v = _Usos(name);
  _updateTexts(code).accept(v);
  return v.out;
}

class _Usos extends RecursiveAstVisitor<void> {
  _Usos(this.name);
  final String name;
  final out = <(bool, List<String>)>[];

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name != name) return;
    final p = node.parent;
    final atrib = p is AssignmentExpression && identical(p.leftHandSide, node);
    final conds = <String>[];
    for (AstNode? a = node.parent; a != null; a = a.parent) {
      if (a is IfStatement) conds.insert(0, a.expression.toSource());
    }
    out.add((atrib, conds));
  }
}

void main() {
  test('10 ~/ n: com n == 0 a conta não corre (a atribuição só com !(n == 0)); com n != 0 o ramo mostra o valor', () {
    final s = _import(
      'BlocBuilder<CounterCubit, int>(builder: (context, n) {\n'
      "        if (n == 0) return const Text('Vazio');\n"
      '        final metade = 10 ~/ n;\n'
      "        return Text('Metade: \$metade');\n"
      '      })',
    );
    expect(_host(s), isFalse, reason: s.code);
    final usos = _usos(s.code, 'metade');
    final atrib = usos.where((u) => u.$1).toList();
    expect(atrib, hasLength(1), reason: s.code);
    // a guarda negada, entre parênteses, com o estado já no campo do formulário
    expect(atrib.single.$2, ['!(_counterCubit.state == 0)'], reason: s.code);
    // a leitura (o texto do ramo de baixo) só dentro do if do ramo: `estado… == 1`
    final leituras = usos.where((u) => !u.$1).toList();
    expect(leituras, isNotEmpty, reason: s.code);
    for (final l in leituras) {
      expect(l.$2.last, matches(RegExp(r'^estado\w* == 1$')), reason: s.code);
    }
    expect(s.code, contains(r"caption = 'Metade: $metade'"), reason: s.code);
  });

  test('o caso do appflowy (ChatMessageSelectorBanner, reduzido): 3 variáveis, cada atribuição sob a guarda', () {
    final s = _import(
      'BlocBuilder<SelectBloc, SelectState>(builder: (context, state) {\n'
      '        if (!state.isSelecting) {\n'
      '          return const SizedBox.shrink();\n'
      '        }\n'
      '        final selectedAmount = state.selected.length;\n'
      '        final totalAmount = allMessages.length;\n'
      '        final allSelected = selectedAmount == totalAmount;\n'
      '        return Container(\n'
      '          height: 48,\n'
      '          child: Row(children: [\n'
      "            Text(allSelected ? 'Todas' : 'Algumas'),\n"
      "            Text('\$selectedAmount de \$totalAmount'),\n"
      '          ]),\n'
      '        );\n'
      '      })',
      fields: '  final List<String> allMessages = const [];\n',
    );
    expect(_host(s), isFalse, reason: s.code);
    for (final n in ['selectedAmount', 'totalAmount', 'allSelected']) {
      final atrib = _usos(s.code, n).where((u) => u.$1).toList();
      expect(atrib, hasLength(1), reason: '$n\n${s.code}');
      expect(atrib.single.$2, ['!(!_selectBloc.state.isSelecting)'], reason: '$n\n${s.code}');
    }
  });

  test('guarda verdadeira no 1.º _updateTexts: um botão do ramo de baixo que lê a variável converte', () {
    final s = _import(
      'BlocBuilder<CounterCubit, int>(builder: (context, n) {\n'
      "        if (n == 0) return const Text('Vazio');\n"
      '        final metade = 10 ~/ n;\n'
      "        return TextButton(onPressed: () => debugPrint('\$metade'), child: const Text('Ver'));\n"
      '      })',
    );
    expect(_host(s), isFalse, reason: s.code);
    // (no _updateTexts só a atribuição: o evento lê-a ao carregar, e o botão só se vê com n != 0)
    expect(_usos(s.code, 'metade').where((u) => !u.$1), isEmpty, reason: s.code);
  });

  test('a variável lida fora do ramo (o molde de um item, no OnCreate): o builder inteiro fica no host', () {
    final s = _import(
      'BlocBuilder<CounterCubit, int>(builder: (context, n) {\n'
      "        if (n == 0) return const Text('Vazio');\n"
      '        final metade = 10 ~/ n;\n'
      "        return ListView.builder(itemCount: 3, itemBuilder: (context, i) => Text('\$metade \$i'));\n"
      '      })',
    );
    expect(_host(s), isTrue, reason: s.code);
    // (e não fica nada da tentativa: nem o campo nem a atribuição no _updateTexts; o host guarda o texto original)
    expect(s.code, isNot(contains('metade;')), reason: s.code);
    expect(_usos(s.code, 'metade'), isEmpty, reason: s.code);
  });

  test('duas variáveis encadeadas: a condição da 2.ª contém a da 1.ª; uma guarda que lê a 1.ª vem depois dela', () {
    final s = _import(
      'BlocBuilder<CounterCubit, int>(builder: (context, n) {\n'
      "        if (n == 0) return const Text('Vazio');\n"
      '        final metade = 10 ~/ n;\n'
      "        if (metade > 3) return const Text('Muito');\n"
      '        final resto = 100 ~/ metade;\n'
      "        return Text('\$metade \$resto');\n"
      '      })',
    );
    expect(_host(s), isFalse, reason: s.code);
    final a1 = _usos(s.code, 'metade').where((u) => u.$1).single;
    final a2 = _usos(s.code, 'resto').where((u) => u.$1).single;
    expect(a1.$2, ['!(_counterCubit.state == 0)'], reason: s.code);
    expect(a2.$2, ['!(_counterCubit.state == 0) && !(metade > 3)'], reason: s.code);
    // a atribuição de metade vem antes da cadeia que a lê (`(metade > 3) ? 1`)
    final code = _updateTexts(s.code).toSource();
    expect(code.indexOf('metade = '), lessThan(code.indexOf('(metade > 3)')), reason: s.code);
  });

  test('ficam no host: guardas impuras, if com bloco, valor recusado ou sem valor', () {
    for (final body in [
      // (uma chamada de função na guarda)
      'BlocBuilder<CounterCubit, int>(builder: (context, n) {\n'
          "        if (calc(n) == 0) return const Text('Vazio');\n"
          '        final metade = 10 ~/ n;\n'
          "        return Text('\$metade');\n"
          '      })',
      // (um método fora da lista fechada)
      'BlocBuilder<SelectBloc, SelectState>(builder: (context, state) {\n'
          "        if (state.selected.where((x) => x.isEmpty).isEmpty) return const Text('Vazio');\n"
          '        final total = state.selected.length;\n'
          "        return Text('\$total');\n"
          '      })',
      // (um campo do ecrã na guarda: só o estado e os parâmetros do builder)
      'BlocBuilder<CounterCubit, int>(builder: (context, n) {\n'
          "        if (limite == 0) return const Text('Vazio');\n"
          '        final metade = 10 ~/ n;\n'
          "        return Text('\$metade');\n"
          '      })',
      // (um if com bloco que faz outra coisa)
      'BlocBuilder<CounterCubit, int>(builder: (context, n) {\n'
          '        if (n == 0) { debugPrint("zero"); }\n'
          '        final metade = 10 ~/ (n + 1);\n'
          "        return Text('\$metade');\n"
          '      })',
      // (uma variável sem valor)
      'BlocBuilder<CounterCubit, int>(builder: (context, n) {\n'
          "        if (n == 0) return const Text('Vazio');\n"
          '        late final int z;\n'
          "        return Text('\$z');\n"
          '      })',
      // (um valor que a barreira recusa: uma closure)
      'BlocBuilder<CounterCubit, int>(builder: (context, n) {\n'
          "        if (n == 0) return const Text('Vazio');\n"
          '        final f = () => n;\n'
          "        return Text('\${f()}');\n"
          '      })',
    ]) {
      final s = _import(body, fields: '  final int limite = 0;\n');
      expect(_host(s), isTrue, reason: '$body\n${s.code}');
    }
  });

  // (precisão da Segurança ao FECHADO da A: o varrimento vale para todas as variáveis do builder, também as de
  // antes do 1.º if e as dynamic/anuláveis, e também no FutureBuilder, onde era um LOW latente)
  group('varrimento: variável lida fora do ramo', () {
    test('L4: uma variável de antes do 1.º if lida no molde de um item → host, sem deixar nada', () {
      final s = _import(
        'BlocBuilder<CounterCubit, int>(builder: (context, n) {\n'
        "        final rotulo = 'Total \$n';\n"
        "        if (n == 0) return const Text('Vazio');\n"
        "        return ListView.builder(itemCount: 3, itemBuilder: (context, i) => Text('\$rotulo \$i'));\n"
        '      })',
      );
      expect(_host(s), isTrue, reason: s.code);
      expect(s.code, isNot(contains('rotulo;')), reason: s.code);
    });

    String fb(String ramo) => _screen(
      'FutureBuilder<int>(future: carrega(), builder: (context, snap) {\n'
      "        if (!snap.hasData) return const Text('A carregar');\n"
      '        final total = snap.data! * 2;\n'
      '        return $ramo;\n'
      '      })',
    ).replaceFirst('int calc(int x) => x;', 'int calc(int x) => x;\nFuture<int> carrega() async => 1;');

    test('FutureBuilder: uma variável depois da guarda lida no molde de um item → host, sem deixar nada', () {
      final s = importFlutterSource(
        fb("ListView.builder(itemCount: 3, itemBuilder: (context, i) => Text('\$total \$i'))"),
      ).screens.single;
      expect(s.code, contains('=> FutureBuilder<int>('), reason: s.code);
      expect(s.code, isNot(contains('total;')), reason: s.code);
      expect(s.code, isNot(contains('_fbLoad')), reason: s.code);
    });

    test('uma variável sem guarda lida numa linha do _updateTexts (um só ramo) continua a converter', () {
      // (atribui-se sempre, antes do resto do _updateTexts: só as guardadas contam nas linhas dele)
      final s = _import(
        'BlocBuilder<CounterCubit, int>(builder: (context, n) {\n'
        "        final rotulo = 'Total \$n';\n"
        '        return Text(rotulo);\n'
        '      })',
      );
      expect(_host(s), isFalse, reason: s.code);
      expect(s.code, contains('rotulo = '), reason: s.code);
      final f = importFlutterSource(
        _screen(
          'FutureBuilder<int>(future: carrega(), builder: (context, snap) {\n'
          '        final total = snap.data ?? 0;\n'
          "        return Text('Total: \$total');\n"
          '      })',
        ).replaceFirst('int calc(int x) => x;', 'int calc(int x) => x;\nFuture<int> carrega() async => 1;'),
      ).screens.single;
      expect(f.code, isNot(contains('=> FutureBuilder<int>(')), reason: f.code);
      expect(f.code, contains('total = '), reason: f.code);
    });

    // (proposta (a), banco4a de 18/12: o builder de um host conta como um evento. O runtime chama-o no
    // createWidget, que um host DENTRO de um ramo escondido nem chega a montar. Fica «fora» o host que é a raiz
    // de um ramo deste builder e lê uma variável guardada: esse corre o builder escondido.)
    test('um host DENTRO do ramo que lê a variável guardada: o builder converte', () {
      final s = _import(
        'BlocBuilder<CounterCubit, int>(builder: (context, n) {\n'
        "        if (n == 0) return const Text('Vazio');\n"
        '        final metade = 10 ~/ n;\n'
        "        return Column(children: [const Text('Topo'), Fora(valor: metade)]);\n"
        '      })',
      );
      expect(_host(s), isFalse, reason: s.code);
      expect(s.code, contains('Fora(valor: metade)'), reason: s.code);
    });

    test('um host que É a raiz de um ramo do painel dos estados e lê a variável guardada: converte (exceção (b))', () {
      // (o pai é o TFlowPanel dos estados, que só constrói os filhos à vista; a exceção defensiva fica para um pai
      // que constrói filhos escondidos, o TAnimatedPanel, que o conversor hoje não produz)
      final s = _import(
        'BlocBuilder<CounterCubit, int>(builder: (context, n) {\n'
        "        if (n == 0) return const Text('Vazio');\n"
        '        final metade = 10 ~/ n;\n'
        '        return Fora(valor: metade);\n'
        '      })',
      );
      expect(_host(s), isFalse, reason: s.code);
      expect(s.code, contains('Fora(valor: metade)'), reason: s.code);
    });

    test('um host dentro de um pai escondido (a raiz de um ramo interior) conta como um evento: converte', () {
      final s = _import(
        'BlocBuilder<CounterCubit, int>(builder: (context, n) {\n'
        "        if (n == 0) return const Text('Vazio');\n"
        '        final metade = 10 ~/ n;\n'
        "        return n > 5 ? Column(children: [const Text('Muito'), Fora(valor: metade)]) : const Text('Pouco');\n"
        '      })',
      );
      expect(_host(s), isFalse, reason: s.code);
      expect(s.code, contains('Fora(valor: metade)'), reason: s.code);
    });

    test('um host raiz de um ramo que lê uma variável NÃO guardada é seguro: converte', () {
      // (as variáveis sem guarda atribuem-se no _updateTexts do fim do OnCreate, antes do 1.º desenho)
      final s = _import(
        'BlocBuilder<CounterCubit, int>(builder: (context, n) {\n'
        "        final rotulo = 'Total \$n';\n"
        '        if (n == 0) return Fora(valor: rotulo);\n'
        '        return Text(rotulo);\n'
        '      })',
      );
      expect(_host(s), isFalse, reason: s.code);
      expect(s.code, contains('Fora(valor: rotulo)'), reason: s.code);
    });

    test('o mesmo nome como parâmetro de um método do ecrã (um cartão em código) não conta: converte (escopo)', () {
      final s = _import(
        'BlocBuilder<SelectBloc, SelectState>(builder: (context, state) {\n'
        '        if (!state.isSelecting) return const SizedBox.shrink();\n'
        '        final total = state.selected.length;\n'
        "        return Column(children: [Text('\$total'), _linha('x')]);\n"
        '      })',
        fields: "  Widget _linha(String total) => Text('Linha \$total');\n",
      );
      expect(_host(s), isFalse, reason: s.code);
      expect(s.code, contains('total = '), reason: s.code);
    });

    test('FutureBuilder com uma variável `e` (como a tenda_bible): o catch do _fbLoad não a lê, converte', () {
      final s = importFlutterSource(
        _screen(
          'FutureBuilder<int>(future: carrega(), builder: (context, snap) {\n'
          '        final e = snap.data;\n'
          "        if (e == null) return const Text('A carregar');\n"
          "        return Text('Total: \$e');\n"
          '      })',
        ).replaceFirst('int calc(int x) => x;', 'int calc(int x) => x;\nFuture<int> carrega() async => 1;'),
      ).screens.single;
      expect(s.code, isNot(contains('=> FutureBuilder<int>(')), reason: s.code);
      expect(s.code, contains('_fbLoad'), reason: s.code);
    });

    test('FutureBuilder: a mesma variável lida só no ramo continua a converter', () {
      final s = importFlutterSource(fb("Text('Total: \$total')")).screens.single;
      expect(s.code, isNot(contains('=> FutureBuilder<int>(')), reason: s.code);
      expect(s.code, contains('_fbLoad'), reason: s.code);
      expect(s.code, contains('total;'), reason: s.code);
    });
  });

  // (condição 4 da Segurança: a execução. O código gerado não se compila dentro do teste; aqui corre o runtime com
  // a mesma forma: um TWidgetHost cujo builder lê um campo `late` sem valor, como o do formulário convertido.)
  group('execução no runtime: o builder de um host e o Visible no 1.º desenho', () {
    rt.TForm forma(void Function(rt.TForm f) monta) {
      final f = rt.TForm()
        ..width = 300
        ..height = 600
        ..titleBar = false;
      monta(f);
      return f;
    }

    testWidgets('um host dentro de um painel escondido não corre o builder: abre sem LateInitializationError', (tester) async {
      final campos = _Campos();
      var corridas = 0;
      final f = forma((f) {
        final ramo = f.add(rt.TFlowPanel()..visible = false);
        ramo.add(
          rt.TWidgetHost()
            ..builder = (context) {
              corridas++;
              return m.Text('${campos.metade}');
            },
        );
      });
      await tester.pumpWidget(m.MaterialApp(home: rt.TFormView(form: f)));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(corridas, 0);
    });

    testWidgets('um host que é a raiz escondida do ramo também NÃO corre o builder: os contentores só constroem os filhos à vista', (tester) async {
      // (o _RadFlowState e o fluxo, ~1367 e ~5742 do dartrad.dart, só levam os filhos com _showsIn: um escondido nem
      // chega ao createWidget. A regra conservadora do varrimento fica na mesma: ver o teste de baixo.)
      final campos = _Campos();
      var corridas = 0;
      final f = forma((f) {
        final estados = f.add(rt.TFlowPanel());
        estados.add(
          rt.TWidgetHost()
            ..visible = false
            ..builder = (context) {
              corridas++;
              return m.Text('${campos.metade}');
            },
        );
      });
      await tester.pumpWidget(m.MaterialApp(home: rt.TFormView(form: f)));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(corridas, 0);
      // (e diretamente no TForm, sem o painel dos estados)
      final g = forma((f) {
        f.add(
          rt.TWidgetHost()
            ..visible = false
            ..builder = (context) {
              corridas++;
              return m.Text('${campos.metade}');
            },
        );
      });
      await tester.pumpWidget(m.MaterialApp(home: rt.TFormView(form: g)));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(corridas, 0);
    });

    testWidgets('o motivo da regra conservadora: um TAnimatedPanel que sai ainda constrói os filhos durante a animação', (tester) async {
      var corridas = 0;
      late rt.TAnimatedPanel painel;
      final f = forma((f) {
        painel = f.add(rt.TAnimatedPanel()..duration = 300);
        painel.add(
          rt.TWidgetHost()
            ..builder = (context) {
              corridas++;
              return const m.SizedBox(width: 10, height: 10);
            },
        );
      });
      await tester.pumpWidget(m.MaterialApp(home: rt.TFormView(form: f)));
      await tester.pump();
      final antes = corridas;
      expect(antes, greaterThan(0));
      painel.visible = false;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      // (escondido, mas ainda a sair: o host de dentro volta a construir-se)
      expect(corridas, greaterThan(antes));
      await tester.pumpAndSettle();
    });
  });

  // (o teste-guarda da exceção (b): se o runtime ganhar outro sítio que constrói um filho escondido, este teste falha
  // e a lista _constroemEscondidos do conversor tem de o levar)
  test('teste-guarda: no runtime, só o TAnimatedPanel constrói filhos escondidos', () {
    final rt = File('lib/runtime/dartrad.dart').readAsStringSync();
    final listas = RegExp(r'final ctrls = \[').allMatches(rt).toList();
    expect(listas, isNotEmpty);
    for (final m in listas) {
      final bloco = rt.substring(m.start, rt.indexOf('];', m.start));
      expect(bloco, contains('_showsIn(context)'), reason: 'uma lista de filhos sem o _showsIn:\n$bloco');
    }
    final sw = RegExp(r'_buildControl\(context, switching: true\)').allMatches(rt).toList();
    expect(sw, hasLength(1), reason: 'outro sítio constrói um filho escondido (switching: true)');
    expect(rt.substring(sw.single.start - 1500, sw.single.start), contains('panel is TAnimatedPanel'));
  });

  // (condição (d) da Segurança ao escopo do nome: os dois sentidos; o risco é o falso negativo)
  group('escopo do nome (leituraDoCampo)', () {
    const n = {'total'};
    test('desconta: o parâmetro de um cartão, de uma closure, a local e a variável de um for com o mesmo nome', () {
      expect(leituraDoCampo("TControl _cardX({required int total}) {\n  label.caption = '\$total';\n  return label;\n}", n), isFalse);
      expect(leituraDoCampo("x.onItem = (total) {\n  label.caption = '\$total';\n};", n), isFalse);
      expect(leituraDoCampo("hostX.builder = (context) {\n  final total = 3;\n  return Text('\$total');\n};", n), isFalse);
      expect(leituraDoCampo("hostX.builder = (context) => Column(children: [for (final total in xs) Text('\$total')]);", n), isFalse);
      expect(leituraDoCampo('a.total = 1;', n), isFalse, reason: 'o nome de uma propriedade');
      expect(leituraDoCampo('foo(total: 1);', n), isFalse, reason: 'o rótulo de um argumento');
    });
    test('conta: a leitura do campo, o valor de um argumento, e a leitura de fora de uma sombra interior', () {
      expect(leituraDoCampo("label.caption = '\$total';", n), isTrue);
      expect(leituraDoCampo('foo(total: total);', n), isTrue, reason: 'o valor conta');
      // (a sombra da closure não esconde a leitura de fora dela, na mesma linha)
      expect(leituraDoCampo("x.onItem = (item) {\n  final f = (int total) => total;\n  label.caption = '\$total';\n};", n), isTrue);
      // (a 2.ª Text está fora do for: lê o campo)
      expect(leituraDoCampo("hostX.builder = (context) => Row(children: [for (final total in xs) Text('\$total'), Text('\$total')]);", n), isTrue);
    });
    test('uma chamada `nome()` a uma guardada conta (o campo pode ser uma função); a um membro de outro objeto ou a uma função local, não', () {
      expect(leituraDoCampo('label.caption = total();', n), isTrue);
      expect(leituraDoCampo("hostX.builder = (context) => Text('\${total()}');", n), isTrue);
      expect(leituraDoCampo('label.caption = a.total();', n), isFalse, reason: 'um membro de outro objeto');
      expect(leituraDoCampo("hostX.builder = (context) {\n  int total() => 1;\n  return Text('\${total()}');\n};", n), isFalse,
          reason: 'uma função local declarada na linha');
    });

    test('o parâmetro de um catch desconta (o `catch (e)` do _fbLoad e a variável `e` do builder)', () {
      const e = {'e'};
      expect(
        leituraDoCampo('Future<void> _fbLoad() async {\n  try {\n    _fbData = await x;\n  } catch (e) {\n    _fbError = e;\n  }\n}', e),
        isFalse,
      );
      expect(leituraDoCampo('void f() {\n  try {} catch (x, e) {\n    print(e);\n  }\n}', e), isFalse, reason: 'o stack trace');
      // (fora do catch, o mesmo nome conta)
      expect(leituraDoCampo("void f() {\n  try {} catch (e) {}\n  label.caption = '\$e';\n}", e), isTrue);
    });

    test('uma linha que não se analisa conta («fora»)', () {
      expect(leituraDoCampo('isto não é dart (', n), isTrue);
    });
  });

  // (condição (ii) da Segurança: a guarda por EXECUÇÃO da exceção (b). Cada contentor do meta recebe um host com um
  // contador; depois de o esconder, só os da lista explícita o voltam a construir, durante a saída.)
  group('teste-guarda por execução: que contentores constroem um host escondido', () {
    const constroemEscondidos = {'TAnimatedPanel'};
    final contentores = [
      for (final c in radComponents)
        if (c.container && !c.nonVisual) c.type,
    ];
    for (final tipo in contentores) {
      testWidgets(tipo, (tester) async {
        var corridas = 0;
        late rt.TWidgetHost host;
        final f = rt.TForm()
          ..width = 400
          ..height = 600
          ..titleBar = false;
        final c = createRuntime(tipo);
        if (c is! rt.TWinControl) return; // (não recebe filhos: nada a testar)
        // (com espaço: o tamanho de omissão de alguns contentores não leva o host e o padding, e o transbordo
        // do layout não é o que se testa)
        c
          ..width = 300
          ..height = 300;
        f.add(c);
        host = c.add(
          rt.TWidgetHost()
            ..width = 10
            ..height = 10
            ..autoSize = false
            ..builder = (context) {
              corridas++;
              return const m.SizedBox(width: 10, height: 10);
            },
        );
        await tester.pumpWidget(m.MaterialApp(home: rt.TFormView(form: f)));
        await tester.pump();
        final antes = corridas;
        host.visible = false;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        final depois = corridas - antes;
        await tester.pumpAndSettle();
        if (constroemEscondidos.contains(tipo)) {
          expect(depois, greaterThan(0), reason: '$tipo devia construir o filho que sai');
        } else {
          expect(depois, 0, reason: '$tipo construiu um host escondido: tem de entrar na lista _constroemEscondidos');
        }
      });
    }
  });

  group('o código gerado passa o analyze', () {
    setUpAll(shareAnalysisCache);

    test('sem erros nas variáveis convertidas', () async {
      final tmp = await Directory.systemTemp.createTemp('dartrad_l4g');
      addTearDown(() => tmp.delete(recursive: true));
      final root = tmp.path;
      File('$root/pubspec.yaml').writeAsStringSync('name: $_pkg\nenvironment:\n  sdk: ^3.7.0\n');
      final config = jsonDecode(File('.dart_tool/package_config.json').readAsStringSync()) as Map<String, Object?>;
      File('$root/.dart_tool/package_config.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(
          jsonEncode({
            'configVersion': 2,
            'packages': [
              for (final x in (config['packages']! as List).cast<Map<String, Object?>>())
                if (x['name'] != 'dartrad_studio') x,
              {'name': _pkg, 'rootUri': '../', 'packageUri': 'lib/', 'languageVersion': '3.7'},
            ],
          }),
        );
      void write(String f, String text) => File('$root/lib/$f')
        ..createSync(recursive: true)
        ..writeAsStringSync(text);
      final ecra = _screen(
        'BlocBuilder<CounterCubit, int>(builder: (context, n) {\n'
        "        if (n == 0) return const Text('Vazio');\n"
        '        final metade = 10 ~/ n;\n'
        "        if (metade > 3) return const Text('Muito');\n"
        '        final resto = 100 ~/ metade;\n'
        "        return Text('\$metade \$resto');\n"
        '      })',
      );
      write('bloc.dart', _bloc);
      write('ecra.dart', ecra);
      write('rad/dartrad.dart', '');
      final resolved = await resolveTypes('$root/lib/ecra.dart');
      final code = importFlutterSource(ecra, resolved: resolved, sourceImport: 'package:$_pkg/ecra.dart')
          .screens
          .single
          .code;
      expect(code, isNot(contains('=> BlocBuilder<')), reason: code);
      final file = File(p.join(root, 'lib', 'forms', 'form_painel.dart'))
        ..createSync(recursive: true)
        ..writeAsStringSync(code);
      final fr = Platform.environment['FLUTTER_ROOT'];
      final coll = newAnalysisCollection([root], sdkPath: fr == null ? null : p.join(fr, 'bin', 'cache', 'dart-sdk'));
      addTearDown(coll.dispose);
      final r = await coll.contextFor(file.path).currentSession.getResolvedUnit(file.path);
      if (r is! ResolvedUnitResult) fail('a unidade não se analisou');
      // (o runtime vazio dá erros nos nomes dele; contam os das variáveis convertidas e das guardas)
      final erros = [
        for (final d in r.diagnostics)
          if (RegExp(r'\b(metade|resto|_counterCubit)\b').hasMatch(r.content.substring(d.offset, d.offset + d.length)) ||
              RegExp(r'late|not_initialized|unassigned').hasMatch(d.diagnosticCode.lowerCaseName))
            '${d.diagnosticCode.lowerCaseName}: ${d.message} [${r.content.substring(d.offset, d.offset + d.length)}]',
      ];
      expect(erros, isEmpty, reason: code);
    });
  });
}

/// Os campos de um formulário convertido: `late`, sem valor até o _updateTexts os atribuir.
class _Campos {
  late int metade;
}
