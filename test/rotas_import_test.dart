// O mapa de rotas a partir do go_router da app (m7-importador-100-7, a parte do importador): as
// GoRoute (com as filhas a juntar o caminho e o ShellRoute achatado) dão caminho → classe do ecrã, e
// a classe dá o formulário importado. O router em si não se converte.
import 'package:dartrad_studio/core/rotas_import.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const router = r"""
import 'package:go_router/go_router.dart';

final router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', name: 'inicio', builder: (context, state) => const HomeScreen(), routes: [
      GoRoute(path: 'livros/:id', name: 'livro', builder: (context, state) {
        final id = state.pathParameters['id']!;
        return BookScreen(id: id);
      }),
    ]),
    ShellRoute(
      builder: (context, state, child) => Moldura(child: child),
      routes: [
        GoRoute(path: '/definicoes', pageBuilder: (context, state) => const NoTransitionPage(child: SettingsPage())),
        GoRoute(path: '/sobre', builder: (context, state) => const Desconhecido()),
      ],
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => shell,
      branches: [
        StatefulShellBranch(routes: [GoRoute(path: '/autores', builder: (c, s) => const AuthorsScreen())]),
      ],
    ),
  ],
);
""";

  test('as GoRoute dão caminho, classe e nome; as filhas juntam o caminho; os ShellRoute achatam-se', () {
    final found = routesInSource(router);
    expect([for (final r in found) (r.path, r.widget, r.name)], [
      ('/', 'HomeScreen', 'inicio'),
      ('/livros/:id', 'BookScreen', 'livro'),
      ('/definicoes', 'SettingsPage', ''),
      ('/sobre', 'Desconhecido', ''),
      ('/autores', 'AuthorsScreen', ''),
    ]);
  });

  test('o mapa leva só as rotas cujo ecrã foi importado, com o nome do formulário; as outras ficam no aviso', () {
    final warnings = <String>[];
    final map = routeMapFor(
      [routesInSource(router)],
      {'HomeScreen': 'FormHome', 'BookScreen': 'FormBook', 'SettingsPage': 'FormSettings', 'AuthorsScreen': 'FormAuthors'},
      warnings,
    );
    expect([for (final r in map) (r.path, r.form, r.name)], [
      ('/', 'FormHome', 'inicio'),
      ('/livros/:id', 'FormBook', 'livro'),
      ('/definicoes', 'FormSettings', ''),
      ('/autores', 'FormAuthors', ''),
    ]);
    expect(warnings.single, contains('/sobre'));
  });

  test('o que fica de fora por não estar escrito no sítio vai para o aviso (a revisão)', () {
    final warnings = <String>[];
    final found = routesInSource(r"""
final r = GoRouter(routes: [
  GoRoute(path: AppRoutes.home, builder: (c, s) => const Home(), routes: [GoRoute(path: 'x', builder: (c, s) => const X())]),
  GoRoute(path: '/fazer', builder: fazer),
  GoRoute(path: '/velho', redirect: (c, s) => '/'),
  GoRoute(path: '/users/', builder: (c, s) => const Users(), routes: [GoRoute(path: 'y', builder: (c, s) => const Y())]),
  ...extras,
  if (debug) GoRoute(path: '/debug', builder: (c, s) => const D()),
]);
final r2 = GoRouter(routes: rotas);
""", warnings: warnings);
    expect([for (final r in found) r.path], ['/users/', '/users/y'], reason: 'sem a barra a dobrar');
    expect(warnings.where((w) => w.contains('AppRoutes.home')), hasLength(1), reason: 'e as filhas com ela');
    expect(warnings.where((w) => w.contains('/fazer')), hasLength(1));
    expect(warnings.where((w) => w.contains('/velho')), hasLength(1));
    expect(warnings.where((w) => w.contains('...extras')), hasLength(1));
    expect(warnings.where((w) => w.contains('if (debug)')), hasLength(1));
    expect(warnings.where((w) => w.contains('rotas')), isNotEmpty);
  });

  test('sem go_router, ou com um builder que não é um ecrã escrito no sítio, não há rotas', () {
    expect(routesInSource('void main() {}'), isEmpty);
    expect(routesInSource("final r = GoRouter(routes: [GoRoute(path: '/x', builder: fazer)]);"), isEmpty);
    expect(routesInSource("final r = GoRouter(routes: rotas);"), isEmpty);
  });
}
