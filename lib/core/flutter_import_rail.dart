part of 'flutter_import.dart';

extension _RailConversion on _Converter {
  bool _railAxisField(Expression e) => _railField(e, 'MainAxisAlignment?') || _railField(e, 'MainAxisAlignment');

  /// A Row recebe dois irmãos e mostra um de cada vez. Um alinhamento distribuído continua
  /// no widget Flutter original, com as mesmas variáveis e callbacks que o ramo nativo.
  List<Map<String, Object?>>? _railWithLiveAlignment(Expression e) {
    final c = _call(e);
    if (c == null || c.$1 != 'NavigationRail' || c.$2 != null) return null;
    final axis = _named(c.$3, 'mainAxisAlignment'), group = _named(c.$3, 'groupAlignment');
    final axisCode = axis != null && _railAxisField(axis)
        ? fonte(axis, _Grau.escopo, onde: 'NavigationRail.mainAxisAlignment')
        : null;
    final groupCode = group != null && _railField(group, 'double')
        ? fonte(group, _Grau.escopo, onde: 'NavigationRail.groupAlignment')
        : null;
    if (axisCode == null && (groupCode == null || (axis != null && axis is! NullLiteral))) return null;
    if (!_hostable(e)) return null;
    final native = _sideNavigation('NavigationRail', c.$3, liveAlignment: true);
    if (native == null) return null;
    final n = lowerFirst(native['name']! as String);
    final p = native['props']! as Map<String, Object?>;
    p['AlignSelf'] = 'asStretch';
    final why = [
      if (axisCode != null) 'MainAxisAlignment.spaceEvenly, spaceBetween e spaceAround usam o widget Flutter',
      if (groupCode != null) 'groupAlignment fora de [-1, 1] usa o widget Flutter',
    ].join('. ');
    final original = host(e, why: why);
    final h = lowerFirst(original['name']! as String);
    final hp = original['props']! as Map<String, Object?>;
    hp['AlignSelf'] = 'asStretch';
    hp['Visible'] = false;
    hp['AutoSize'] = false;
    _fixedWidth.add(original);

    var supported = groupCode == null ? 'true' : '($groupCode >= -1 && $groupCode <= 1)';
    var target = 'TRailGroupAlignment.${p['GroupAlignment'] ?? 'gaTop'}';
    if (groupCode != null) {
      target = '$groupCode < -0.5 ? TRailGroupAlignment.gaTop : '
          '$groupCode > 0.5 ? TRailGroupAlignment.gaBottom : TRailGroupAlignment.gaCenter';
      todos.add('$n: quando groupAlignment tem um valor intermédio, usa o alinhamento disponível mais próximo. '
          'A meio entre dois alinhamentos, usa gaCenter.');
    }
    if (axisCode != null) {
      final a = axisCode;
      final acceptsNull = declaredTypes[(axis as SimpleIdentifier).name] == 'MainAxisAlignment?';
      final enumSupported = '$a == MainAxisAlignment.start || $a == MainAxisAlignment.center || $a == MainAxisAlignment.end';
      final numericCase = groupCode == null ? '$a == null' : '($a == null && $supported)';
      supported = acceptsNull ? '$numericCase || $enumSupported' : enumSupported;
      final fromAxis = '$a == MainAxisAlignment.start ? TRailGroupAlignment.gaTop : '
          '$a == MainAxisAlignment.end ? TRailGroupAlignment.gaBottom : TRailGroupAlignment.gaCenter';
      target = acceptsNull ? '$a == null ? ($target) : ($fromAxis)' : fromAxis;
    }
    updates.add('$n.visible = $supported;');
    updates.add('if ($n.visible) { $n.groupAlignment = $target; }');
    updates.add('$h.visible = !$n.visible;');
    updates.add('$h.width = $n.width;');
    return [native, original];
  }

  /// O FAB que a faixa desenha como um único TButton, com texto só quando abre.
  ({String icon, String caption, Expression? pressed})? _animatedRailFab(Expression widget) {
    final call = _call(widget);
    if (call == null || call.$2 != null || !_construtorSemPrefixo(widget, call.$1)) return null;
    final cls = local[call.$1];
    if (cls == null || cls.extendsClause?.superclass.name.lexeme != 'StatelessWidget' || cls.withClause != null) return null;
    final param = _railCallbackField(cls);
    if (param == null || call.$3.arguments.any((p) => p is! NamedArgument || p.name.lexeme != param)) return null;
    final build = _localBuild(call.$1);
    if (build == null) return null;
    final branches = _railFabBranches(build, param);
    if (branches == null) return null;
    final compact = _railArgs(branches.choice.thenExpression, 'FloatingActionButton', {'onPressed', 'child'});
    final align = _railArgs(branches.choice.elseExpression, 'Align', {'alignment', 'widthFactor', 'child'});
    if (compact == null || align == null || _railSyntax(_named(align, 'widthFactor')) != branches.value ||
        !const {'.centerStart', 'AlignmentDirectional.centerStart'}.contains(_railSyntax(_named(align, 'alignment')))) {
      return null;
    }
    final inset = _railArgs(_named(align, 'child'), 'Padding', {'padding', 'child'});
    if (inset == null) return null;
    final insetValue = _railSyntax(_named(inset, 'padding')).replaceFirst(RegExp(r'^const'), '');
    const directional = {'.directional(start:8)', 'EdgeInsetsDirectional.only(start:8)', 'EdgeInsetsGeometry.directional(start:8)'};
    if (!directional.contains(insetValue)) return null;
    final expanded = _railArgs(_named(inset, 'child'), 'FloatingActionButton', {'onPressed', 'icon', 'label'}, ctor: 'extended');
    if (expanded == null || !_railIdentifier(_named(compact, 'onPressed'), param) ||
        !_railIdentifier(_named(expanded, 'onPressed'), param)) {
      return null;
    }
    final icon = _iconeDoDestino(_named(compact, 'child'));
    final caption = _plainTextLiteral(_named(expanded, 'label'));
    if (icon == null || icon != _iconeDoDestino(_named(expanded, 'icon')) || caption == null || caption.isEmpty) return null;
    return (icon: icon, caption: caption, pressed: _named(call.$3, param));
  }

