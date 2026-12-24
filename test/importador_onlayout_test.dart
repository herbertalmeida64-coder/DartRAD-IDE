// A B1 do LayoutBuilder (m4-importador-1-1-25, DECISÃO do Líder de 09/12): o LayoutBuilder que usa as
// restrições numa conta passa ao TLayoutBox com o evento OnLayout(maxWidth, maxHeight) do Produto, só
// quando a conta cabe em atribuições a propriedades de componentes (largura, altura, colunas); o resto
// fica host. Casos reduzidos escritos por nós (as formas do AppFlowy, do aves, do finamp e do gallery).
// (o OnLayout do Produto está no master desde 2d359187: o skip sai, menos o das colunas de uma grelha)
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

const _semGrelha = 'as colunas de uma grelha de filhos escritos (GridView.count) pedem uma grelha no runtime com as '
    'colunas mudáveis por código, que não existe: o GridView.count fica no host (1.2)';

ImportedScreen _one(String builder) => importFlutterSource("""
import 'package:flutter/material.dart';

class MedidasScreen extends StatelessWidget {
  const MedidasScreen({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: $builder);
}
""").screens.single;

void main() {
  test('a largura e a altura de um componente pela conta com as restrições', () {
    final s = _one("(context, c) => SizedBox(width: c.maxWidth / 2, height: c.maxHeight * 0.3, child: const Text('Metade'))");
    expect(s.hosted, 0);
    final box = s.form.descendants.firstWhere((x) => x.type == 'TLayoutBox');
    expect(box.events.keys, contains('OnLayout'));
    // (as contas vão para o evento, com as restrições trocadas pelos argumentos dele)
    expect(s.code, contains('maxWidth / 2'));
    expect(s.code, contains('maxHeight * 0.3'));
    expect(s.form.descendants.where((x) => x.props['Caption'] == 'Metade'), hasLength(1));
    // (o evento é um método do formulário, que lê as restrições da própria caixa)
    expect(s.code, contains('${box.name[0].toLowerCase()}${box.name.substring(1)}.layoutMaxWidth'));
  });

  test('as colunas de uma grelha pela largura (a forma do gallery)', () {
    final s = _one("(context, c) => GridView.count(crossAxisCount: (c.maxWidth / 200).floor(), children: const [Text('A'), Text('B')])");
    expect(s.code, contains('(maxWidth / 200).floor()'));
  }, skip: _semGrelha);

  test('o que não cabe em atribuições fica host: a conta num if, num for, com o contexto', () {
    for (final b in [
      "(context, c) { if (c.maxWidth / 2 > 300) return const Text('X'); return const Text('Y'); }",
      "(context, c) => Column(children: [for (var i = 0; i < c.maxWidth / 100; i++) Text('\$i')])",
      "(context, c) => SizedBox(width: c.maxWidth / 2, child: Text('Z', style: Theme.of(context).textTheme.bodyLarge))",
    ]) {
      expect(_one(b).hosted, 1, reason: b);
    }
  });

  test('uma conta dentro de um widget que fica no host desfaz tudo: o LayoutBuilder fica inteiro no host', () {
    final s = _one("(context, c) => SizedBox(width: c.maxWidth / 2, child: CustomPaint(painter: _P()))");
    expect(s.hosted, 1);
    expect(s.form.descendants.where((x) => x.type == 'TLayoutBox'), isEmpty);
    expect(s.code, isNot(contains('layoutMaxWidth')));
  });

  test('o recuo leva também o loader de um FutureBuilder lá dentro (o Future não corre duas vezes)', () {
    // (o MEDIUM da Segurança: o recuo deixava o _fbLoad() no OnCreate, e o host corria o Future outra vez)
    final s = _one(
      "(context, c) => SizedBox(width: c.maxWidth * .8, child: Column(children: [FutureBuilder(future: api.registar(), "
      "builder: (_, snapshot) { if (snapshot.connectionState != ConnectionState.done) return const Text('A'); "
      "return const Text('B'); }), CustomPaint(painter: _P())]))",
    );
    // (o controlo: sem o CustomPaint, a tentativa fica e o loader existe)
    final ok = _one(
      "(context, c) => SizedBox(width: c.maxWidth * .8, child: Column(children: [FutureBuilder(future: api.registar(), "
      "builder: (_, snapshot) { if (snapshot.connectionState != ConnectionState.done) return const Text('A'); "
      "return const Text('B'); })]))",
    );
    expect(ok.code, contains('_fbLoad'), reason: ok.code);
    expect(s.form.descendants.where((x) => x.type == 'TLayoutBox'), isEmpty);
    expect(s.code, isNot(contains('_fbLoad')), reason: s.code);
  });

  test('a largura viva de um SizedBox à volta de um texto não vai para o _updateTexts com as restrições', () {
    final s = _one("(context, c) => SizedBox(width: c.maxWidth / 3, child: const Text('Terço'))");
    expect(RegExp(r'(?<![\w.])c\s*\.\s*maxWidth').hasMatch(s.code), isFalse, reason: s.code);
  });

  test('só a largura: sem a altura no evento (nenhuma variável por usar)', () {
    final s = _one("(context, c) => SizedBox(width: c.maxWidth - 32, height: 40, child: const Text('Faixa'))");
    expect(s.hosted, 0);
    expect(s.code, contains('maxWidth - 32'));
    expect(s.code, isNot(contains('layoutMaxHeight')));
  });
}
