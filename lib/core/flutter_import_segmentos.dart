part of 'flutter_import.dart';

typedef _SegmentosMapeados = ({List<String> rotulos, String valores});

extension on _Converter {
  /// Abre apenas a projeção de dados: uma linha dá um valor e um texto. Um
  /// filtro, uma chamada no rótulo ou um callback com efeitos fica em host.
  _SegmentosMapeados? _segmentosDeMap(Expression? segmentos) {
    if (segmentos is! MethodInvocation || segmentos.methodName.name != 'toList' ||
        segmentos.operator?.lexeme != '.' || segmentos.argumentList.arguments.isNotEmpty) {
      return null;
    }
    final map = segmentos.target;
    if (map is! MethodInvocation || map.methodName.name != 'map' || map.operator?.lexeme != '.' ||
        map.argumentList.arguments.length != 1) {
      return null;
    }
    final origem = map.target?.unParenthesized, funcao = map.argumentList.arguments.single;
    if (origem == null || funcao is! FunctionExpression || funcao.body.isAsynchronous) return null;
    final parametro = funcao.parameters?.parameters.singleOrNull?.name?.lexeme;
    final retorno = _onlyReturn(funcao);
    final segmento = retorno == null ? null : _call(retorno);
    if (parametro == null || retorno == null || segmento == null || !_construtorSemPrefixo(retorno, 'ButtonSegment') ||
        segmento.$2 != null || segmento.$3.arguments.length != 2) {
      return null;
    }
    final valor = _named(segmento.$3, 'value'), titulo = _named(segmento.$3, 'label');
    final t = titulo == null ? null : _call(titulo);
    if (valor == null || titulo == null || t == null || !_construtorSemPrefixo(titulo, 'Text') ||
        t.$2 != null || t.$3.arguments.length != 1) {
      return null;
    }
    final rotulo = _positional(t.$3, 0);
    if (rotulo == null) return null;
    String? campo(Expression e) => e is PrefixedIdentifier && e.prefix.name == parametro ? e.identifier.name : null;
    final unidade = origem.thisOrAncestorOfType<CompilationUnit>()!;
    // Uma fábrica do projeto pode aceitar value e label e ainda mudar o
    // comportamento, por exemplo passando enabled: false ao construtor real.
    const construtores = {'SegmentedButton', 'ButtonSegment', 'Text'};
    final material = unidade.directives.whereType<ImportDirective>().any((i) => i.uri.endToken.next?.lexeme == ';' &&
        const {'package:flutter/material.dart', 'package:material_ui/material_ui.dart'}.contains(i.uri.stringValue));
    if (!material || topLevelNames(src).any(construtores.contains) || buildLocals.any(construtores.contains) ||
        construtores.any(_campoDoEcra) ||
        _buildClass!.body.members.whereType<MethodDeclaration>().any((m) => construtores.contains(m.name.lexeme))) {
      return null;
    }
    if (origem is PrefixedIdentifier && origem.identifier.name == 'values' && valor is SimpleIdentifier &&
        valor.name == parametro && campo(rotulo) == 'name') {
      final nome = origem.prefix.name;
      if (!_nomeDeSegmentosVisivel(origem.prefix, nome) || _campoDoEcra(nome)) return null;
      final tipo = unidade.declarations.whereType<EnumDeclaration>().where((d) => d.namePart.typeName.lexeme == nome).singleOrNull;
      if (tipo == null) return null;
      final itens = _nomesDoEnumSimples(tipo);
      if (itens == null) return null;
      final valores = fonte(origem, _Grau.escopo, onde: 'SegmentedButton.items');
      return valores == null ? null : (rotulos: itens, valores: valores);
    }

    final lista = _listaConstanteVisivel(origem, unidade);
    if (lista == null || lista.elements.isEmpty) return null;
    final rotulos = <String>[], valores = <String>[];
    for (final linha in lista.elements) {
      if (linha is! Expression) return null;
      // Não omitir um terceiro campo cujo inicializador também seria avaliado.
      if (linha is RecordLiteral && (linha.fields.length != 2 || campo(valor) == campo(rotulo))) return null;
      Expression? ler(Expression e) {
        if (e is SimpleIdentifier && e.name == parametro) return linha;
        if (linha is! RecordLiteral || linha.fields.any((f) => f is RecordLiteralNamedField)) return null;
        final indice = switch (campo(e)) { r'$1' => 0, r'$2' => 1, _ => -1 };
        if (indice < 0 || indice >= linha.fields.length) return null;
        return linha.fields[indice].fieldExpression;
      }

      final v = ler(valor), l = _string(ler(rotulo));
      if (l == null || v == null) return null;
      if (v is PrefixedIdentifier) {
        if (_campoDoEcra(v.prefix.name) || buildLocals.contains(v.prefix.name)) return null;
        // Numa lista sem const, Foo.bar também pode ser um getter com efeitos.
        if (origem is ListLiteral && origem.constKeyword == null) {
          final tipo = unidade.declarations.whereType<EnumDeclaration>()
              .where((d) => d.namePart.typeName.lexeme == v.prefix.name).singleOrNull;
          if (tipo == null || !(_nomesDoEnumSimples(tipo)?.contains(v.identifier.name) ?? false)) return null;
        }
      } else if (v is! IntegerLiteral && v is! BooleanLiteral && _string(v) == null) {
        return null;
      }
      // Numa constante de topo, o valor projetado está fora da expressão map.
      final codigo = fonte(v, _Grau.escopo, onde: 'SegmentedButton.items');
      if (codigo == null) return null;
      rotulos.add(l);
      valores.add(codigo);
    }
    return (rotulos: rotulos, valores: '[${valores.join(', ')}]');
  }

