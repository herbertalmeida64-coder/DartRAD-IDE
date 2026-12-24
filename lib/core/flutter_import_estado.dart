// m4-importador-1-2-4 (L4 das bibliotecas de estado): os builders que escolhem pelo estado. O L3
// (BlocBuilder, Consumer, Selector e StoreConnector cujo corpo é uma árvore sem escolher) está no
// _convWidget; aqui ficam os ramos do corpo e as variáveis do builder, partilhadas com o
// ValueListenableBuilder da fatia A ([builderFields]).
part of 'flutter_import.dart';

/// As variáveis de um builder como campos do formulário: as declarações, as atribuições (para o
/// _updateTexts), os nomes, os tipos conhecidos e, quando alguma não pode ser campo, o porquê.
typedef _BuilderFields = ({
  List<String> fields,
  List<String> assigns,
  List<String> names,
  Map<String, String> types,
  String? why,
  List<String> guarded,
});

/// Onde estavam as listas de código do conversor antes de uma tentativa (o varrimento de [_EstadoL4.lidaForaDoRamo]).
typedef _Marcas = ({
  int extra,
  int upd,
  int create,
  int initial,
  int start,
  int loaders,
  int loaderCalls,
  int cardCode,
});

/// Os métodos que uma guarda pura pode chamar (m4-importador-1-3-4, fatia A; regra da Segurança): só leituras.
const _metodosPuros = {'contains', 'startsWith', 'endsWith', 'toString'};

/// Se a guarda [e] de uma variável do builder é PURA (fatia A, regras do Líder e da Segurança): identificadores e
/// cadeias de propriedades a partir de [roots] (o estado e os parâmetros do builder, e as variáveis de cima),
/// literais, operadores, parênteses, `!` de null e, das chamadas, só as de [_metodosPuros] sobre o que é puro.
/// Reavaliá-la no _updateTexts não pode mudar nada: uma chamada de função, um getter fora dessas cadeias, uma
/// cascata, uma atribuição, ++/--, await, um construtor ou uma closure tiram a variável do L4 (fica no host).
bool _guardaPura(Expression e, Set<String> roots) {
  bool pura(Expression? x) => x != null && _guardaPura(x, roots);
  return switch (e) {
    ParenthesizedExpression(:final expression) => pura(expression),
    BooleanLiteral() || IntegerLiteral() || DoubleLiteral() || NullLiteral() || SimpleStringLiteral() => true,
    SimpleIdentifier(:final name) => roots.contains(name),
    PrefixedIdentifier(:final prefix) => roots.contains(prefix.name),
    PropertyAccess(:final target) => pura(target),
    PrefixExpression(:final operator, :final operand) =>
      (operator.lexeme == '!' || operator.lexeme == '-') && pura(operand),
    PostfixExpression(:final operator, :final operand) => operator.lexeme == '!' && pura(operand),
    BinaryExpression(:final leftOperand, :final rightOperand) => pura(leftOperand) && pura(rightOperand),
    ConditionalExpression(:final condition, :final thenExpression, :final elseExpression) =>
      pura(condition) && pura(thenExpression) && pura(elseExpression),
    MethodInvocation(:final target, :final methodName, :final argumentList, :final typeArguments) =>
      _metodosPuros.contains(methodName.name) &&
          typeArguments == null &&
          pura(target) &&
          argumentList.arguments.every((a) => a is! NamedArgument && pura(a.argumentExpression)),
    _ => false,
  };
}

/// Os ramos do corpo de um builder de estado (condição em código ou null = "senão") e as variáveis
/// dele como campos: ver [_EstadoL4.stateBranches].
typedef _StateL4 = ({List<(Expression?, Expression)> branches, _BuilderFields fields, String source});

/// O que tira um builder de estado do L4 (fica no host): um `is` (no Flutter promove o estado; o
/// campo do formulário, como `_bloc.state`, não promove), um switch (os padrões promovem), um `for`
/// numa lista ou outra função que desenha pelo estado (um itemBuilder, um `.map`). Os eventos
/// (`onPressed: () {…}`) são código e saltam-se, como no [_BranchFinder].
class _StateBlocker extends RecursiveAstVisitor<void> {
  bool found = false;

  @override
  void visitFunctionExpression(FunctionExpression node) {
    final p = node.parent;
    if (p is NamedArgument && p.name.lexeme.startsWith('on')) return;
    found = true;
  }

  @override
  void visitIsExpression(IsExpression node) => found = true;

  @override
  void visitSwitchExpression(SwitchExpression node) => found = true;

