// O estilo de um Text que só se sabe ao correr (m4-importador-1-2-21, grupo D; o TypographyExample
// do material_ui, medido a 15/12/2026).
part of 'flutter_import.dart';

extension _EstiloDinamico on _Converter {
  /// O `style:` de um Text que a conversão não lê (o estilo de um registo do `for`, `cond ? a : b`
  /// com variáveis, um campo): passa ao TLabel [name] em código, no _updateTexts (ou no cartão),
  /// com o tamanho, o peso, a altura da linha (em píxeis: a `height` × o tamanho), o espaçamento,
  /// a cor e o itálico do TextStyle. Sem isto ficava a letra de omissão (20 px em vez de 64 no
  /// Display Large) e o que vinha por baixo subia. Só quando nada se leu ao converter ([props]
  /// sem Font.*) e o valor é feito de nomes, campos e `?:` sem chamadas: uma chamada
  /// (`Theme.of(context)…`, `_estilo()`) pode precisar do contexto, que o _updateTexts não tem.
  void runtimeTextStyle(Expression? e, String name, Map<String, Object?> props) {
    if (e == null || e is NullLiteral || props.keys.any((k) => k.startsWith('Font.'))) return;
    if (e is SimpleIdentifier && localStyles.containsKey(e.name)) return;
    if (_themeStyleName(e) != null) return;
    // A barreira do texto-fonte no grau ESTRITO (m4-importador-1-2-31): só nomes, campos e `?:` do
    // próprio formulário, fora de um `part of`, e o texto que o analisador leu (o `await` saltado e
    // o `$styles` de topo do wonderous no lote 59). Em silêncio, como antes.
    final codigo = fonte(e, _Grau.estrito, onde: 'estilo de $name', avisa: false);
    if (codigo == null) return;
    final l = lowerFirst(name);
    final s = 'estilo$name';
    updates.add(
      '{ final TextStyle? $s = $codigo; if ($s != null) { '
      'if ($s.fontSize case final v?) $l.fontSize = v; '
      'if ($s.fontWeight case final v?) $l.fontWeight = v.value; '
      'if ($s.height case final h?) { if ($s.fontSize case final v?) $l.fontLineHeight = h * v; } '
      'if ($s.letterSpacing case final v?) $l.fontLetterSpacing = v; '
      'if ($s.color case final v?) $l.fontColor = v; '
      'if ($s.fontStyle case final v?) $l.fontItalic = v == FontStyle.italic; '
      '} }',
    );
  }

  /// Se os nomes de partida de [e] (o `a` de `a.b.c`) estão todos declarados na classe onde [e] está
  /// escrito, que tem de ser a do ecrã ([_Converter._buildClass] ou [_Converter._widgetClass]):
  /// campos, getters, parâmetros, locais e variáveis de ciclo ou de padrão. O `widget` não conta.
  bool _ownNames(Expression e) {
    final cls = e.thisOrAncestorOfType<ClassDeclaration>();
    // Pelo nome e não pela identidade: o item de uma lista chega de uma cópia da unidade já
    // reescrita (as variáveis do build() passam a campos), com outros nós para a mesma classe; e
    // é convertido por um sub-conversor (o do cartão), que recebe as classes do ecrã em
    // [_Converter._ownerClasses].
    if (cls == null) return false;
    final nome = cls.namePart.typeName.lexeme;
    final ecra = {_buildClass, _widgetClass, ..._ownerClasses}.nonNulls.map((c) => c.namePart.typeName.lexeme);
    if (!ecra.contains(nome)) return false;
    final declared = <String>{};
    cls.accept(_NomesDeclarados(declared));
    final roots = <String>[];
    void root(Expression x) {
      switch (x) {
        case SimpleIdentifier(:final name):
          roots.add(name);
        case PrefixedIdentifier(:final prefix):
          roots.add(prefix.name);
        case PropertyAccess(:final target?):
          root(target);
        case ParenthesizedExpression(:final expression):
          root(expression);
        case ConditionalExpression(:final condition, :final thenExpression, :final elseExpression):
          root(condition);
          root(thenExpression);
          root(elseExpression);
        case BinaryExpression(:final leftOperand, :final rightOperand):
          root(leftOperand);
          root(rightOperand);
        case PrefixExpression(:final operand):
          root(operand);
        default:
          break; // (literais)
      }
    }

    root(e);
    return roots.every((n) => n != 'widget' && declared.contains(n));
  }

  /// Se [e] é feito só de nomes, campos, parênteses e `?:` (nos ramos; na condição também
  /// operadores e literais), sem chamadas nem o `context`.
  bool _plainStyle(Expression e, {required bool branch}) {
    bool nameOk(String n) => n != 'context';
    return switch (e) {
      SimpleIdentifier(:final name) => nameOk(name),
      PrefixedIdentifier(:final prefix) => nameOk(prefix.name),
      PropertyAccess(:final target?) => _plainStyle(target, branch: branch),
      ParenthesizedExpression(:final expression) => _plainStyle(expression, branch: branch),
      ConditionalExpression(:final condition, :final thenExpression, :final elseExpression) =>
        _plainStyle(condition, branch: false) &&
            _plainStyle(thenExpression, branch: branch) &&
            _plainStyle(elseExpression, branch: branch),
      NullLiteral() => true,
      BinaryExpression(:final leftOperand, :final rightOperand) when !branch =>
        _plainStyle(leftOperand, branch: false) && _plainStyle(rightOperand, branch: false),
      PrefixExpression(:final operand) when !branch => _plainStyle(operand, branch: false),
      BooleanLiteral() || IntegerLiteral() || SimpleStringLiteral() when !branch => true,
      _ => false,
    };
  }
}

/// Os nomes declarados numa classe: campos e locais, parâmetros, variáveis de ciclo e de padrão, e
/// getters (para o [_EstiloDinamico._ownNames]).
class _NomesDeclarados extends RecursiveAstVisitor<void> {
  _NomesDeclarados(this.out);
  final Set<String> out;

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    out.add(node.name.lexeme);
    super.visitVariableDeclaration(node);
  }

  @override
  void visitFormalParameterList(FormalParameterList node) {
    for (final p in node.parameters) {
      if (p.name case final n?) out.add(n.lexeme);
    }
    super.visitFormalParameterList(node);
  }

  @override
  void visitDeclaredIdentifier(DeclaredIdentifier node) {
    out.add(node.name.lexeme);
    super.visitDeclaredIdentifier(node);
  }

  @override
  void visitDeclaredVariablePattern(DeclaredVariablePattern node) {
    out.add(node.name.lexeme);
    super.visitDeclaredVariablePattern(node);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (node.isGetter) out.add(node.name.lexeme);
    super.visitMethodDeclaration(node);
  }
}
