// As variantes literais que sobraram da m4-importador-1-1-33 (m4-importador-1-2-5, DECISÃO do Líder de 13/12):
// o IndexedStack e o VerticalDivider passam a componentes nativos; o Badge no ícone de um destino da barra de
// navegação passa ao Badge do TNavItem.
part of 'flutter_import.dart';

extension _Variantes on _Converter {
  /// `IndexedStack(index: i, children: [a, b, …])` que se pode converter: só o índice, os filhos numa lista
  /// escrita (sem `for`, `if` nem `...`) e, no máximo, a chave e um alinhamento ao meio.
  bool indexedStackOk(Expression e) {
    final c = _call(e);
    if (c == null || c.$2 != null) return false;
    for (final a in c.$3.arguments) {
      if (a is! NamedArgument || !const {'index', 'children', 'key', 'alignment'}.contains(a.name.lexeme)) {
        return false;
      }
    }
    final align = _named(c.$3, 'alignment');
    if (align != null && text(align) != 'Alignment.center' && text(align) != 'AlignmentDirectional.topStart') {
      return false;
    }
    final kids = _named(c.$3, 'children');
    return _named(c.$3, 'index') != null &&
        kids is ListLiteral &&
        kids.elements.isNotEmpty &&
        kids.elements.every((x) => x is Expression);
  }

  /// O [indexedStackOk] num painel de estados ([_branchPanel]): um componente por filho, todos criados (o
  /// estado de cada um fica, como no IndexedStack), e só o do índice à vista. Um índice fora da lista não mostra
  /// nenhum, como no Flutter. A altura do painel é a do filho à vista; no Flutter era a do maior (nota).
  Map<String, Object?> indexedStack(Expression e, {required bool row}) {
    final c = _call(e)!;
    final index = text(_named(c.$3, 'index')!);
    final kids = (_named(c.$3, 'children')! as ListLiteral).elements.cast<Expression>().toList();
    todos.add(
      'O IndexedStack passou a um painel de estados: mostra o filho de índice ${_Fonte._notaSegura(index)} e os outros ficam '
      'criados, escondidos. A altura é a do filho à vista (no Flutter era a do maior).',
    );
    return _branchPanel(
      [for (var k = 0; k < kids.length; k++) ('($index) == $k', () => conv(kids[k], row: row))],
      row: row,
      hint: 'Pagina',
      recusado: fonte(_named(c.$3, 'index')!, _Grau.escopo, onde: 'IndexedStack.index') == null,
    );
  }

  /// `VerticalDivider(width:, thickness:, color:)` numa linha: um painel com a largura do divisor (16 por
  /// omissão), esticado na altura da linha, com a linha (1 px) ao meio, como o Divider ao contrário.
  Map<String, Object?> verticalDivider(Expression e) {
    final a = _call(e)!.$3;
    final dw = _number(_named(a, 'width')) ?? 16;
    final thick = _number(_named(a, 'thickness')) ?? 1;
    final line = <String, Object?>{
      'type': 'TPanel',
      'name': unique('Divider'),
      'props': <String, Object?>{
        'Caption': '',
        'BevelOuter': 'bvNone',
        'Width': _Converter._whole(thick),
        'AlignSelf': 'asStretch',
        'Color': color(_named(a, 'color')) ?? 'clOutlineVariant',
      },
    };
    converted++;
    return <String, Object?>{
      'type': 'TFlowPanel',
      'name': unique('Divisor'),
      'props': <String, Object?>{
        'Direction': 'fdRow',
        'Padding': 0,
        'Gap': 0,
        'AlignItems': 'faStretch',
        'Justify': 'fjCenter',
        'Width': _Converter._whole(dw),
        'AlignSelf': 'asStretch',
        // (com o AutoSize de omissão encolhia à linha)
        'AutoSize': false,
      },
      'children': [line],
    };
  }

