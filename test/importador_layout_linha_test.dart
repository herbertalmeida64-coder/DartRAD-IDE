import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

// Exemplo próprio. A escolha, os gestos e as leituras do contexto pertencem
// ao builder. Só os intervalos fixos da linha podem sair daqui.
String fonteLinha(String meio, {String antes = '', String lista = ''}) => '''
import 'package:flutter/material.dart';

int toques = 0;

class Oficina extends StatelessWidget {
  const Oficina({super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints limites) {
      $antes
      return limites.maxWidth > 600
          ? InkWell(
              onTap: () { toques += 1; },
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(children: $lista[
                  const Text('A'),
                  $meio,
                  const Text('B'),
                ]),
              ),
            )
          : ListTile(title: const Text('C'), onTap: () { toques += 10; });
    },
  );
}
''';

// Os dois originais são válidos. O ramo de tipo mais restrito não admite
// o Widget devolvido por buildSlot, mesmo que seja uma caixa em execução.
const fonteTipos = '''
import 'package:flutter/material.dart';

class Tipos extends StatelessWidget {
  const Tipos({super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limites) {
      return limites.maxWidth > 600
          ? Row(children: <SizedBox>[SizedBox(width: 12)])
          : Row(children: <Widget>[SizedBox(width: 8)]);
    },
  );
}
''';

void main() {
  test('a lista de SizedBox mantém o tipo e o filho original', () {
    final s = importFlutterSource(fonteTipos).screens.single;
    expect(s.code, contains('<SizedBox>[SizedBox(width: 12)]'));
  });

  test('a lista explícita de Widget admite o intervalo convertido', () {
    final s = importFlutterSource(fonteTipos).screens.single;
    expect(s.code, contains(RegExp(r'<Widget>\[\w+\.buildSlot\(')));
    expect(s.form.descendants.where((c) => c.type == 'TPanel').map((c) => c.prop('Width')), contains(8));
  });

  const fixos = 'const SizedBox(width: 12), Text(Theme.of(context).brightness.name), SizedBox(width: 7.5), SizedBox(width: 8)';
  test('maxWidth estrito conserva as duas ações e só separa os dois intervalos fixos', () {
    final s = importFlutterSource(fonteLinha(fixos)).screens.single;
    final partes = s.form.descendants.where((c) => c.type == 'TPanel').toList();
    expect(partes.map((c) => c.prop('Width')), [12, 8]);
    expect(s.code, contains('SizedBox(width: 7.5)'));
    expect(partes.map((c) => c.prop('Height')), [0, 0]);
    final ramos = partes.map((c) => c.prop('Slot')).toSet();
    expect(ramos, hasLength(2));
    for (final ramo in ramos) {
      expect(s.code, contains(".buildSlot(context, '$ramo') ?? const SizedBox.shrink()"));
    }
    expect(s.hosted, 1);
    expect(s.code, contains('limites.maxWidth > 600'));
    expect(s.code, contains('Theme.of(context)'));
    expect(s.code, contains('toques += 1;'));
    expect(s.code, contains('toques += 10;'));
    final opaco = importFlutterSource(fonteLinha(fixos, antes: 'debugPrint("medir");')).screens.single;
    expect(s.hostedWidgets, opaco.hostedWidgets - 2);
    expect(s.converted, opaco.converted + 2);
  });

  test('mantém limites, chaves, listas constantes e efeitos dentro do builder', () {
    for (final fonte in [
      fonteLinha('SizedBox(width: limites.maxWidth / 10)'),
      fonteLinha("const SizedBox(key: ValueKey('k'), width: 12)"),
      fonteLinha('SizedBox(width: 12)', lista: 'const '),
      fonteLinha('SizedBox(width: 12)', antes: 'debugPrint("medir");'),
    ]) {
      final s = importFlutterSource(fonte).screens.single;
      expect(s.code, contains('LayoutBuilder('));
      expect(s.code, contains('SizedBox('));
      expect(s.code, isNot(contains('.buildSlot(')));
      expect(s.form.descendants.where((c) => c.type == 'TPanel'), isEmpty);
    }
  });
}
