// O degrau 7 da cadeia (m7-importador-100-7, critérios 3 e 4): o código gerado deixava as chamadas do
// go_router da app (GoRouter.of(context), context.go/push/pop), e no DartRAD não há GoRouter: o
// FormBookstoreScaffold do navigation_and_routing rebentava ao abrir ("No GoRouter found in context"). O
// runtime tem o seu mapa de rotas e o Application.openRoute(caminho). Um caso reduzido por tradução; com
// dúvida, fica como hoje.
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _ecra(String corpo, {String antes = ''}) => importFlutterSource("""
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class RotasPage extends StatelessWidget {
  const RotasPage({super.key});

  @override
  Widget build(BuildContext context) {
    $antes
    return Scaffold(body: Column(children: [$corpo, const Text('Fim')]));
  }
}
""").screens.single;

void main() {
  test('GoRouter.of(context) num campo e goRouter.go(p): Application.openRoute(p), sem o campo', () {
    final s = _ecra(
      "ElevatedButton(onPressed: () => goRouter.go('/books/popular'), child: const Text('Livros'))",
      antes: 'final goRouter = GoRouter.of(context);',
    );
    expect(s.code, contains("Application.openRoute('/books/popular')"));
    expect(s.code, isNot(contains('GoRouter.of(')));
    expect(s.code, isNot(contains('goRouter')));
    expect(s.todos.where((t) => t.contains('troca a pilha')), hasLength(1), reason: 'a nota do go, com a causa');
  });

  test('GoRouter.of(context).go(p) e .push(p) direto: Application.openRoute(p)', () {
    final s = _ecra(
      "TextButton(onPressed: () => GoRouter.of(context).push('/a'), child: const Text('A')), "
      "TextButton(onPressed: () => GoRouter.of(context).go('/b'), child: const Text('B'))",
    );
    expect(s.code, contains("Application.openRoute('/a')"));
    expect(s.code, contains("Application.openRoute('/b')"));
    expect(s.code, isNot(contains('GoRouter')));
  });

  test('context.go(p) e context.push(p): Application.openRoute(p); só o go tem a nota da pilha', () {
    final s = _ecra(
      "TextButton(onPressed: () => context.push('/livro/1'), child: const Text('Abrir'))",
    );
    expect(s.code, contains("Application.openRoute('/livro/1')"));
    expect(s.todos.where((t) => t.contains('troca a pilha')), isEmpty, reason: 'o push empilha nos dois');
    final g = _ecra("TextButton(onPressed: () => context.go('/'), child: const Text('Início'))");
    expect(g.code, contains("Application.openRoute('/')"));
    expect(g.code, isNot(contains('context.go(')));
  });

  test('context.pop(): close()', () {
    final s = _ecra("TextButton(onPressed: () => context.pop(), child: const Text('Voltar'))");
    expect(s.code, contains('close()'));
    expect(s.code, isNot(contains('context.pop(')));
  });

  test('GoRouterState.of(context).pathParameters: routeParams', () {
    final s = _ecra(
      'Text(id)',
      antes: "final id = GoRouterState.of(context).pathParameters['id']!;",
    );
    expect(s.code, contains("routeParams['id']!"));
    expect(s.code, isNot(contains('GoRouterState')));
  });

  test('com dúvida fica como hoje: o extra, o pop com resultado, e o goRouter usado para outra coisa', () {
    final extra = _ecra("TextButton(onPressed: () => context.go('/x', extra: 3), child: const Text('X'))");
    expect(extra.code, contains("context.go('/x', extra: 3)"));
    final pop = _ecra("TextButton(onPressed: () => context.pop(true), child: const Text('Ok'))");
    expect(pop.code, contains('context.pop(true)'));
    final outro = _ecra(
      "TextButton(onPressed: () { goRouter.go('/y'); goRouter.refresh(); }, child: const Text('Y'))",
      antes: 'final goRouter = GoRouter.of(context);',
    );
    expect(outro.code, contains('GoRouter.of(context)'), reason: 'o refresh não tem tradução: fica tudo');
    expect(outro.code, contains("goRouter.go('/y')"));
  });

  group('pela revisão (a tradução sobre a unidade gerada)', () {
    String unidade(String corpo, {String fora = ''}) => '''
import 'package:go_router/go_router.dart';
import '../rad/dartrad.dart';

class TFormX extends TFormXBase {
$corpo
}
$fora
''';

    test('apagar a atribuição não leva a outra instrução da linha, nem o corpo de um if sem chavetas', () {
      final notas = <String>[];
      final a = goRouterToRadRoutes(unidade('''
  dynamic goRouter; // era uma variável do build()
  void _prepareBuild() {
    goRouter = GoRouter.of(context); y();
  }
  void btnClick(TComponent sender) {
    goRouter.go('/a');
  }'''), notas);
      expect(a, contains('y();'));
      expect(a, isNot(contains('goRouter')));
      final b = goRouterToRadRoutes(unidade('''
  dynamic goRouter;
  void _prepareBuild() {
    if (pronto)
      goRouter = GoRouter.of(context);
    foo();
  }
  void btnClick(TComponent sender) {
    goRouter.go('/a');
  }'''), notas);
      expect(b, contains('goRouter = GoRouter.of(context);'), reason: 'o if sem chavetas: fica como está');
      expect(b, contains("goRouter.go('/a')"));
    });

    test('um uso do goRouter antes da atribuição conta (e um que não é go/push deixa tudo)', () {
      final a = goRouterToRadRoutes(unidade('''
  dynamic goRouter;
  void _updateTexts() {
    rotulo.caption = goRouter.location;
  }
  void _prepareBuild() {
    goRouter = GoRouter.of(context);
  }
  void btnClick(TComponent sender) {
    goRouter.go('/a');
  }'''), <String>[]);
      expect(a, contains('goRouter = GoRouter.of(context);'));
      expect(a, contains('goRouter.location'));
      final b = goRouterToRadRoutes(unidade('''
  dynamic goRouter;
  void btnAntes(TComponent sender) {
    goRouter.push('/z');
  }
  void _prepareBuild() {
    goRouter = GoRouter.of(context);
  }'''), <String>[]);
      expect(b, contains("Application.openRoute('/z')"));
      expect(b, isNot(contains('goRouter')));
    });

    test('o pop e o routeParams só no formulário e fora de um builder com o seu context', () {
      final a = goRouterToRadRoutes(unidade('''
  void btnClick(TComponent sender) {
    showDialog(context: context, builder: (context) => TextButton(onPressed: () => context.pop(), child: Text('x')));
  }''', fora: '''
class _Cartao extends StatelessWidget {
  Widget build(BuildContext context) => TextButton(onPressed: () => context.pop(), child: Text(GoRouterState.of(context).pathParameters['id']!));
}'''), <String>[]);
      expect(a, isNot(contains('close()')));
      expect(a, isNot(contains('routeParams')));
      expect(a, contains('package:go_router/go_router.dart'), reason: 'ficou go_router por traduzir');
    });

    test('um push cujo resultado se usa, ou com tipo, fica como está', () {
      final notas = <String>[];
      final a = goRouterToRadRoutes(unidade('''
  void btnClick(TComponent sender) {
    context.push<String>('/q').then((v) => print(v));
  }
  Future<void> outro() async {
    final r = await context.push('/r');
    await context.push('/s');
  }'''), notas);
      expect(a, contains("context.push<String>('/q')"));
      expect(a, contains("await context.push('/r')"));
      expect(a, contains("Application.openRoute('/s')"), reason: 'um await solto: o resultado não se usa');
    });

    test('um caminho com outra tradução lá dentro: o de dentro traduz-se, o go fica; a nota só se o go sair', () {
      final notas = <String>[];
      final a = goRouterToRadRoutes(unidade('''
  void btnClick(TComponent sender) {
    context.go('/a/\${GoRouterState.of(context).pathParameters['id']}');
  }'''), notas);
      expect(a, contains("routeParams['id']"));
      expect(a, contains("context.go('/a/"));
      expect(notas, isEmpty);
    });

    test('o import fica com outro recetor (ctx.go) ou um tipo do go_router', () {
      final a = goRouterToRadRoutes(unidade('''
  void btnClick(TComponent sender) {
    context.go('/');
    ctx.go('/b');
  }'''), <String>[]);
      expect(a, contains('package:go_router/go_router.dart'));
      final b = goRouterToRadRoutes(unidade('''
  void btnClick(TComponent sender) {
    context.go('/');
  }
  Page<void> p() => const NoTransitionPage(child: Text('x'));'''), <String>[]);
      expect(b, contains('package:go_router/go_router.dart'));
    });
  });

  test('o import do go_router sai quando nada o usa, e fica quando algo ainda o usa', () {
    final s = _ecra("TextButton(onPressed: () => context.go('/'), child: const Text('Início'))");
    expect(s.code, isNot(contains('package:go_router/go_router.dart')));
    final fica = _ecra("TextButton(onPressed: () => context.pop(1), child: const Text('Ok'))");
    expect(fica.code, contains('package:go_router/go_router.dart'));
  });
}
