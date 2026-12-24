import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart' show TLabel;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _pagina(String corpo) => importFlutterSource('''
import 'package:flutter/material.dart';
class Pagina extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(body: $corpo);
}
''').screens.single;

void main() {
  test('o item da SliverList conserva no TLabel a escala explícita do índice', () {
    String codigo(String argumento) {
      final pagina = _pagina('''
CustomScrollView(slivers: [
  SliverList.builder(itemCount: 20, itemBuilder: (BuildContext context, int index) {
    return Container(height: 100.0, child: Center(child: Text('\$index'$argumento)));
  }),
])''');
      return pagina.code.split('\n').singleWhere((linha) => linha.contains('TLabel()'));
    }

    final cinco = codigo(', textScaler: const .linear(5)');
    expect(cinco, codigo(', textScaler: const TextScaler.linear(5.0)'));
    expect(cinco, isNot(codigo(', textScaler: const .linear(2)')));
    expect(cinco, isNot(codigo('')));
  });

  testWidgets('a escala explícita só afeta o seu rótulo e substitui a escala ambiente', (tester) async {
    final pagina = _pagina('''Column(children: [
      Text('Cinco', textScaler: const .linear(5)),
      Text('Um', textScaler: const TextScaler.linear(1)),
      Text('Ambiente'),
    ])''');
    final doc = FormDoc(root: pagina.form, code: pagina.code);
    addTearDown(doc.code.dispose);
    addTearDown(doc.codeFocus.dispose);
    final rotulos = pagina.form.descendants.where((c) => c.type == 'TLabel').toList();
    expect(rotulos, hasLength(3));
    for (final escala in [1.0, 2.0]) {
      await tester.pumpWidget(MaterialApp(home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(escala)),
        child: Column(children: [
          for (final rotulo in rotulos) Builder(builder: (doc.mirror[rotulo]! as TLabel).build),
        ]),
      )));
      for (final (legenda, fator) in [('Cinco', 5.0), ('Um', 1.0), ('Ambiente', escala)]) {
        final texto = tester.renderObject<RenderParagraph>(find.text(legenda));
        expect(texto.textScaler.scale(14), closeTo(14 * fator, 0.01), reason: legenda);
      }
    }
  });

  test('o modelo aceita escalas maiores que zero até dez e assinala os valores fora do intervalo', () {
    final pagina = _pagina('''Column(children: [
      Text('Zero', textScaler: .linear(0)),
      Text('Negativa', textScaler: .linear(-1)),
      Text('Excesso', textScaler: .linear(10.01)),
      Text('Pequena', textScaler: .linear(0.01)),
      Text('Máxima', textScaler: .linear(10)),
      Text('Fração', textScaler: TextScaler.linear(1.25)),
      Text('Sem escala', textScaler: TextScaler.noScaling),
      Text('Nula', textScaler: null),
    ])''');
    final fatores = {
      for (final c in pagina.form.descendants.where((c) => c.type == 'TLabel'))
        c.props['Caption']: c.props['TextScaleFactor'],
    };
    expect(fatores, {
      'Zero': null, 'Negativa': null, 'Excesso': null, 'Pequena': 0.01,
      'Máxima': 10, 'Fração': 1.25, 'Sem escala': 1, 'Nula': null,
    });
    expect(pagina.hosted, 0);
    expect(pagina.todos.where((nota) => nota.contains('TextScaleFactor')), hasLength(3));
  });

  test('uma escala dependente do contexto fica assinalada num rótulo editável', () {
    final pagina = _pagina("Text('Dinâmico', textScaler: TextScaler.linear(MediaQuery.sizeOf(context).width / 100))");
    final rotulo = pagina.form.descendants.singleWhere((c) => c.type == 'TLabel');
    expect(rotulo.props['Caption'], 'Dinâmico');
    expect(rotulo.props.containsKey('TextScaleFactor'), isFalse);
    expect(pagina.hosted, 0);
    expect(pagina.todos, contains('${rotulo.name}: a escala do texto vem de uma expressão e não foi convertida.'));
  });
}
