// A barra do Scaffold e o SliverAppBar ligados aos componentes que já existem
// (m4-importador-1-2-24; casos do material_ui_example medidos a 15/12/2026).
part of 'flutter_import.dart';

extension _Barra on _Converter {
  /// O `leading:` da AppBar que é só o botão da gaveta dentro de um Builder (o contexto de
  /// baixo do Scaffold): `Builder(builder: (context) { return IconButton(icon: Icon(Icons.menu),
  /// onPressed: () { Scaffold.of(context).openDrawer(); }, …); })`. É o mesmo botão que o
  /// TDrawer põe na barra; a gaveta converte-se e o botão vem com ela. Outro ícone, outro
  /// construtor do IconButton ou outra coisa no onPressed: não é (fica como estava).
  bool leadingOpensDrawer(Expression? leading) {
    final b = leading == null ? null : _call(leading);
    if (b == null || b.$1 != 'Builder' || b.$2 != null) return false;
    final f = _named(b.$3, 'builder');
    if (f is! FunctionExpression) return false;
    final ps = f.parameters?.parameters ?? const <FormalParameter>[];
    final ctx = ps.length == 1 ? ps.single.name?.lexeme : null;
    if (ctx == null) return false;
    // (um bloco só com o return: outras instruções antes podiam fazer mais coisas)
    final body = f.body;
    if (body is BlockFunctionBody && body.block.statements.length != 1) return false;
    final ret = _returned(body);
    final ib = ret == null ? null : _call(ret);
    if (ib == null || ib.$1 != 'IconButton' || ib.$2 != null) return false;
    if (_iconName(_named(ib.$3, 'icon')) != 'menu') return false;
    final press = _named(ib.$3, 'onPressed');
    if (press is! FunctionExpression || (press.parameters?.parameters.isNotEmpty ?? true)) return false;
    final pb = press.body;
    final call = switch (pb) {
      ExpressionFunctionBody(:final expression) => expression,
      BlockFunctionBody(:final block) when block.statements.length == 1 && block.statements.single is ExpressionStatement =>
        (block.statements.single as ExpressionStatement).expression,
      _ => null,
    };
    return call != null && text(call) == 'Scaffold.of($ctx).openDrawer()';
  }

  /// Um SliverAppBar que não se mexe mas tem botões (`actions: [IconButton(…)]`): também vai para
  /// o TScrollHeader (shSmall, que rola com a lista como o SliverAppBar sem pinned). Na faixa do
  /// título as ações perdiam-se (o FormAppBarExample7 do material_ui).
  bool sliverBarHasActions(ArgumentList a) {
    final actions = _named(a, 'actions');
    return actions is ListLiteral && actions.elements.isNotEmpty;
  }
}
