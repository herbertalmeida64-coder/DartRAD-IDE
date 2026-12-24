part of 'flutter_import.dart';

extension on _Converter {
  String? _bibliotecaDaPaginaCupertino(Expression raiz, {Set<String> outros = const {}}) {
    const pagina = 'CupertinoPageScaffold';
    const pacote = 'package:cupertino_ui/cupertino_ui.dart';
    const sdk = 'package:flutter/cupertino.dart';
    final tipos = {pagina, ...outros};
    if (!_construtorSemPrefixo(raiz.unParenthesized, pagina) ||
        topLevelNames(src).any(tipos.contains) || buildLocals.any(tipos.contains)) {
      return null;
    }
    final membros = _buildClass?.body.members;
    if (membros != null && (membros.whereType<MethodDeclaration>().any((m) => tipos.contains(m.name.lexeme)) ||
        membros.whereType<FieldDeclaration>().any((f) => f.fields.variables.any((v) => tipos.contains(v.name.lexeme))))) {
      return null;
    }
    final unidade = raiz.thisOrAncestorOfType<CompilationUnit>()!;
    final origens = unidade.directives.whereType<ImportDirective>().where((i) =>
        i.uri.endToken.next?.lexeme == ';' && const {pacote, sdk}.contains(i.uri.stringValue));
    return origens.length == 1 ? origens.single.uri.stringValue : null;
  }

  bool _fundoDoTemaCupertino(Expression raiz) {
    final origem = _bibliotecaDaPaginaCupertino(raiz);
    if (origem == null) return false;
    final doPacote = origem == 'package:cupertino_ui/cupertino_ui.dart';
    final c = _prefixoDoSdk('radCupertinoOrigem'), m = _prefixoDoSdk('radMaterialSdk');
    frameImports.add("import '$origem' as $c;");
    frameImports.add("import 'package:flutter/material.dart' as $m;");
    final paginaNativa = doPacote
        ? '$c.CupertinoPageScaffoldBackgroundColor(color: fundo, child: ${_Converter._aroundSlot})'
        : _Converter._aroundSlot;
    // O TForm usa o scaffoldBackgroundColor do Material. O tema da origem resolve o seu
    // próprio fundo neste contexto, inclusive quando a luminosidade muda em execução.
    aroundCode.add('$m.Builder(builder: (context) { final fundo = $c.CupertinoTheme.of(context).scaffoldBackgroundColor; '
        'return $m.Theme(data: $m.Theme.of(context).copyWith(scaffoldBackgroundColor: fundo), child: $paginaNativa); })');
    return true;
  }

