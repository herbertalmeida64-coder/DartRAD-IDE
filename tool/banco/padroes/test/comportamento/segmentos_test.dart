// Testes de COMPORTAMENTO dos formulários importados de lib/screens/segmentos.dart (o
// SegmentedButton do Material 3 → TSegmentedButton). Correm no portão (tool/portao.dart), na
// cópia da fixture, depois de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não
// existem, por isso não entram na análise nem na suíte do DartRAD.
//
// Cada teste faz os mesmos toques no ecrã ORIGINAL e no formulário importado e compara o que
// cada um mostra escolhido. Foram escritos antes da regra, e falhavam.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_area.dart';
import 'package:padroes/forms/form_day_week.dart';
import 'package:padroes/forms/form_optional.dart';
import 'package:padroes/forms/form_period.dart';
import 'package:padroes/forms/form_sizes.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/segmentos.dart';

Widget _form(TForm form) => Material(child: form.widget());

/// Os textos do ecrã que dizem o que está escolhido (os que casam com [status]), por ordem.
String _status(WidgetTester tester, RegExp status) =>
    tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '').where(status.hasMatch).join(' | ');

/// Abre [home], toca em cada texto de [taps] e devolve o estado no princípio e depois de cada
/// toque. Com [also] junta a cada estado o que ele ler do ecrã (o que o botão mostra escolhido).
/// O toque `#switch` é no interruptor do ecrã. (No interruptor e não no texto dele: no
/// SwitchListTile do original o texto também muda o interruptor, no TSwitch só o interruptor.)
Future<List<String>> _play(
  WidgetTester tester,
  Widget home,
  List<String> taps,
  RegExp status, {
  String Function()? also,
}) async {
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  String now() => [_status(tester, status), ?also?.call()].join(' / ');
  final seen = [now()];
  for (final t in taps) {
    await tester.tap(t == '#switch' ? find.byType(Switch) : find.text(t));
    await tester.pump(const Duration(milliseconds: 300));
    seen.add(now());
  }
  await tester.pumpWidget(const SizedBox());
  return seen;
}

/// O SegmentedButton do Flutter que o TSegmentedButton desenha (com FlutterMetrics, que o
/// importador liga desde a ronda de uma app real de 05/12): os textos, os ícones e o escolhido.
SegmentedButton<Object?> _segmented(WidgetTester tester) =>
    tester.widget(find.byWidgetPredicate((w) => w is SegmentedButton)) as SegmentedButton<Object?>;

String _label(ButtonSegment<Object?> s) => (s.label as Text?)?.data ?? '';

/// O que o TSegmentedButton do formulário mostra escolhido: os textos, por ordem.
String _formSelected(WidgetTester tester) {
  final bar = _segmented(tester);
  return [
    for (final seg in bar.segments)
      if (bar.selected.contains(seg.value)) _label(seg),
  ].join('+');
}

void main() {
  testWidgets('1. opções fixas e um enum: escolher muda o estado e corre o resto do handler', (tester) async {
    final status = RegExp(r'^(Período|Datas pedidas):');
    const taps = ['Trimestre', 'Ano', 'Datas', 'Mês', 'Datas'];
    final original = await _play(tester, const PeriodScreen(), taps, status);
    expect(original, [
      'Período: quarter | Datas pedidas: 0',
      'Período: quarter | Datas pedidas: 0', // (já era a escolhida: o original não avisa)
      'Período: year | Datas pedidas: 0',
      'Período: custom | Datas pedidas: 1',
      'Período: month | Datas pedidas: 1',
      'Período: custom | Datas pedidas: 2',
    ]);
    // O formulário tem um TSegmentedButton (não o código copiado) que mostra sempre a escolhida.
    final form = await _play(tester, _form(TFormPeriod()), taps, status, also: () => _formSelected(tester));
    expect(form, [
      '${original[0]} / Trimestre',
      '${original[1]} / Trimestre',
      '${original[2]} / Ano',
      '${original[3]} / Datas',
      '${original[4]} / Mês',
      '${original[5]} / Datas',
    ]);
  });

  testWidgets('1. o ícone do segmento e o showSelectedIcon passam para o TSegmentedButton', (tester) async {
    await tester.pumpWidget(MaterialApp(home: _form(TFormPeriod())));
    await tester.pump(const Duration(milliseconds: 50));
    final bar = _segmented(tester);
    expect(bar.segments.map(_label), ['Mês', 'Trimestre', 'Ano', 'Datas']);
    expect(bar.segments.map((s) => (s.icon as Icon?)?.icon), [null, null, null, Icons.date_range]);
    expect(bar.showSelectedIcon, isFalse);
    expect(bar.multiSelectionEnabled, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('2. um bool em dois segmentos, desligado enquanto o ecrã está trancado', (tester) async {
    final status = RegExp(r'^A ver ');
    const taps = ['Semana', '#switch', 'Dia', '#switch', 'Dia'];
    final original = await _play(tester, const DayWeekScreen(), taps, status);
    expect(original, [
      'A ver o dia',
      'A ver a semana',
      'A ver a semana',
      'A ver a semana', // (trancado: o toque não faz nada)
      'A ver a semana',
      'A ver o dia',
    ]);
    final form = await _play(tester, _form(TFormDayWeek()), taps, status, also: () => _formSelected(tester));
    expect(form, [
      '${original[0]} / Dia',
      '${original[1]} / Semana',
      '${original[2]} / Semana',
      '${original[3]} / Semana',
      '${original[4]} / Semana',
      '${original[5]} / Dia',
    ]);
  });

  testWidgets('3. as opções vêm de uma lista: o texto e o valor de cada elemento', (tester) async {
    final status = RegExp(r'^Área:');
    const taps = ['Loja', 'Sala', 'Estúdio'];
    final original = await _play(tester, const AreaScreen(), taps, status);
    expect(original, ['Área: a2', 'Área: a3', 'Área: a1', 'Área: a2']);
    final form = await _play(tester, _form(TFormArea()), taps, status, also: () => _formSelected(tester));
    expect(form, ['Área: a2 / Estúdio', 'Área: a3 / Loja', 'Área: a1 / Sala', 'Área: a2 / Estúdio']);
  });

  testWidgets('4. várias escolhas: o estado é um Set e pode ficar vazio', (tester) async {
    final status = RegExp(r'^Escolhidos:');
    const taps = ['L', 'M', 'L', 'S'];
    final original = await _play(tester, const SizesScreen(), taps, status);
    expect(original, ['Escolhidos: M', 'Escolhidos: L M', 'Escolhidos: L', 'Escolhidos: ', 'Escolhidos: S']);
    final form = await _play(tester, _form(TFormSizes()), taps, status, also: () => _formSelected(tester));
    expect(form, [
      'Escolhidos: M / M',
      'Escolhidos: L M / M+L',
      'Escolhidos: L / L',
      'Escolhidos:  / ',
      'Escolhidos: S / S',
    ]);
  });

  testWidgets('5. uma escolha que pode ficar vazia continua em código copiado e faz o mesmo', (tester) async {
    final status = RegExp(r'^Com:');
    const taps = ['Rui', 'Ana', 'Ana'];
    final original = await _play(tester, const OptionalScreen(), taps, status);
    expect(original, ['Com: ninguém', 'Com: rui', 'Com: ana', 'Com: ninguém']);
    final form = await _play(tester, _form(TFormOptional()), taps, status);
    expect(form, original);
  });
}
