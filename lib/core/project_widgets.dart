// O catálogo dos widgets do projeto (m7-importador-100-11): as classes públicas da app que estendem
// StatelessWidget ou StatefulWidget, com a assinatura do construtor público sem nome lida por parse
// (o package:analyzer, sem tipos resolvidos e sem correr nada da app). Cada parâmetro tem o nome, o tipo
// escrito, se é nomeado e obrigatório, e o texto da omissão; o tipo literal (texto, inteiro, número,
// booleano, cor, um enum conhecido) diz que controlo o inspetor lhe dá, e o resto fica "outro" (só de
// leitura, como no host_args: nada se adivinha). É assim que se obtém a assinatura, sem registo à mão.
// Só Dart, sem Flutter. Os construtores com nome ficam para depois.
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:path/path.dart' as p;

import 'host_args.dart';
import 'meta.dart' show dartQuote;
import 'model.dart';

/// A prop do TWidgetHost que diz que ele é um widget do projeto (a classe). Não está no meta: o inspetor
/// não a mostra, o codegen não a emite e um DartRAD que não a conheça guarda-a como está.
const projectClassKey = 'ProjectClass';

/// O nome da página da paleta com os widgets da app (traduz-se ao mostrar).
const projectPaletteName = 'Projeto';

/// Os problemas do host [c] (um widget do projeto) contra o [catalog]: a classe que já não existe, um
/// argumento escrito que não está na assinatura, um obrigatório que falta. Vazio se está tudo certo (ou
/// se [c] não é um widget do projeto). O formulário abre sempre; isto é só o aviso.
List<String> projectWidgetProblems(CompModel c, List<ProjectWidget> catalog) {
  final cls = c.props[projectClassKey];
  if (cls is! String || cls.isEmpty) return const [];
  final w = catalog.where((x) => x.className == cls).firstOrNull;
  if (w == null) return ['A classe $cls já não existe no projeto: o ${c.name} fica como está.'];
  final a = hostArgs(c.props['WidgetCode'] as String? ?? '');
  final root = a.root;
  // A classe sem tipos genéricos nem prefixo de import (`const Cls<int>(…)`, `w.Cls(…)` são Cls).
  if (a.error != null || root == null || root.className != cls || root.namedCtor) {
    return ['O código do ${c.name} já não é um $cls(…) que se leia.'];
  }
  final out = <String>[];
  // Os escritos, com qualquer valor (também `child: Padding(…)`, que não é literal).
  final named = {for (final p in w.params) if (p.named) p.name};
  for (final n in root.named) {
    if (!named.contains(n)) out.add('O argumento $n já não existe em $cls.');
  }
  final positional = w.params.where((p) => !p.named).length;
  if (root.positional > positional) out.add('Há argumentos posicionais a mais para $cls.');
  for (final p in w.params.where((x) => x.required)) {
    final written = p.named ? root.named.contains(p.name) : (p.position ?? 0) < root.positional;
    if (!written) out.add('Falta o argumento obrigatório ${p.name} de $cls.');
  }
  return out;
}

/// Os parâmetros da assinatura de [w] que se podem acrescentar ao código lido em [a]: os nomeados, de
/// tipo literal, que ainda não estão escritos (com qualquer valor).
List<ProjectWidgetParam> addableProjectArgs(ProjectWidget w, HostArgs a) {
  final root = a.root;
  if (root == null) return const [];
  return [
    for (final p in w.params)
      if (p.named && p.kind != ProjectParamKind.other && !root.named.contains(p.name)) p,
  ];
}

/// Se a omissão [d] é um literal do tipo de [p], sem nomes privados (`_kGap` não chega ao formulário).
bool _literalDefault(ProjectWidgetParam p, String d) {
  if (d.contains('_')) return false;
  final a = hostArgs('X(v: $d)');
  final arg = a.args.where((x) => x.path == 'X.v').firstOrNull;
  if (arg == null) return false;
  return switch (p.kind) {
    ProjectParamKind.string => arg.kind == HostArgKind.string,
    ProjectParamKind.integer || ProjectParamKind.number => arg.kind == HostArgKind.number,
    ProjectParamKind.boolean => arg.kind == HostArgKind.boolean,
    ProjectParamKind.color => arg.kind == HostArgKind.color,
    ProjectParamKind.enumValue => arg.kind == HostArgKind.enumValue,
    ProjectParamKind.other => false,
  };
}