  @override
  void visitSwitchStatement(SwitchStatement node) => found = true;

  @override
  void visitForElement(ForElement node) => found = true;

  @override
  void visitForStatement(ForStatement node) => found = true;
}

/// Os contentores do runtime que constroem um filho escondido: o TAnimatedPanel com duração põe cada filho num
/// AnimatedSwitcher, que conserva o filho que sai (o `_buildControl(context, switching: true)` do dartrad.dart).
/// Os outros só constroem os filhos à vista (_showsIn). O teste-guarda do importador_l4_variavel_depois_guarda_test
/// falha se o runtime ganhar outro sítio assim fora desta lista.
const _constroemEscondidos = {'TAnimatedPanel'};

/// Se um pedaço de código gerado lê algum de [nomes] como o campo do formulário (fatia A da m4-importador-1-4-4,
/// o varrimento com escopo): não conta um nome que é parâmetro ou local do próprio escopo (o parâmetro de um
/// cartão, `Widget _buildX(String url)`), nem o nome de um membro de outro objeto (`a.nome`, `a.nome()`). Uma
/// chamada `nome()` sem alvo é uma leitura (o campo pode ser uma função) e conta, salvo se `nome` é declarado dentro
/// da linha (um parâmetro, uma local ou uma função local).
class _LeituraDoCampo extends RecursiveAstVisitor<void> {
  _LeituraDoCampo(this.nomes);
  final Set<String> nomes;
  bool found = false;

  static Iterable<String> _params(FormalParameterList? ps) =>
      ps?.parameters.map((p) => p.name?.lexeme).whereType<String>() ?? const [];

  bool _sombra(SimpleIdentifier node) {
    for (AstNode? a = node.parent; a != null; a = a.parent) {
      final ps = switch (a) {
        FunctionExpression(:final parameters) => _params(parameters),
        MethodDeclaration(:final parameters) => _params(parameters),
        FunctionDeclaration(:final functionExpression) => _params(functionExpression.parameters),
        ConstructorDeclaration(:final parameters) => _params(parameters),
        _ => const <String>[],
      };
      if (ps.contains(node.name)) return true;
      if (a is Block &&
          (a.statements.whereType<VariableDeclarationStatement>().any(
                (s) => s.variables.variables.any((v) => v.name.lexeme == node.name),
              ) ||
              a.statements.whereType<FunctionDeclarationStatement>().any(
                (s) => s.functionDeclaration.name.lexeme == node.name,
              ))) {
        return true;
      }
      // (o `catch (e, st)` declara os dele: o `_fbError = e;` do _fbLoad não lê a variável `e` do builder; o lote 93
      // pôs assim no host o FormReferenceEntry de uma app real)
      if (a is CatchClause &&
          (a.exceptionParameter?.name.lexeme == node.name || a.stackTraceParameter?.name.lexeme == node.name)) {
        return true;
      }
      if (a is ForStatement || a is ForElement) {
        final parts = a is ForStatement ? a.forLoopParts : (a as ForElement).forLoopParts;
        if (parts is ForEachPartsWithDeclaration && parts.loopVariable.name.lexeme == node.name) return true;
        if (parts is ForPartsWithDeclarations && parts.variables.variables.any((v) => v.name.lexeme == node.name)) {
          return true;
        }
      }
    }
    return false;
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (found || !nomes.contains(node.name)) return;
    final p = node.parent;
    if (p is PrefixedIdentifier && identical(p.identifier, node)) return;
    if (p is PropertyAccess && identical(p.propertyName, node)) return;
    // (`a.nome()`: um membro de outro objeto; `nome()` sem alvo conta, como qualquer leitura)
    if (p is MethodInvocation && identical(p.methodName, node) && p.target != null) return;
    if (_sombra(node)) return;
    found = true;
  }
}

/// Se [linha] (código gerado: um membro ou uma instrução) lê algum de [nomes] como o campo do formulário, com
/// escopo ([_LeituraDoCampo]): só se desconta um uso que resolve a uma declaração DENTRO da linha (um parâmetro, uma
/// local, a variável de um for); o mesmo nome lido noutro sítio da linha conta. O `nome:` de um argumento é um
/// rótulo e não conta; o valor (`x: nome`) conta. Uma linha que não se analisa conta (fatia A da m4-importador-1-4-4,
/// condições da Segurança ao escopo do nome).
bool leituraDoCampo(String linha, Set<String> nomes) {
  for (final envolto in ['class _V {\n$linha\n}', 'void _v() {\n$linha\n}']) {
    final r = parseString(content: envolto, throwIfDiagnostics: false);
    if (r.errors.isNotEmpty) continue;
    final v = _LeituraDoCampo(nomes);
    r.unit.accept(v);
    return v.found;
  }
  return true;
}