  /// Um nome tapado no build ou numa função interior não designa a constante
  /// de topo. O mesmo se aplica a getters e métodos do ecrã.
  bool _nomeDeSegmentosVisivel(SimpleIdentifier uso, String nome) {
    final build = uso.thisOrAncestorOfType<MethodDeclaration>();
    if (build == null || (build.parameters?.parameters.any((p) => p.name?.lexeme == nome) ?? false)) return false;
    final usos = _ParamUses(nome);
    build.body.accept(usos);
    return !usos.redeclared && usos.offsets.contains(uso.offset) &&
        !_buildClass!.body.members.whereType<MethodDeclaration>().any((m) => m.name.lexeme == nome);
  }

  bool _campoDoEcra(String nome) => _buildClass!.body.members.whereType<FieldDeclaration>()
      .expand((f) => f.fields.variables).any((v) => v.name.lexeme == nome);

  ListLiteral? _listaConstanteVisivel(Expression fonte, CompilationUnit unidade) {
    if (fonte is ListLiteral) return fonte;
    if (fonte is! SimpleIdentifier || !_nomeDeSegmentosVisivel(fonte, fonte.name)) return null;
    final membros = _buildClass!.body.members.whereType<FieldDeclaration>();
    for (final f in membros) {
      for (final v in f.fields.variables) {
        if (v.name.lexeme == fonte.name) {
          final init = v.initializer;
          return f.isStatic && f.fields.isConst && init is ListLiteral ? init : null;
        }
      }
    }
    for (final d in unidade.declarations.whereType<TopLevelVariableDeclaration>()) {
      for (final v in d.variables.variables) {
        if (v.name.lexeme == fonte.name) {
          final init = v.initializer;
          return d.variables.isConst && init is ListLiteral ? init : null;
        }
      }
    }
    return null;
  }

  /// Só o enum que enumera nomes simples. Argumentos, corpos de constantes e
  /// getters podem alterar o que `.name` mostra; nesses casos fica o original.
  List<String>? _nomesDoEnumSimples(EnumDeclaration tipo) {
    var token = tipo.namePart.typeName.next;
    if (token?.lexeme != '{') return null;
    token = token!.next;
    final nomes = <String>[];
    while (token != null && token.lexeme != '}') {
      if (!token.isIdentifier) return null;
      nomes.add(token.lexeme);
      token = token.next;
      if (token?.lexeme == '}') break;
      if (token?.lexeme != ',') return null;
      token = token!.next;
    }
    return token?.lexeme == '}' && nomes.isNotEmpty ? nomes : null;
  }
}