/// O código com que [w] entra num formulário (a página Projeto da paleta): a classe e os parâmetros
/// obrigatórios, os posicionais pela ordem e depois os nomeados, cada um com [projectArgValue]. Os
/// opcionais ficam de fora (acrescentam-se no inspetor).
String projectWidgetCode(ProjectWidget w) {
  final positional = [
    for (final x in w.params)
      if (!x.named && x.required) x,
  ]..sort((a, b) => (a.position ?? 0).compareTo(b.position ?? 0));
  final args = [
    for (final x in positional) projectArgValue(x),
    for (final x in w.params)
      if (x.named && x.required) '${x.name}: ${projectArgValue(x)}',
  ];
  return '${w.className}(${args.join(', ')})';
}

/// O código do valor com que um parâmetro entra: a omissão da assinatura, se for um literal do tipo;
/// senão, uma amostra neutra do tipo.
String projectArgValue(ProjectWidgetParam p) {
  final d = p.defaultSource;
  if (d != null && d.isNotEmpty && _literalDefault(p, d)) return d;
  return switch (p.kind) {
    ProjectParamKind.string => dartQuote(''),
    ProjectParamKind.integer || ProjectParamKind.number => '0',
    ProjectParamKind.boolean => 'false',
    ProjectParamKind.color => 'Color(0xFF0B5CAD)',
    ProjectParamKind.enumValue => '${p.enumType}.${hostEnumValues[p.enumType]!.first}',
    ProjectParamKind.other => 'null',
  };
}

/// O tipo de um parâmetro, para o controlo do inspetor.
enum ProjectParamKind { string, integer, number, boolean, color, enumValue, other }

/// Um parâmetro do construtor de um widget do projeto.
class ProjectWidgetParam {
  const ProjectWidgetParam({
    required this.name,
    required this.type,
    required this.kind,
    required this.named,
    required this.required,
    this.defaultSource,
    this.enumType,
    this.position,
  });

  final String name;

  /// Num posicional: o lugar na lista dos posicionais do construtor (contando também os que não se
  /// mostram, como um `key` posicional); null num nomeado.
  final int? position;

  /// O tipo tal como está escrito (`String`, `int?`, `MainAxisAlignment`); `dynamic` se não está.
  final String type;
  final ProjectParamKind kind;
  final bool named;
  final bool required;

  /// O texto da omissão (`0`, `'Itens'`, `Colors.red`), ou null.
  final String? defaultSource;

  /// No enum: o tipo dele.
  final String? enumType;

  bool get nullable => type.endsWith('?');
}

/// Um widget do projeto: a classe, o import e os parâmetros do construtor sem nome.
class ProjectWidget {
  const ProjectWidget({required this.className, required this.importUri, required this.params});
  final String className;
  final String importUri;

  /// O que o identifica (duas classes com o mesmo nome em ficheiros diferentes são duas).
  String get id => '$importUri#$className';
  final List<ProjectWidgetParam> params;

  /// Se se pode pôr num formulário: os obrigatórios são todos de tipos literais.
  bool get usable => params.every((x) => !x.required || x.kind != ProjectParamKind.other);
}

/// O maior ficheiro que se lê, e quantos ficheiros no máximo.
const _maxFileBytes = 512 * 1024;
const _maxFiles = 3000;

/// Os widgets declarados em [source] (o ficheiro que se importa com [importUri]). Um ficheiro com erros
/// dá o que o parse conseguir ler.
List<ProjectWidget> projectWidgetsIn(String source, {required String importUri}) {
  final r = parseString(content: source, throwIfDiagnostics: false);
  // Um `part of` não se importa: os widgets dele contam no ficheiro principal, que se lê à parte.
  if (r.unit.directives.any((d) => d is PartOfDirective)) return const [];
  final out = <ProjectWidget>[];
  for (final c in r.unit.declarations.whereType<ClassDeclaration>()) {
    final w = _widget(c, importUri);
    if (w != null) out.add(w);
  }
  return out;
}

ProjectWidget? _widget(ClassDeclaration c, String importUri) {
  final name = c.namePart.typeName.lexeme;
  if (name.startsWith('_') || c.abstractKeyword != null) return null;
  final base = c.extendsClause?.superclass.name.lexeme;
  if (base != 'StatelessWidget' && base != 'StatefulWidget') return null;
  final ctor = c.body.members.whereType<ConstructorDeclaration>().where((x) => x.name == null).firstOrNull;
  if (ctor == null || ctor.factoryKeyword != null) return null;
  // Os tipos dos campos, para os parâmetros `this.x` sem tipo escrito.
  final fields = <String, String>{
    for (final f in c.body.members.whereType<FieldDeclaration>())
      for (final v in f.fields.variables) v.name.lexeme: f.fields.type?.toSource() ?? 'dynamic',
  };
  final params = <ProjectWidgetParam>[];
  var nextPosition = 0;
  for (final fp in ctor.parameters.parameters) {
    final pname = fp.name?.lexeme;
    // O lugar conta todos os posicionais, também os que se saltam, para bater com o código escrito.
    final position = fp.isNamed ? null : nextPosition++;
    if (pname == null || pname == 'key') continue;
    // Um `super.x` (que não é o key) é da classe de cima: o tipo não se sabe daqui, fica "outro".
    final type = fp is SuperFormalParameter ? (fp.type?.toSource() ?? 'dynamic') : _typeOf(fp, fields[pname]);
    final (kind, enumType) = fp is SuperFormalParameter && fp.type == null ? (ProjectParamKind.other, null) : _kindOf(type);
    params.add(ProjectWidgetParam(
      name: pname,
      type: type,
      kind: kind,
      named: fp.isNamed,
      required: fp.isRequired,
      defaultSource: fp.defaultClause?.value.toSource(),
      enumType: enumType,
      position: position,
    ));
  }
  return ProjectWidget(className: name, importUri: importUri, params: List.unmodifiable(params));
}