extension _EstadoL4 on _Converter {
  /// As variáveis [locals] de um builder ([what]: o nome do widget, para o comentário) como campos do
  /// formulário, sem efeitos: quem chama regista os tipos e os nomes quando a conversão vinga. Uma
  /// variável com um widget, sem valor ou com o nome de outra do ecrã dá o porquê em `why`.
  ///
  /// Com [guards] (fatia A da m4-importador-1-3-4), uma variável declarada depois de returns antecipados é
  /// atribuída só com as guardas deles negadas, cada uma entre parênteses e pela barreira do texto-fonte
  /// (`if (!(g1) && !(g2)) v = …;`): a conta corre quando o Flutter a corria. As guardas têm de ser puras
  /// ([_guardaPura], a partir de [roots] e das variáveis de cima); uma variável DENTRO de um ramo
  /// (`if (x) { final v = …; return …; }`) fica no host, como antes. `guarded` diz os nomes guardados.
  _BuilderFields builderFields(
    List<VariableDeclarationStatement> locals,
    String what, {
    Map<VariableDeclarationStatement, List<(Expression, bool)>> guards = const {},
    Set<String> roots = const {},
  }) {
    _BuilderFields fail(String why) =>
        (fields: const [], assigns: const [], names: const [], types: const {}, why: why, guarded: const []);
    final fields = <String>[], assigns = <String>[], names = <String>[], types = <String, String>{};
    final guarded = <String>[];
    // A árvore da guarda conserva os nomes de origem. Só o texto emitido
    // passa a usar o nome do campo quando houve uma colisão.
    final guardRoots = {...roots};
    for (final l in locals) {
      if (_Converter._widgetVars([l]).isNotEmpty) return fail('o builder guarda um widget numa variável');
      final g = guards[l] ?? const <(Expression, bool)>[];
      if (g.any((x) => x.$2)) return fail('uma variável dentro de um ramo do builder');
      if (g.any((x) => !_guardaPura(x.$1, guardRoots))) {
        return fail('uma guarda antes de uma variável do builder não é pura');
      }
      final conds = <String>[];
      for (final (c, _) in g) {
        final cod = fonte(c, _Grau.escopo, onde: '$what (guarda)', avisa: false);
        if (cod == null) return fail('uma guarda antes de uma variável do builder não passou a barreira do texto-fonte');
        conds.add('!($cod)');
      }
      final declared = l.variables.type == null ? null : text(l.variables.type!);
      for (final v in l.variables.variables) {
        final n = _builderName(v), init = v.initializer;
        final taken =
            declaredTypes.containsKey(n) ||
            buildLocals.contains(n) ||
            _builderLocals.contains(n) ||
            names.contains(n) ||
            formMembers.contains(n);
        if (init == null || taken) {
          return fail('a variável `$n` do builder ${init == null ? 'não tem valor' : 'tem o nome de outra do ecrã'}');
        }
        final inferred = _inferType(init);
        final t =
            declared ?? (inferred == null || inferred.endsWith('?') ? _resolvedNullable(init) : inferred) ?? 'dynamic';
        names.add(n);
        guardRoots.add(v.name.lexeme);
        fields.add('${t == 'dynamic' || t.endsWith('?') ? '' : 'late '}$t $n; // era uma variável do builder do $what');
        // (a atribuição vai para o _updateTexts: o valor pela barreira do texto-fonte; recusado, o
        // builder fica no host, que um campo `late` sem valor rebentava ao ler)
        final cod = fonte(init, _Grau.escopo, onde: '$what.$n', avisa: false);
        if (cod == null) return fail('o valor da variável `$n` do builder não passou a barreira do texto-fonte');
        if (conds.isEmpty) {
          assigns.add('$n = $cod;');
        } else {
          // (só quando o Flutter chegava aqui: as guardas de cima todas falsas)
          assigns.add('if (${conds.join(' && ')}) $n = $cod;');
          guarded.add(n);
        }
        if (t != 'dynamic') types[n] = t;
      }
    }
    return (fields: fields, assigns: assigns, names: names, types: types, why: null, guarded: guarded);
  }

