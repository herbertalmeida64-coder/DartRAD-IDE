// m4-importador-1-2-15: a largura do eixo Y e o meio passo do X na regra do fl_chart para o TChart
// (flutter_import_chart.dart). O reservedSize dos rótulos da esquerda passa ao YAxisWidth do TChart (do Produto 2,
// m4-importador-1-2-11); uma linha com minX −0,5 e maxX n − 0,5 sobre categorias põe os pontos ao meio de cada
// faixa, que é onde o TChart já os põe em categorias. Juntos, convertem o CountAndTicketChart de um projeto real:
// duas faixas alinhadas pela largura do eixo Y e pelo meio passo (DECISÃO B do Líder, 14/12).
part of 'flutter_import.dart';

extension _ChartEixo on _Converter {
  /// O YAxisWidth dos títulos [titles] (o `titlesData:`): o `reservedSize` dos rótulos da esquerda à vista
  /// (`showTitles: true`), escrito ou de uma função da app da mesma biblioteca (o `_titles(context, …,
  /// reserved: 44)` de um projeto real, com o argumento da chamada ou o valor por omissão do parâmetro). null sem
  /// rótulos da esquerda, sem reservedSize ou com uma largura calculada: o TChart mede-os, como hoje.
  num? chartYAxisWidth(Expression? titles) {
    if (titles == null) return null;
    Map<String, Expression> args = const {};
    var fl = titles;
    if (titles is MethodInvocation && titles.target == null) {
      final fd = _chartAppFunction(titles.methodName.name);
      final body = fd?.functionExpression.body;
      if (body is! ExpressionFunctionBody) return null;
      fl = body.expression;
      args = {
        for (final p in fd!.functionExpression.parameters?.parameters ?? const <FormalParameter>[])
          // (analyzer 14: o valor por omissão está no defaultClause; não há DefaultFormalParameter)
          if (p.defaultClause case final dc?) if (p.name case final n?) n.lexeme: dc.value,
        for (final a in titles.argumentList.arguments.whereType<NamedArgument>()) a.name.lexeme: a.argumentExpression,
      };
    }
    final t = _call(fl);
    if (t == null || t.$1 != 'FlTitlesData') return null;
    final left = _named(t.$3, 'leftTitles');
    final at = left == null ? null : _call(left);
    final side = at == null ? null : _named(at.$3, 'sideTitles');
    final sc = side == null ? null : _call(side);
    if (sc == null || sc.$1 != 'SideTitles') return null;
    final show = _named(sc.$3, 'showTitles');
    if (show is! BooleanLiteral || !show.value) return null;
    var size = _named(sc.$3, 'reservedSize');
    if (size is SimpleIdentifier) size = args[size.name];
    final n = _number(size);
    // (só uma largura finita: um `reservedSize: 1e999` de um ficheiro de fora dava Infinity e o toInt() rebentava;
    // LOW da Segurança no b09c09e9)
    return n != null && n > 0 && n.isFinite ? n : null;
  }

  /// A função de nível de topo [name] da biblioteca do ecrã, ou null.
  FunctionDeclaration? _chartAppFunction(String name) {
    final unit = _buildClass?.root;
    if (unit is! CompilationUnit) return null;
    return unit.declarations.whereType<FunctionDeclaration>().where((f) => f.name.lexeme == name).firstOrNull;
  }

  /// O meio passo do X da linha (argumentos [a] do LineChartData) que o TChart reproduz: categorias ([app], os
  /// rótulos do X de uma função da app), o ciclo [loop] `for (var i = 0; i < L.length; i++)` com o X de cada
  /// ponto igual a `i` ([xs]), `minX: -0.5` e `maxX: L.length - 0.5`. Assim cada ponto fica ao meio da faixa i,
  /// como no TChart. Outra forma (números, outro fim, outro X) continua no host.
  bool chartHalfStepOk(ArgumentList a, String loop, List<String> xs, FunctionExpression? app) {
    if (app == null) return false;
    final m = RegExp(r'^for \(var (\w+) = 0; \1 < ([\w.]+)\.length; \1\+\+\)$').firstMatch(loop);
    if (m == null) return false;
    final i = m[1]!;
    if (xs.any((x) => x != i && x != '$i.toDouble()')) return false;
    final min = _named(a, 'minX');
    final max = _named(a, 'maxX');
    if (min == null || max == null) return false;
    String flat(Expression e) => text(e).replaceAll(RegExp(r'\s+'), ' ');
    return flat(min) == '-0.5' && flat(max) == '${m[2]}.length - 0.5';
  }
}