/// O tipo escrito de [fp]: o dele, ou o do campo (em `this.x`), ou `dynamic`.
String _typeOf(FormalParameter fp, String? fieldType) => fp.type?.toSource() ?? fieldType ?? 'dynamic';

/// O controlo de um tipo escrito: só os literais; o resto é "outro" (nada se adivinha).
(ProjectParamKind, String?) _kindOf(String type) {
  final t = type.endsWith('?') ? type.substring(0, type.length - 1) : type;
  return switch (t) {
    'String' => (ProjectParamKind.string, null),
    'int' => (ProjectParamKind.integer, null),
    'double' || 'num' => (ProjectParamKind.number, null),
    'bool' => (ProjectParamKind.boolean, null),
    'Color' => (ProjectParamKind.color, null),
    _ when hostEnumValues.containsKey(t) => (ProjectParamKind.enumValue, t),
    _ => (ProjectParamKind.other, null),
  };
}

/// Os caminhos (relativos ao lib/) que entram num import gerado.
final _safeImportPath = RegExp(r'^[A-Za-z0-9_./-]+\.dart$');

/// O nome do pacote da app em [projectDir] (o `name:` do pubspec.yaml), ou null.
String? _packageName(String projectDir) {
  final f = File(p.join(projectDir, 'pubspec.yaml'));
  if (!f.existsSync() || f.lengthSync() > 256 * 1024) return null;
  // `name: loja`, também entre aspas e com um comentário no fim.
  final m = RegExp(r'''^name:\s*["']?([a-z_][a-z0-9_]*)["']?\s*(#.*)?$''', multiLine: true)
      .firstMatch(f.readAsStringSync());
  return m?[1];
}

/// Os widgets do projeto em [projectDir]: os .dart do lib/ (sem os gerados, os enormes e o que está por
/// trás de um link), por ordem de nome da classe. Nada se corre: só se lê.
List<ProjectWidget> scanProjectWidgets(String projectDir) {
  final pkg = _packageName(projectDir);
  final lib = Directory(p.join(projectDir, 'lib'));
  if (pkg == null || !lib.existsSync() || FileSystemEntity.isLinkSync(lib.path)) return const [];
  final out = <ProjectWidget>[];
  var files = 0;
  // Uma pasta que não se lê, ou um ficheiro apagado a meio, salta-se: o catálogo fica com o que se leu
  // e o projeto abre sempre.
  void walk(Directory d) {
    final List<FileSystemEntity> entries;
    try {
      entries = d.listSync(followLinks: false);
    } on FileSystemException {
      return;
    }
    for (final e in entries) {
      if (files >= _maxFiles) return;
      if (e is Link) continue;
      if (e is Directory) {
        walk(e);
      } else if (e is File && e.path.endsWith('.dart') && !e.path.endsWith('.g.dart') && !e.path.endsWith('.freezed.dart')) {
        files++;
        final String source;
        try {
          if (e.lengthSync() > _maxFileBytes) continue;
          source = e.readAsStringSync();
        } on FileSystemException {
          continue;
        } on FormatException {
          continue;
        }
        // Só os ficheiros que falam de um widget passam pelo parse (é o que custa).
        if (!source.contains('StatelessWidget') && !source.contains('StatefulWidget')) continue;
        final rel = p.posix.joinAll(p.split(p.relative(e.path, from: lib.path)));
        // Só os caminhos que servem tal como estão num import gerado (sem aspas, $, espaços…): o nome de
        // um ficheiro não pode partir nem acrescentar código ao .g.dart.
        if (!_safeImportPath.hasMatch(rel)) continue;
        out.addAll(projectWidgetsIn(source, importUri: 'package:$pkg/$rel'));
      }
    }
  }

  walk(lib);
  out.sort((a, b) => a.className.compareTo(b.className));
  return out;
}