  /// Os ramos do corpo de um builder de estado [fn] (L4) e as variáveis dele como campos, sem
  /// efeitos (a guarda do caso). O corpo é uma árvore, `{ return árvore; }` ou returns antecipados
  /// (`if (state.loading) return A; return B;`). Uma variável depois de uma guarda calcula-se só quando
  /// ela deixa passar (`10 ~/ n` depois de `if (n == 0) return …`): o campo atribui-se com as guardas
  /// negadas ([builderFields] com os guards, fatia A da m4-importador-1-3-4). Null se fica no host (ver
  /// [_StateBlocker]); com variáveis, também se uma condição de um ramo não passa a barreira (o painel
  /// recusado deixava os campos e as atribuições).
  _StateL4? stateBranches(
    FunctionExpression fn,
    String what,
  ) {
    final body = fn.body;
    final locals = <VariableDeclarationStatement>[];
    final guards = <VariableDeclarationStatement, List<(Expression, bool)>>{};
    final List<(Expression?, Expression)>? branches;
    if (body is ExpressionFunctionBody) {
      branches = [(null, body.expression)];
    } else if (body is BlockFunctionBody) {
      branches = earlyReturns(body.block, locals: locals, guards: guards);
    } else {
      branches = null;
    }
    if (branches == null) return null;
    final blocker = _StateBlocker();
    body.accept(blocker);
    if (blocker.found) return null;
    if (locals.isNotEmpty &&
        branches.any((b) => b.$1 != null && fonte(b.$1!, _Grau.escopo, onde: 'condição de um ramo', avisa: false) == null)) {
      return null;
    }
    // (as guardas leem a partir do estado (o 2.º parâmetro do builder); o context e o child não contam)
    final ps = fn.parameters?.parameters.map((p) => p.name?.lexeme ?? '_').toList() ?? const <String>[];
    final roots = {if (ps.length > 1 && ps[1] != '_') ps[1]};
    // O teste da guarda não deve alterar o texto que irá para o host.
    final before = src;
    try {
      if (!_renameBuilderLocals(fn, locals)) return null;
      final fields = builderFields(locals, what, guards: guards, roots: roots);
      if (fields.why != null) return null;
      return (branches: branches, fields: fields, source: src);
    } finally {
      src = before;
    }
  }

  /// Converte os ramos de um builder de estado e regista as variáveis dele como campos (refeitos no
  /// _updateTexts, antes dos ramos, com o estado já trocado pelo campo do formulário).
  /// Null quando uma variável guardada (fatia A) aparece fora do sítio onde o Flutter a lia: o campo é
  /// `late` e só tem valor quando as guardas deixam passar. Pode aparecer na declaração, na atribuição, na
  /// cadeia que escolhe o ramo e nas linhas embrulhadas no `if (estado == i)` do ramo (e nos eventos, que
  /// só correm com o ramo à vista); noutro sítio (o OnCreate, o molde de um item, um cartão, um loader)
  /// rebentava. Quem chama desfaz tudo e põe o builder no host.
  Map<String, Object?>? stateTree(_StateL4 l4, bool row) {
    src = l4.source;
    final marca = marcas();
    extraMembers.addAll(l4.fields.fields);
    updates.addAll(l4.fields.assigns);
    declaredTypes.addAll(l4.fields.types);
    _builderLocals.addAll(l4.fields.names);
    final b = l4.branches;
    final m = b.length == 1 ? conv(b.single.$2, row: row) : _branches(b, row: row);
    // (todas as variáveis, não só as guardadas: as de antes do 1.º if também só têm valor depois do 1.º
    // _updateTexts, e no OnCreate ou no molde de um item ficavam sem ele; regra da Segurança, 18/12)
    final ok = {...l4.fields.fields, ...l4.fields.assigns};
    return lidaForaDoRamo(l4.fields.names, marca, ok, guardados: l4.fields.guarded, arvore: m) ? null : m;
  }

  /// As listas de código do conversor agora, para o [lidaForaDoRamo] ver só o que a tentativa acrescentou.
  _Marcas marcas() => (
    extra: extraMembers.length,
    upd: updates.length,
    create: createLines.length,
    initial: initialLines.length,
    start: startLines.length,
    loaders: loaders.length,
    loaderCalls: loaderCalls.length,
    cardCode: cardCode.length,
  );

