// Teste de COMPORTAMENTO da m4-importador-1-2-7 (lib/screens/estado_filho.dart): o pai muda o valor de
// um int que passa ao filho com estado. Corre no portão, na cópia da fixture, depois de importada (o
// pacote `padroes` e a pasta lib/forms ainda não existem aqui).
//
// Corre o ecrã ORIGINAL e o formulário importado com os mesmos gestos: escrever no campo do filho,
// rolar a lista dele, carregar em «Somar»; depois o texto do filho tem o valor novo, a nota ficou no
// campo e a lista continua rolada. Antes da correção, a moldura era refeita: a nota e a rolagem
// perdiam-se.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_estado_filho.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/estado_filho.dart';

/// Abre [home], escreve no campo, rola a lista, carrega em «Somar» e devolve (o texto novo vê-se, a
/// nota ficou, a lista continua rolada).
Future<(bool, bool, bool)> _gestos(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  await tester.enterText(find.byType(TextField).first, 'nota');
  await tester.pump();
  final lista = find.ancestor(of: find.text('Linha 1'), matching: find.byType(Scrollable)).first;
  await tester.drag(lista, const Offset(0, -100));
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tap(find.text('Somar').first);
  await tester.pump(const Duration(milliseconds: 50));
  final rolada = tester.state<ScrollableState>(
    find.ancestor(of: find.textContaining('Linha'), matching: find.byType(Scrollable)).first,
  );
  final out = (
    find.text('Número vai em 1').evaluate().isNotEmpty,
    find.text('nota').evaluate().isNotEmpty,
    rolada.position.pixels > 0,
  );
  await tester.pumpWidget(const SizedBox());
  return out;
}

void main() {
  testWidgets('a moldura com um int novo mostra o valor novo e guarda a nota e a rolagem', (tester) async {
    final original = await _gestos(tester, const EstadoFilhoScreen());
    expect(original, (true, true, true));
    final form = await _gestos(tester, Material(child: TFormEstadoFilho().widget()));
    expect(form.$1, isTrue, reason: 'o texto da moldura passa a 1');
    expect(form.$2, isTrue, reason: 'o campo da moldura não é recriado: a nota fica');
    expect(form.$3, isTrue, reason: 'a lista da moldura não é recriada: a rolagem fica');
  });
}
