// A «cobertura com interior» (DECISÃO do Líder, 10/12/2026; reports/cobertura-interior-hosts.md).
//
// Um TWidgetHost que chama um widget da própria app (`_Cartao(…)`, `HomeButton()`) esconde o
// interior desse widget: o banco conta os nós do código do host e não entra no build() do widget.
// Aqui, sobre a cópia do projeto já gerada, conta-se esse interior com as mesmas regras do contador
// do banco, para dar ao lado da cobertura do banco a «cobertura com interior». Só lê ficheiros: não
// muda a cobertura do banco nem a regra do portão.
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:path/path.dart' as p;

/// Os métodos com alvo em maiúscula que não são widgets (`Theme.of`, `Color.lerp`…): o contador
/// do banco não os conta.
const hostCounterSkipMethods = {'of', 'maybeOf', 'lerp', 'fromARGB', 'fromRGBO'};

/// Os alvos que não são widgets (`EdgeInsets.all`, `Colors.red`…; o `Application` é a API do runtime
/// do DartRAD, da tradução do go_router): o contador do banco não os conta.
const hostCounterSkipTargets = {
  'Theme',
  'MediaQuery',
  'Navigator',
  'Colors',
  'Icons',
  'EdgeInsets',
  'BorderRadius',
  'Radius',
  'Application',
};

final _upper = RegExp(r'^[A-Z]');

/// A cobertura com o interior escondido contado; null sem nós ou sem a medida.
double? coberturaComInterior(int convertidos, int nosEmHosts, int? nosPorContar) {
  if (nosPorContar == null) return null;
  final all = convertidos + nosEmHosts + nosPorContar;
  return all == 0 ? null : convertidos / all;
}

/// Os hosts de [lib] (a cópia gerada de um projeto) que chamam widgets da app e os nós que ficam
/// por contar dentro deles. Não se entra num widget de [screens] (as classes que o banco importou
/// como ecrãs: o interior delas já conta no formulário delas).
///
/// [maxVisits] é o teto de visitas a builds no projeto: num grupo de widgets que se chamam todos uns
/// aos outros, as contas sem memória (as que cortam ciclos) crescem como um fatorial. Ao chegar ao
/// teto, o projeto fica sem número (`nosPorContar` null) e com uma `nota`, em vez de pendurar o banco
/// (o LOW da Segurança de 10/12).
Map<String, Object?> interiorHosts(Directory lib, Set<String> screens, {int maxVisits = defaultMaxVisits}) {
  final app = _AppWidgets(screens, maxVisits)..collect(lib);
  try {
    return _measure(lib, app);
  } on _TooManyVisits {
    return {
      'nosPorContar': null,
      'hostsComWidgetsDaApp': null,
      'chamadasAEcras': app.screenCalls,
      'hosts': const <Map<String, Object?>>[],
      'nota':
          'cobertura com interior: não se mediu (o teto de $maxVisits visitas a builds foi atingido; '
          'um grupo de widgets da app que se chamam uns aos outros)',
    };
  }
}

/// O teto de visitas por omissão: os 18 projetos da base 881bd2b ficam muito abaixo dele.
const defaultMaxVisits = 200000;

class _TooManyVisits implements Exception {}

Map<String, Object?> _measure(Directory lib, _AppWidgets app) {
  final hosts = <Map<String, Object?>>[];
  final forms = Directory(p.join(lib.path, 'forms'));
  if (forms.existsSync()) {
    final files =
        forms
            .listSync(followLinks: false)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    for (final f in files) {
      final finder = _HostBuilders();
      parseString(content: f.readAsStringSync(), throwIfDiagnostics: false).unit.accept(finder);
      for (final (host, e) in finder.found) {
        final calls = _Calls(app.isApp);
        e.accept(calls);
        if (calls.app.isEmpty) continue;
        final hidden = calls.app.fold<int>(0, (s, c) => s + app.hiddenOf(c.name, f.path, counted: c.counted));
        if (hidden == 0) continue; // só chama ecrãs, que já contam no formulário deles
        hosts.add({
          'ficheiro': p.basename(f.path),
          'host': host,
          'porContar': hidden,
          'widgets': {for (final c in calls.app) c.name}.toList(),
        });
      }
    }
  }
  return {
    'nosPorContar': hosts.fold<int>(0, (s, h) => s + (h['porContar']! as int)),
    'hostsComWidgetsDaApp': hosts.length,
    'chamadasAEcras': app.screenCalls,
    'hosts': hosts,
  };
}

/// As chamadas numa expressão: quantas o contador do banco conta e as que são de widgets da app
/// (com [counted] quando o banco já conta a própria chamada).
class _Calls extends RecursiveAstVisitor<void> {
  _Calls(this.isApp);
  final bool Function(String) isApp;
  int counted = 0;
  final app = <({String name, bool counted})>[];

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final n = node.constructorName.type.name.lexeme;
    counted++; // (o banco conta todas as construções com const/new)
    if (isApp(n)) app.add((name: n, counted: true));
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final t = node.target;
    final m = node.methodName.name;
    if (t == null) {
      final countable = _upper.hasMatch(m);
      if (countable) counted++;
      if (isApp(m)) app.add((name: m, counted: countable));
    } else if (t is SimpleIdentifier && _upper.hasMatch(t.name)) {
      final countable = !hostCounterSkipMethods.contains(m) && !hostCounterSkipTargets.contains(t.name);
      if (countable) counted++;
      if (isApp(t.name)) app.add((name: t.name, counted: countable)); // HomeButton.small(…)
    } else if (t is SimpleIdentifier && isApp(t.name)) {
      app.add((name: t.name, counted: false)); // _Cartao.compacto(…): o banco não o conta
    }
    super.visitMethodInvocation(node);
  }
}