  /// Se alguma das variáveis [names] de um builder (campos que só têm valor depois de o _updateTexts as
  /// atribuir, e só quando as guardas deixam) é lida no que a tentativa acrescentou desde [m] FORA do sítio
  /// onde o Flutter a lia: nos membros, no OnCreate (createLines, com os moldes dos itens), nas linhas do
  /// arranque, nos loaders, nos cartões em código, ou numa linha do _updateTexts que não é a cadeia que
  /// escolhe o ramo nem as linhas embrulhadas no `if (estado == i)` do ramo. As linhas do _updateTexts e os
  /// cartões em código (funções chamadas pelo _updateTexts, no _put) só contam para os [guardados]: uma
  /// variável sem guarda atribui-se sempre, antes do resto do _updateTexts (um builder com um só ramo deixa as
  /// linhas dele sem embrulho). Cada linha lê-se com escopo ([leNoEscopo]): o mesmo nome como parâmetro ou
  /// local de um cartão ou de um método, ou como propriedade, não conta. [ok]: as declarações e as atribuições.
  /// Os eventos (handlers) não contam: só correm com o ramo à vista. (fatia A da m4-importador-1-3-4; o mesmo
  /// varrimento no FutureBuilder, um LOW que já lá estava)
  ///
  /// O builder de um host (`hostX.builder = (context) => …`) conta como um evento (proposta (a) da fatia A, sim
  /// da Segurança a 18/12): o runtime chama-o no createWidget do host, e os contentores só constroem os filhos à
  /// vista (_showsIn), por isso um host escondido, de um ramo ou dentro dele, não o corre. A exceção é DEFENSIVA
  /// e estreita (b): fica «fora», e tudo vai para o host, o host que é a raiz de um ramo, lê uma variável GUARDADA
  /// e tem por pai um contentor que constrói filhos escondidos ([_constroemEscondidos]: o TAnimatedPanel, que
  /// conserva o filho que sai num AnimatedSwitcher); sem o pai no desenho, também (conservador). «Raiz de um
  /// ramo» é qualquer host cujo Visible não é constante verdadeiro: Visible falso no desenho, ou atribuído em
  /// qualquer sítio do código (de qualquer ramo, também de fora deste builder). [arvore]: o que a tentativa
  /// converteu, para ver o Visible e o pai no desenho.
  bool lidaForaDoRamo(
    Iterable<String> names,
    _Marcas m,
    Set<String> ok, {
    Iterable<String> guardados = const [],
    Map<String, Object?>? arvore,
  }) {
    if (names.isEmpty) return false;
    // (o filtro rápido pelo texto, também `'$v'` num texto; depois a leitura com escopo pelo analisador)
    RegExp filtro(Iterable<String> ns) => RegExp('(?<![\\w.])(${ns.map(RegExp.escape).join('|')})(?![\\w\$])');
    final reads = filtro(names);
    final readsG = guardados.isEmpty ? null : filtro(guardados);
    bool le(String x, RegExp f, Iterable<String> ns) => f.hasMatch(x) && leNoEscopo(x, ns.toSet());
    final ramo = RegExp(r'^(// Ramo à vista |if \(estado\w* == \d+\) \{|\w+\.visible = estado\w* == \d+;$)');
    final hostBuilder = RegExp(r'^(\w+)\.builder = \(context\) =>');
    final todoCodigo = [...updates, ...createLines, ...initialLines, ...startLines, ...cardCode].join('\n');
    // Os antepassados de [nome] no desenho do que a tentativa converteu, do pai para cima (null: não está lá).
    List<Map<String, Object?>>? antepassados(Map<String, Object?>? c, String nome) {
      if (c == null) return null;
      for (final k in (c['children'] as List?)?.cast<Map<String, Object?>>() ?? const <Map<String, Object?>>[]) {
        if (k['name'] == nome) return [c];
        final p = antepassados(k, nome);
        if (p != null) return [...p, c];
      }
      return null;
    }

    bool escondidoNoDesenho(Map<String, Object?>? c, String nome) {
      if (c == null) return false;
      if (c['name'] == nome && (c['props'] as Map?)?['Visible'] == false) return true;
      return ((c['children'] as List?)?.cast<Map<String, Object?>>() ?? const <Map<String, Object?>>[])
          .any((k) => escondidoNoDesenho(k, nome));
    }

    // A exceção DEFENSIVA (b): o host raiz de um ramo (Visible não constante) com um ANTEPASSADO que constrói filhos
    // escondidos ([_constroemEscondidos]); sem nenhum, o builder dele é um evento e converte.
    bool raizArriscada(String v) {
      final nome = v.isEmpty ? v : v[0].toUpperCase() + v.substring(1);
      final raiz = RegExp('(?<![\\w.])${RegExp.escape(v)}\\.visible = ').hasMatch(todoCodigo) ||
          escondidoNoDesenho(arvore, nome);
      if (!raiz) return false;
      return (antepassados(arvore, nome) ?? const []).any((a) => _constroemEscondidos.contains(a['type']));
    }

    bool foraDoRamo(String x) {
      if (ok.contains(x) || !le(x, reads, names)) return false;
      final h = hostBuilder.firstMatch(x);
      if (h == null) return true;
      // (o builder de um host: um evento, salvo a raiz arriscada que lê uma guardada)
      return readsG != null && le(x, readsG, guardados) && raizArriscada(h[1]!);
    }

    final fora = [
      ...extraMembers.sublist(m.extra),
      ...createLines.sublist(m.create),
      ...initialLines.sublist(m.initial),
      ...startLines.sublist(m.start),
      ...loaders.sublist(m.loaders),
      ...loaderCalls.sublist(m.loaderCalls),
    ];
    if (fora.any(foraDoRamo)) return true;
    // (e) Um cartão em código que lê uma variável (com escopo: o parâmetro com o mesmo nome não conta) só fica
    // «dentro» se TODAS as chamadas dele estão no _updateTexts (o _put), DEPOIS da atribuição da variável, e,
    // para uma guardada, dentro do `if (estado == i)` de um ramo. Outra chamada, ou nenhuma, é «fora».
    final upd = updates.sublist(m.upd);
    int atribuicao(String v) {
      final a = RegExp('(?<![\\w.])${RegExp.escape(v)} = ');
      return upd.indexWhere((u) => ok.contains(u) && a.hasMatch(u));
    }

    final outros = [...fora, ...cardCode.sublist(m.cardCode)];
    for (final c in cardCode.sublist(m.cardCode)) {
      if (ok.contains(c) || !reads.hasMatch(c)) continue;
      final lidas = [for (final v in names) if (leNoEscopo(c, {v})) v];
      if (lidas.isEmpty) continue;
      final fn = RegExp(r'^\s*(?:///[^\n]*\n\s*)*\w+(?:<[^>]*>)?\??\s+(\w+)\s*\(').firstMatch(c)?[1];
      if (fn == null) return true;
      final chama = RegExp('(?<![\\w.])${RegExp.escape(fn)}\\(');
      if (outros.any((x) => !identical(x, c) && chama.hasMatch(x))) return true;
      final idx = [for (var i = 0; i < upd.length; i++) if (chama.hasMatch(upd[i])) i];
      if (idx.isEmpty) return true;
      for (final v in lidas) {
        final a = atribuicao(v);
        if (a < 0 || idx.any((i) => i < a)) return true;
        if (guardados.contains(v) && idx.any((i) => !upd[i].startsWith('if (estado'))) return true;
      }
    }
    if (readsG == null) return false;
    return upd.any((u) => !ok.contains(u) && !ramo.hasMatch(u) && le(u, readsG, guardados));
  }

