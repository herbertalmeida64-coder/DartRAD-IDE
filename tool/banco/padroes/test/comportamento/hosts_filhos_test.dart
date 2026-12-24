// Testes de COMPORTAMENTO dos formulários importados de lib/screens/hosts_filhos.dart (dois
// defeitos do código copiado para um TWidgetHost). Correm no portão (tool/portao.dart), na cópia
// da fixture, depois de importada: aqui o pacote `padroes` e a pasta lib/forms ainda não
// existem, por isso não entram na análise nem na suíte do DartRAD.
//
// Cada teste abre o ecrã ORIGINAL e o formulário importado e compara. Foram escritos antes das
// correções, e falhavam (o terceiro nem compilava).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_list_hours.dart';
import 'package:padroes/forms/form_self_tabs.dart';
import 'package:padroes/forms/form_stretch_hours.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/hosts_filhos.dart';

/// Abre [home] num ecrã de 800×600, mede o que [what] pede e desmonta.
Future<T> _measure<T>(WidgetTester tester, Widget home, T Function() what) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final out = what();
  await tester.pumpWidget(const SizedBox());
  return out;
}

Widget _form(TForm form) => Material(child: form.widget());

void main() {
  testWidgets('1. numa coluna que estica, as horas geradas ficam encostadas à esquerda', (tester) async {
    // Onde começa o texto de cada hora e o do título (o canto do widget; num filho esticado o
    // texto escreve-se a partir daí).
    List<double> lefts() => [
      for (final t in ['Manhã', '8:00', '9:00', '10:00']) tester.getTopLeft(find.text(t)).dx,
    ];
    final original = await _measure(tester, const StretchHoursScreen(), lefts);
    expect(original, everyElement(closeTo(16, 0.5)));
    final form = await _measure(tester, _form(TFormStretchHours()), lefts);
    for (var i = 0; i < 4; i++) {
      expect(form[i], closeTo(original[i], 2), reason: 'esquerda do texto ${i + 1}');
    }
  });

  testWidgets('2. numa lista que rola também', (tester) async {
    List<double> lefts() => [
      for (final t in ['Noite', '20:00', '21:00', '22:00']) tester.getTopLeft(find.text(t)).dx,
    ];
    final original = await _measure(tester, const ListHoursScreen(), lefts);
    expect(original, everyElement(closeTo(16, 0.5)));
    final form = await _measure(tester, _form(TFormListHours()), lefts);
    for (var i = 0; i < 4; i++) {
      expect(form[i], closeTo(original[i], 2), reason: 'esquerda do texto ${i + 1}');
    }
  });

  testWidgets('3. o ecrã que chama o próprio build abre e mostra o mesmo', (tester) async {
    List<String> seen() => [
      for (final t in ['Separadores', 'Um', 'Dois', 'Corpo'])
        if (find.text(t).evaluate().isNotEmpty) t,
    ];
    final original = await _measure(tester, const SelfTabsScreen(), seen);
    expect(original, ['Separadores', 'Um', 'Dois', 'Corpo']);
    final form = await _measure(tester, _form(TFormSelfTabs()), seen);
    expect(tester.takeException(), isNull);
    expect(form, original);
  });

  testWidgets('4. o ecrã que se embrulha a si mesmo: um só título, e as abas à altura do original', (tester) async {
    // (escrito antes da correção, e falhava: o ramo do `if` ia para um host que desenhava o ecrã
    // inteiro por baixo da barra do formulário, com o título duas vezes e as abas 56 abaixo)
    (int, double) titleAndTabs() => (find.text('Separadores').evaluate().length, tester.getCenter(find.text('Um')).dy);
    final original = await _measure(tester, const SelfTabsScreen(), titleAndTabs);
    final form = await _measure(tester, _form(TFormSelfTabs()), titleAndTabs);
    expect(original.$1, 1);
    expect(form.$1, 1, reason: 'o título "Separadores" aparece uma vez');
    expect(form.$2, closeTo(original.$2, 2), reason: 'o meio da aba "Um": ${form.$2} contra ${original.$2}');
  });
}