  /// A secção que ocupa o corpo da página pinta duas superfícies. A cor das
  /// linhas não se estende ao cabeçalho nem ao espaço livre abaixo da lista.
  Map<String, Object?> _fundosDaSeccaoCupertino(Expression pagina, Expression corpo, Map<String, Object?> painel) {
    if (painel['type'] != 'TFlowPanel' && painel['type'] != 'TListSection') return painel;
    var valor = corpo.unParenthesized;
    final envolvente = _call(valor);
    final segura = envolvente?.$1 == 'SafeArea';
    if (envolvente != null && envolvente.$1 == 'SafeArea') {
      final filho = _named(envolvente.$3, 'child');
      if (filho == null || envolvente.$3.arguments.length != 1 || !_construtorSemPrefixo(valor, 'SafeArea')) return painel;
      valor = filho.unParenthesized;
    }
    final chamada = _call(valor);
    if (chamada == null || !const {'CupertinoListSection', 'CupertinoFormSection'}.contains(chamada.$1) ||
        (chamada.$2 != null && chamada.$2 != 'insetGrouped')) {
      return painel;
    }
    final tipo = chamada.$1;
    // O nome deve estar escrito sem prefixo, inclusive na forma Tipo.insetGrouped.
    final token = valor.beginToken;
    if ((token.lexeme == 'const' || token.lexeme == 'new' ? token.next?.lexeme : token.lexeme) != tipo) return painel;
    final origem = _bibliotecaDaPaginaCupertino(pagina, outros: {tipo, if (segura) 'SafeArea'});
    if (origem == null) return painel;
    final props = painel['props']! as Map<String, Object?>;
    if (painel['type'] == 'TListSection') {
      // A lista nativa já pinta o cabeçalho e as linhas. O espaço abaixo da
      // última linha pertence ao corpo, mesmo com uma cor explícita na página.
      final nome = unique('FundoSeccao');
      props['Align'] = 'alClient';
      _coresDaSeccaoCupertino(origem, exterior: nome);
      return {
        'type': 'TPanel',
        'name': nome,
        'props': <String, Object?>{'Caption': '', 'BevelOuter': 'bvNone'},
        'children': [painel],
      };
    }
    final args = chamada.$3;
    if (!args.arguments.every((a) => a is NamedArgument &&
        const {'header', 'children', 'backgroundColor'}.contains(a.name.lexeme))) {
      return painel;
    }
    final linhas = _named(args, 'children');
    final componentes = (painel['children'] as List).cast<Map<String, Object?>>();
    if (linhas is! ListLiteral || linhas.elements.isEmpty || linhas.elements.any((e) => e is! Expression)) return painel;
    final temCabecalho = _named(args, 'header') != null;
    if (componentes.length != linhas.elements.length + (temCabecalho ? 1 : 0)) return painel;
    final fundo = _named(args, 'backgroundColor');
    final cor = color(fundo, quiet: true);
    if (fundo != null && cor == null) return painel;

    final grupo = unique('Linhas');
    final inset = chamada.$2 == 'insetGrouped';
    final cabecalho = temCabecalho ? componentes.first : null;
    if (inset && tipo == 'CupertinoListSection') {
      props.addAll({'Padding': 20, 'PaddingTop': temCabecalho ? 0 : 20, 'PaddingBottom': 0});
      if (cabecalho != null && cabecalho['type'] == 'TFlowPanel') {
        (cabecalho['props']! as Map<String, Object?>)['Padding'] = 0;
      }
    }
    painel['children'] = [
      ?cabecalho,
      <String, Object?>{
        'type': 'TFlowPanel',
        'name': grupo,
        'props': <String, Object?>{
          'Padding': 0, 'Gap': props['Gap'], 'AlignItems': 'faStretch', 'AutoSize': true,
          if (inset) 'BorderRadius': 10,
        },
        'children': componentes.skip(temCabecalho ? 1 : 0).toList(),
      },
    ];
    if (cor != null) props['Color'] = cor;
    _coresDaSeccaoCupertino(origem, exterior: cor == null ? painel['name']! as String : null, linhas: grupo);
    return painel;
  }

  void _coresDaSeccaoCupertino(String origem, {String? exterior, String? linhas}) {
    final c = _prefixoDoSdk('radCupertinoOrigem'), m = _prefixoDoSdk('radMaterialSdk');
    frameImports.add("import '$origem' as $c;");
    frameImports.add("import 'package:flutter/material.dart' as $m;");
    final cores = [
      if (exterior != null) '${lowerFirst(exterior)}.color = $c.CupertinoColors.systemGroupedBackground.resolveFrom(context);',
      if (linhas != null) '${lowerFirst(linhas)}.color = $c.CupertinoColors.secondarySystemGroupedBackground.resolveFrom(context);',
    ].join(' ');
    aroundCode.add('$m.Builder(builder: (context) { $cores return ${_Converter._aroundSlot}; })');
  }