  /// `Badge(label: Text(x), child: Icon(…))` ou `Badge.count(count: n, child: Icon(…))` no ícone de um destino da
  /// barra de navegação: o ícone de dentro e o texto do Badge do TNavItem, escrito ([text]) ou calculado ([value],
  /// para o _updateTexts, pela barreira do texto-fonte: [badgeCode]). null noutra forma: o ponto sem rótulo, o
  /// isLabelVisible, outras cores ou tamanhos (o TNavItem não os tem), e aí a barra fica como estava.
  ({Expression icon, String? text, Expression? value})? navBadge(Expression? e) {
    final c = e == null ? null : _call(e);
    if (c == null || c.$1 != 'Badge') return null;
    for (final a in c.$3.arguments) {
      if (a is! NamedArgument || !const {'key', 'label', 'count', 'child'}.contains(a.name.lexeme)) return null;
    }
    final child = _named(c.$3, 'child');
    if (child == null) return null;
    final Expression? value;
    if (c.$2 == 'count') {
      value = _named(c.$3, 'count');
    } else if (c.$2 == null) {
      final label = _named(c.$3, 'label');
      final lc = label == null ? null : _call(label);
      if (lc == null || lc.$1 != 'Text' || lc.$2 != null || lc.$3.arguments.length != 1) return null;
      value = _positional(lc.$3, 0);
    } else {
      return null;
    }
    if (value == null) return null;
    if (value is IntegerLiteral) return (icon: child, text: '${value.value}', value: null);
    final written = value is SimpleStringLiteral ? value.value : null;
    if (written != null) return (icon: child, text: written, value: null);
    return (icon: child, text: null, value: value);
  }

  /// O código do Badge calculado de [navBadge] ([value]) para o _updateTexts, pela barreira do texto-fonte;
  /// null se foi recusado (o Badge fica como no desenho).
  String? badgeCode(Expression value, {required String onde}) {
    final cod = fonte(value, _Grau.escopo, onde: onde);
    return cod == null ? null : "'\${$cod}'";
  }

  /// O TIcon aceita também a cor e o tamanho do ícone de dentro.
  bool iconBadgeOk(Expression e) {
    final b = navBadge(e);
    final ic = b == null ? null : _call(b.icon);
    return ic != null && ic.$1 == 'Icon' && ic.$2 == null && _positional(ic.$3, 0) != null;
  }

  /// O TIconButton recebe o distintivo e o ícone. Um rótulo, uma decoração ou um
  /// tamanho que o botão não consegue reproduzir precisa do widget original.
  bool buttonBadgeNeedsHost(Expression? icon) {
    if (icon == null || _call(icon)?.$1 != 'Badge') return false;
    final badge = navBadge(icon);
    final child = badge == null ? null : _call(badge.icon);
    return child == null || child.$1 != 'Icon' || child.$2 != null ||
        child.$3.arguments.length != 1 || _positional(child.$3, 0) == null;
  }

  /// Um host não pode ocupar o lugar de uma ação na barra do formulário.
  /// Conserva o Scaffold quando a sua AppBar precisa de um distintivo personalizado.
  bool appBarBadgeNeedsHost(Expression? appBar) {
    if (appBar is SimpleIdentifier) appBar = localWidgets[appBar.name];
    final bar = appBar == null ? null : _call(appBar);
    if (bar == null || bar.$1 != 'AppBar') return false;
    bool needsHost(Expression? action) {
      if (action == null) return false;
      final c = _call(action);
      if (c == null) return false;
      if (c.$1 == 'Padding' || c.$1 == 'Tooltip') return needsHost(_named(c.$3, 'child'));
      return c.$1 == 'IconButton' && buttonBadgeNeedsHost(_named(c.$3, 'icon'));
    }

    final actions = _named(bar.$3, 'actions');
    return needsHost(_named(bar.$3, 'leading')) ||
        (actions is ListLiteral && actions.elements.whereType<Expression>().any(needsHost));
  }

  /// Aplica o mesmo texto fixo ou calculado ao TIcon e ao TIconButton.
  Map<String, Object?> iconBadge(({Expression icon, String? text, Expression? value}) b, Map<String, Object?> m) {
    final props = <String, Object?>{...m['props']! as Map<String, Object?>};
    if (b.text case final t?) {
      props['Badge'] = t;
    } else {
      final n = lowerFirst(m['name']! as String);
      if (badgeCode(b.value!, onde: '$n.badge') case final cod?) updates.add('$n.badge = $cod;');
    }
    return {...m, 'props': props};
  }
}
