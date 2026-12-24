// Os nomes de topo que o projeto importado e o runtime (lib/rad/dartrad.dart) exportam os dois.
//
// Um formulário gerado importa o ficheiro original (e os do projeto que ele usa) e o runtime. Se o
// projeto define um nome de topo que o runtime também exporta (o formatDate de um projeto real), o
// nome fica ambíguo e o formulário não compila. Os formulários importam o runtime com `hide`
// desses nomes: no código deles o nome continua a ser o do projeto, como no original, e nenhum nome
// novo do runtime volta a partir uma app.
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:path/path.dart' as p;

import 'codegen.dart' show runtimeImport;

/// Os nomes públicos declarados no topo de [source]: classes, enums, mixins, extensões com nome,
/// typedefs, funções, getters e variáveis. (Sem os privados, que não se exportam.)
Set<String> topLevelNames(String source) {
  final unit = parseString(content: source, throwIfDiagnostics: false).unit;
  final out = <String>{};
  void add(String? n) {
    if (n != null && n.isNotEmpty && !n.startsWith('_')) out.add(n);
  }

  for (final d in unit.declarations) {
    switch (d) {
      case ClassDeclaration():
        add(d.namePart.typeName.lexeme);
      case EnumDeclaration():
        add(d.namePart.typeName.lexeme);
      case MixinDeclaration():
        add(d.name.lexeme);
      case ExtensionDeclaration():
        add(d.name?.lexeme);
      case ExtensionTypeDeclaration():
        add(d.namePart.typeName.lexeme);
      case GenericTypeAlias():
        add(d.name.lexeme);
      case FunctionTypeAlias():
        add(d.name.lexeme);
      case FunctionDeclaration():
        add(d.name.lexeme);
      case TopLevelVariableDeclaration():
        for (final v in d.variables.variables) {
          add(v.name.lexeme);
        }
      default:
        break;
    }
  }
  return out;
}

/// Os nomes que a unidade [unitCode] (em lib/forms/ do projeto [projectDir]) vê dos ficheiros do
/// projeto e que o runtime também exporta ([runtimeNames]): os declarados nos ficheiros do projeto
/// que ela importa (relativos ou `package:` do próprio pacote) e nos que esses exportam, com o
/// `show` e o `hide` de cada import. Só estes ficam ambíguos: um nome igual num ficheiro que a
/// unidade não vê não se esconde (escondê-lo tirava à unidade o do runtime). Um import com prefixo
/// (`as x`) não põe nomes no âmbito e não conta. [cache]: os nomes que cada ficheiro dá, para as
/// unidades do mesmo projeto não voltarem a ler e a analisar os mesmos ficheiros.
Set<String> unitClashes(
  String unitCode,
  String projectDir,
  Set<String> runtimeNames, {
  Map<String, Set<String>>? cache,
}) {
  if (runtimeNames.isEmpty) return {};
  final lib = p.join(projectDir, 'lib');
  final pubspec = File(p.join(projectDir, 'pubspec.yaml'));
  final name = pubspec.existsSync()
      ? RegExp(r'^name:\s*(\w+)', multiLine: true).firstMatch(pubspec.readAsStringSync())
      : null;
  final package = name?[1];

  /// O ficheiro do projeto de [uri], escrito em [fromDir]; null fora do lib/ do projeto.
  String? fileOf(String uri, String fromDir) {
    if (uri.startsWith('dart:')) return null;
    String path;
    if (uri.startsWith('package:')) {
      if (package == null || !uri.startsWith('package:$package/')) return null;
      path = p.join(lib, uri.substring('package:$package/'.length));
    } else {
      path = p.normalize(p.join(fromDir, uri));
    }
    if (!p.isWithin(lib, path) || p.isWithin(p.join(lib, 'rad'), path) || path.endsWith('.g.dart')) return null;
    return path;
  }

  final memo = cache ?? <String, Set<String>>{};
  final open = <String>{};

  /// Os nomes que [path] dá a quem o importa: os dele e os dos que exporta, cada caminho com o seu
  /// show/hide (num "diamante" o mesmo ficheiro conta pelos dois lados). Um ciclo de exports pára
  /// no ficheiro que já está aberto (os nomes dele já estão a ser contados).
  Set<String> exported(String path) {
    final known = memo[path];
    if (known != null) return known;
    if (!open.add(path)) return const {};
    try {
      final f = File(path);
      if (!f.existsSync()) return memo[path] = const {};
      String text;
      try {
        text = f.readAsStringSync();
      } on FileSystemException {
        return memo[path] = const {}; // (um ficheiro que não se lê não dá nomes: os outros contam na mesma)
      }
      final out = topLevelNames(text);
      for (final d in parseString(content: text, throwIfDiagnostics: false).unit.directives.whereType<ExportDirective>()) {
        final uri = d.uri.stringValue;
        final target = uri == null ? null : fileOf(uri, p.dirname(path));
        if (target != null) out.addAll(_filtered(exported(target), d.combinators));
      }
      return memo[path] = out;
    } finally {
      open.remove(path);
    }
  }

  final out = <String>{};
  final forms = p.join(lib, 'forms');
  for (final d in parseString(content: unitCode, throwIfDiagnostics: false).unit.directives.whereType<ImportDirective>()) {
    if (d.prefix != null) continue; // (`as x`: os nomes ficam atrás do prefixo, sem ambiguidade)
    final uri = d.uri.stringValue;
    final target = uri == null ? null : fileOf(uri, forms);
    if (target == null) continue;
    out.addAll(_filtered(exported(target), d.combinators).intersection(runtimeNames));
  }
  return out;
}

/// [names] com o `show` e o `hide` de um import ou de um export.
Set<String> _filtered(Set<String> names, NodeList<Combinator> combinators) {
  var out = names;
  for (final c in combinators) {
    if (c is ShowCombinator) {
      final shown = {for (final n in c.shownNames) n.name};
      out = out.intersection(shown);
    } else if (c is HideCombinator) {
      out = out.difference({for (final n in c.hiddenNames) n.name});
    }
  }
  return out;
}

/// [unitCode] com o import do runtime a esconder [names] (por ordem, para o diff ficar estável). Sem
/// nomes, ou sem esse import, fica igual.
String hideRuntimeNames(String unitCode, Set<String> names) {
  if (names.isEmpty) return unitCode;
  final sorted = names.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return unitCode.replaceFirst("import '$runtimeImport';", "import '$runtimeImport' hide ${sorted.join(', ')};");
}