  /// Se [linha] lê algum de [nomes] como o campo do formulário, pelo analisador ([_LeituraDoCampo]): lida como
  /// membro de uma classe e, se não der, como instrução de uma função. Sem análise possível, conta (conservador).
  bool leNoEscopo(String linha, Set<String> nomes) => leituraDoCampo(linha, nomes);

  /// O que uma tentativa de converter um builder de estado muda no conversor, para a desfazer inteira
  /// (fatia A da m4-importador-1-3-4: o [stateTree] recusado). Como o recuo da B1 e do L3.
  void Function() estadoFoto() {
    final nUpdates = updates.length, nCreate = createLines.length, nTodos = todos.length;
    final nRoots = hostRoots.length, nInitial = initialLines.length, nExtra = extraMembers.length;
    final nCardCode = cardCode.length, nLoaders = loaders.length, nLoaderCalls = loaderCalls.length;
    final nStart = startLines.length;
    final src0 = src, conv0 = converted, hosted0 = hosted, hostedWidgets0 = hostedWidgets;
    final handlers0 = Map.of(handlers), stores0 = _storeConnectors;
    final subs0 = Map.of(_subs), blocs0 = Set.of(_blocTypes), watched0 = Map.of(watched);
    final services0 = Set.of(services), cards0 = Map.of(cards), rowCards0 = {...rowCards};
    final statics0 = {...cardStatics}, bodies0 = Map.of(cardBodies);
    final types0 = Map.of(declaredTypes), locals0 = {..._builderLocals};
    return () {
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
      _builderLocals
        ..clear()
        ..addAll(locals0);
    };
  }
}
