import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (origem, chamada) in [
    ('classe', "_Artigo(titulo: 'Exemplo')"),
    ('método', "artigo('Exemplo')"),
  ]) {
    test('o cartão de $origem recebe a largura do Expanded e conserva a natural fora dele', () {
      final ecra = importFlutterSource('''
import 'package:flutter/material.dart';
class _Artigo extends StatelessWidget {
  const _Artigo({required this.titulo});
  final String titulo;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start,
    children: [Text(titulo, maxLines: 2, overflow: TextOverflow.ellipsis)]);
}
class Pagina extends StatelessWidget {
  Widget artigo(String titulo) => Column(crossAxisAlignment: CrossAxisAlignment.start,
    children: [Text(titulo, maxLines: 2, overflow: TextOverflow.ellipsis)]);
  @override
  Widget build(BuildContext context) => Scaffold(body: Column(children: [
    Row(children: [SizedBox(width: 100), Expanded(child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20), child: $chamada))]),
    Row(children: [Flexible(fit: FlexFit.tight, child: $chamada)]),
    Row(children: [Flexible(child: $chamada)]),
    Wrap(children: [$chamada]),
    Row(children: [Expanded(child: Center(child: $chamada))]),
  ]));
}
''').screens.firstWhere((s) => s.className == 'Pagina');
      final chamadas = ecra.code.split('\n').where((l) => l.contains('_put(') && l.contains('() => [')).toList();
      expect(chamadas, hasLength(5));
      for (final linha in chamadas.take(2)) {
        expect(linha, contains('..align = TAlign.alClient'));
      }
      for (final linha in chamadas.skip(2)) {
        expect(linha, isNot(contains('..align = TAlign.alClient')));
      }
    });
  }
}
