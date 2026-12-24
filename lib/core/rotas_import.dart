// O mapa de rotas a partir do go_router da app (m7-importador-100-7, a parte do importador). O
// router não se converte (o MaterialApp.router fica num host, de propósito): lê-se a árvore das
// GoRoute para um mapa caminho → formulário, o rotas.json do Produto (route_map.dart). As filhas
// juntam o caminho ao da mãe, os ShellRoute e os StatefulShellRoute achatam-se (a moldura fica no
// código), e uma rota cujo ecrã não foi importado fica de fora, com o aviso. Só lê, por texto (o
// AST sem tipos): com dúvida, a rota não entra, e o que fica de fora vai para os avisos.
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

import 'route_map.dart';

/// Uma rota lida do go_router: o caminho inteiro, a classe do ecrã que o builder cria e o nome.
class FoundRoute {
  const FoundRoute(this.path, this.widget, this.name);
  final String path;
  final String widget;
  final String name;
}

/// (nome, construtor com nome, argumentos) de uma criação escrita `X(…)`, `const X(…)` ou
/// `X.nome(…)`; null se [e] não for uma.
(String, String?, ArgumentList)? _creation(Expression? e) => switch (e) {
  InstanceCreationExpression(:final constructorName, :final argumentList) => (
    constructorName.type.name.lexeme,
    constructorName.name?.name,
    argumentList,
  ),
  MethodInvocation(target: null, :final methodName, :final argumentList) => (methodName.name, null, argumentList),
  MethodInvocation(target: SimpleIdentifier(:final name), :final methodName, :final argumentList)
      when RegExp(r'^[A-Z]').hasMatch(name) =>
    (name, methodName.name, argumentList),
  _ => null,
};

Expression? _arg(ArgumentList a, String name) => a.arguments
    .whereType<NamedArgument>()
    .where((x) => x.name.lexeme == name)
    .map((x) => x.argumentExpression)
    .firstOrNull;

String? _string(Expression? e) => e is SimpleStringLiteral ? e.value : null;

/// A primeira linha do texto de [n], para os avisos.
String _line(AstNode n) => n.toSource().split('\n').first;

/// O caminho de uma filha [path] debaixo da mãe [parent] (o go_router junta-os com uma barra; a
/// barra do fim da mãe não se repete: '/users/' + 'x' é '/users/x').
String _join(String parent, String path) {
  if (path.startsWith('/')) return path;
  final base = parent.replaceAll(RegExp(r'/+$'), '');
  return '$base/$path';
}

/// A classe do ecrã que um builder (`(context, state) => const X()`, ou um bloco que acaba em
/// `return X(…);`) ou um pageBuilder (`… => NoTransitionPage(child: X())`) cria; null se não for
/// uma criação escrita no sítio.
String? _screenOf(Expression? builder, {required bool page}) {
  if (builder is! FunctionExpression) return null;
  final body = builder.body;
  Expression? made;
  if (body is ExpressionFunctionBody) {
    made = body.expression;
  } else if (body is BlockFunctionBody) {
    final last = body.block.statements.lastOrNull;
    if (last is ReturnStatement) made = last.expression;
  }
  var c = _creation(made);
  if (page && c != null) c = _creation(_arg(c.$3, 'child'));
  return c == null || c.$2 != null ? null : c.$1;
}

