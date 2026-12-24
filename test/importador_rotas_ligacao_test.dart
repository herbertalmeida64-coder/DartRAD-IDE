// A ligação do mapa de rotas à importação para um projeto (m7-importador-100-7, critério 1): os casos
// da revisão (reimportação, colisão de nomes, falha a escrever, inglês, o main ligado).
import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/route_map.dart';
import 'package:flutter_test/flutter_test.dart';

String _app(String screen, String path) => """
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class $screen extends StatelessWidget {
  const $screen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('$screen'));
}

final router = GoRouter(routes: [GoRoute(path: '$path', builder: (context, state) => const $screen())]);
""";

typedef _Proj = ({ProjectIO io, RadProject proj, List<FormSource> forms, String dir, Directory fora});

/// Um projeto (adotado ou do DartRAD) numa pasta temporária própria e a pasta "de fora" dos ficheiros a
/// importar.
Future<_Proj> _projeto({bool adopted = true}) async {
  final root = await Directory.systemTemp.createTemp('dartrad_rotaslig');
  addTearDown(() => root.delete(recursive: true));
  final dir = (Directory('${root.path}/projeto')..createSync()).path;
  File('$dir/pubspec.yaml').writeAsStringSync('name: app_l\n\ndependencies:\n  flutter:\n    sdk: flutter\n');
  final io = ProjectIO(FlutterTool('flutter'), '// runtime');
  final (proj, forms) = await io.adoptProject(dir);
  proj.adopted = adopted;
  return (io: io, proj: proj, forms: forms, dir: dir, fora: Directory('${root.path}/fora')..createSync());
}

String _ficheiro(_Proj t, String nome, String texto) =>
    (File('${t.fora.path}/$nome')..writeAsStringSync(texto)).path;

List<RadRoute> _mapa(_Proj t) => decodeRouteMap(File('${t.dir}/$routesFile').readAsStringSync());

void main() {
  test('reimportar o mesmo mapa diz que são as mesmas rotas; sem "substituir" a rota abre o formulário antigo',
      () async {
    final t = await _projeto();
    final f = _ficheiro(t, 'app.dart', _app('HomeScreen', '/'));
    await importScreensIntoProject(t.io, t.proj, t.forms, [f]);
    final antes = _mapa(t).single.form;
    final again = await importScreensIntoProject(t.io, t.proj, t.forms, [f]);
    expect(again, contains('as mesmas 1 rota(s)'));
    expect(again, contains('abrem o formulário `$antes` que já existia'));
    expect(_mapa(t).single.form, antes);
    final subst = await importScreensIntoProject(t.io, t.proj, t.forms, [f], replaceExisting: true);
    expect(subst, contains('as mesmas 1 rota(s)'), reason: 'o atualizado fica com o nome que tinha');
  });

  test('a mesma classe de ecrã em dois ficheiros é um só formulário: as rotas abrem-no, com a nota', () async {
    final t = await _projeto();
    final a = _ficheiro(t, 'a.dart', _app('HomeScreen', '/a'));
    final b = _ficheiro(t, 'b.dart', _app('HomeScreen', '/b'));
    final report = await importScreensIntoProject(t.io, t.proj, t.forms, [a, b]);
    final rotas = _mapa(t);
    expect([for (final r in rotas) r.path], ['/a', '/b']);
    expect(rotas.map((r) => r.form).toSet(), hasLength(1), reason: 'a origem é a classe: o 2.º é reimportação');
    expect(report, contains('abrem o formulário `${rotas.first.form}` que já existia'));
  });

  test('uma falha a escrever o mapa não perde a importação: vai para o relatório', () async {
    final t = await _projeto();
    File('${t.dir}/$routesFile').writeAsStringSync('{"format":"dartrad-routes/1","routes":[]}\n');
    File('${t.dir}/reimportacao').writeAsStringSync('um ficheiro no lugar da pasta');
    final f = _ficheiro(t, 'app.dart', _app('PerfilScreen', '/perfil'));
    final report = await importScreensIntoProject(t.io, t.proj, t.forms, [f]);
    expect(report, contains('O mapa de rotas NÃO foi gravado'));
    final reaberto = await t.io.openProject(t.proj.file);
    expect(reaberto.$1.forms, hasLength(2), reason: 'o formulário importado foi gravado na mesma');
  });

  test('o mapa do projeto que não passa a validação ao gravar fica no relatório', () async {
    final t = await _projeto(adopted: false);
    File('${t.dir}/$routesFile').writeAsStringSync(
        '{"format":"dartrad-routes/1","routes":[{"path":"/x","form":"FormQueNaoExiste"}]}\n');
    final f = _ficheiro(t, 'app.dart', _app('PerfilScreen', '/perfil'));
    final report = await importScreensIntoProject(t.io, t.proj, t.forms, [f]);
    expect(report, contains('- Aviso: Mapa de rotas ($routesFile)'));
  });

  test('num projeto do DartRAD o main importa a unidade das rotas e liga-a', () async {
    final t = await _projeto(adopted: false);
    final f = _ficheiro(t, 'app.dart', _app('PerfilScreen', '/perfil/:id'));
    await importScreensIntoProject(t.io, t.proj, t.forms, [f]);
    final main = File('${t.dir}/lib/main.dart').readAsStringSync();
    expect(main, contains("import 'rad/rotas.g.dart';"));
    expect(main, contains('Application.routes = radRoutes;'));
  });

  test('com o IDE em inglês a secção do mapa de rotas sai em inglês', () async {
    final t = await _projeto();
    final f = _ficheiro(
      t,
      'app.dart',
      _app('HomeScreen', '/').replaceFirst(
        "GoRoute(path: '/',",
        "GoRoute(path: '/fora', builder: (context, state) => const OutroScreen()), GoRoute(path: '/',",
      ),
    );
    final report = await importScreensIntoProject(t.io, t.proj, t.forms, [f], lang: 'en');
    expect(report, contains('## Route map (go_router)'));
    expect(report, contains('go_router route(s) (Project ▸ Route map…)'));
    expect(report, contains('which was not imported'));
    expect(report, contains('Adopted mode: `lib/main.dart` is not touched, so the route map'));
    expect(report, isNot(contains('mapa de rotas')));
  });
}