/// Os builders dos hosts num formulário gerado: `host.builder = (context) => …` (os mesmos que o
/// banco conta).
class _HostBuilders extends RecursiveAstVisitor<void> {
  final found = <(String, Expression)>[];

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    final lhs = node.leftHandSide.toSource();
    final rhs = node.rightHandSide;
    if (lhs.endsWith('.builder') && rhs is FunctionExpression && rhs.body is ExpressionFunctionBody) {
      found.add((lhs.substring(0, lhs.length - '.builder'.length), (rhs.body as ExpressionFunctionBody).expression));
    }
    super.visitAssignmentExpression(node);
  }
}

/// As classes de widget de `lib` (fora do runtime em `lib/rad` e dos `.g.dart`), com o build delas
/// ou do State que lhes pertence. Um nome privado pode estar em vários ficheiros (o formulário leva
/// uma cópia das classes privadas do original): procura-se primeiro no mesmo ficheiro.
class _AppWidgets {
  _AppWidgets(this.screens, this.maxVisits);
  final Set<String> screens;
  final int maxVisits;
  int _visits = 0;
  final _byName = <String, Map<String, List<AstNode>>>{}; // nome → ficheiro → builds
  final _memo = <String, int>{};
  int screenCalls = 0;

  void collect(Directory lib) {
    final states = <({String file, String widget}), List<AstNode>>{};
    final files = lib.listSync(recursive: true, followLinks: false).whereType<File>().where((f) {
      final rel = p.relative(f.path, from: lib.path).replaceAll(r'\', '/');
      return f.path.endsWith('.dart') && !f.path.endsWith('.g.dart') && !rel.startsWith('rad/');
    });
    for (final f in files) {
      final unit = parseString(content: f.readAsStringSync(), throwIfDiagnostics: false).unit;
      for (final c in unit.declarations.whereType<ClassDeclaration>()) {
        final sup = c.extendsClause?.superclass;
        final supName = sup?.name.lexeme ?? '';
        final builds = <AstNode>[
          for (final m in c.body.members.whereType<MethodDeclaration>())
            if (m.name.lexeme == 'build') m.body,
        ];
        // State<X>, ConsumerState<X>…: o build é do widget X.
        final args = sup?.typeArguments?.arguments;
        if (supName.endsWith('State') && args != null && args.length == 1) {
          states.putIfAbsent((file: f.path, widget: args.single.toSource()), () => []).addAll(builds);
          continue;
        }
        if (!supName.endsWith('Widget')) continue;
        _byName.putIfAbsent(c.namePart.typeName.lexeme, () => {})[f.path] = builds;
      }
    }
    // O State vai para o widget do mesmo ficheiro (uma classe privada copiada noutro ficheiro tem lá o
    // seu State); só sem widget no mesmo ficheiro vai para o(s) do mesmo nome.
    for (final e in states.entries) {
      final byFile = _byName[e.key.widget];
      if (byFile == null) continue;
      final same = byFile[e.key.file];
      for (final builds in same != null ? [same] : byFile.values) {
        builds.addAll(e.value);
      }
    }
  }

  bool isApp(String n) => _byName.containsKey(n);

  /// O que fica por contar numa chamada a [name] em [fromFile]: o interior e, se o banco não conta a
  /// própria chamada (um nome privado sem const/new), mais 1.
  int hiddenOf(String name, String fromFile, {required bool counted, Set<String>? seen}) {
    if (screens.contains(name)) {
      screenCalls++;
      return 0;
    }
    return _interior(name, fromFile, seen ?? {}).total + (counted ? 0 : 1);
  }

  /// O interior de [name] e se a conta cortou algum ciclo (um widget que já estava a ser contado
  /// mais acima). Só se guarda na memória uma conta sem cortes: com um corte, o número depende de
  /// por onde se entrou, e guardá-lo fazia o total depender da ordem dos hosts.
  ({int total, bool cut}) _interior(String name, String fromFile, Set<String> seen) {
    final byFile = _byName[name]!;
    final file = byFile.containsKey(fromFile) ? fromFile : byFile.keys.first;
    final key = '$file|$name';
    if (_memo[key] case final v?) return (total: v, cut: false);
    if (!seen.add(key)) return (total: 0, cut: true); // já está a ser contado mais acima
    if (++_visits > maxVisits) throw _TooManyVisits();
    var total = 0;
    var cut = false;
    for (final b in byFile[file]!) {
      final calls = _Calls(isApp);
      b.accept(calls);
      total += calls.counted;
      for (final c in calls.app) {
        if (screens.contains(c.name)) {
          screenCalls++;
          continue;
        }
        final inner = _interior(c.name, file, seen);
        total += inner.total + (c.counted ? 0 : 1);
        cut = cut || inner.cut;
      }
    }
    seen.remove(key);
    if (!cut) _memo[key] = total;
    return (total: total, cut: cut);
  }
}