  Map<String, Object?>? _paginaCupertinoComSeletor(
    Expression raiz, ArgumentList args, Map<String, Object?> props, List<Map<String, Object?>> children,
  ) {
    final fundo = _named(args, 'backgroundColor')?.unParenthesized;
    final corpo = _named(args, 'child');
    final barra = _named(args, 'navigationBar');
    if (fundo is! IndexExpression || corpo == null || barra == null) return null;
    final mapa = fundo.target, chave = fundo.index;
    if (mapa is! SimpleIdentifier || chave is! SimpleIdentifier || mapa.name.startsWith('_') ||
        declaredTypes.containsKey(mapa.name) || buildLocals.contains(mapa.name) || buildLocals.contains(chave.name)) {
      return null;
    }
    final nav = _call(barra);
    if (nav == null || nav.$1 != 'CupertinoNavigationBar' || nav.$2 != null) return null;
    final middle = _named(nav.$3, 'middle');
    final seletor = middle == null ? null : _call(middle);
    if (seletor == null || !const {'CupertinoSegmentedControl', 'CupertinoSlidingSegmentedControl'}.contains(seletor.$1) ||
        seletor.$2 != null || _bibliotecaDaPaginaCupertino(raiz) == null) {
      return null;
    }
    final selecao = _named(seletor.$3, 'groupValue');
    if (selecao is! SimpleIdentifier || selecao.name != chave.name) return null;
    final unidade = raiz.thisOrAncestorOfType<CompilationUnit>()!;
    final lista = unidade.declarations.whereType<TopLevelVariableDeclaration>().map((d) => d.variables)
        .where((vs) => vs.variables.any((v) => v.name.lexeme == mapa.name)).firstOrNull;
    final tipo = lista?.type;
    if (tipo is! NamedType || tipo.name.lexeme != 'Map' || tipo.importPrefix != null) return null;
    final tipos = tipo.typeArguments?.arguments;
    if (tipos == null || tipos.length != 2 || tipos.last.toSource() != 'Color' ||
        tipos.first.toSource() != _inferType(chave)) {
      return null;
    }
    if (recusaFonte(fundo, _Grau.escopo) != null || !_hostable(raiz) || !integro(raiz, onde: 'página com seletor Cupertino')) return null;
    final botao = _seletorNativo(raiz, args, nav.$3, seletor.$1, seletor.$3, fundo, chave, tipos.first.toSource());
    if (botao != null) {
      props['PageStyle'] = 'psCupertino';
      props['TitleBar'] = false;
      // A barra translúcida fica sobre o corpo. Reservar espaço no topo
      // com alTop faria descer o centro do corpo metade da altura da barra.
      final medidas = botao['props']! as Map<String, Object?>;
      medidas['Width'] = props['Width'];
      medidas['Anchors'] = ['akLeft', 'akTop', 'akRight'];
      children.add(botao);
      return conv(corpo);
    }
    // O seletor vive no middle da barra. Ele e o fundo têm de ser reconstruídos
    // juntos quando o callback troca a chave do mapa. O corpo continua editável.
    final pagina = _structuredHost(raiz, corpo, unique('HostPaginaSeletor'), 'seletor que muda o fundo');
    final filho = (pagina['children']! as List).single as Map<String, Object?>;
    (filho['props']! as Map)['Align'] = 'alClient';
    _Converter._cupertinoText([filho]);
    return pagina;
  }

  // Só o setState que muda a escolha. Uma segunda ação, ou uma guarda
  // diferente do teste de null do deslizante, fica no código original.
  bool _mudaSegmento(Expression? callback, String campo) {
    if (callback is! FunctionExpression || callback.body.isAsynchronous) return false;
    final p = callback.parameters?.parameters.singleOrNull?.name?.lexeme;
    if (p == null || p == '_' || p == campo) return false;
    Statement? uma(FunctionBody b) => b is BlockFunctionBody ? b.block.statements.singleOrNull : null;
    var st = uma(callback.body);
    if (st is IfStatement && st.elseStatement == null && st.caseClause == null &&
        st.expression.toSource() == '$p != null') {
      final entao = st.thenStatement;
      st = entao is Block ? entao.statements.singleOrNull : entao;
    }
    if (st is! ExpressionStatement) return false;
    final call = st.expression;
    if (call is! MethodInvocation || call.target != null || call.methodName.name != 'setState') return false;
    final fn = call.argumentList.arguments.singleOrNull;
    if (fn is! FunctionExpression || fn.parameters?.parameters.isNotEmpty != false || fn.body.isAsynchronous) return false;
    final muda = uma(fn.body);
    return muda is ExpressionStatement && muda.expression.toSource() == '$campo = $p';
  }