/// As rotas da árvore [routes] (o `routes: [...]` de um GoRouter, de uma GoRoute ou de um
/// ShellRoute), debaixo do caminho [parent], para [out]; o que fica de fora, para [warnings].
void _walk(Expression? routes, String parent, List<FoundRoute> out, List<String> warnings) {
  if (routes == null) return;
  if (routes is! ListLiteral) {
    warnings.add('As rotas `${_line(routes)}` não estão escritas no sítio: ficaram fora do mapa de rotas.');
    return;
  }
  for (final el in routes.elements) {
    final c = el is Expression ? _creation(el) : null;
    if (c == null) {
      warnings.add('`${_line(el)}` não é uma rota escrita no sítio: ficou fora do mapa de rotas.');
      continue;
    }
    switch (c.$1) {
      case 'GoRoute':
        final pe = _arg(c.$3, 'path');
        final path = _string(pe);
        if (path == null) {
          warnings.add(
            'A rota com o caminho `${pe == null ? '?' : _line(pe)}` não tem o caminho escrito no sítio: ficou fora do '
            'mapa de rotas, com as filhas.',
          );
          continue;
        }
        final full = _join(parent, path);
        final pageBuilder = _arg(c.$3, 'pageBuilder');
        final widget = pageBuilder != null
            ? _screenOf(pageBuilder, page: true)
            : _screenOf(_arg(c.$3, 'builder'), page: false);
        if (widget != null) {
          out.add(FoundRoute(full, widget, _string(_arg(c.$3, 'name')) ?? ''));
        } else {
          warnings.add(
            'A rota `$full` não cria um ecrã escrito no sítio (um builder noutro sítio, ou só um redirect): ficou '
            'fora do mapa de rotas.',
          );
        }
        _walk(_arg(c.$3, 'routes'), full, out, warnings);
      case 'ShellRoute':
        _walk(_arg(c.$3, 'routes'), parent, out, warnings);
      case 'StatefulShellRoute':
        final branches = _arg(c.$3, 'branches');
        if (branches is! ListLiteral) {
          warnings.add('Os ramos de um StatefulShellRoute não estão escritos no sítio: ficaram fora do mapa de rotas.');
          continue;
        }
        for (final b in branches.elements) {
          final bc = b is Expression ? _creation(b) : null;
          if (bc != null && bc.$1 == 'StatefulShellBranch') _walk(_arg(bc.$3, 'routes'), parent, out, warnings);
        }
    }
  }
}

class _RouterFinder extends RecursiveAstVisitor<void> {
  _RouterFinder(this.warnings);
  final out = <FoundRoute>[];
  final List<String> warnings;

  void _check(Expression e) {
    final c = _creation(e);
    if (c != null && c.$1 == 'GoRouter' && c.$2 == null) _walk(_arg(c.$3, 'routes'), '', out, warnings);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _check(node);
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    _check(node);
    super.visitMethodInvocation(node);
  }
}

/// As rotas de todos os GoRouter escritos em [source], pela ordem do original. O que fica de fora
/// por não estar escrito no sítio (as rotas numa variável, um spread, um if, um caminho numa
/// constante, um builder noutro sítio, só um redirect) vai para [warnings].
List<FoundRoute> routesInSource(String source, {List<String>? warnings}) {
  final unit = parseString(content: source, throwIfDiagnostics: false).unit;
  final finder = _RouterFinder(warnings ?? []);
  unit.accept(finder);
  return finder.out;
}

/// O mapa de rotas do projeto: as rotas de cada ficheiro em [found] cujo ecrã foi importado, com o
/// formulário dele ([forms]: classe do ecrã → nome do formulário). As outras vão para [warnings].
/// Um caminho repetido fica com a primeira rota (a que o go_router casa primeiro).
List<RadRoute> routeMapFor(List<List<FoundRoute>> found, Map<String, String> forms, List<String> warnings) {
  final out = <RadRoute>[];
  final seen = <String>{};
  for (final r in found.expand((x) => x)) {
    final form = forms[r.widget];
    if (form == null) {
      warnings.add('A rota `${r.path}` abre `${r.widget}`, que não foi importado: ficou fora do mapa de rotas.');
      continue;
    }
    if (!seen.add(r.path)) {
      warnings.add('A rota `${r.path}` repete-se: ficou a primeira (a que o go_router casa primeiro).');
      continue;
    }
    out.add(RadRoute(path: r.path, form: form, name: r.name));
  }
  return out;
}
