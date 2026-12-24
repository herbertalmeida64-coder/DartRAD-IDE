// Testes de COMPORTAMENTO dos formulários importados de lib/screens/justify.dart (o
// `mainAxisAlignment` de uma Row ou de uma Column e o `alignment` de um Wrap → Justify do
// TFlowPanel). Correm no portão (tool/portao.dart), na cópia da fixture, depois de importada:
// aqui o pacote `padroes` e a pasta lib/forms ainda não existem, por isso não entram na análise
// nem na suíte do DartRAD.
//
// Cada teste abre o ecrã ORIGINAL e o formulário importado e compara as posições. Foram
// escritos antes da regra, e falhavam: tudo ficava encostado ao início.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_justify_card.dart';
import 'package:padroes/forms/form_justify_column.dart';
import 'package:padroes/forms/form_justify_counter.dart';
import 'package:padroes/forms/form_justify_end.dart';
import 'package:padroes/forms/form_justify_expanded.dart';
import 'package:padroes/forms/form_justify_padded.dart';
import 'package:padroes/forms/form_justify_rows.dart';
import 'package:padroes/forms/form_justify_wrap.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/justify.dart';

/// A altura do ecrã nos testes que medem alturas. É mais alto do que o formulário (800 no
/// desenho): num ecrã mais baixo do que o desenho um formulário desliza (AutoScroll) com a
/// altura do desenho, e as medidas deixavam de ser as do ecrã.
const _tall = 1000.0;

