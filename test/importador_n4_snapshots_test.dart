// N4 da Segurança (bbd550b2): dois FutureBuilders convertidos com o mesmo nome de snapshot. As
// trocas (`snapshot.data` → `_fbData`…) são globais e aplicam-se pela ordem: as do primeiro ganhavam
// e o segundo lia o _fbData do primeiro em vez do _fbData2.
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

const _src = r'''
import 'package:flutter/material.dart';

class Painel extends StatelessWidget {
  const Painel({super.key});

  Future<List<String>> _lista() async => ['a'];
  Future<String> _nome() async => 'n';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [
        FutureBuilder<List<String>>(
          future: _lista(),
          builder: (context, snapshot) => Text('Itens: ${snapshot.data?.length}'),
        ),
        FutureBuilder<String>(
          future: _nome(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Text('Erro: ${snapshot.error}');
            return Text('Nome: ${snapshot.data}');
          },
        ),
      ]),
    );
  }
}
''';

void main() {
  test('cada FutureBuilder lê os seus dados, mesmo com o mesmo nome de snapshot', () {
    final s = importFlutterSource(_src).screens.single;
    expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
    expect(s.hosted, 0);
    expect(s.code, contains(r"'Itens: ${_fbData?.length}'"));
    expect(s.code, contains(r"'Nome: ${_fbData2}'"), reason: s.code);
    expect(s.code, contains(r"'Erro: ${_fbError2}'"));
    expect(s.code, contains('_fbError2 != null'));
    expect(s.code, isNot(contains(r"'Nome: ${_fbData}'")));
    expect(s.code, isNot(contains('snapshot')));
    expect(RegExp(r'snapsh\w*\d').hasMatch(s.code), isFalse);
  });

  test("o snapshot num texto `'\$snapshot'` também se troca (LOW-4)", () {
    final s = importFlutterSource(
      _src.replaceFirst(r"Text('Nome: ${snapshot.data}')", r"Text('Nome: ${snapshot.data} $snapshot')"),
    ).screens.single;
    expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
    expect(RegExp(r'snapsh\w*\d').hasMatch(s.code), isFalse, reason: s.code);
    expect(s.code, isNot(contains(r'$snapshot')));
    expect(s.code, contains(r"'Nome: ${_fbData2} $_fbSnapshot2'"));
  });

  test('um FutureBuilder dentro de outro com o mesmo snapshot: cada um lê os seus', () {
    final s = importFlutterSource(
      _src.replaceFirst(
        "builder: (context, snapshot) => Text('Itens: \${snapshot.data?.length}'),",
        "builder: (context, snapshot) => Column(children: [\n"
            "            Text('Itens: \${snapshot.data?.length}'),\n"
            '            FutureBuilder<String>(future: _nome(), '
            "builder: (context, snapshot) => Text('Dentro: \${snapshot.data}')),\n"
            '          ]),',
      ),
    ).screens.single;
    expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
    expect(s.code, contains(r"'Itens: ${_fbData?.length}'"), reason: s.code);
    // (o sufixo segue o número de loaders: só se exige que cada um leia um campo seu)
    final dentro = RegExp(r"'Dentro: \$\{(_fbData\d+)\}'").firstMatch(s.code)?[1];
    final nome = RegExp(r"'Nome: \$\{(_fbData\d+)\}'").firstMatch(s.code)?[1];
    expect(dentro, isNotNull);
    expect(nome, isNotNull);
    expect(dentro, isNot(nome));
    expect(s.code, contains('$dentro = await'));
    expect(s.code, contains('$nome = await'));
  });

  test('o corpo volta a declarar o nome: esse FutureBuilder fica no host e o outro lê os seus', () {
    final s = importFlutterSource(
      _src.replaceFirst(
        "return Text('Nome: \${snapshot.data}');",
        "final snapshot2 = 1;\n            for (final snapshot in [snapshot2]) {}\n"
            "            return Text('Nome: \${snapshot.data}');",
      ),
    ).screens.single;
    expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
    expect(s.code, contains(r"'Itens: ${_fbData?.length}'"), reason: s.code);
    expect(s.code, contains('FutureBuilder<String>('));
  });

  test('um FutureBuilder no host com o mesmo nome lê o snapshot dele, não o _fbData (HIGH 2)', () {
    final s = importFlutterSource(
      _src.replaceFirst(
        "FutureBuilder<String>(\n          future: _nome(),",
        // (sem future: fica no host)
        'FutureBuilder<String>(',
      ),
    ).screens.single;
    expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
    expect(s.code, contains(r"'Itens: ${_fbData?.length}'"));
    expect(s.code, contains(r"Text('Nome: ${snapshot.data}')"), reason: s.code);
  });

  test('um método auxiliar com um parâmetro do mesmo nome fica como estava (HIGH 2)', () {
    // (o auxiliar é chamado por um FutureBuilder que fica no host: sem future)
    final s = importFlutterSource(
      _src
          .replaceFirst(
            '  @override',
            "  Widget _mostra(AsyncSnapshot<String> snapshot) => Text('Aux: \${snapshot.data}');\n\n  @override",
          )
          .replaceFirst(
            "FutureBuilder<String>(\n          future: _nome(),\n          builder: (context, snapshot) {",
            'FutureBuilder<String>(builder: (context, snapshot) => _mostra(snapshot)),\n'
                "        FutureBuilder<String>(\n          future: _nome(),\n          builder: (context, snapshot) {",
          ),
    ).screens.single;
    expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
    expect(s.code, contains(r"'Itens: ${_fbData?.length}'"));
    expect(s.code, contains(r"Text('Aux: ${snapshot.data}')"), reason: s.code);
    expect(s.code, contains('_mostra(snapshot)'));
  });

  test('o código que vai para o host não leva o nome trocado', () {
    final s = importFlutterSource(
      _src.replaceFirst(
        "return Text('Nome: \${snapshot.data}');",
        "final snapshot2 = 1;\n            for (final snapshot in [snapshot2]) {}\n"
            "            return Text('Nome: \${snapshot.data}');",
      ),
    ).screens.single;
    expect(s.code, isNot(contains('snapsho2')));
    expect(s.code, isNot(contains('snapsh02')));
  });

  test('uma letra com o snapshot inteiro: o nome novo não é o do catch (e) do loader (MEDIUM 1)', () {
    const src = r'''
import 'package:flutter/material.dart';

class Painel extends StatelessWidget {
  const Painel({super.key});

  Future<String> _nome() async => 'n';
  Widget _mostra(AsyncSnapshot<String> a) => Text(a.hasData ? 'b c d' : '');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<String>(future: _nome(), builder: (context, s) => _mostra(s)),
    );
  }
}
''';
    final s = importFlutterSource(src).screens.single;
    expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
    expect(s.code, contains('_mostraCard(_fbSnapshot)'), reason: s.code);
    expect(s.code, contains('} catch (e) {'));
    expect(s.code, isNot(contains('catch (_fbSnapshot')));
  });

  test('dois FutureBuilders num item de lista: o código gerado não fica com o nome trocado (HIGH 1)', () {
    const src = r'''
import 'package:flutter/material.dart';

class Painel extends StatelessWidget {
  const Painel({super.key});

  Future<List<String>> _lista() async => ['a'];
  Future<String> _nome() async => 'n';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView.builder(
        itemCount: 3,
        itemBuilder: (context, i) => Column(children: [
          FutureBuilder<List<String>>(
            future: _lista(),
            initialData: const [],
            builder: (context, snapshot) => Text('Itens: ${snapshot.data?.length}'),
          ),
          FutureBuilder<String>(
            future: _nome(),
            builder: (context, snapshot) => Text('Nome $i: ${snapshot.data}'),
          ),
        ]),
      ),
    );
  }
}
''';
    final s = importFlutterSource(src).screens.single;
    expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
    expect(RegExp(r'snapsh\w*\d').hasMatch(s.code), isFalse, reason: s.code);
  });

  test('o snapshot de uma letra também', () {
    final s = importFlutterSource(_src.replaceAll('snapshot', 's')).screens.single;
    expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
    expect(s.code, contains(r"'Itens: ${_fbData?.length}'"));
    expect(s.code, contains(r"'Nome: ${_fbData2}'"), reason: s.code);
  });
}
