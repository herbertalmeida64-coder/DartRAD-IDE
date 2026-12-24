part of 'flutter_import.dart';

enum _CorpoDeScaffold { material, cupertino }

typedef _HomeDaApp = ({
  Expression home, String moldura, String? motivo, _CorpoDeScaffold? corpoOriginal, Expression? corpoComIntervalos,
});

extension on _Converter {
  /// Abre o home no conversor de Scaffold. A MaterialApp envolve apenas este
  /// formulário, pelo buildAround, para manter o tema, o Navigator e o banner.
  _HomeDaApp? _homeMaterial(Expression raiz) {
    final app = _call(raiz);
    if (app == null || app.$1 != 'MaterialApp' || app.$2 != null) return null;
    final home = _named(app.$3, 'home')?.unParenthesized;
    final scaffold = home == null ? null : _call(home);
    if (home == null || scaffold == null || scaffold.$1 != 'Scaffold' || scaffold.$2 != null) return null;

    final unidade = raiz.thisOrAncestorOfType<CompilationUnit>()!;
    final materiais = unidade.directives.whereType<ImportDirective>().where((i) =>
        i.uri.endToken.next?.lexeme == ';' && const {
          'package:flutter/material.dart', 'package:material_ui/material_ui.dart',
        }.contains(i.uri.stringValue));
    String? motivo;
    final nomesDaBiblioteca = {'MaterialApp', 'Scaffold', 'AppBar', 'Text', 'ThemeData', ..._Converter._styledWidgets};
    final sombra = unidade.declarations.expand(_declaredNames).where(nomesDaBiblioteca.contains).firstOrNull;
    if (sombra != null) {
      motivo = 'a origem de $sombra é uma declaração do ficheiro';
    } else if (materiais.length != 1 ||
        !_construtorSemPrefixo(raiz, 'MaterialApp') || !_construtorSemPrefixo(home, 'Scaffold')) {
      motivo = 'a origem da MaterialApp e do Scaffold não ficou confirmada';
    }

    final origemConfirmada = motivo == null;
    final argumentos = ['home: ${_Converter._aroundSlot}'];
    late final m = _prefixoDoSdk('radMaterialSdk');
    String? argumentosDoTema = '';
    for (final a in app.$3.arguments) {
      if (a is! NamedArgument) {
        motivo ??= 'a MaterialApp tem um argumento sem nome';
        break;
      }
      final nome = a.name.lexeme;
      final valor = a.argumentExpression;
      if (nome == 'home') continue;
      if (nome == 'theme') argumentosDoTema = _argumentosDoTemaMaterial(valor, m);
      final cabe = switch (nome) {
        'theme' => argumentosDoTema != null,
        'title' => _string(valor) != null,
        'debugShowCheckedModeBanner' => _bool(valor) != null,
        _ => false,
      };
      if (!cabe) {
        motivo ??= 'o formulário não representa `$nome` da MaterialApp com este valor';
        break;
      }
      argumentos.add('$nome: ${text(valor)}');
    }
    // O tema fica na MaterialApp original. Só o corpo pode ceder espaços
    // ao formulário, sem introduzir chamadas numa construção constante.
    final soTema = origemConfirmada && motivo != null &&
        app.$3.arguments.every((a) => a is NamedArgument && switch (a.name.lexeme) {
          'home' || 'theme' || 'themeMode' || 'darkTheme' || 'themeAnimationStyle' => true,
          'title' => _string(a.argumentExpression) != null,
          'debugShowCheckedModeBanner' => _bool(a.argumentExpression) != null,
          _ => false,
        }) &&
        !unidade.declarations.expand(_declaredNames).contains('SizedBox') &&
        !(raiz is InstanceCreationExpression && raiz.isConst) &&
        !(home is InstanceCreationExpression && home.isConst);
    motivo ??= _opcaoDoScaffold(scaffold.$3);
    final corpo = _named(scaffold.$3, 'body');
    final corpoOriginal = corpo != null && !(_call(corpo)?.$1 == 'Center' && _styledBranch(corpo));
    if (corpo == null || (corpoOriginal && !_hostable(corpo))) {
      motivo ??= 'o body não está escrito no sítio ou depende de uma variável convertida';
    }
    // O build do formulário corre dentro da App. Uma leitura do contexto do
    // build original (incluindo nos locais antes do return) mudaria de tema.
    motivo ??= _contextoExterior(raiz, 'MaterialApp');
    if (motivo == null && materiais.single.uri.stringValue == 'package:material_ui/material_ui.dart') {
      // O pacote tem tipos próprios para Scaffold, Theme e MaterialLocalizations.
      // Os hosts que o usam continuam a encontrar o Scaffold e o Material dele.
      // A página editável precisa, em paralelo, das localizações e do tema do SDK.
      final c = _prefixoDoSdk('radCupertinoSdk');
      frameImports.add("import 'package:flutter/material.dart' as $m;");
      frameImports.add("import 'package:flutter/cupertino.dart' as $c;");
      argumentos[0] = 'home: Scaffold(body: $m.Theme(data: $m.ThemeData($argumentosDoTema), child: ${_Converter._aroundSlot}))';
      argumentos.add('localizationsDelegates: const [$m.DefaultMaterialLocalizations.delegate, '
          '$c.DefaultCupertinoLocalizations.delegate]');
    }
    return (home: home, moldura: 'MaterialApp(${argumentos.join(', ')})', motivo: motivo,
        corpoOriginal: corpoOriginal ? _CorpoDeScaffold.material : null,
        corpoComIntervalos: soTema && corpo != null && _hostable(corpo) ? corpo : null);
  }

