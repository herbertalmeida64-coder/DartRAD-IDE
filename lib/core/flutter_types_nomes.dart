// Os nomes que o ficheiro de um ecrã escreve e que a unidade gerada não vê (m4-importador-1-2-31,
// regra 5 do grau ESCOPO da barreira do texto-fonte): os que o analisador não resolve, e os privados
// de topo declarados noutro ficheiro da mesma biblioteca (um `part`): esses não vão para a unidade,
// e o import do ficheiro do ecrã não os traz.
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';

/// Os nomes escondidos de [unit] (resolvida), que está em [path].
Set<String> nomesEscondidos(CompilationUnit unit, String path) {
  final v = _Escondidos(path);
  unit.accept(v);
  return v.nomes;
}

class _Escondidos extends RecursiveAstVisitor<void> {
  _Escondidos(this.path);

  final String path;
  final nomes = <String>{};

  // (as diretivas não escrevem nomes do código)
  @override
  void visitImportDirective(ImportDirective node) {}

  @override
  void visitExportDirective(ExportDirective node) {}

  @override
  void visitPartDirective(PartDirective node) {}

  @override
  void visitPartOfDirective(PartOfDirective node) {}

  @override
  void visitLibraryDirective(LibraryDirective node) {}

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    super.visitSimpleIdentifier(node);
    if (node.inDeclarationContext()) return;
    final p = node.parent;
    // (só os nomes de partida: o membro de `a.b`, o rótulo de um argumento com nome e o nome de um
    // construtor com ponto resolvem-se pelo alvo, não pelo âmbito)
    final membro = switch (p) {
      PropertyAccess(:final propertyName) => identical(propertyName, node),
      PrefixedIdentifier(:final identifier) => identical(identifier, node),
      MethodInvocation(:final methodName, :final target) => identical(methodName, node) && target != null,
      Label() || ConstructorName() || NamedType() => true,
      _ => false,
    };
    if (membro) return;
    final e = node.element;
    if (e == null) {
      // (o lado esquerdo de uma atribuição, `_x = …`, `_x++`, `_x += 1`, não tem `element`: o
      // analisador guarda-o no writeElement da atribuição. Não é «por resolver»: era o +212 de
      // notas do lote 61)
      if (node.inSetterContext()) return;
      // (um nome que a análise não liga a nada: na unidade gerada também não liga)
      nomes.add(node.name);
      return;
    }
    if (!node.name.startsWith('_') || e.enclosingElement is! LibraryElement) return;
    final onde = e.firstFragment.libraryFragment?.source.fullName;
    if (onde != null && onde != path) nomes.add(node.name);
  }
}
