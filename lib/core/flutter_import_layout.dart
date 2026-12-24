// A B1 do LayoutBuilder (m4-importador-1-1-25, DECISÃO do Líder de 09/12 e de 13/12): o LayoutBuilder que usa
// as restrições numa conta passa ao TLayoutBox com o evento OnLayout do Produto (2d359187), só quando todas as
// contas cabem em atribuições a propriedades de componentes: a largura e a altura de um SizedBox ou de um
// Container (`width: c.maxWidth / 2`). O resto fica host, como antes: a conta num if ou num for, o contexto
// usado (Theme.of(context)…), as colunas de uma grelha (sem grelha de filhos escritos no runtime).
//
// A conversão é uma tentativa: se alguma coisa dentro da caixa for para um host (o código dele levaria as
// restrições, que deixam de existir), tudo se desfaz e o LayoutBuilder vai inteiro para um host.
part of 'flutter_import.dart';

/// Uma conta com as restrições: a propriedade do componente e a expressão, com `c.maxWidth` → `maxWidth`.
typedef _LayoutCalc = ({String prop, String code, bool height});

/// O que o [_LayoutCalcs.layoutCalc] encontrou: o filho do builder e as contas por widget.
typedef _LayoutPlan = ({Expression child, String cons, Map<Expression, List<_LayoutCalc>> calcs});

/// Os widgets com contas da conversão em curso e o componente em que cada um se tornou (ver o [conv]).
final _layoutWatch = Expando<Map<Expression, Map<String, Object?>?>>();

/// As propriedades que aceitam uma conta, por widget: o nome no Flutter e o setter no runtime.
const _layoutProps = {
  'SizedBox': {'width': 'width', 'height': 'height'},
  'Container': {'width': 'width', 'height': 'height'},
};

/// O que uma conta pode ter, além de `maxWidth` e `maxHeight`: números, operadores, parênteses e
/// algumas chamadas de num.
final _layoutCalcText = RegExp(r'^(?:[\d\s.+\-*/~(),]|maxWidth|maxHeight|floor|round|ceil|toDouble|toInt|clamp)*$');

class _IdentUses extends RecursiveAstVisitor<void> {
  _IdentUses(this.name);

  final String name;
  final found = <SimpleIdentifier>[];

  /// Uma função lá dentro com um parâmetro do mesmo nome (`(context, c)` de outro LayoutBuilder, um
  /// `.map((c) => …)`): o `c` dela não são as restrições de fora.
  bool shadowed = false;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name == name) found.add(node);
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (node.parameters?.parameters.any((p) => p.name?.lexeme == name) ?? false) shadowed = true;
    super.visitFunctionExpression(node);
  }
}

extension _LayoutCalcs on _Converter {
  /// O plano da B1 para o `builder:` de um LayoutBuilder, ou null se não for desta forma.
  _LayoutPlan? layoutCalc(Expression? builder) {
    final (child, prelude, ps) = _builderItem(builder);
    if (child == null || prelude.isNotEmpty || ps.length != 2) return null;
    final ctx = ps.first.name?.lexeme ?? '_', cons = ps.last.name?.lexeme ?? '_';
    if (cons == '_') return null; // (não lê as restrições: é a B2, o Builder)
    final body = text(child);
    // (o contexto não se usa: o que ele procuraria pode ter sido criado por cima, no build; a regra do
    // Builder, [_builderChild])
    if (ctx != '_' && RegExp('(?<![\\w.\$])${RegExp.escape(ctx)}(?![\\w\$])').hasMatch(body)) return null;
    if (RegExp(r'\b[A-Z]\w*\s*\.\s*(?:of|maybeOf|\w+Of)\s*(?:<[^>]*>)?\s*\(').hasMatch(body)) return null;
    final uses = _IdentUses(cons);
    child.accept(uses);
    if (uses.found.isEmpty || uses.shadowed) return null;
    final calcs = <Expression, List<_LayoutCalc>>{};
    final seen = <NamedArgument>{};
    for (final id in uses.found) {
      final arg = _layoutArg(id, cons);
      if (arg == null) return null;
      if (!seen.add(arg)) continue;
      final widget = arg.parent?.parent;
      if (widget is! Expression) return null;
      final c = _call(widget);
      final setter = c == null || c.$2 != null ? null : _layoutProps[c.$1]?[arg.name.lexeme];
      if (setter == null) return null;
      final code = text(arg.argumentExpression)
          .replaceAll(RegExp('(?<![\\w.\$])${RegExp.escape(cons)}\\s*\\.\\s*maxWidth\\b'), 'maxWidth')
          .replaceAll(RegExp('(?<![\\w.\$])${RegExp.escape(cons)}\\s*\\.\\s*maxHeight\\b'), 'maxHeight');
      if (!_layoutCalcText.hasMatch(code)) return null;
      (calcs[widget] ??= []).add((prop: setter, code: code, height: code.contains('maxHeight')));
    }
    return (child: child, cons: cons, calcs: calcs);
  }

  /// O argumento com nome (`width: …`) onde está o uso [id] das restrições [cons] (`c.maxWidth`), ou null
  /// se o uso não for `c.maxWidth`/`c.maxHeight` ou não estiver dentro do valor de um argumento com nome.
  NamedArgument? _layoutArg(SimpleIdentifier id, String cons) {
    final p = id.parent;
    final member = switch (p) {
      PrefixedIdentifier(:final prefix, :final identifier) when identifier != id && prefix == id => identifier.name,
      PropertyAccess(:final target, :final propertyName) when target == id => propertyName.name,
      _ => null,
    };
    if (member != 'maxWidth' && member != 'maxHeight') return null;
    AstNode? n = p;
    while (n != null && n is! NamedArgument) {
      // (sobe só por contas: parênteses, operadores, chamadas de num; um if, um for ou uma lista param)
      if (n is! Expression) return null;
      n = n.parent;
    }
    return n as NamedArgument?;
  }

