// O rascunho do dartrad_design/dados.dart que o importador escreve (m4-importador-1-1-20): o
// modelo do Produto ([designDataTemplate]) com uma amostra por parâmetro de formulário, quando o
// portão a sabe construir (o exampleFor), e um TODO com o nome do que falta.
//
// Só tipos e amostras neutras: um rascunho nunca leva valores do projeto de origem (endereços,
// chaves, tokens, dados de pessoas). A guarda é daqui, e não de quem dá as amostras: uma amostra
// com um texto que não seja dos neutros fica num TODO, sem o valor.
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

import 'dados_desenho.dart';
import 'meta.dart' show dartQuote;

/// Os textos que uma amostra pode ter: os do exampleFor ('exemplo') e o vazio.
const designNeutralTexts = {'exemplo', ''};

/// Uma amostra para um parâmetro do tipo [type], com os imports de que precisa em [imports];
/// null se não a sabe construir.
typedef DesignExample = String? Function(String type, Set<String> imports);

/// O rascunho do dados.dart: o [designDataTemplate] com, por formulário de [params] e por
/// parâmetro dele, a entrada `'Formulário.parâmetro': () => amostra,` quando [example] dá uma
/// amostra neutra, ou um TODO com o nome e o tipo quando não dá (ou quando a amostra não é
/// neutra). Sem parâmetros é o modelo de sempre.
String designDataDraft({required Map<String, List<FormParam>> params, required DesignExample example}) {
  final template = designDataTemplate();
  if (params.values.every((ps) => ps.isEmpty)) return template;
  final imports = <String>{};
  final lines = <String>[];
  for (final MapEntry(key: form, value: ps) in params.entries) {
    for (final prm in ps) {
      final key = '$form.${prm.name}';
      final own = <String>{};
      final value = example(prm.type, own);
      if (value != null && designSampleIsNeutral(value)) {
        imports.addAll(own);
        lines.add('  ${dartQuote(key)}: () => $value,');
      } else {
        lines.add('  // TODO(dados de desenho): ${dartQuote(key)} (${_oneLine(prm.type)}): falta uma amostra neutra.');
      }
    }
  }
  const anchorImport = "import 'package:flutter/widgets.dart';\n";
  const anchorMap = 'final amostras = <String, Object? Function()>{\n';
  final withImports = template.replaceFirst(
    anchorImport,
    '$anchorImport${[for (final i in imports.toList()..sort()) 'import ${dartQuote(i)};\n'].join()}',
  );
  return withImports.replaceFirst(anchorMap, '$anchorMap${lines.join('\n')}\n');
}

/// Se a amostra [expr] só tem textos neutros ([designNeutralTexts]), sem interpolações; uma
/// amostra que não se lê como uma expressão também não passa.
///
/// Também (a revisão da m4-importador-1-1-20): uma só declaração com uma só variável, sem
/// comentários, números até [_maxNeutralNumber] e nenhum nome solto do projeto (uma constante em
/// minúsculas, `kSegredo`, ou uma chamada sem alvo, `segredo()`); os tipos, os construtores, os
/// valores de um enum (`Cor.values.first`) e os nomes dos argumentos passam.
bool designSampleIsNeutral(String expr) {
  if (expr.contains('//') || expr.contains('/*')) return false;
  final unit = parseString(content: 'final _amostra = $expr;', throwIfDiagnostics: false);
  if (unit.errors.isNotEmpty) return false;
  final decls = unit.unit.declarations;
  if (decls.length != 1 || decls.single is! TopLevelVariableDeclaration) return false;
  if ((decls.single as TopLevelVariableDeclaration).variables.variables.length != 1) return false;
  final v = _NeutralTexts();
  unit.unit.accept(v);
  return v.neutral;
}

/// O maior número (em valor absoluto) que uma amostra neutra pode ter: uma data, uma quantidade.
const _maxNeutralNumber = 9999;

String _oneLine(String s) => s.replaceAll(RegExp(r'\s+'), ' ');

class _NeutralTexts extends RecursiveAstVisitor<void> {
  var neutral = true;

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    if (!designNeutralTexts.contains(node.value)) neutral = false;
  }

  @override
  void visitStringInterpolation(StringInterpolation node) => neutral = false;

  @override
  void visitIntegerLiteral(IntegerLiteral node) {
    if ((node.value ?? _maxNeutralNumber + 1).abs() > _maxNeutralNumber) neutral = false;
  }

  @override
  void visitDoubleLiteral(DoubleLiteral node) {
    if (node.value.abs() > _maxNeutralNumber) neutral = false;
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.target == null && !_upper(node.methodName.name)) neutral = false;
    super.visitMethodInvocation(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final p = node.parent;
    final allowed =
        _upper(node.name) ||
        node.name == '_amostra' ||
        p is Label ||
        (p is MethodInvocation && identical(p.methodName, node)) ||
        (p is PropertyAccess && identical(p.propertyName, node)) ||
        (p is PrefixedIdentifier && identical(p.identifier, node)) ||
        (p is PrefixedIdentifier && identical(p.prefix, node) && _upper(p.identifier.name));
    if (!allowed) neutral = false;
  }

  static bool _upper(String s) => s.isNotEmpty && s[0] == s[0].toUpperCase() && s[0] != s[0].toLowerCase();
}