  double? _margemSegmento(Expression? e) {
    if (e == null) return null;
    final chamada = _typedCall(e, 'EdgeInsets');
    if (chamada == null || chamada.$1 != 'EdgeInsets' || chamada.$2 != 'symmetric' ||
        chamada.$3.arguments.length != 1) {
      return null;
    }
    final valor = _number(_named(chamada.$3, 'horizontal'));
    return valor != null && valor.isFinite && valor >= 0 ? valor : null;
  }

  // As opções fixas tornam-se Items, na ordem do mapa, que não tem de
  // coincidir com a da enumeração. Nada é emitido antes da última validação.
  Map<String, Object?>? _seletorNativo(
    Expression raiz, ArgumentList pagina, ArgumentList barra, String tipo,
    ArgumentList args, IndexExpression fundo, SimpleIdentifier chave, String tipoChave,
  ) {
    bool so(ArgumentList a, Set<String> nomes) =>
        a.arguments.every((x) => x is NamedArgument && nomes.contains(x.name.lexeme));
    final desliza = tipo == 'CupertinoSlidingSegmentedControl';
    if (!so(pagina, {'backgroundColor', 'navigationBar', 'child'}) || !so(barra, {'middle'}) ||
        !so(args, {'groupValue', 'children', 'onValueChanged',
          if (desliza) ...{'thumbColor', 'backgroundColor', 'isMomentary'}
          else ...{'padding', 'disabledChildren', 'selectedColor'}}) ||
        _bibliotecaDaPaginaCupertino(raiz, outros: {
          tipo, 'CupertinoNavigationBar', 'Text', 'Padding', 'TextStyle', 'CupertinoColors',
        }) == null ||
        !stateFields.contains(chave.name) || !_mudaSegmento(_named(args, 'onValueChanged'), chave.name)) {
      return null;
    }
    final unit = raiz.thisOrAncestorOfType<CompilationUnit>()!;
    final en = unit.declarations.whereType<EnumDeclaration>().where((d) => d.namePart.typeName.lexeme == tipoChave).singleOrNull;
    final mapa = _named(args, 'children');
    if (en == null || mapa is! SetOrMapLiteral || mapa.elements.length < 2) return null;
    final faltam = {for (final k in en.body.constants) k.name.lexeme};
    final valores = <String>[], nomes = <String>[];
    final inicial = _enumValue(stateFieldInits[chave.name]);
    var indiceInicial = 0;
    double? recuo;
    bool? branco;
    for (final item in mapa.elements) {
      if (item is! MapLiteralEntry) return null;
      final k = item.key;
      if (k is! PrefixedIdentifier || k.prefix.name != tipoChave || !faltam.remove(k.identifier.name)) return null;
      final valor = fonte(k, _Grau.escopo, onde: 'ItemIndex', avisa: false);
      if (valor == null) return null;
      var c = _call(item.value);
      var interno = 0.0;
      if (c != null && c.$1 == 'Padding' && c.$2 == null && so(c.$3, {'padding', 'child'})) {
        final filho = _named(c.$3, 'child');
        final valorInterno = _margemSegmento(_named(c.$3, 'padding'));
        if (filho == null || valorInterno == null) return null;
        interno = valorInterno;
        c = _call(filho);
      }
      if (recuo != null && recuo != interno) return null;
      recuo = interno;
      if (c == null || c.$1 != 'Text' || c.$2 != null) return null;
      final label = _string(_positional(c.$3, 0));
      final style = _named(c.$3, 'style');
      if (label == null || c.$3.arguments.length != (style == null ? 1 : 2) ||
          (style != null && style.toSource() != 'TextStyle(color: CupertinoColors.white)') ||
          (branco != null && branco != (style != null))) {
        return null;
      }
      branco = style != null;
      if (k.identifier.name == inicial) indiceInicial = nomes.length;
      valores.add(valor);
      nomes.add(label);
    }
    if (faltam.isNotEmpty) return null;
    final margem = _named(args, 'padding'), cor = _named(args, 'selectedColor');
    final thumb = _named(args, 'thumbColor'), base = _named(args, 'backgroundColor');
    final modo = _named(args, 'isMomentary'), bloqueio = _named(args, 'disabledChildren');
    final externo = _margemSegmento(margem);
    if ((margem != null && externo == null) ||
        (cor != null && cor.toSource() != fundo.toSource()) ||
        (thumb != null && thumb.toSource() != '${fundo.toSource()}!') ||
        (base != null && base.toSource() != 'CupertinoColors.systemGrey2') ||
        (modo != null && (modo is! SimpleIdentifier || !stateFields.contains(modo.name))) ||
        (bloqueio != null && (bloqueio is! SimpleIdentifier || !stateFields.contains(bloqueio.name) ||
            declaredTypes[bloqueio.name] != 'Set<$tipoChave>'))) {
      return null;
    }
    final corAtual = fonte(fundo, _Grau.escopo, onde: 'color', avisa: false);
    final campo = fonte(chave, _Grau.escopo, onde: 'ItemIndex', avisa: false);
    final desativados = bloqueio == null ? null : fonte(bloqueio, _Grau.escopo, onde: 'OnChange', avisa: false);
    if (corAtual == null || campo == null || (bloqueio != null && desativados == null)) return null;
    final nome = unique('SegmentedButton'), lista = '[${valores.join(', ')}]';
    final id = lowerFirst(nome);
    final indice = '$id.itemIndex', evento = '${id}Change';
    final escolha = '$lista[$indice]';
    updates.add('color = $corAtual;');
    if (cor != null) updates.add('$id.selectedColor = $corAtual;');
    if (thumb != null) updates.add('$id.thumbColor = $corAtual!;');
    // O controlo nativo usa um único recuo para todos os segmentos.
    // Sem Padding na origem, o recuo é zero e não os 8 do designer.
    updates.add('$id.cupertinoItemPadding = $recuo;');
    if (externo != null) updates.add('$id.cupertinoOuterPadding = $externo;');
    if (base != null) updates.add('$id.cupertinoTrackColor = CupertinoColors.systemGrey2;');
    if (branco == true) updates.add('$id.cupertinoInheritFont = true;');
    updates.add('$indice = $lista.indexOf($campo);');
    // O runtime muda o índice antes do evento. Uma escolha desativada
    // conserva o campo e o _updateTexts repõe o índice anterior.
    final guarda = desativados == null ? '' : 'if (!$desativados.contains($escolha)) ';
    handlers[evento] = '{\n    $guarda$campo = $escolha;\n    _updateTexts();\n  }';
    todos.add('O seletor do iOS passou para o topo da página. Confere as cores e as margens da barra.');
    if (bloqueio != null) todos.add('disabledChildren impede a mudança de seleção, mas as opções desativadas mantêm o aspeto e a semântica das outras.');
    if (modo != null) todos.add('O seletor deslizante mantém a escolha à vista mesmo com isMomentary ativo.');
    converted += 3 + nomes.length; // página, barra, seletor e rótulos
    return {
      'type': 'TFlowPanel', 'name': unique('Barra'),
      'props': <String, Object?>{'Left': 0, 'Top': 0, 'Height': 44, 'AutoSize': false,
        'Padding': 0, 'Gap': 0, 'Justify': 'fjCenter', 'AlignItems': 'faCenter'},
      'children': [
        {'type': 'TSegmentedButton', 'name': nome,
          'props': <String, Object?>{'Style': desliza ? 'ssCupertinoSliding' : 'ssCupertino',
            'Items': nomes, if (indiceInicial != 0) 'ItemIndex': indiceInicial,
            'FlutterMetrics': true, 'Height': desliza ? 32 : 34,
            if (branco == true) 'Font.Color': '#FFFFFFFF'},
          'events': {'OnChange': evento}},
      ],
    };
  }