  /// Um campo final recebido por this.campo, sem inicialização nem trabalho no construtor.
  String? _railCallbackField(ClassDeclaration cls) {
    final members = cls.body.members;
    final ctor = members.whereType<ConstructorDeclaration>().singleOrNull;
    final field = members.whereType<FieldDeclaration>().singleOrNull;
    final build = members.whereType<MethodDeclaration>().singleOrNull;
    if (members.length != 3 || ctor == null || field == null || build == null || build.name.lexeme != 'build') return null;
    if (ctor.name != null || ctor.factoryKeyword != null || ctor.initializers.isNotEmpty ||
        ctor.redirectedConstructor != null || ctor.body is! EmptyFunctionBody) {
      return null;
    }
    final callback = field.fields.variables.singleOrNull;
    if (callback == null || field.isStatic || !field.fields.isFinal || callback.initializer != null) return null;
    final param = callback.name.lexeme;
    final params = ctor.parameters.parameters;
    if (!params.any((p) => p is FieldFormalParameter && p.name.lexeme == param)) return null;
    if (params.any((p) => !p.isNamed || p.defaultClause != null ||
        !(p is FieldFormalParameter && p.name.lexeme == param || p is SuperFormalParameter && p.name.lexeme == 'key'))) {
      return null;
    }
    return param;
  }

  /// A expansão lida da NavigationRail comanda tanto o AnimatedBuilder como a escolha do FAB.
  ({ConditionalExpression choice, String value})? _railFabBranches(MethodDeclaration build, String param) {
    final body = build.body;
    final context = build.parameters?.parameters.singleOrNull?.name?.lexeme;
    if (body is! BlockFunctionBody || body.isAsynchronous || context == null || context == param) return null;
    final statements = body.block.statements;
    if (statements.length != 2) return null;
    final decl = statements.first, ret = statements.last;
    if (decl is! VariableDeclarationStatement || !decl.variables.isFinal || ret is! ReturnStatement) return null;
    final animation = decl.variables.variables.singleOrNull;
    final init = animation?.initializer;
    if (animation == null || init == null) return null;
    final origin = _call(init);
    if (origin == null || origin.$1 != 'NavigationRail' || origin.$2 != 'extendedAnimation' ||
        origin.$3.arguments.length != 1 || !_railIdentifier(_positional(origin.$3, 0), context)) {
      return null;
    }

    final builder = _railArgs(ret.expression, 'AnimatedBuilder', {'animation', 'builder'});
    final variable = animation.name.lexeme;
    if (variable == param || builder == null || !_railIdentifier(_named(builder, 'animation'), variable)) return null;
    final fn = _named(builder, 'builder');
    if (fn is! FunctionExpression || fn.body.isAsynchronous || fn.parameters?.parameters.length != 2 ||
        fn.parameters!.parameters.any((p) => p.name?.lexeme == variable || p.name?.lexeme == param)) {
      return null;
    }
    final box = _railArgs(_onlyReturn(fn), 'Container', {'height', 'padding', 'child'});
    if (box == null || _number(_named(box, 'height')) != 56) return null;
    final value = '$variable.value';
    final pad = _railSyntax(_named(box, 'padding'));
    if (pad != '.symmetric(vertical:lerpDouble(0,6,$value)!)' &&
        pad != 'EdgeInsets.symmetric(vertical:lerpDouble(0,6,$value)!)') {
      return null;
    }
    final choice = _named(box, 'child');
    if (choice is! ConditionalExpression || _railSyntax(choice.condition) != '$value==0') return null;
    return (choice: choice, value: value);
  }

  bool _railIdentifier(Expression? e, String name) => e is SimpleIdentifier && e.name == name;

  /// Só compara as expressões geométricas do invólucro. O texto não passa para o formulário.
  String _railSyntax(Expression? e) => e?.toSource().replaceAll(RegExp(r'\s+'), '').replaceAll(',)', ')') ?? '';

  ArgumentList? _railArgs(Expression? e, String type, Set<String> names, {String? ctor}) {
    final c = e == null ? null : _call(e);
    if (c == null || c.$1 != type || c.$2 != ctor || c.$3.arguments.length != names.length) return null;
    return c.$3.arguments.every((p) => p is NamedArgument && names.contains(p.name.lexeme)) ? c.$3 : null;
  }
}