/// Abre [home] num ecrã de 800 de largura, mede o que [what] pede e desmonta.
Future<T> _measure<T>(WidgetTester tester, Widget home, T Function() what, {double height = 600}) async {
  tester.view.physicalSize = Size(800, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final out = what();
  await tester.pumpWidget(const SizedBox());
  return out;
}

Widget _form(TForm form) => Material(child: form.widget());

/// Onde começa o corpo da página: por baixo da barra de cima (a de um formulário não tem a
/// altura de uma AppBar do Flutter, por isso as alturas comparam-se a partir daqui).
double _bodyTop(WidgetTester tester) => tester.getRect(find.byType(AppBar)).bottom;

/// O que sobra por cima de [first] e por baixo de [last] no corpo da página (ecrã de [_tall]).
List<double> _gaps(WidgetTester tester, String first, String last) => [
  tester.getRect(find.text(first)).top - _bodyTop(tester),
  _tall - tester.getRect(find.text(last)).bottom,
];

void _same(List<double> form, List<double> original, {double within = 2}) {
  expect(form.length, original.length);
  for (var i = 0; i < original.length; i++) {
    expect(form[i], closeTo(original[i], within), reason: 'medida ${i + 1}: $form contra $original');
  }
}

void main() {
  testWidgets('1. linhas numa lista: ao centro, ao fim e repartido', (tester) async {
    List<double> xs() => [
      tester.getRect(find.text('Ao centro')).right,
      tester.getRect(find.byIcon(Icons.info_outline)).left,
      tester.getRect(find.text('Guardar')).right,
      tester.getRect(find.text('Cancelar')).left,
      tester.getRect(find.text('Total')).left,
      tester.getRect(find.text('12 euros')).right,
      tester.getRect(find.text('Ao início')).left,
      tester.getRect(find.text('e logo a seguir')).left,
      tester.getRect(find.text('Sem nada')).left,
      tester.getRect(find.text('e encostado')).left,
    ];
    final original = await _measure(tester, const JustifyRowsScreen(), xs);
    // No original: o grupo do centro tem o meio da página no meio, e o repartido vai de uma
    // margem à outra.
    expect((original[0] + original[1]) / 2, closeTo(400, 0.5));
    expect(original[4], closeTo(16, 0.5));
    expect(original[5], closeTo(784, 0.5));
    final form = await _measure(tester, _form(TFormJustifyRows()), xs);
    _same(form, original, within: 3);
  });

  testWidgets('2. a coluna que é o corpo da página põe os filhos a meio', (tester) async {
    List<double> gaps() => _gaps(tester, 'Nada por aqui', 'Volta mais tarde');
    final original = await _measure(tester, const JustifyColumnScreen(), gaps, height: _tall);
    expect(original[0], closeTo(original[1], 0.5));
    expect(original[0], greaterThan(200));
    final form = await _measure(tester, _form(TFormJustifyColumn()), gaps, height: _tall);
    expect(form[0], closeTo(form[1], 2), reason: 'a meio: $form');
    _same(form, original, within: 8);
  });

  testWidgets('3. dentro de um Padding, repartida: em cima, a meio e em baixo', (tester) async {
    List<double> where() => [
      ..._gaps(tester, 'Em cima', 'Em baixo'),
      tester.getRect(find.text('No meio')).center.dy - (_bodyTop(tester) + _tall) / 2,
    ];
    final original = await _measure(tester, const JustifyPaddedScreen(), where, height: _tall);
    expect(original[0], closeTo(24, 0.5));
    expect(original[1], closeTo(24, 0.5));
    expect(original[2], closeTo(0, 0.5));
    final form = await _measure(tester, _form(TFormJustifyPadded()), where, height: _tall);
    _same(form, original);
  });

  testWidgets('4. dentro de um SafeArea, encostada ao fim', (tester) async {
    List<double> where() => [
      _tall - tester.getRect(find.text('Feito à mão')).bottom,
      tester.getRect(find.text('Feito à mão')).top - tester.getRect(find.text('Versão 1.0')).bottom,
    ];
    final original = await _measure(tester, const JustifyEndScreen(), where, height: _tall);
    expect(original[0], closeTo(0, 0.5));
    final form = await _measure(tester, _form(TFormJustifyEnd()), where, height: _tall);
    _same(form, original);
  });

  testWidgets('5. Wraps numa lista: ao centro, ao fim e repartido', (tester) async {
    List<double> xs() => [
      tester.getRect(find.text('Centro um')).left,
      tester.getRect(find.text('Centro dois')).right,
      tester.getRect(find.text('Fim um')).left,
      tester.getRect(find.text('Fim dois')).right,
      tester.getRect(find.text('Repartido um')).left,
      tester.getRect(find.text('Repartido dois')).right,
      tester.getRect(find.text('Início um')).left,
      tester.getRect(find.text('Início dois')).left,
    ];
    final original = await _measure(tester, const JustifyWrapScreen(), xs);
    expect((original[0] + original[1]) / 2, closeTo(400, 0.5));
    expect(original[3], closeTo(784, 0.5));
    expect(original[4], closeTo(16, 0.5));
    expect(original[5], closeTo(784, 0.5));
    final form = await _measure(tester, _form(TFormJustifyWrap()), xs);
    _same(form, original);
  });

  testWidgets('6. o ecrã do contador: a meio da página, e conta', (tester) async {
    List<double> where() => [
      ..._gaps(tester, 'Carregaste no botão estas vezes:', 'Mais uma'),
      tester.getRect(find.text('Carregaste no botão estas vezes:')).center.dx,
      tester.getRect(find.text('0')).center.dx,
    ];
    final original = await _measure(tester, const JustifyCounterScreen(), where, height: _tall);
    expect(original[0], greaterThan(150));
    expect(original[2], closeTo(400, 0.5));
    final form = await _measure(tester, _form(TFormJustifyCounter()), where, height: _tall);
    // (o botão de texto do formulário não tem a altura exata do TextButton: folga maior)
    _same(form, original, within: 12);
    expect(form[0], greaterThan(150));

    Future<bool> counts(Widget home) async {
      await tester.pumpWidget(MaterialApp(home: home));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Mais uma'));
      await tester.pump(const Duration(milliseconds: 50));
      final ok = find.text('1').evaluate().isNotEmpty;
      await tester.pumpWidget(const SizedBox());
      return ok;
    }

    expect(await counts(const JustifyCounterScreen()), isTrue);
    expect(await counts(_form(TFormJustifyCounter())), isTrue);
  });

  testWidgets('7. a coluna num Expanded fica a meio do que sobra', (tester) async {
    List<double> where() => [
      tester.getRect(find.text('No meio do resto')).top - tester.getRect(find.text('Cabeçalho')).bottom,
      tester.getRect(find.text('Rodapé')).top - tester.getRect(find.text('No meio do resto')).bottom,
      _tall - tester.getRect(find.text('Rodapé')).bottom,
    ];
    final original = await _measure(tester, const JustifyExpandedScreen(), where, height: _tall);
    expect(original[0], closeTo(original[1], 0.5));
    expect(original[0], greaterThan(200));
    expect(original[2], closeTo(0, 0.5));
    final form = await _measure(tester, _form(TFormJustifyExpanded()), where, height: _tall);
    expect(form[0], closeTo(form[1], 2), reason: 'a meio: $form');
    _same(form, original, within: 8);
  });

  testWidgets('8. a coluna dentro de um cartão que ocupa a página fica a meio dele', (tester) async {
    List<double> gaps() => _gaps(tester, 'Vendas do mês', '120 euros');
    final original = await _measure(tester, const JustifyCardScreen(), gaps, height: _tall);
    expect(original[0], closeTo(original[1], 0.5));
    expect(original[0], greaterThan(300));
    final form = await _measure(tester, _form(TFormJustifyCard()), gaps, height: _tall);
    expect(form[0], closeTo(form[1], 2), reason: 'a meio: $form');
    _same(form, original, within: 8);
  });
}
