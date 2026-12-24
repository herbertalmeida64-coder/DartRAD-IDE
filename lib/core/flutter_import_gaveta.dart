part of 'flutter_import.dart';

extension on _Converter {
  /// A NavigationDrawer sempre visível com grupos de destinos de listas constantes.
  Map<String, Object?>? _gavetaComGrupos(ArgumentList args) {
    const known = {'key', 'selectedIndex', 'onDestinationSelected', 'children'};
    if (args.arguments.any((p) => p is! NamedArgument || !known.contains(p.name.lexeme))) return null;
    final children = _named(args, 'children');
    final unit = args.thisOrAncestorOfType<CompilationUnit>();
    if (children is! ListLiteral || unit == null || _buildClass == null) return null;
    const widgets = {'NavigationDrawer', 'NavigationDrawerDestination', 'Divider', 'Padding', 'EdgeInsets', 'Theme', 'Text', 'Icon', 'Icons'};
    final material = unit.directives.whereType<ImportDirective>().any((i) => i.uri.endToken.next?.lexeme == ';' &&
        const {'package:material_ui/material_ui.dart', 'package:flutter/material.dart'}.contains(i.uri.stringValue));
    if (!material || topLevelNames(src).any(widgets.contains) || buildLocals.any(widgets.contains) ||
        widgets.any(_campoDoEcra) || _buildClass!.body.members.whereType<MethodDeclaration>().any((m) => widgets.contains(m.name.lexeme))) {
      return null;
    }

    final items = <(String, String, String?)>[];
    final headers = <int, String>{};
    final dividers = <int>{};
    final elements = children.elements;
    var i = 0;
    while (i < elements.length) {
      if (items.isNotEmpty && _divisoriaDeDestinos(elements[i])) {
        dividers.add(items.length);
        i++;
      }
      if (i + 1 >= elements.length) return null;
      final title = _tituloDeDestinos(elements[i++]);
      final spread = elements[i++];
      if (title == null || spread is! SpreadElement) return null;
      final group = _destinosDoMapa(spread.expression, unit);
      if (group == null || group.isEmpty) return null;
      headers[items.length] = title;
      items.addAll(group);
    }
    if (items.isEmpty) return null;

    final bar = _sideNavigation('NavigationDrawer', args, drawerItems: items)!;
    final props = bar['props']! as Map<String, Object?>;
    props['Align'] = 'alClient';
    final controls = (bar['children']! as List).cast<Map<String, Object?>>();
    for (final entry in headers.entries) {
      final p = controls[entry.key]['props']! as Map<String, Object?>;
      p['SectionHeader'] = entry.value;
      if (dividers.contains(entry.key)) p['DividerBefore'] = true;
    }
    converted += headers.length + dividers.length;
    return {
      'type': 'TDrawer',
      'name': unique('Drawer'),
      'props': <String, Object?>{'Inline': true, 'Width': 360, 'Padding': 0, 'Gap': 0},
      'children': [bar],
    };
  }

  bool _divisoriaDeDestinos(CollectionElement el) {
    final c = el is Expression ? _call(el) : null;
    return c != null && c.$1 == 'Divider' && c.$2 == null && c.$3.arguments.length == 2 &&
        _number(_named(c.$3, 'indent')) == 28 && _number(_named(c.$3, 'endIndent')) == 28;
  }

  String? _tituloDeDestinos(CollectionElement el) {
    final c = el is Expression ? _call(el) : null;
    if (c == null || c.$1 != 'Padding' || c.$2 != null || c.$3.arguments.length != 2) return null;
    final pad = _named(c.$3, 'padding'), child = _named(c.$3, 'child');
    if (pad == null || child == null || _edgeSides(pad) != (28.0, 16.0, 16.0, 10.0)) return null;
    final label = _call(child);
    if (label == null || label.$1 != 'Text' || label.$2 != null || label.$3.arguments.length != 2 ||
        _named(label.$3, 'style')?.toSource() != 'Theme.of(context).textTheme.titleSmall') {
      return null;
    }
    return _string(_positional(label.$3, 0));
  }

  /// Abre map só quando a função devolve exatamente o texto e os ícones do registo.
  List<(String, String, String?)>? _destinosDoMapa(Expression expr, CompilationUnit unit) {
    if (expr is! MethodInvocation || expr.methodName.name != 'map' || expr.operator?.lexeme != '.' ||
        expr.argumentList.arguments.length != 1) {
      return null;
    }
    final target = expr.target, f = expr.argumentList.arguments.single;
    if (target is! SimpleIdentifier || f is! FunctionExpression || f.body.isAsynchronous) return null;
    final list = _listaConstanteVisivel(target, unit);
    final param = f.parameters?.parameters.singleOrNull?.name?.lexeme;
    final value = _onlyReturn(f);
    final dest = value == null ? null : _call(value);
    if (list == null || param == null || value == null || !_construtorSemPrefixo(value, 'NavigationDrawerDestination') ||
        dest == null || dest.$2 != null || dest.$3.arguments.length != 3) {
      return null;
    }
    String? field(Expression? e) => e is PrefixedIdentifier && e.prefix.name == param ? e.identifier.name : null;
    final label = _named(dest.$3, 'label');
    final t = label == null ? null : _call(label);
    if (label == null || !_construtorSemPrefixo(label, 'Text') || t == null || t.$2 != null || t.$3.arguments.length != 1) return null;
    final caption = field(_positional(t.$3, 0)), icon = field(_named(dest.$3, 'icon')), selected = field(_named(dest.$3, 'selectedIcon'));
    if (caption == null || icon == null || selected == null) return null;

    final items = <(String, String, String?)>[];
    for (final element in list.elements) {
      final c = element is Expression ? _call(element) : null;
      if (element is! Expression || c == null || c.$2 != null || !_construtorSemPrefixo(element, c.$1)) return null;
      final cls = unit.declarations.whereType<ClassDeclaration>().where((d) => d.namePart.typeName.lexeme == c.$1).singleOrNull;
      final ctor = cls?.body.members.whereType<ConstructorDeclaration>().where((v) => v.name == null).singleOrNull;
      if (ctor == null || ctor.constKeyword == null || ctor.factoryKeyword != null || ctor.initializers.isNotEmpty ||
          ctor.redirectedConstructor != null || ctor.body is! EmptyFunctionBody) {
        return null;
      }
      final args = c.$3.arguments, params = ctor.parameters.parameters;
      if (args.length != params.length || args.any((v) => v is NamedArgument)) return null;
      final fields = <String, Expression>{};
      for (final (i, p) in params.indexed) {
        if (p is! FieldFormalParameter || p.isNamed || p.isOptionalPositional) return null;
        fields[p.name.lexeme] = args[i].argumentExpression;
      }
      final text = _string(fields[caption]);
      final normal = _iconeDoDestino(fields[icon]), active = _iconeDoDestino(fields[selected]);
      if (text == null || normal == null || active == null) return null;
      items.add((text, normal, active));
    }
    return items;
  }

  String? _iconeDoDestino(Expression? e) {
    final c = e == null ? null : _call(e);
    if (e == null || !_construtorSemPrefixo(e, 'Icon') || c == null || c.$2 != null || c.$3.arguments.length != 1) return null;
    final icon = _positional(c.$3, 0);
    return icon is PrefixedIdentifier && icon.prefix.name == 'Icons' ? icon.identifier.name : null;
  }
}
