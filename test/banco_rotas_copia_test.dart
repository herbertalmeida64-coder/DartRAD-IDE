// O banco escreve na cópia o mapa de rotas da app (o rotas.json e a unidade lib/rad/rotas.g.dart), para
// os testes de comportamento navegarem pelo Application.openRoute (o degrau 7, m7-importador-100-7). A
// cópia é um projeto adotado: a gravação do projeto não gera a unidade, por isso é o banco que a escreve.
import 'dart:io';

import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/rotas_import.dart';
import 'package:dartrad_studio/core/route_map.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/banco_importacao.dart' show hostsOfUnit, writeRoutesForCopy;

void main() {
  late Directory dir;
  late RadProject proj;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('banco_rotas');
    proj = RadProject(dir: dir.path, name: 'app', forms: ['Form1', 'FormHome', 'FormLivro'], mainForm: 'FormHome');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('as rotas dos ecrãs importados vão para o rotas.json e o rotas.g.dart da cópia', () {
    final avisos = <String>[];
    final n = writeRoutesForCopy(
      proj,
      [
        [const FoundRoute('/', 'HomeScreen', 'inicio'), const FoundRoute('/livro/:id', 'LivroScreen', '')],
        [const FoundRoute('/outro', 'OutroScreen', '')],
      ],
      {'HomeScreen': 'FormHome', 'LivroScreen': 'FormLivro'},
      avisos,
    );
    expect(n, 2);
    final rotas = decodeRouteMap(File('${dir.path}/$routesFile').readAsStringSync());
    expect([for (final r in rotas) (r.path, r.form)], [('/', 'FormHome'), ('/livro/:id', 'FormLivro')]);
    final unit = File('${dir.path}/$routesUnitFile').readAsStringSync();
    expect(unit, contains('radRoutes'));
    expect(unit, contains("'/livro/:id'"));
    expect(avisos.single, contains('/outro'), reason: 'o ecrã não importado vai para os avisos');
  });

  test('sem rotas não escreve nada; um mapa que não passa a validação também não', () {
    expect(writeRoutesForCopy(proj, [[]], const {}, <String>[]), 0);
    expect(File('${dir.path}/$routesFile').existsSync(), isFalse);
    final avisos = <String>[];
    final n = writeRoutesForCopy(
      proj,
      [
        [const FoundRoute('/a', 'A', ''), const FoundRoute('/b', 'B', '')],
      ],
      {'A': 'FormHome', 'B': 'Form Mau'},
      avisos,
    );
    expect(n, 0);
    expect(File('${dir.path}/$routesFile').existsSync(), isFalse);
    expect(avisos, isNotEmpty);
  });

  test('o Application.openRoute num host não conta como nó (o curto do degrau 7: a cobertura descia)', () {
    final hosts = hostsOfUnit("""
void f() {
  hostA.builder = (context) => TextButton(onPressed: () => Application.openRoute('/x'), child: Text('A'));
}
""");
    expect(hosts.single['nos'], 2, reason: 'o TextButton e o Text');
    expect((hosts.single['contagem']! as Map).keys, isNot(contains('Application.openRoute')));
  });
}