  String? _contextoExterior(Expression raiz, String tipo) {
    final build = raiz.thisOrAncestorOfType<MethodDeclaration>();
    final contexto = build?.parameters?.parameters.firstOrNull?.name?.lexeme;
    if (contexto == null || build == null) return null;
    final usos = _ParamUses(contexto);
    build.body.accept(usos);
    return usos.offsets.isEmpty ? null : 'o build lê `$contexto` por fora da $tipo';
  }

  Map<String, Object?> _corpoDaApp(_HomeDaApp app, Expression corpo) {
    if (app.motivo case final motivo?) return host(corpo, why: motivo, corpoComIntervalos: app.corpoComIntervalos);
    if (app.corpoOriginal != null) {
      // Uma ExpansionTile com controller, por exemplo, perde a ligação ao botão
      // se for desfeita em componentes. O host recebe as restrições soltas do body.
      return host(corpo, corpoDeScaffold: app.corpoOriginal, why: 'o corpo do home conserva o desenho e o comportamento originais');
    }
    final componente = conv(corpo);
    _Converter._markParentFont(componente);
    return componente;
  }

  bool _construtorSemPrefixo(Expression e, String tipo) => switch (e) {
    InstanceCreationExpression() => e.constructorName.type.importPrefix == null && e.constructorName.type.name.lexeme == tipo,
    MethodInvocation() => e.realTarget == null && e.methodName.name == tipo,
    _ => false,
  };

  String _prefixoDoSdk(String base) {
    var nome = base;
    for (var n = 2; RegExp('\\b$nome\\b').hasMatch(src); n++) {
      nome = '$base$n';
    }
    return nome;
  }

  /// Argumentos para o ThemeData do SDK. A App de origem guarda o tema na
  /// própria unidade. A barra editável precisa da mesma semente, mesmo quando
  /// o corpo usa o ColorScheme de material_ui.
  String? _argumentosDoTemaMaterial(Expression tema, String sdk) {
    final c = _call(tema);
    if (c == null || c.$2 != null || !_construtorSemPrefixo(tema, 'ThemeData')) return null;
    final outros = c.$3.arguments.where(
      (a) => !(a is NamedArgument && a.name.lexeme == 'useMaterial3' && _bool(a.argumentExpression) == true),
    );
    if (outros.isEmpty) return '';
    if (outros.length != 1 || outros.single is! NamedArgument) return null;
    final argumento = outros.single as NamedArgument;
    final esquema = argumento.name.lexeme == 'colorScheme';
    var valor = argumento.argumentExpression.unParenthesized;
    if (esquema) {
      final fabrica = _call(valor);
      final inicio = valor is InstanceCreationExpression ? valor.constructorName.beginToken : valor.beginToken;
      if (inicio.lexeme != 'ColorScheme' || fabrica == null || fabrica.$1 != 'ColorScheme' ||
          fabrica.$2 != 'fromSeed' || fabrica.$3.arguments.length != 1) {
        return null;
      }
      final cor = _named(fabrica.$3, 'seedColor');
      if (cor == null) return null;
      valor = cor.unParenthesized;
    } else if (argumento.name.lexeme != 'colorSchemeSeed') {
      return null;
    }

    final String literal;
    final String origem;
    if (valor is PrefixedIdentifier && valor.prefix.name == 'Colors' && _materialColors.containsKey(valor.identifier.name)) {
      origem = 'Colors';
      literal = '$sdk.Colors.${valor.identifier.name}';
    } else {
      final cor = _call(valor);
      if (cor == null || cor.$2 != null || !_construtorSemPrefixo(valor, 'Color') || cor.$3.arguments.length != 1) return null;
      final arg = cor.$3.arguments.single;
      final argb = arg is IntegerLiteral ? arg.value : null;
      if (argb == null || argb < 0 || argb > 0xffffffff) return null;
      origem = 'Color';
      literal = 'const $sdk.Color(0x${argb.toRadixString(16).padLeft(8, '0')})';
    }

    final nomes = {'ThemeData', if (esquema) 'ColorScheme', origem};
    final membros = _buildClass!.body.members;
    if (buildLocals.any(nomes.contains) || topLevelNames(src).any(nomes.contains) ||
        membros.whereType<FieldDeclaration>().expand((f) => f.fields.variables).any((v) => nomes.contains(v.name.lexeme)) ||
        membros.whereType<MethodDeclaration>().any((m) => nomes.contains(m.name.lexeme))) {
      return null;
    }
    return esquema ? 'colorScheme: $sdk.ColorScheme.fromSeed(seedColor: $literal)' : 'colorSchemeSeed: $literal';
  }

  /// A barra do TForm representa o título literal. Uma propriedade adicional
  /// (por exemplo centerTitle) pode mudar a posição, mesmo com o mesmo texto.
  String? _opcaoDoScaffold(ArgumentList args) {
    for (final a in args.arguments) {
      if (a is! NamedArgument) return 'o Scaffold tem um argumento sem nome';
      final nome = a.name.lexeme;
      if (nome == 'body') continue;
      if (nome != 'appBar') return 'o formulário não representa `$nome` do Scaffold neste home';
      final barra = _call(a.argumentExpression);
      if (barra == null || barra.$1 != 'AppBar' || barra.$2 != null) return 'a appBar não é uma AppBar simples';
      for (final p in barra.$3.arguments) {
        if (p is! NamedArgument) return 'a AppBar tem um argumento sem nome';
        if (p.name.lexeme != 'title') return 'a barra do formulário não representa `${p.name.lexeme}` da AppBar';
        final titulo = _call(p.argumentExpression);
        if (titulo == null || titulo.$1 != 'Text' || titulo.$2 != null || titulo.$3.arguments.length != 1 ||
            _string(_positional(titulo.$3, 0)) == null) {
          return 'o title da AppBar não é um texto literal simples';
        }
      }
    }
    return null;
  }
}