  _HomeDaApp? _homeCupertino(Expression raiz) {
    final app = _call(raiz);
    if (app == null || app.$1 != 'CupertinoApp' || app.$2 != null) return null;
    final home = _named(app.$3, 'home')?.unParenthesized;
    final pagina = home == null ? null : _call(home);
    if (home == null || pagina == null || pagina.$1 != 'CupertinoPageScaffold' || pagina.$2 != null) return null;
    _HomeDaApp resultado(String? motivo, [String moldura = '']) =>
        (home: home, moldura: moldura, motivo: motivo, corpoOriginal: _CorpoDeScaffold.cupertino, corpoComIntervalos: null);

    final unidade = raiz.thisOrAncestorOfType<CompilationUnit>()!;
    const pacote = 'package:cupertino_ui/cupertino_ui.dart';
    final imports = unidade.directives.whereType<ImportDirective>().where((i) =>
        i.uri.endToken.next?.lexeme == ';' && const {'package:flutter/cupertino.dart', pacote}.contains(i.uri.stringValue));
    const tipos = {'CupertinoApp', 'CupertinoPageScaffold', 'CupertinoNavigationBar', 'CupertinoTheme', 'CupertinoThemeData',
      'Text', 'SafeArea', 'Color', 'Brightness'};
    // Uma fábrica do próprio ecrã pode acrescentar controlos à barra, mesmo
    // quando a chamada só indica o título. Nesse caso conserva-se toda a App.
    final membros = _buildClass!.body.members;
    final corpoBuild = raiz.thisOrAncestorOfType<MethodDeclaration>()?.body;
    final nomesProprios = {
      ...topLevelNames(src), ...buildLocals,
      for (final m in membros.whereType<MethodDeclaration>()) m.name.lexeme,
      for (final f in membros.whereType<FieldDeclaration>())
        for (final v in f.fields.variables) v.name.lexeme,
      if (corpoBuild is BlockFunctionBody)
        for (final f in corpoBuild.block.statements.whereType<FunctionDeclarationStatement>()) f.functionDeclaration.name.lexeme,
    };
    final nomeProprio = nomesProprios.where(tipos.contains).firstOrNull;
    if (nomeProprio != null) return resultado('a origem de $nomeProprio é uma declaração do projeto');
    if (imports.length != 1 ||
        !_construtorSemPrefixo(raiz, 'CupertinoApp') || !_construtorSemPrefixo(home, 'CupertinoPageScaffold')) {
      return resultado('a origem da CupertinoApp ou da página não ficou confirmada');
    }

    final argumentos = <String>[];
    for (final a in app.$3.arguments) {
      if (a is! NamedArgument) return resultado('a CupertinoApp tem um argumento sem nome');
      final nome = a.name.lexeme, valor = a.argumentExpression;
      if (nome == 'home') continue;
      final cabe = switch (nome) {
        'theme' => _temaCupertinoGuardavel(valor),
        'title' => _string(valor) != null,
        'debugShowCheckedModeBanner' => _bool(valor) != null,
        _ => false,
      };
      if (!cabe) return resultado('o formulário não representa `$nome` da CupertinoApp com este valor');
      argumentos.add('$nome: ${text(valor)}');
    }
    for (final a in pagina.$3.arguments) {
      if (a is! NamedArgument || !const {'navigationBar', 'child'}.contains(a.name.lexeme)) {
        final nome = a is NamedArgument ? _Fonte._notaSegura(a.name.lexeme) : 'argumento sem nome';
        return resultado('a página Cupertino tem uma opção sem representação: $nome');
      }
    }
    final barra = _named(pagina.$3, 'navigationBar');
    final nav = barra == null ? null : _call(barra);
    if (barra == null || nav == null || !_construtorSemPrefixo(barra, 'CupertinoNavigationBar') || nav.$2 != null) {
      return resultado('falta uma CupertinoNavigationBar com título literal');
    }
    for (final a in nav.$3.arguments) {
      if (a is! NamedArgument || a.name.lexeme != 'middle') {
        final nome = a is NamedArgument ? _Fonte._notaSegura(a.name.lexeme) : 'um argumento sem nome';
        return resultado('a barra Cupertino não representa $nome');
      }
    }
    final titulo = _named(nav.$3, 'middle');
    final t = titulo == null ? null : _call(titulo);
    if (titulo == null || t == null || !_construtorSemPrefixo(titulo, 'Text') || t.$2 != null ||
        t.$3.arguments.length != 1 || _string(_positional(t.$3, 0)) == null) {
      return resultado('o middle da barra Cupertino não é um texto literal simples');
    }
    final corpo = _named(pagina.$3, 'child');
    final area = corpo == null ? null : _call(corpo);
    if (corpo == null || area == null || !_construtorSemPrefixo(corpo, 'SafeArea') || area.$2 != null ||
        area.$3.arguments.length != 1 || _named(area.$3, 'child') == null || !_hostable(corpo)) {
      return resultado('o corpo precisa de uma SafeArea simples com o child conservado');
    }
    if (_contextoExterior(raiz, 'CupertinoApp') case final motivo?) return resultado(motivo);

    final m = _prefixoDoSdk('radMaterialSdk'), c = _prefixoDoSdk('radCupertinoSdk');
    frameImports.add("import 'package:flutter/material.dart' as $m;");
    frameImports.add("import 'package:flutter/cupertino.dart' as $c;");
    final doPacote = imports.single.uri.stringValue == pacote;
    // O CupertinoTheme do pacote tem um tipo próprio. A barra do TForm usa o
    // SDK; o controlo guardado em host continua a ler o tema da sua biblioteca.
    final temaNativo = doPacote
        ? '$c.CupertinoThemeData(brightness: brilho, primaryColor: tema.primaryColor, '
            'primaryContrastingColor: tema.primaryContrastingColor, barBackgroundColor: tema.barBackgroundColor, '
            'scaffoldBackgroundColor: tema.scaffoldBackgroundColor)'
        : 'tema';
    final conteudo = doPacote
        ? 'CupertinoPageScaffoldBackgroundColor(color: tema.scaffoldBackgroundColor, child: ${_Converter._aroundSlot})'
        : _Converter._aroundSlot;
    final paginaNativa = '$m.Builder(builder: (context) { final tema = CupertinoTheme.of(context); '
        'final brilho = CupertinoTheme.brightnessOf(context); '
        'return $m.Theme(data: $m.ThemeData(brightness: brilho, scaffoldBackgroundColor: tema.scaffoldBackgroundColor), '
        'child: $c.CupertinoTheme(data: $temaNativo, child: $conteudo)); })';
    argumentos.insert(0, 'home: $paginaNativa');
    argumentos.add('localizationsDelegates: const [$m.DefaultMaterialLocalizations.delegate, $c.DefaultCupertinoLocalizations.delegate]');
    return resultado(null, 'CupertinoApp(${argumentos.join(', ')})');
  }

  bool _temaCupertinoGuardavel(Expression valor) {
    final tema = _call(valor);
    if (tema == null || tema.$2 != null || !_construtorSemPrefixo(valor, 'CupertinoThemeData')) return false;
    for (final a in tema.$3.arguments) {
      if (a is! NamedArgument) return false;
      final v = a.argumentExpression;
      if (a.name.lexeme == 'brightness' && const {'.light', '.dark', 'Brightness.light', 'Brightness.dark'}.contains(text(v))) continue;
      if (a.name.lexeme != 'primaryColor') return false;
      final cor = _call(v);
      if (cor == null || cor.$2 != null || !_construtorSemPrefixo(v, 'Color') || cor.$3.arguments.length != 1) return false;
      final arg = cor.$3.arguments.single;
      if (arg is! IntegerLiteral || arg.value == null || arg.value! < 0 || arg.value! > 0xffffffff) return false;
    }
    return true;
  }
}
