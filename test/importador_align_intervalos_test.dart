import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

const corpoOficina = '''
SafeArea(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
  Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
    FilledButton(onPressed: () => registar('A'), child: const Text('A')),
    const SizedBox(height: 15.0),
    FilledButton(onPressed: () => registar('B'), child: const Text('B')),
  ]),
  const SizedBox(width: 30),
  FilledButton(onPressed: () => registar('C'), child: const Text('C')),
]))''';

String fonteOficina(String corpo, {bool sdk = false}) => '''
import 'package:${sdk ? 'flutter/material' : 'material_ui/material_ui'}.dart';

final toques = <String>[];
void registar(String letra) => toques.add(letra);

class Oficina extends StatelessWidget {
  const Oficina({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(body: $corpo),
  );
}
''';

ImportedScreen _pagina(String corpo) =>
    importFlutterSource(fonteOficina(corpo), sourceImport: '../original.dart').screens.single;

void main() {
  test('o Align gerado continua a soltar o corpo e os intervalos respeitam o eixo e a ordem', () {
    final s = _pagina(corpoOficina);
    final host = s.form.descendants.singleWhere((c) => c.type == 'TWidgetHost');
    expect(s.hostRoots.single.widget, 'SafeArea');
    expect(host.prop('Align'), 'alClient');
    expect(s.code, contains('Align(alignment: Alignment.topLeft, child: SafeArea('));
    expect(host.children.map((c) => c.type), ['TPanel', 'TPanel']);
    expect(host.children.map((c) => (c.prop('Width'), c.prop('Height'))), [(0, 15), (30, 0)]);
    expect(host.prop('Slots'), ['intervalo1', 'intervalo2']);
    expect(s.code, contains(".buildSlot(context, 'intervalo1') ?? const SizedBox.shrink()"));
    expect(s.code, contains(".buildSlot(context, 'intervalo2') ?? const SizedBox.shrink()"));
    expect(s.code, isNot(contains('SizedBox(height: 15.0)')));
    expect(s.code, isNot(contains('SizedBox(width: 30)')));
    expect('FilledButton('.allMatches(s.code), hasLength(3));
    final base = _pagina(corpoOficina.replaceAll('<Widget>', ''));
    expect(s.converted, base.converted + 2);
    expect(s.hostedWidgets, base.hostedWidgets - 2);
  });

  test('alcança linhas com deslocação e colunas centradas sem retirar os pais', () {
    for (final (corpo, raiz) in [
      ('Center(child: Column(children: <Widget>[Opaco(), SizedBox(height: 32)]))', 'Center'),
      ('Column(children: <Widget>[SizedBox(height: 8), Opaco()])', 'Column'),
      ('SafeArea(child: Column(children: <Widget>[Padding(padding: EdgeInsets.all(4), '
          'child: SingleChildScrollView(scrollDirection: Axis.horizontal, '
          'child: Row(children: <Widget>[Opaco(), SizedBox(width: 24)])))]))', 'SafeArea'),
    ]) {
      final s = _pagina(corpo);
      expect(s.hostRoots.single.widget, raiz);
      expect(s.code, contains('Alignment.topLeft, child: $raiz('));
      expect(s.code, contains('Opaco()'));
      expect(s.form.descendants.where((c) => c.type == 'TPanel'), hasLength(1));
    }
  });

  test('mantém caixas não elegíveis, listas restritas, alinhamento explícito e callbacks', () {
    const coluna = 'Column(children: <Widget>[SizedBox(height: 10)])';
    for (final corpo in [
      'Align(alignment: Alignment.bottomRight, child: $coluna)',
      'SafeArea(child: Align(alignment: Alignment.bottomRight, child: $coluna))',
      'const SafeArea(child: Center(child: $coluna))',
      'const $coluna',
      'Column(children: const <Widget>[SizedBox(height: 10)])',
      'Column(children: <SizedBox>[SizedBox(height: 10)])',
      'Column(children: [SizedBox(height: 10)])',
      'Builder(builder: (context) => $coluna)',
      'Row(children: <Widget>[SizedBox(height: 10)])',
      'Column(children: <Widget>[SizedBox(width: 10)])',
      'Column(children: <Widget>[SizedBox(height: 10, child: Opaco())])',
      "Column(children: <Widget>[SizedBox(height: 10, key: ValueKey('a'))])",
      'Column(children: <Widget>[SizedBox(height: 2.5), SizedBox(height: 0), SizedBox(height: medida)])',
    ]) {
      final s = _pagina(corpo);
      expect(s.code, contains(corpo), reason: corpo);
      expect(s.code, isNot(contains('.buildSlot(')), reason: corpo);
    }
  });

  test('o Align explícito protege a sua subárvore sem impedir um intervalo irmão', () {
    const alinhado = 'Align(alignment: Alignment.bottomRight, '
        'child: Column(children: <Widget>[SizedBox(height: 10)]))';
    final s = _pagina('SafeArea(child: Column(children: <Widget>[$alinhado, SizedBox(height: 18)]))');
    expect(s.code, contains(alinhado));
    expect('.buildSlot('.allMatches(s.code), hasLength(1));
    final painel = s.form.descendants.singleWhere((c) => c.type == 'TPanel');
    expect(painel.prop('Height'), 18);
  });
}
