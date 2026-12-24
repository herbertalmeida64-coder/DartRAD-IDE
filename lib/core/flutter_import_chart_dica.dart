// Formato declarativo das dicas do fl_chart (m4-importador-1-2-14).
part of 'flutter_import.dart';

Expression? _chartTipCallback(ArgumentList arguments) =>
    _named(arguments, 'getTooltipItem') ?? _named(arguments, 'getTooltipItems') ?? _named(arguments, 'tooltipBuilder');

final _chartCurrencySymbol = RegExp(r'^(?:\p{Sc}|[A-Z]{1,2}\$|[A-Z]{3})$', unicode: true);

bool _showsName(ImportDirective d, String name) => d.combinators.every(
  (c) => switch (c) {
    ShowCombinator() => c.shownNames.any((n) => n.name == name),
    HideCombinator() => c.hiddenNames.every((n) => n.name != name),
  },
);

/// Só reconhece a construção de intl com os dois argumentos literais que o runtime reproduz.
String? _chartCurrencyConstructor(Expression? e) {
  if (e == null) return null;
  final call = _call(e);
  if (call == null || call.$1 != 'NumberFormat' || call.$2 != 'currency' || call.$3.arguments.length != 2) return null;
  final locale = _string(_named(call.$3, 'locale'));
  final symbol = _string(_named(call.$3, 'symbol'));
  if (!const {'pt_PT', 'pt_BR', 'en'}.contains(locale) ||
      symbol == null ||
      _chartCurrencySymbol.matchAsPrefix(symbol)?.end != symbol.length) {
    return null;
  }
  return '$locale|$symbol';
}

bool _usesIntlCurrency(CompilationUnit unit) =>
    !unit.declarations.expand(_declaredNames).contains('NumberFormat') &&
    unit.directives.whereType<ImportDirective>().any(
      (d) =>
          d.uri.stringValue == 'package:intl/intl.dart' &&
          d.prefix == null &&
          d.configurations.isEmpty &&
          _showsName(d, 'NumberFormat'),
    );

/// Só os formatadores finais e as funções que delegam exatamente o seu único argumento.
Map<String, String> _declaredChartCurrencies(CompilationUnit unit) {
  if (!_usesIntlCurrency(unit)) return {};
  final result = <String, String>{};
  for (final decl in unit.declarations.whereType<TopLevelVariableDeclaration>()) {
    if (!decl.variables.isFinal) continue;
    for (final v in decl.variables.variables) {
      final spec = _chartCurrencyConstructor(v.initializer);
      if (spec != null) result['${v.name.lexeme}.format'] = spec;
    }
  }
  for (final f in unit.declarations.whereType<FunctionDeclaration>()) {
    final body = f.functionExpression.body;
    final params = f.functionExpression.parameters?.parameters;
    if (body is! ExpressionFunctionBody || params == null || params.length != 1) continue;
    final e = body.expression;
    if (e is! MethodInvocation ||
        e.methodName.name != 'format' ||
        e.argumentList.arguments.length != 1 ||
        e.argumentList.arguments.single.toSource() != params.single.name?.lexeme) {
      continue;
    }
    final target = e.target;
    if (target is SimpleIdentifier && target.name == params.single.name?.lexeme) continue;
    final spec = target is SimpleIdentifier ? result['${target.name}.format'] : _chartCurrencyConstructor(target);
    if (spec != null) result[f.name.lexeme] = spec;
  }
  return result;
}