  /// O TLayoutBox com o OnLayout para o [plan], ou null se a tentativa não ficar toda em componentes
  /// (nesse caso tudo o que ela fez se desfaz).
  Map<String, Object?>? layoutCalcBox(_LayoutPlan plan) {
    final nUpdates = updates.length, nCreate = createLines.length, nTodos = todos.length;
    final nRoots = hostRoots.length, nInitial = initialLines.length, nExtra = extraMembers.length;
    final nCardCode = cardCode.length;
    final src0 = src, conv0 = converted, hosted0 = hosted, hostedWidgets0 = hostedWidgets;
    final handlers0 = Map.of(handlers), stores0 = _storeConnectors;
    final subs0 = Map.of(_subs), blocs0 = Set.of(_blocTypes), watched0 = Map.of(watched);
    final services0 = Set.of(services), cards0 = Map.of(cards), rowCards0 = {...rowCards};
    final statics0 = {...cardStatics}, bodies0 = Map.of(cardBodies);
    // (os loaders de um FutureBuilder lá dentro: um recuo que os deixasse corria o Future duas vezes)
    final nLoaders = loaders.length, nLoaderCalls = loaderCalls.length, nStart = startLines.length;
    final types0 = Map.of(declaredTypes);
    final watch = <Expression, Map<String, Object?>?>{for (final w in plan.calcs.keys) w: null};
    // (um LayoutBuilder destes dentro de outro: o registo do de fora volta no fim)
    final outer = _layoutWatch[this];
    _layoutWatch[this] = watch;
    final Map<String, Object?> m;
    try {
      m = conv(plan.child);
    } finally {
      _layoutWatch[this] = outer;
    }
    // (nenhum código novo pode ler as restrições: por exemplo a largura viva de um SizedBox à volta de um
    // texto, que iria para o _updateTexts() com o `c.maxWidth`, que no formulário não existe)
    final reads = RegExp('(?<![\\w.\$])${RegExp.escape(plan.cons)}\\s*\\.\\s*max(?:Width|Height)\\b');
    final newCode = [
      ...updates.sublist(nUpdates),
      ...createLines.sublist(nCreate),
      ...initialLines.sublist(nInitial),
      for (final k in handlers.keys) if (handlers0[k] != handlers[k]) handlers[k]!,
    ];
    final fits = hosted == hosted0 &&
        hostedWidgets == hostedWidgets0 &&
        watch.values.every((c) => c != null && c['type'] != 'TWidgetHost') &&
        !newCode.any(reads.hasMatch);
    if (!fits) {
      updates.length = nUpdates;
      createLines.length = nCreate;
      initialLines.length = nInitial;
      src = src0;
      todos.length = nTodos;
      hostRoots.length = nRoots;
      extraMembers.length = nExtra;
      _storeConnectors = stores0;
      _subs
        ..clear()
        ..addAll(subs0);
      _blocTypes
        ..clear()
        ..addAll(blocs0);
      watched
        ..clear()
        ..addAll(watched0);
      services
        ..clear()
        ..addAll(services0);
      handlers
        ..clear()
        ..addAll(handlers0);
      converted = conv0;
      hosted = hosted0;
      hostedWidgets = hostedWidgets0;
      cards
        ..clear()
        ..addAll(cards0);
      rowCards
        ..clear()
        ..addAll(rowCards0);
      cardStatics
        ..clear()
        ..addAll(statics0);
      cardBodies
        ..clear()
        ..addAll(bodies0);
      cardCode.length = nCardCode;
      loaders.length = nLoaders;
      loaderCalls.length = nLoaderCalls;
      startLines.length = nStart;
      declaredTypes
        ..clear()
        ..addAll(types0);
      return null;
    }
    final box = unique('Layout');
    final ref = lowerFirst(box);
    var method = '${box}Layout';
    for (var i = 2; handlers.containsKey(method); i++) {
      method = '${box}Layout$i';
    }
    final calcs = [for (final w in plan.calcs.keys) for (final c in plan.calcs[w]!) (watch[w]!, c)];
    final body = <String>[
      if (calcs.any((x) => x.$2.code.contains('maxWidth'))) 'final maxWidth = $ref.layoutMaxWidth;',
      if (calcs.any((x) => x.$2.height)) 'final maxHeight = $ref.layoutMaxHeight;',
      for (final (comp, c) in calcs) '${lowerFirst(comp['name']! as String)}.${c.prop} = ${c.code};',
    ];
    handlers[method] = '{\n    ${body.join('\n    ')}\n  }';
    converted++;
    todos.add(
      'O LayoutBuilder passou a um TLayoutBox: as contas com as restrições (${calcs.map((x) => _Fonte._notaSegura(x.$2.code)).join(', ')}) '
      'correm no OnLayout ($method), sempre que a largura ou a altura da caixa mudam.',
    );
    return {
      'type': 'TLayoutBox',
      'name': box,
      'props': <String, Object?>{'Padding': 0, 'Gap': 0, 'AlignItems': 'faStretch', 'Width': 360},
      'events': {'OnLayout': method},
      'children': [m],
    };
  }
}

/// Regista o componente [m] em que o widget [e] se tornou, se ele tiver contas da B1 em curso.
void _layoutSeenConv(_Converter conv, Expression e, Map<String, Object?> m) {
  final watch = _layoutWatch[conv];
  if (watch != null && watch.containsKey(e)) watch[e] = m;
}