/// Formatadores públicos dos imports diretos da mesma lib. Os ficheiros possíveis vêm da enumeração
/// sem seguir ligações. Um URI no fonte nunca serve de caminho para abrir um ficheiro.
Map<String, String> chartCurrencyImports(String file, String source) {
  if (!source.contains('getTooltipItem') && !source.contains('tooltipBuilder')) return const {};
  final root = _packageRoot(file);
  final pkg = _packageOf(file);
  if (root == null || pkg == null) return const {};
  final lib = Directory(p.join(root, 'lib'));
  if (FileSystemEntity.typeSync(lib.path, followLinks: false) != FileSystemEntityType.directory) return const {};
  final imports = <String, List<ImportDirective>>{};
  final here = Uri.parse('package:${pkg.$1}/${pkg.$2}');
  for (final d in parseString(
    content: source,
    throwIfDiagnostics: false,
  ).unit.directives.whereType<ImportDirective>()) {
    final from = d.uri.stringValue;
    if (from == null || d.configurations.isNotEmpty) continue;
    final uri = Uri.tryParse(from);
    if (uri == null) continue;
    final path = here.resolveUri(uri).toString();
    if (path.startsWith('package:${pkg.$1}/')) (imports[path] ??= []).add(d);
  }
  final result = <String, String>{}, ambiguous = <String>{};
  if (imports.isEmpty) return result;
  for (final f in lib.listSync(recursive: true, followLinks: false).whereType<File>()) {
    final rel = p.posix.joinAll(p.split(p.relative(f.path, from: lib.path)));
    final direct = imports['package:${pkg.$1}/$rel'];
    if (direct == null || !rel.endsWith('.dart')) continue;
    try {
      final src = f.readAsStringSync();
      if (!src.contains('NumberFormat.currency')) continue;
      final parsed = parseString(content: src, throwIfDiagnostics: false);
      if (parsed.errors.isNotEmpty) continue;
      for (final entry in _declaredChartCurrencies(parsed.unit).entries) {
        final name = entry.key.split('.').first;
        if (name.startsWith('_')) continue;
        for (final d in direct.where((d) => _showsName(d, name))) {
          final prefix = d.prefix?.name;
          final key = prefix == null ? entry.key : '$prefix.${entry.key}';
          if (result.containsKey(key)) ambiguous.add(key);
          result[key] = entry.value;
        }
      }
    } on FileSystemException {
      continue;
    }
  }
  for (final key in ambiguous) {
    result.remove(key);
  }
  return result;
}

/// Aceita um único item por ponto. Nos gráficos de linhas, o ciclo tem de percorrer os
/// pontos recebidos pela função. Um ramo, filtro ou segundo item muda a informação apresentada.
({StringLiteral content, String point, bool line, List<String> params, Map<String, Expression> aliases})? _chartTipItem(
  FunctionExpression callback,
  String kind,
) {
  final params = callback.parameters?.parameters.map((p) => p.name?.lexeme).whereType<String>().toList();
  if (params == null) return null;
  final aliases = <String, Expression>{};
  final body = callback.body;
  Expression? item;
  if (body is ExpressionFunctionBody) {
    item = body.expression;
  } else if (body is BlockFunctionBody && body.block.statements.isNotEmpty) {
    for (final s in body.block.statements.take(body.block.statements.length - 1)) {
      if (s is! VariableDeclarationStatement || !s.variables.isFinal) return null;
      for (final v in s.variables.variables) {
        if (v.initializer == null || params.contains(v.name.lexeme)) return null;
        aliases[v.name.lexeme] = v.initializer!;
      }
    }
    final last = body.block.statements.last;
    if (last is ReturnStatement) item = last.expression;
  }
  final line = kind == 'ckLine';
  String point;
  if (line) {
    if (params.length != 1 || item is! ListLiteral || item.elements.length != 1) return null;
    final loop = item.elements.single;
    if (loop is! ForElement || loop.forLoopParts is! ForEachPartsWithDeclaration || loop.body is! Expression) {
      return null;
    }
    final each = loop.forLoopParts as ForEachPartsWithDeclaration;
    if (each.iterable.toSource() != params.first) return null;
    point = each.loopVariable.name.lexeme;
    item = loop.body as Expression;
  } else {
    if (kind != 'ckBar' || params.length != 4) return null;
    point = params[2];
  }
  final call = item == null ? null : _call(item);
  if (call == null ||
      call.$1 != (line ? 'LineTooltipItem' : 'BarTooltipItem') ||
      call.$3.arguments.any((a) => a is NamedArgument)) {
    return null;
  }
  final content = _positional(call.$3, 0);
  if (content is! StringLiteral || content is AdjacentStrings) return null;
  return (content: content, point: point, line: line, params: params, aliases: aliases);
}

typedef _ExactChartTip = ({String format, String? currency, List<(String, bool)>? names});

extension _ChartTipConversion on _Converter {
  _ExactChartTip? _exactChartTip(Expression callback, ArgumentList data, _ChartPlan plan) {
    if (callback is! FunctionExpression || plan.props['Stacked'] == true) return null;
    final parsed = _chartTipItem(callback, plan.kind);
    if (parsed == null) return null;
    final (:content, :point, :line, :params, :aliases) = parsed;
    if (fonte(content, _Grau.escopo, onde: 'TChart.TooltipFormat', avisa: false) == null) return null;
    final unit = callback.root as CompilationUnit;
    final declarations = unit.declarations.expand(_declaredNames).toSet();
    final currencies = {
      for (final entry in chartCurrencies.entries)
        if (!declarations.contains(entry.key.split('.').first)) entry.key: entry.value,
      ..._declaredChartCurrencies(unit),
    };
    final format = StringBuffer();
    String? currency;
    var plainValue = false;
    List<(String, bool)>? names;
    final parts = content is StringInterpolation ? content.elements : const <InterpolationElement>[];
    bool literal(String s) {
      // O runtime interpreta estes marcadores e a sequência de dois caracteres barra-n.
      if (s.contains(RegExp(r'\{[\p{L}_][\p{L}\p{M}\p{N}_]*\}|\\n', unicode: true))) return false;
      format.write(s.replaceAll('\n', r'\n'));
      return true;
    }

    if (content is SimpleStringLiteral && !literal(content.value)) return null;
    for (final part in parts) {
      if (part is InterpolationString) {
        if (!literal(part.value)) return null;
        continue;
      }
      final expr = (part as InterpolationExpression).expression;
      final value = expr is SimpleIdentifier ? aliases[expr.name] ?? expr : expr;
      if (value is MethodInvocation && value.argumentList.arguments.length == 1) {
        final target = value.target;
        final name = value.methodName.name;
        final key = target == null ? name : '${target.toSource()}.$name';
        final direct = name == 'format' && _usesIntlCurrency(unit) ? _chartCurrencyConstructor(target) : null;
        final spec = direct ?? currencies[key];
        if (spec != null && !_chartTipShadowed(value, direct == null ? key.split('.').first : 'NumberFormat')) {
          final arg = _positional(value.argumentList, 0);
          if (arg == null ||
              !_chartPointValue(arg, point, line, params, aliases, plan) ||
              plainValue ||
              currency != null && currency != spec) {
            return null;
          }
          currency = spec;
          format.write('{valor}');
          continue;
        }
      }
      if (value.toSource() == '$point.${line ? 'y' : 'toY'}' && currency == null && _plainTipValuesMatch(plan)) {
        plainValue = true;
        format.write('{valor}');
        continue;
      }
      if (_chartTipX(value, point, line, params, aliases, data, plan)) {
        format.write('{x}');
        continue;
      }
      final count = plan.series.length;
      final isSeries =
          !line && value is IndexExpression && value.index.toSource() == params[3] ||
          line && value is ConditionalExpression && value.condition.toSource() == '$point.barIndex == 0';
      if (count > 1 && isSeries) {
        final found = _chartSeriesNames(value, count, const []);
        if (found != null && found.length == count && found.every((n) => n.$2 == found.first.$2)) {
          if (names != null) return null;
          if (value is ConditionalExpression) {
            final localNames = {point, ...params, ...aliases.keys};
            for (final branch in [value.thenExpression, value.elseExpression]) {
              final roots = _RaizesDaExpressao(branch);
              branch.accept(roots);
              if (roots.raizes.any((r) => localNames.contains(r.$1))) return null;
            }
            final a = fonte(value.thenExpression, _Grau.escopo, onde: 'TChart.Series', avisa: false);
            final b = fonte(value.elseExpression, _Grau.escopo, onde: 'TChart.Series', avisa: false);
            if (a == null || b == null) return null;
            names = [(a, false), (b, false)];
          } else {
            names = found;
          }
          format.write('{serie}');
          continue;
        }
      }
      return null;
    }
    return format.isEmpty ? null : (format: format.toString(), currency: currency, names: names);
  }

  /// Uma declaração da classe ou do build esconde a função/variável monetária da biblioteca.
  bool _chartTipShadowed(Expression site, String name) {
    final cls = site.thisOrAncestorOfType<ClassDeclaration>();
    final locals = <String>{};
    cls?.accept(_NomesDeclarados(locals));
    return locals.contains(name) ||
        cls?.body.members.whereType<MethodDeclaration>().any((m) => m.name.lexeme == name) == true;
  }

  bool _chartPointValue(
    Expression arg,
    String point,
    bool line,
    List<String> params,
    Map<String, Expression> aliases,
    _ChartPlan plan,
  ) {
    final value = arg is SimpleIdentifier ? aliases[arg.name] ?? arg : arg;
    if (value.toSource() == '$point.${line ? 'y' : 'toY'}') return true;
    if (line || value is! IndexExpression || value.index.toSource() != params[3]) return false;
    final list = value.target;
    final domain = plan.tipDomain;
    if (list is! ListLiteral || domain == null || plan.rows.length != 1) return false;
    final values = plan.rows.single.values;
    if (list.elements.length != values.length) return false;
    for (var i = 0; i < values.length; i++) {
      final original = list.elements[i];
      if (original is! Expression) return false;
      final path = _chartTipPath(original, aliases, {params[1]: domain.index});
      // As substituições do padrão da barra põem o membro entre parênteses.
      if (path == null || values[i] != path && values[i] != '($path)') return false;
    }
    return true;
  }

  bool _chartTipX(
    Expression e,
    String point,
    bool line,
    List<String> params,
    Map<String, Expression> aliases,
    ArgumentList data,
    _ChartPlan plan,
  ) {
    final titles = _named(data, 'titlesData');
    if (titles == null) return !line && e.toSource() == '${params[0]}.x';
    final bottom = _chartAppBottom(titles);
    final domain = plan.tipDomain;
    if (bottom == null || domain == null || bottom.body is! ExpressionFunctionBody) return false;
    final param = bottom.parameters?.parameters.firstOrNull?.name?.lexeme;
    if (param == null) return false;
    var label = (bottom.body as ExpressionFunctionBody).expression;
    if (label is ConditionalExpression) {
      final guard = label.condition.toSource();
      final bound = domain.bound;
      if (_string(label.elseExpression) != '' ||
          !(guard == '$param < $bound' || guard == '$param >= 0 && $param < $bound')) {
        return false;
      }
      label = label.thenExpression;
    }
    final original = _chartTipPath(e, aliases, {
      if (line) '$point.x.toInt()': domain.index else params[1]: domain.index,
    });
    return original != null && original == _chartTipPath(label, const {}, {param: domain.index});
  }
}

/// O toString de um double só passa a {valor} se o TChart mostrar os mesmos caracteres
/// em todos os pontos. Um número variável pode arredondar ou perder o «.0».
bool _plainTipValuesMatch(_ChartPlan plan) {
  if (plan.props.containsKey('YAxisFormat')) return false;
  for (final row in plan.rows) {
    for (final expression in row.values) {
      final v = double.tryParse(expression);
      if (v == null || !v.isFinite) return false;
      final formatted = v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
      if (v.toString() != formatted) return false;
    }
  }
  return true;
}

/// Os únicos cálculos comparados são caminhos no modelo ou a mesma função pura de rótulo que o
/// gráfico já usa. Só se substitui o índice do ponto e as variáveis finais da própria dica.
String? _chartTipPath(Expression e, Map<String, Expression> aliases, Map<String, String> indexes, [int depth = 0]) {
  if (depth > 12) return null;
  final match = indexes[e.toSource()];
  if (match != null) return match;
  String? path(Expression v) => _chartTipPath(v, aliases, indexes, depth + 1);
  if (e is SimpleIdentifier) {
    final alias = aliases[e.name];
    return alias == null ? e.name : path(alias);
  }
  if (e is IntegerLiteral) return e.value?.toString();
  if (e is PrefixedIdentifier) {
    final prefix = path(e.prefix);
    return prefix == null ? null : '$prefix.${e.identifier.name}';
  }
  if (e is PropertyAccess && e.target != null && e.operator.lexeme == '.') {
    final target = path(e.target!);
    return target == null ? null : '$target.${e.propertyName.name}';
  }
  if (e is IndexExpression && e.target != null && !e.isNullAware) {
    final target = path(e.target!), index = path(e.index);
    return target == null || index == null ? null : '$target[$index]';
  }
  if (e is MethodInvocation && e.target == null && e.argumentList.arguments.length == 1) {
    final a = _positional(e.argumentList, 0);
    final arg = a == null ? null : path(a);
    return arg == null ? null : '${e.methodName.name}($arg)';
  }
  return null;
}

/// Domínio comum dos índices do ciclo e dos X, necessário para provar o rótulo e o valor da dica.
({String index, String bound})? _chartTipDomain(String loop, List<String> xs) {
  final m = RegExp(r'^for \((?:var|int) (\w+)\s*=\s*0;\s*\1\s*<\s*(\w+(?:\.length)?);\s*\1\+\+\)$').firstMatch(loop);
  if (m == null || xs.length != 1) return null;
  final index = m[1]!;
  return xs.first == index || xs.first == '$index.toDouble()' ? (index: index, bound: m[2]!) : null;
}
