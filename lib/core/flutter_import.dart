// Conversor de ecrãs Flutter (widgets escritos à mão) → formulários DartRAD.
//
// Lê o código-fonte com o package:analyzer (sem o compilar) e, para cada classe
// StatelessWidget ou State<...>, converte a árvore devolvida pelo build():
//  - os widgets que o DartRAD conhece passam a componentes (Column → TFlowPanel,
//    Text → TLabel, ElevatedButton → TButton, TextField → TEdit…);
//  - o resto fica num TWidgetHost com o código original (nada se perde);
//  - os campos e métodos do State passam para a unidade do formulário; o
//    initState vira formCreate e o dispose vira formClose;
//  - os textos que dependem do estado ficam num _updateTexts(), chamado ao abrir
//    e onde havia setState;
//  - o que precisa de mão humana vai para a lista de tarefas do relatório.
// É conservador: prefere deixar código num TWidgetHost a inventar.
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:path/path.dart' as p;

import 'atomic_write.dart';
import 'codegen.dart';
import 'flutter_types.dart';
import 'import_report_en.dart';
import 'meta.dart';
import 'model.dart';
import 'picture_path.dart';
import 'project_io.dart';
import 'pubspec_sdk.dart';
import 'rotas_import.dart';
import 'runtime_hide.dart';
import 'route_map.dart';

part 'flutter_import_estado.dart';
part 'flutter_import_layout.dart';
part 'flutter_import_app_raiz.dart';
part 'flutter_import_chart.dart';
part 'flutter_import_chart_dica.dart';
part 'flutter_import_chart_eixo.dart';
part 'flutter_import_cores.dart';
part 'flutter_import_variantes.dart';
part 'flutter_import_barra.dart';
part 'flutter_import_estilo.dart';
part 'flutter_import_atalhos.dart';
part 'flutter_import_fonte.dart';
part 'flutter_import_app_cupertino.dart';
part 'flutter_import_segmentos.dart';
part 'flutter_import_gaveta.dart';
part 'flutter_import_rail.dart';

/// A raiz de um TWidgetHost (m4-importador-1-1-36): [host] é o nome do componente, [widget] o widget da
/// raiz no original (`Card`, `ListView.builder`), [cause] o motivo (o mesmo texto da nota «a rever»),
/// [offset] a posição na fonte que o conversor leu e [origin] o ficheiro:linha, quando se sabe.
class HostRoot {
  const HostRoot({required this.host, required this.widget, required this.cause, required this.offset, this.origin});

  final String host, widget, cause;
  final int offset;
  final String? origin;

  HostRoot withOrigin(String? origin) =>
      HostRoot(host: host, widget: widget, cause: cause, offset: offset, origin: origin);

  HostRoot renamed(String host) => HostRoot(host: host, widget: widget, cause: cause, offset: offset, origin: origin);
}

/// Um ecrã convertido.
class ImportedScreen {
  ImportedScreen({
    required this.className,
    required this.form,
    required this.code,
    required this.converted,
    required this.hosted,
    required this.todos,
    this.storeModel,
    this.hostedWidgets = 0,
    this.appTheme = const {},
    this.hostRoots = const [],
  });

  /// As raízes dos TWidgetHost que ficaram (m4-importador-1-1-36): o host, de onde vem o código e
  /// porquê, para o relatório do portão. Só leitura: não muda a conversão.
  final List<HostRoot> hostRoots;

  /// O tema que uma classe App (MaterialApp/CupertinoApp na raiz, com o home num TFormHost) pede e que o
  /// projeto sabe guardar: `seedColor` e `themeMode` (os campos do RadProject). Vazio nos outros ecrãs.
  final Map<String, String> appTheme;

  /// Classe original (HomeScreen).
  final String className;

  /// O formulário (TForm com os componentes).
  final CompModel form;

  /// A unidade do programador (formX.dart).
  final String code;

  /// Quantos widgets viraram componentes e quantos TWidgetHost ficaram.
  final int converted, hosted;

  /// Quantos widgets ficaram DENTRO dos TWidgetHost (um host com o ecrã inteiro conta
  /// todos os widgets que tem, não 1).
  final int hostedWidgets;

  /// O que precisa de ser revisto à mão.
  final List<String> todos;
  final String? storeModel;

  double get coverage {
    final h = hostedWidgets > hosted ? hostedWidgets : hosted;
    return converted + h == 0 ? 1 : converted / (converted + h);
  }
}

void _storeSummary(StringBuffer out, Iterable<ImportedScreen> screens) {
  final entries = [
    for (final s in screens)
      if (s.storeModel != null) '- `${s.form.name}` → `${s.storeModel}`',
  ];
  if (entries.isEmpty) return;
  out
    ..writeln('## Estado dos formulários')
    ..writeln('A app tem de fornecer um StoreProvider acima dos formulários indicados. '
        'Cada formulário lê o store do contexto e atualiza o modelo e os textos quando o estado muda.')
    ..writeAll(entries, '\n')
    ..writeln()
    ..writeln();
}

class FlutterImportResult {
  FlutterImportResult(this.screens, this.warnings, {this.typesLine = ''});
  final List<ImportedScreen> screens;
  final List<String> warnings;

  /// "Tipos: resolvidos pelo analisador… / deduzidos…" (repetido em cada ecrã do relatório).
  final String typesLine;

  /// Relatório em Markdown (para o programador rever).
  String report(String source) => _report(source, individual: true);

  String _report(String source, {required bool individual}) {
    final b = StringBuffer()
      ..writeln('# Importação de ecrãs Flutter para o DartRAD')
      ..writeln()
      ..writeln('Origem: `$source`')
      ..writeln();
    if (individual) _storeSummary(b, screens);
    for (final w in warnings) {
      b.writeln('- Aviso: $w');
    }
    if (screens.isEmpty) b.writeln('Nenhum ecrã encontrado (classes StatelessWidget ou State<...> com build).');
    for (final s in screens) {
      b
        ..writeln('## ${s.className} → ${s.form.name}')
        ..writeln()
        ..writeln(
          '- Componentes DartRAD: ${s.converted}; TWidgetHost (código original): ${s.hosted}, com cerca de '
          '${s.hostedWidgets} widgets dentro (${(s.coverage * 100).round()}% convertido).',
        );
      if (typesLine.isNotEmpty) b.writeln('- $typesLine');
      if (s.todos.isEmpty) {
        b.writeln('- Nada a rever.');
      } else {
        b.writeln('- A rever:');
        for (final t in s.todos) {
          b.writeln('  - [ ] $t');
        }
      }
      b.writeln();
    }
    return b.toString();
  }
}

/// Converte os ecrãs de [source]. [sourceImport] é o import do ficheiro original
/// visto de lib/forms/ (por ex. '../screens/home.dart'), para os TWidgetHost e as
/// classes auxiliares continuarem a existir. [taken] = nomes de formulários que já
/// existem no projeto.
/// [provided]: os tipos que a app já fornece pelo Provider (o relatório só lista os que faltam).
/// Os widgets que o analisador resolveu (ver [ResolvedTypes.widgets]) para o ficheiro que se está
/// a importar: o [_call] pergunta-lhes primeiro. Só vivem durante um [importFlutterSource].
Map<String, String> _resolvedCalls = const {};

/// O prefixo das declarações que as gavetas de outros ficheiros ganham no fim da fonte.
const _externalPrefix = '_dartradGavetaExterna_';

/// Se cada chamada é um widget, pelo tipo (ver [ResolvedTypes.widgetness]); como [_resolvedCalls].
Map<String, bool> _resolvedWidgetness = const {};

/// O lugar de cada argumento pelo tipo declarado do parâmetro (ver [ResolvedTypes.slots]).
Map<String, String> _resolvedSlots = const {};

FlutterImportResult importFlutterSource(
  String source, {
  String? sourceImport,
  Set<String> taken = const {},
  Set<String> provided = const {},
  Map<String, Set<String>> indirect = const {},
  Map<String, String> extensions = const {},
  Map<String, String> typeImports = const {},
  Map<String, String> memberTypes = const {},
  Map<String, double> maxWidths = const {},
  Map<String, double> cards = const {},
  Map<String, String> chartCurrencies = const {},
  ResolvedTypes resolved = ResolvedTypes.empty,
}) {
  final before = _resolvedCalls, beforeW = _resolvedWidgetness, beforeS = _resolvedSlots;
  _resolvedSlots = resolved.slots;
  _resolvedCalls = resolved.widgets;
  _resolvedWidgetness = resolved.widgetness;
  try {
    return _importFlutterSource(
      source,
      sourceImport: sourceImport,
      taken: taken,
      provided: provided,
      indirect: indirect,
      extensions: extensions,
      typeImports: typeImports,
      memberTypes: memberTypes,
      maxWidths: maxWidths,
      cards: cards,
      chartCurrencies: chartCurrencies,
      resolved: resolved,
    );
  } finally {
    _resolvedCalls = before;
    _resolvedWidgetness = beforeW;
    _resolvedSlots = beforeS;
  }
}

/// [s] com a origem de cada raiz de host (m4-importador-1-1-36): a linha no ficheiro ([original], o
/// texto antes do que se acrescentou no fim de [source]), o widget de fora ([externalAt]: início, fim e
/// nome do código dele) com a linha na declaração, ou o código acrescentado (um diálogo, uma gaveta).
ImportedScreen _withHostOrigins(
  ImportedScreen s,
  String original,
  String source,
  List<(int, int, String)> externalAt,
) {
  if (s.hostRoots.isEmpty) return s;
  int lineAt(String text, int from, int to) => '\n'.allMatches(text.substring(from, to.clamp(from, text.length))).length + 1;
  String? originOf(int offset) {
    if (offset < 0 || offset > source.length) return null;
    if (offset < original.length) return '${lineAt(original, 0, offset)}';
    for (final (start, end, name) in externalAt) {
      if (offset >= start && offset < end) return '$name (widget de fora), linha ${lineAt(source, start, offset)}';
    }
    return 'código acrescentado pelo importador';
  }

  return ImportedScreen(
    className: s.className,
    form: s.form,
    code: s.code,
    converted: s.converted,
    hosted: s.hosted,
    todos: s.todos,
    storeModel: s.storeModel,
    hostedWidgets: s.hostedWidgets,
    appTheme: s.appTheme,
    hostRoots: [for (final h in s.hostRoots) h.withOrigin(originOf(h.offset))],
  );
}

FlutterImportResult _importFlutterSource(
  String source, {
  String? sourceImport,
  Set<String> taken = const {},
  Set<String> provided = const {},
  Map<String, Set<String>> indirect = const {},
  Map<String, String> extensions = const {},
  Map<String, String> typeImports = const {},
  Map<String, String> memberTypes = const {},
  Map<String, double> maxWidths = const {},
  Map<String, double> cards = const {},
  Map<String, String> chartCurrencies = const {},
  ResolvedTypes resolved = ResolvedTypes.empty,
}) {
  // (o texto do ficheiro antes do que se acrescenta no fim: a origem das raízes dos hosts, 1-1-36)
  final original = source;
  final externalAt = <(int, int, String)>[];
  // Os diálogos abertos pelos ecrãs (lacuna 5): as classes deles entram no fim da fonte e viram
  // formulários de diálogo; as chamadas trocam-se no código (ver [_inlineDialogs]).
  final (dialogClasses, dialogSubs) = _inlineDialogs(source, taken: {...taken.map((t) => t.toLowerCase())});
  if (dialogClasses.isNotEmpty) source = '$source\n\n${dialogClasses.join('\n\n')}\n';
  // As gavetas dadas noutros ficheiros (m4-importador-1-1-21, fatia 3) entram no fim da fonte,
  // como declarações à parte: o conversor lê-as como lê o resto (os offsets e o texto certos), e
  // nunca vão para a unidade gerada (ver [_externalPrefix]).
  if (resolved.externalDrawers.isNotEmpty) {
    source =
        '$source\n\n${[for (final e in resolved.externalDrawers.entries) 'final $_externalPrefix${e.key} = ${e.value.$1};'].join('\n')}\n';
  }
  // Os widgets da app com o build noutro ficheiro do pacote (lacuna 4 dos corpora) também entram no
  // fim da fonte: o conversor trata-os como os do mesmo ficheiro (no lugar, cartão em código ou host),
  // e nunca são ecrãs nem vão para a unidade (ela importa o ficheiro deles).
  final appWidgets = resolved.externalWidgets.keys.toSet();
  if (appWidgets.isNotEmpty) {
    // (os tipos de cada um, deslocados para onde ele fica: as variáveis do build de um que passa a
    // moldura deixam de ficar dynamic, o LeaderboardView do io_flip no completo de 6b33da4d)
    var at = source.length + 2;
    for (final MapEntry(key: name, value: (code, _)) in resolved.externalWidgets.entries) {
      resolved = resolved.withExternalAt(name, at);
      externalAt.add((at, at + code.length, name));
      at += code.length + 2;
    }
    source = '$source\n\n${[for (final e in resolved.externalWidgets.values) e.$1].join('\n\n')}\n';
  }
  final parsed = parseString(content: source, throwIfDiagnostics: false);
  final unit = parsed.unit;
  final warnings = <String>[
    if (parsed.errors.isNotEmpty)
      'o ficheiro tem ${parsed.errors.length} erro(s) de sintaxe; a conversão pode estar incompleta',
  ];
  final classes = unit.declarations.whereType<ClassDeclaration>().toList();
  String nameOf(ClassDeclaration c) => c.namePart.typeName.lexeme;
  // (um ecrã por uma base da app, com o pub get, conta como o StatelessWidget ou o State de que
  // ela vem: m4-importador-1-1-21)
  // (`fora:…`: com dúvida, fica como estava, com o porquê nos avisos)
  String? resolvedScreen(ClassDeclaration c) {
    final r = resolved.screens[nameOf(c)];
    return r == null || r.startsWith('fora:') ? null : r;
  }

  for (final MapEntry(key: name, value: why) in resolved.screens.entries) {
    if (why.startsWith('fora:')) {
      warnings.add('$name: não entra como ecrã pela base da app (${why.substring(5)}): o formulário não tem isso.');
    }
  }
  String? superOf(ClassDeclaration c) =>
      resolvedScreen(c)?.split(':').first ?? c.extendsClause?.superclass.name.lexeme;
  String? stateWidget(ClassDeclaration c) {
    final r = resolvedScreen(c);
    if (r != null && r.startsWith('State:')) return r.substring(6);
    final arg = c.extendsClause?.superclass.typeArguments?.arguments.firstOrNull;
    return arg is NamedType ? arg.name.lexeme : null;
  }

  final widgets = {for (final c in classes) nameOf(c): c};
  final imports = [
    for (final d in unit.directives)
      if (d is ImportDirective) source.substring(d.offset, d.end),
  ];
  for (final (_, extra) in [...resolved.externalDrawers.values, ...resolved.externalWidgets.values]) {
    for (final i in extra) {
      if (!imports.contains(i)) imports.add(i);
    }
  }
  final externalDrawers = <String, Expression>{
    for (final d in unit.declarations.whereType<TopLevelVariableDeclaration>())
      for (final v in d.variables.variables)
        if (v.name.lexeme.startsWith(_externalPrefix) && v.initializer != null)
          v.name.lexeme.substring(_externalPrefix.length): v.initializer!,
  };
  final used = {...taken.map((t) => t.toLowerCase())};
  final screens = <ImportedScreen>[];
  // Declarações privadas do ficheiro (classes, funções, constantes): vão também
  // para a unidade, porque o código posto nos TWidgetHost pode usá-las e, sendo
  // privadas, não se veem através do import do ficheiro original.
  // Fica de fora só o State do ecrã convertido quando o widget dele é público (o
  // formulário substitui-o). Os widgets privados (_Cartao, _Grelha…) copiam-se sempre,
  // mesmo o que deu origem ao formulário: outras classes do ficheiro chamam-nos.
  // Só se copiam as que o formulário usa (ver _Converter.convert); cada uma vai com os
  // nomes que declara (vazio = extensão, que se usa sem dizer o nome: fica sempre).
  List<(Set<String>, String)> privates(ClassDeclaration except) {
    final exceptArg = except.extendsClause?.superclass.typeArguments?.arguments.firstOrNull;
    final dropExcept = superOf(except) == 'State' && exceptArg is NamedType && !exceptArg.name.lexeme.startsWith('_');
    return [
      for (final d in unit.declarations)
        if ((d != except || !dropExcept) && _isPrivate(d) && !_declaredNames(d).any((n) => n.startsWith(_externalPrefix)))
          (_declaredNames(d), source.substring(d.offset, d.end)),
    ];
  }

  bool isScreen(ClassDeclaration c) {
    final sup = superOf(c);
    if (sup == 'StatelessWidget') return !nameOf(c).startsWith('_');
    if (sup == 'State') {
      final w = stateWidget(c);
      return w != null && !w.startsWith('_');
    }
    return false;
  }

  final anyPublic = classes.any((c) => !appWidgets.contains(nameOf(c)) && isScreen(c));
  // (duas voltas: primeiro o nome do formulário de cada ecrã do ficheiro, depois a conversão; assim uma
  // classe App cujo home é outro ecrã daqui sabe o nome do formulário dele, a DECISÃO A de 10/12)
  final plans = <(ClassDeclaration, String, Expression, String)>[];
  for (final c in classes) {
    if (appWidgets.contains(nameOf(c))) continue; // (um widget da app de outro ficheiro: nunca é ecrã)
    if (anyPublic && !isScreen(c)) continue;
    final sup = superOf(c);
    String widgetName;
    if (sup == 'StatelessWidget') {
      widgetName = nameOf(c);
    } else if (sup == 'State') {
      widgetName =
          stateWidget(c) ??
          nameOf(c).replaceFirst(RegExp(r'^_'), '').replaceFirst(RegExp(r'State$'), '');
    } else {
      continue;
    }
    final build = c.body.members.whereType<MethodDeclaration>().where((m) => m.name.lexeme == 'build').firstOrNull;
    if (build == null) continue;
    final root = _returned(build.body);
    if (root == null) {
      warnings.add('${nameOf(c)}: não encontrei o que o build() devolve');
      continue;
    }
    // FormHome a partir de HomeScreen / HomePage / HomeView.
    var base = widgetName.replaceFirst(RegExp(r'^_'), '').replaceFirst(RegExp(r'(Screen|Page|View|Widget)$'), '');
    if (base.isEmpty || !RegExp(r'^[A-Za-z]').hasMatch(base)) base = 'Imported';
    var formName = 'Form$base';
    for (var n = 2; used.contains(formName.toLowerCase()); n++) {
      formName = 'Form$base$n';
    }
    used.add(formName.toLowerCase());
    plans.add((c, widgetName, root, formName));
  }
  // As classes cujo build devolve um MaterialApp/CupertinoApp/WidgetsApp (as «App»): o home de uma
  // App não pode ser outra App (o ciclo, condição 3).
  final screenForms = {for (final (_, w, _, f) in plans) w: f};
  final appRoots = {
    for (final (_, w, r, _) in plans)
      if (const {'MaterialApp', 'CupertinoApp', 'WidgetsApp'}.contains(_rootCallName(r))) w,
  };
  for (final (c, widgetName, root, formName) in plans) {
    final conv = _Converter(source, formName, sourceImport, widgets)
      ..screenForms = screenForms
      ..appRoots = appRoots
      ..provided = provided
      ..indirect = indirect
      ..extensions = extensions
      ..typeImports = typeImports
      // Os tipos dos membros das classes do pacote e do próprio ficheiro (c.sections →
      // List<LeaderSection>, context.l10n → AppL10n).
      ..memberTypes = {...memberTypes, ..._memberTypesOf(unit)}
      ..maxWidths = maxWidths
      ..chartCurrencies = chartCurrencies
      ..cardWidgets = {
        ...spacerConsts(source),
        ...numericConsts(source, cards),
        ...cardThemeIndex(source),
        ...appColorConsts(source),
        ...cards,
      }
      ..resolved = resolved
      ..externalDrawers = externalDrawers
      ..dialogSubs = dialogSubs;
    screens.add(_withHostOrigins(conv.convert(c, root, widgets[widgetName], imports, privates(c)), original, source, externalAt));
  }
  // Um diálogo cuja chamada não ficou trocada em nenhum ecrã (o texto mexido por outra troca) sai:
  // seria um formulário que ninguém abre (a revisão de 0c665ee, MEDIUM 6).
  final dialogNames = {for (final v in dialogSubs.values) RegExp(r'^TForm(\w+)\(').firstMatch(v)![1]!};
  screens.removeWhere(
    (s) => dialogNames.contains(s.className) && !screens.any((o) => o.code.contains('TForm${s.className}().showModal()')),
  );
  return FlutterImportResult(
    screens,
    warnings,
    typesLine: resolved.isEmpty
        ? 'Tipos: deduzidos pelo importador (o analisador do Dart não os resolveu).'
        : 'Tipos: resolvidos pelo analisador do Dart (${resolved.types.length} expressões no ficheiro).',
  );
}

/// Os tipos que o código em [dir]/lib fornece pelo Provider: `Provider<T>`,
/// `ChangeNotifierProvider<T>`, `…Provider.value(value: T(…))`, `create: (_) => T(…)`.
Set<String> providedServices(String dir) {
  final lib = Directory(p.join(dir, 'lib'));
  if (!lib.existsSync()) return const {};
  final out = <String>{};
  for (final f in lib.listSync(recursive: true, followLinks: false).whereType<File>()) {
    if (!f.path.endsWith('.dart')) continue;
    out.addAll(providersIn(f.readAsStringSync()));
  }
  return out;
}

/// Os tipos que o código [t] fornece pelo Provider (ver providedServices).
Set<String> providersIn(String t) {
  if (!t.contains('Provider')) return const {};
  return {
    for (final re in [
      RegExp(r'\b\w*Provider\w*<([A-Z]\w*)\??>'),
      RegExp(r'create:\s*\([^)]*\)\s*=>\s*([A-Z]\w*)[.(]'),
      RegExp(r'Provider\w*\.value\(\s*value:\s*([A-Z]\w*)[.(]'),
    ])
      for (final m in re.allMatches(t)) m[1]!,
  };
}

/// O que o importador fica a saber do pacote de origem de [file] (o que tem o pubspec acima
/// dele; sem pacote, [fallbackDir]) antes de importar um ecrã:
/// - `indirect`: as leituras indiretas, o que pedem as classes e as extensões do context;
/// - `extensions`: as extensões do context simples (contentLang…), reescritas e ouvidas fora
///   do build;
/// - `typeImports`: onde estão os tipos (para importar os que as reescritas trazem);
/// - `memberTypes`: os tipos dos membros das classes (para não pôr dynamic);
/// - `maxWidths`: os widgets que centram o conteúdo com uma largura máxima (ver [maxWidthIndex]);
/// - `cards`: os widgets que põem o conteúdo num cartão (ver [cardIndex]).
/// Conta o pacote de origem e os pacotes dele que estão ao lado (`path:` no pubspec): numa app
/// partida em pacotes, as extensões, os serviços e os modelos que um ecrã usa podem estar
/// noutro. Em caso de nomes iguais vale o de origem.
/// O IDE e o banco (e o portão) usam os dois esta função: o que o portão mede é o que o IDE gera.
({
  Map<String, Set<String>> indirect,
  Map<String, String> extensions,
  Map<String, String> typeImports,
  Map<String, String> memberTypes,
  Map<String, double> maxWidths,
  Map<String, double> cards,
})
sourceIndexes(String file, String fallbackDir) {
  final pkg = _packageOf(file);
  final root = _packageRoot(file) ?? fallbackDir;
  final beside = [for (final e in pathDependencies(root).entries) (e.key, e.value)];
  return (
    indirect: pkg == null ? const {} : {for (final (_, dir) in beside) ...serviceIndex(dir), ...serviceIndex(root)},
    extensions: pkg == null
        ? const {}
        : {for (final (_, dir) in beside) ...extensionIndex(dir), ...extensionIndex(root)},
    typeImports: pkg == null
        ? const {}
        : {for (final (name, dir) in beside) ...typeImports(dir, name), ...typeImports(root, pkg.$1)},
    memberTypes: {for (final (_, dir) in beside) ...memberTypes(dir), ...memberTypes(root)},
    maxWidths: {for (final (_, dir) in beside) ...maxWidthIndex(dir), ...maxWidthIndex(root)},
    cards: {for (final (_, dir) in beside) ...cardIndex(dir), ...cardIndex(root)},
  );
}

/// Os widgets de [dir]/lib que põem o que recebem (`children` ou `child`) dentro de um cartão:
/// nome → a margem de dentro do cartão. De um widget da app que está noutro ficheiro o
/// importador só vê o nome: sem isto, uma secção que é um `Card` saía uma coluna sem cor nem
/// sombra. Conta o widget cujo `build` devolve logo um `Card(…)`; a margem é a do primeiro
/// `Padding(padding: EdgeInsets.all(N))` lá dentro (0 se não houver).
/// Os espaçadores guardados em constantes de topo (`const colDivider = SizedBox(height: 10);`):
/// `<nome>#sizedH` ou `<nome>#sizedW` com o valor. Usados pelo nome noutros ecrãs, convertem-se
/// como o SizedBox (antes ficavam num host).
/// A borda e o raio dos cartões do tema da app (`ThemeData(cardTheme: CardThemeData(shape:
/// RoundedRectangleBorder(borderRadius: …, side: BorderSide(color: …, width: …))))`, também com o
/// `CardTheme` de antes do Flutter 3.32): `theme#cardRadius`, `theme#cardBorderWidth` e a cor no
/// nome da chave, `theme#cardBorderColor=<expressão>` (o índice só guarda números; o conversor
/// lê a expressão com o `color`). Vazio sem cardTheme. (m4-importador-1-1-12)
Map<String, double> cardThemeIndex(String source) {
  if (!source.contains('cardTheme')) return const {};
  final unit = parseString(content: source, throwIfDiagnostics: false).unit;
  for (final type in const ['CardThemeData', 'CardTheme']) {
    final finder = _WidgetFinder(type);
    unit.accept(finder);
    for (final call in finder.calls) {
      final shape = _named(_call(call)!.$3, 'shape');
      final sc = shape == null ? null : _call(shape);
      if (sc == null) continue;
      final out = <String, double>{};
      final radius = RegExp(r'(?<!\w)(?:Radius|BorderRadius)?\.circular\((\d+(?:\.\d+)?)\)').firstMatch(shape!.toSource());
      if (radius != null) out['theme#cardRadius'] = double.parse(radius[1]!);
      final side = _named(sc.$3, 'side');
      final sideCall = side == null ? null : _call(side);
      if (sideCall != null && sideCall.$1 == 'BorderSide') {
        final width = _named(sideCall.$3, 'width');
        out['theme#cardBorderWidth'] = width is IntegerLiteral
            ? width.value!.toDouble()
            : (width is DoubleLiteral ? width.value : 1);
        final color = _themeColor(_named(sideCall.$3, 'color'));
        if (color != null) out['theme#cardBorderColor=$color'] = 1;
      }
      if (out.isNotEmpty) return out;
    }
  }
  return const {};
}

/// Uma cor do tema escrita noutro ficheiro, já convertida: `Color(0xFFCCCCCC)` → `#FFCCCCCC`,
/// `Colors.grey` → a cor DartRAD dela, `….colorScheme.outlineVariant` (ou `scheme.x`) →
/// `clOutlineVariant`; null se não for nenhuma destas.
String? _themeColor(Expression? e) {
  if (e == null) return null;
  final c = _call(e);
  if (c != null && c.$1 == 'Color' && c.$2 == null) {
    final v = c.$3.arguments.firstOrNull;
    if (v is IntegerLiteral && v.value != null) return '#${v.value!.toRadixString(16).padLeft(8, '0').toUpperCase()}';
    return null;
  }
  final t = e.toSource();
  final m = RegExp(r'^Colors\.(\w+?)(?:\.shade\d+|\[\d+\])?$').firstMatch(t);
  if (m != null) return _materialColors[m[1]];
  final s = RegExp(r'^(?:\w+\.)*(?:colorScheme|scheme|cs)\.(\w+)$').firstMatch(t);
  if (s == null) return null;
  final name = 'cl${s[1]![0].toUpperCase()}${s[1]!.substring(1)}';
  return radColorValues.containsKey(name) ? name : null;
}

/// As constantes numéricas de topo (`const double kReadingMaxWidth = 720;`): `<nome>#num`. Com
/// [known] (as de outros ficheiros), também os nomes que só apontam para outra
/// (`const double _kNoticesWidth = kReadingMaxWidth;`).
Map<String, double> numericConsts(String source, [Map<String, double> known = const {}]) {
  final out = <String, double>{};
  final decl = RegExp(r'^const\s+(?:double|int|num)?\s*(\w+)\s*=\s*([\w.]+)\s*;', multiLine: true);
  for (final m in decl.allMatches(source)) {
    final v = double.tryParse(m[2]!) ?? out['${m[2]}#num'] ?? known['${m[2]}#num'];
    if (v != null) out['${m[1]}#num'] = v;
  }
  return out;
}

Map<String, double> spacerConsts(String source) => {
  for (final m in RegExp(
    r'^const\s+(?:Widget\s+|SizedBox\s+)?(\w+)\s*=\s*SizedBox\(\s*(height|width)\s*:\s*(\d+(?:\.\d+)?)\s*,?\s*\)\s*;',
    multiLine: true,
  ).allMatches(source))
    '${m[1]}#sized${m[2] == 'height' ? 'H' : 'W'}': double.parse(m[3]!),
};

/// Um widget da app que entrega os filhos que recebe (`children: children`, `...children`) a um
/// ListView ou a uma Column sem `spacing:` nem `separatorBuilder`: entre eles não há espaço
/// (`<widget>#gap` = 0; sem isto o contentor convertido ficava com 12 de omissão). Se é um
/// ListView com a margem escrita em números (`padding: EdgeInsets.fromLTRB(12, 12, 12, 96)`), a
/// margem também: `#padH` (os lados, se iguais), `#padT`, `#padB` (o contentor da app ficava com
/// 16 de omissão nos quatro lados).
void _indexChildrenHolder(String src, String cls, Map<String, double> out) {
  final passes = RegExp(
    r'\b(ListView|Column)\((?:(?!\b(?:ListView|Column)\().)*?(?:children:\s*(?:widget\.)?children\b|\.\.\.(?:widget\.)?children\b)',
    dotAll: true,
  ).firstMatch(src);
  if (passes == null || RegExp(r'spacing:|separatorBuilder').hasMatch(passes[0]!)) return;
  final owner = RegExp(r'\bextends\s+State<(\w+)>').firstMatch(src)?[1] ?? cls;
  out['$owner#gap'] = 0;
  // O espaço que o widget põe antes dos filhos (`const SizedBox(height: 8), ...children`, a seguir
  // ao título de uma secção): `#beforeKids`.
  final before = RegExp(r'SizedBox\(\s*height:\s*(\d+(?:\.\d+)?)\s*,?\s*\)\s*,\s*\.\.\.(?:widget\.)?children\b')
      .firstMatch(src);
  if (before != null) out['$owner#beforeKids'] = double.parse(before[1]!);
  // A margem do ListView que rola (a do primeiro ListView do build).
  final lv = RegExp(
    r'\bListView\((?:(?!\bListView\().)*?padding:\s*(?:const\s+)?EdgeInsets\.(all|fromLTRB|symmetric)\(([^)]*)\)',
    dotAll: true,
  ).firstMatch(src);
  if (lv == null) return;
  final nums = [for (final m in RegExp(r'(\w+:\s*)?(\d+(?:\.\d+)?)').allMatches(lv[2]!)) (m[1], double.parse(m[2]!))];
  if (RegExp(r'[A-Za-z_]\w*\.|[+\-*/]').hasMatch(lv[2]!)) return; // (contas ou nomes: não se sabe)
  switch (lv[1]) {
    case 'all' when nums.length == 1:
      out['$owner#padH'] = nums[0].$2;
    case 'fromLTRB' when nums.length == 4 && nums[0].$2 == nums[2].$2:
      out['$owner#padH'] = nums[0].$2;
      out['$owner#padT'] = nums[1].$2;
      out['$owner#padB'] = nums[3].$2;
    case 'symmetric':
      for (final (k, v) in nums) {
        if (k?.startsWith('horizontal') ?? false) out['$owner#padH'] = v;
        if (k?.startsWith('vertical') ?? false) out['$owner#padT'] = out['$owner#padB'] = v;
      }
  }
}

/// Uma página da app que põe os slivers que recebe numa margem
/// (`SliverPadding(padding: EdgeInsets.fromLTRB(x, 8, x, 32), sliver: SliverMainAxisGroup(slivers:
/// slivers))`): `#padH` com o x (um número, ou o mínimo de um `….clamp(16.0, …)` que o calcula,
/// a margem no telemóvel), `#padT` e `#padB`. Sem isto o contentor dos slivers ficava sem margem.
void _indexSliverPadding(String src, String cls, Map<String, double> out) {
  final m = RegExp(
    r'SliverPadding\(\s*padding:\s*(?:const\s+)?EdgeInsets\.fromLTRB\(\s*(\w+(?:\.\d+)?)\s*,\s*(\d+(?:\.\d+)?)\s*,\s*(\w+(?:\.\d+)?)\s*,\s*(\d+(?:\.\d+)?)\s*\)\s*,\s*sliver:\s*SliverMainAxisGroup\(\s*slivers:\s*(?:widget\.)?slivers\b',
  ).firstMatch(src);
  if (m == null || m[1] != m[3]) return;
  final side =
      double.tryParse(m[1]!) ??
      double.tryParse(
        RegExp('\\b${RegExp.escape(m[1]!)}\\s*=[^;]*\\.clamp\\(\\s*(\\d+(?:\\.\\d+)?)').firstMatch(src)?[1] ?? '',
      );
  if (side == null) return;
  final owner = RegExp(r'\bextends\s+State<(\w+)>').firstMatch(src)?[1] ?? cls;
  out['$owner#padH'] = side;
  out['$owner#padT'] = double.parse(m[2]!);
  out['$owner#padB'] = double.parse(m[4]!);
  // A margem centra o conteúdo com o `maxWidth` da página (`(c.crossAxisExtent - maxWidth) / 2`):
  // "#centers", e o maxWidth de omissão, se for um número ("#maxW").
  if (RegExp('\\b${RegExp.escape(m[1]!)}\\s*=[^;]*-\\s*(?:widget\\.)?maxWidth\\b').hasMatch(src)) {
    out['$owner#centers'] = 1;
    final dflt = RegExp(r'this\.maxWidth\s*=\s*(\d+(?:\.\d+)?)').firstMatch(src)?[1];
    if (dflt != null) out['$owner#maxW'] = double.parse(dflt);
  }
}

/// As funções de topo de [source] que devolvem um `InputDecoration` com a dica ou o rótulo vindos
/// de um parâmetro (a `textFieldDecoration(context, hintText)` do dynamic_theme devolve
/// `InputDecoration(hintText: hintText)`): `<função>#hint` e `<função>#label`, com a posição do
/// parâmetro. Um campo com `decoration: textFieldDecoration(context, 'Enter your API key')`
/// fica com essa dica (perdia-se: o dynamic_theme).
Map<String, double> decorationFunctions(String source) {
  final out = <String, double>{};
  final unit = parseString(content: source, throwIfDiagnostics: false).unit;
  for (final fn in unit.declarations.whereType<FunctionDeclaration>()) {
    final params = fn.functionExpression.parameters?.parameters ?? const <FormalParameter>[];
    final positional = [
      for (final q in params)
        if (q.isPositional) q.name?.lexeme,
    ];
    final ret = _returned(fn.functionExpression.body);
    final c = ret == null ? null : _call(ret);
    if (c == null || c.$1 != 'InputDecoration' || c.$2 != null) continue;
    for (final (arg, key) in const [('hintText', 'hint'), ('labelText', 'label')]) {
      final v = _named(c.$3, arg);
      final i = v is SimpleIdentifier ? positional.indexOf(v.name) : -1;
      if (i >= 0) out['${fn.name.lexeme}#$key'] = i.toDouble();
    }
    // As medidas fixas da decoração (a moldura, o raio, o fundo e a margem): o ApiKey do
    // dynamic_theme tem `OutlineInputBorder` de raio 14 e `contentPadding` 15 nessa função.
    for (final e in _m3DecoMetrics(c.$3).entries) {
      out['${fn.name.lexeme}#${e.key}'] = e.value;
    }
  }
  return out;
}

/// As medidas de um `InputDecoration` que o TEdit e o TMemo com FlutterMetrics têm em
/// propriedades: `outlined` (1, com `border: OutlineInputBorder(…)`), `radius` (o raio dele, se
/// for `BorderRadius.circular(r)` ou `BorderRadius.all(Radius.circular(r))` com um número),
/// `filled` (1, com `filled: true`) e `padding` (n, com `contentPadding: EdgeInsets.all(n)`; com
/// outro EdgeInsets, `paddingOther` 1, que não tem propriedade).
Map<String, double> _m3DecoMetrics(ArgumentList a) {
  final out = <String, double>{};
  final border = _named(a, 'border');
  final bc = border == null ? null : _call(border);
  if (bc != null && bc.$1 == 'OutlineInputBorder' && bc.$2 == null) {
    out['outlined'] = 1;
    final br = _named(bc.$3, 'borderRadius');
    final brc = _typedCall(br, 'BorderRadius');
    Expression? r;
    if (brc != null && brc.$1 == 'BorderRadius' && brc.$2 == 'circular') {
      r = _positional(brc.$3, 0);
    } else if (brc != null && brc.$1 == 'BorderRadius' && brc.$2 == 'all') {
      final rc = _positional(brc.$3, 0);
      final rcc = _typedCall(rc, 'Radius');
      if (rcc != null && rcc.$1 == 'Radius' && rcc.$2 == 'circular') r = _positional(rcc.$3, 0);
    }
    final rn = _number(r);
    if (rn != null) out['radius'] = rn;
  }
  final filled = _named(a, 'filled');
  if (filled is BooleanLiteral && filled.value) out['filled'] = 1;
  final pad = _named(a, 'contentPadding');
  final sides = pad == null ? null : _literalEdgeSides(pad);
  if (sides != null && sides.$1 == sides.$2 && sides.$2 == sides.$3 && sides.$3 == sides.$4) {
    out['padding'] = sides.$1;
  } else if (sides != null) {
    // Lados diferentes (`symmetric(vertical: 8)`, `only(left: 12)`, `fromLTRB`): um número por
    // lado (o ContentPaddingLeft/Top/Right/Bottom do TEdit e do TMemo).
    out
      ..['padL'] = sides.$1
      ..['padT'] = sides.$2
      ..['padR'] = sides.$3
      ..['padB'] = sides.$4;
  } else if (pad != null) {
    out['paddingOther'] = 1;
  }
  return out;
}

/// Os quatro lados (esquerda, cima, direita, baixo) de um `EdgeInsets` escrito com números:
/// `all`, `symmetric`, `only`, `fromLTRB` e `zero`; null se for outra coisa ou um lado não for um
/// número escrito (um valor do código, um `EdgeInsetsDirectional`).
(double, double, double, double)? _literalEdgeSides(Expression e) {
  // (o próprio `EdgeInsets.zero`, não uma expressão que acaba nele: `c ? all(8) : EdgeInsets.zero`)
  final x = e.unParenthesized;
  final isZero =
      (x is PrefixedIdentifier && x.prefix.name == 'EdgeInsets' && x.identifier.name == 'zero') ||
      (x is PropertyAccess && x.target?.toSource() == 'EdgeInsets' && x.propertyName.name == 'zero') ||
      (x is DotShorthandPropertyAccess && x.propertyName.name == 'zero');
  if (isZero) return (0, 0, 0, 0);
  final c = _typedCall(e, 'EdgeInsets');
  if (c == null || c.$1 != 'EdgeInsets') return null;
  double? n(Expression? x) => x == null ? 0 : _number(x);
  switch (c.$2) {
    case 'all':
      final v = _number(_positional(c.$3, 0));
      return v == null ? null : (v, v, v, v);
    case 'symmetric':
      final h = n(_named(c.$3, 'horizontal')), v = n(_named(c.$3, 'vertical'));
      return h == null || v == null ? null : (h, v, h, v);
    case 'only':
      final l = n(_named(c.$3, 'left')), t = n(_named(c.$3, 'top'));
      final r = n(_named(c.$3, 'right')), b = n(_named(c.$3, 'bottom'));
      return l == null || t == null || r == null || b == null ? null : (l, t, r, b);
    case 'fromLTRB':
      final v = [for (var i = 0; i < 4; i++) _number(_positional(c.$3, i))];
      return v.contains(null) ? null : (v[0]!, v[1]!, v[2]!, v[3]!);
  }
  return null;
}

Map<String, double> cardIndex(String dir) {
  final lib = Directory(p.join(dir, 'lib'));
  if (!lib.existsSync()) return const {};
  final out = <String, double>{};
  for (final f in lib.listSync(recursive: true, followLinks: false).whereType<File>()) {
    final rel = p.relative(f.path, from: lib.path).replaceAll(r'\', '/');
    if (!rel.endsWith('.dart') || rel.startsWith('forms/') || rel.startsWith('rad/')) continue;
    try {
      final t = f.readAsStringSync();
      out.addAll(spacerConsts(t));
      out.addAll(numericConsts(t));
      out.addAll(appColorConsts(t));
      if (t.contains('InputDecoration')) out.addAll(decorationFunctions(t));
      out.addAll(cardThemeIndex(t));
      if (!t.contains('Card(') && !t.contains('SliverAppBar.') && !t.contains('children')) continue;
      final unit = parseString(content: t, throwIfDiagnostics: false).unit;
      final classes = {for (final c in unit.declarations.whereType<ClassDeclaration>()) c.namePart.typeName.lexeme: c};
      for (final e in classes.entries) {
        _indexChildrenHolder(e.value.toSource(), e.key, out);
        _indexSliverPadding(e.value.toSource(), e.key, out);
        // Uma moldura da app: o build devolve `Scaffold(appBar: AppBar(title: Text(title), …),
        // body: …body…)` ("<widget>#scaffold"). Quem a usa passa a ter a barra de título do
        // formulário, como com um Scaffold (o AdminScaffold de uma app real).
        final scaffold = RegExp(
          r'return\s+Scaffold\(\s*appBar:\s*AppBar\(\s*title:\s*Text\(\s*(?:widget\.)?title\s*\)[^;]*?\bbody:[^;]*?\b(?:widget\.)?body\b',
          dotAll: true,
        ).hasMatch(e.value.toSource());
        if (scaffold && RegExp(r'\bString\s+title\s*;').hasMatch(e.value.toSource())) {
          out['${e.key}#scaffold'] = 1;
          // (com uma gaveta: o botão do menu à esquerda da barra)
          if (RegExp(r'return\s+Scaffold\([^;]*?\bdrawer:', dotAll: true).hasMatch(e.value.toSource())) {
            out['${e.key}#drawer'] = 1;
          }
        }
        // Uma página da app com slivers e o título grande do Material 3 à cabeça
        // (`SliverAppBar.large(title: Text(title))`): "<widget>#large" ou "<widget>#medium".
        final bar = RegExp(r'\bSliverAppBar\.(large|medium)\(').firstMatch(e.value.toSource())?[1];
        if (bar != null) {
          final owner = RegExp(r'\bextends\s+State<(\w+)>').firstMatch(e.value.toSource())?[1] ?? e.key;
          final takesSlivers = RegExp(r'\bList<Widget>\s+slivers\s*;').hasMatch(classes[owner]?.toSource() ?? '');
          if (takesSlivers) out['$owner#$bar'] = 1;
        }
        final build = e.value.body.members
            .whereType<MethodDeclaration>()
            .where((m) => m.name.lexeme == 'build')
            .firstOrNull;
        final root = build == null ? null : _returned(build.body);
        final c = root == null ? null : _call(root);
        if (c == null || c.$1 != 'Card' || c.$2 != null) continue;
        // O build de um StatefulWidget está no State: o cartão é do widget.
        final src = e.value.toSource();
        final widget = RegExp(r'\bextends\s+State<(\w+)>').firstMatch(src)?[1] ?? e.key;
        if (!_takesContent.hasMatch(classes[widget]?.toSource() ?? '')) continue;
        final pad = RegExp(r'\bpadding:\s*(?:const\s+)?EdgeInsets\.all\(\s*(\d+(?:\.\d+)?)\s*\)').firstMatch(src)?[1];
        out[widget] = pad == null ? 0 : double.parse(pad);
        // A margem de fora do Card ("<widget>#margin"): 4 por omissão, 0 com EdgeInsets.zero, ou
        // o número de um EdgeInsets.all(N).
        final mg = _named(c.$3, 'margin');
        final mgAll = mg == null
            ? null
            : RegExp(r'^(?:const\s+)?(?:EdgeInsets)?\.all\(\s*(\d+(?:\.\d+)?)\s*\)$').firstMatch(mg.toSource())?[1];
        final margin = mg == null
            ? 4.0
            : (_zeroInsets(mg) ? 0.0 : (mgAll == null ? null : double.parse(mgAll)));
        if (margin != null) out['$widget#margin'] = margin;
        // Só em baixo (`EdgeInsets.only(bottom: 12)`): "<widget>#marginBottom", o espaço até ao
        // de baixo (o cartão leva-o num painel à volta, com PaddingBottom).
        final mgBottom = mg == null
            ? null
            : RegExp(r'^(?:const\s+)?EdgeInsets\.only\(\s*bottom:\s*(\d+(?:\.\d+)?)\s*,?\s*\)$')
                  .firstMatch(mg.toSource())?[1];
        if (mgBottom != null) out['$widget#marginBottom'] = double.parse(mgBottom);
      }
    } catch (_) {
      // Um ficheiro que não se lê não impede a importação.
    }
  }
  return out;
}

/// Os widgets de [dir]/lib que centram o que têm dentro com uma largura máxima: nome → largura.
/// O importador converte um ecrã de cada vez e de um widget da app que está noutro ficheiro só
/// vê o nome; sem isto, uma lista de leitura centrada (720 px no meio de um ecrã largo) virava
/// um contentor com o conteúdo encostado à esquerda. Dois padrões, lidos no texto da classe:
///  - `ConstrainedBox(constraints: BoxConstraints(maxWidth: K), …)`;
///  - num LayoutBuilder, a margem dos lados calculada pela largura: `(c.maxWidth - K) / 2`.
/// K é um número ou uma constante numérica do pacote (`const double kReadingMaxWidth = 720`).
/// Só contam os widgets que recebem o conteúdo de fora (`children`, `child` ou `tabs`).
Map<String, double> maxWidthIndex(String dir) {
  final lib = Directory(p.join(dir, 'lib'));
  if (!lib.existsSync()) return const {};
  final sources = <String>[];
  for (final f in lib.listSync(recursive: true, followLinks: false).whereType<File>()) {
    final rel = p.relative(f.path, from: lib.path).replaceAll(r'\', '/');
    // (as pastas do DartRAD não: os formulários gerados e o runtime não são widgets da app)
    if (!rel.endsWith('.dart') || rel.startsWith('forms/') || rel.startsWith('rad/')) continue;
    try {
      sources.add(f.readAsStringSync());
    } catch (_) {
      // Um ficheiro que não se lê não impede a importação.
    }
  }
  final consts = <String, double>{
    for (final t in sources)
      for (final m in _numericConst.allMatches(t)) m[1]!: double.parse(m[2]!),
  };
  final out = <String, double>{};
  for (final t in sources) {
    if (!t.contains('maxWidth')) continue;
    try {
      out.addAll(_maxWidthsOf(parseString(content: t, throwIfDiagnostics: false).unit, consts));
    } catch (_) {
      // idem
    }
  }
  return out;
}

final _numericConst = RegExp(
  r'^\s*(?:static\s+)?const\s+(?:double\s+|int\s+|num\s+)?(\w+)\s*=\s*(\d+(?:\.\d+)?)\s*;',
  multiLine: true,
);
final _maxWidthBox = RegExp(r'\bBoxConstraints\(\s*maxWidth:\s*([\w.]+)\s*[,)]');
final _maxWidthMargin = RegExp(r'\(\s*[\w.]+\.maxWidth\s*-\s*([\w.]+)\s*\)\s*/\s*2\b');
final _sidePadding = RegExp(
  r'\bpadding:\s*(?:const\s+)?EdgeInsets\.(?:all\(\s*(\d+(?:\.\d+)?)\s*\)|symmetric\([^)]*\bhorizontal:\s*(\d+(?:\.\d+)?))',
);
final _anyPadding = RegExp(
  r'\b(?:padding|margin):\s*(?:const\s+)?EdgeInsets\.(all|symmetric|only|fromLTRB)\(([^)]*)\)',
);

/// (esquerda, cima, baixo) de um `EdgeInsets.<ctor>(<args>)` com números escritos; null se algum
/// lado não é um número.
(double, double, double)? _paddingSides(String ctor, String args) {
  final parts = [for (final p in args.split(',')) p.trim()].where((p) => p.isNotEmpty).toList();
  double? named(String name) {
    for (final p in parts) {
      final m = RegExp('^$name:\\s*(.+)\$').firstMatch(p);
      if (m != null) return double.tryParse(m[1]!) ?? double.nan;
    }
    return 0;
  }

  final (double?, double?, double?) out;
  switch (ctor) {
    case 'all':
      final v = parts.isEmpty ? null : double.tryParse(parts.first);
      out = (v, v, v);
    case 'fromLTRB':
      if (parts.length != 4) return null;
      out = (double.tryParse(parts[0]), double.tryParse(parts[1]), double.tryParse(parts[3]));
    case 'symmetric':
      out = (named('horizontal'), named('vertical'), named('vertical'));
    default:
      out = (named('left'), named('top'), named('bottom'));
  }
  final (l, t, b) = out;
  if (l == null || t == null || b == null || l.isNaN || t.isNaN || b.isNaN) return null;
  return (l, t, b);
}

final _takesContent = RegExp(r'\b(?:List<Widget>\s+(?:children|tabs)|Widget\??\s+child)\s*;');

Map<String, double> _maxWidthsOf(CompilationUnit unit, Map<String, double> consts) {
  final classes = {
    for (final c in unit.declarations.whereType<ClassDeclaration>()) c.namePart.typeName.lexeme: c.toSource(),
  };
  final out = <String, double>{};
  for (final e in classes.entries) {
    final src = e.value;
    final k = (_maxWidthBox.firstMatch(src) ?? _maxWidthMargin.firstMatch(src))?[1];
    if (k == null) continue;
    // O build de um StatefulWidget está no State: a largura é do widget.
    final widget = RegExp(r'\bextends\s+State<(\w+)>').firstMatch(src)?[1] ?? e.key;
    final widgetSrc = classes[widget] ?? '';
    final name = k.split('.').last;
    // K também pode ser um campo do widget com valor por omissão no construtor
    // (`this.maxWidth = kReadingMaxWidth`): vale esse; quem o chama pode dar outro.
    final byDefault = RegExp('\\bthis\\.${RegExp.escape(name)}\\s*=\\s*([\\w.]+)').firstMatch(widgetSrc)?[1];
    final width =
        double.tryParse(k) ??
        consts[name] ??
        (byDefault == null ? null : double.tryParse(byDefault) ?? consts[byDefault.split('.').last]);
    if (width == null || width <= 0) continue;
    if (!_takesContent.hasMatch(widgetSrc)) continue;
    // Numa barra de abas, a largura é a da TabBar: o padding que houver entre a caixa com a
    // largura máxima e ela desconta dos dois lados (560 com 4 à volta são 552 de abas).
    var inner = 0.0;
    final box = _maxWidthBox.firstMatch(src);
    final bar = box == null ? -1 : src.indexOf(RegExp(r'\bTabBar\('), box.end);
    if (bar > 0 && RegExp(r'\bList<Widget>\s+tabs\s*;').hasMatch(widgetSrc)) {
      for (final m in _sidePadding.allMatches(src.substring(box!.end, bar))) {
        inner += 2 * double.parse(m[1] ?? m[2]!);
      }
      // A faixa das abas: as margens à volta da TabBar (todos os `padding:` e `margin:` entre
      // o cimo do widget e ela) e a altura da caixa onde está. Chaves "<widget>#tabMargin"
      // (lados), "#tabTop", "#tabBottom" e "#tabHeight" (a das abas: a da caixa menos a margem
      // de dentro dela).
      var left = 0.0, top = 0.0, bottom = 0.0;
      (double, double, double)? last;
      var lastStart = -1;
      for (final m in _anyPadding.allMatches(src.substring(0, bar))) {
        final sides = _paddingSides(m[1]!, m[2]!);
        if (sides == null) continue;
        left += sides.$1;
        top += sides.$2;
        bottom += sides.$3;
        last = sides;
        lastStart = m.start;
      }
      if (left > 0) out['$widget#tabMargin'] = left;
      if (top > 0) out['$widget#tabTop'] = top;
      if (bottom > 0) out['$widget#tabBottom'] = bottom;
      final h = RegExp(r'\bheight:\s*(\d+(?:\.\d+)?)\s*,').allMatches(src.substring(box.end, bar)).lastOrNull;
      if (h != null) {
        // (a margem de dentro da caixa com altura é a última antes da TabBar)
        final insideBox = last != null && lastStart > box.end ? last.$2 + last.$3 : 0.0;
        final tabs = double.parse(h[1]!) - insideBox;
        if (tabs > 0) out['$widget#tabHeight'] = tabs;
      }
    }
    if (width - inner > 0) out[widget] = width - inner;
    // Uma lista com `padding:` e, lá dentro, a caixa com a largura máxima: a margem fica de
    // fora dos K (o conteúdo tem K inteiros). Marca-se com a chave "<widget>#outer", para o
    // contentor somar a margem dele ao MaxContentWidth (que a conta dentro).
    if (box != null && src.substring(0, box.start).contains(RegExp(r'\bpadding:'))) out['$widget#outer'] = 1;
  }
  return out;
}

final _pathDependency = RegExp(
  r'''^  (\w+):[ \t]*(?:#.*)?\r?\n[ \t]{4,}path:[ \t]*['"]?([^'"\r\n#]+?)['"]?[ \t]*(?:#.*)?\r?$''',
  multiLine: true,
);

/// As dependências `path:` do pubspec de [dir] que existem: o nome do pacote → a pasta dele.
/// (`  path: ^1.9.1`, com dois espaços, é o pacote `path`, não uma destas.)
Map<String, String> pathDependencies(String dir, {bool existing = true}) {
  final pubspec = File(p.join(dir, 'pubspec.yaml'));
  if (!pubspec.existsSync()) return const {};
  final out = <String, String>{};
  for (final m in _pathDependency.allMatches(pubspec.readAsStringSync())) {
    final v = m[2]!.trim();
    final d = p.normalize(p.isAbsolute(v) ? v : p.join(dir, v));
    if (!existing || Directory(d).existsSync()) out[m[1]!] = d;
  }
  return out;
}

/// Que serviços do Provider pede cada classe e cada extensão do context do pacote em
/// [dir]/lib: 'AppLogo' → {PublicApi}, 'context.contentLang' → {SettingsController}.
/// (Uma leitura aproximada, por texto: o bloco de uma classe vai até à seguinte.)
Map<String, Set<String>> serviceIndex(String dir) {
  final lib = Directory(p.join(dir, 'lib'));
  if (!lib.existsSync()) return const {};
  final out = <String, Set<String>>{};
  final decl = RegExp(
    r'^(?:abstract\s+|final\s+|base\s+|sealed\s+)*(class|extension)\s+(\w+)?(?:\s+on\s+(\w+))?',
    multiLine: true,
  );
  final svc = RegExp(r'\b(?:read|watch|select)<([A-Z]\w*)\??>');
  final getter = RegExp(r'\b(?:get\s+(\w+)|(\w+)\s*\()');
  for (final f in lib.listSync(recursive: true, followLinks: false).whereType<File>()) {
    if (!f.path.endsWith('.dart')) continue;
    final t = f.readAsStringSync();
    if (!svc.hasMatch(t)) continue;
    final ds = decl.allMatches(t).toList();
    for (var i = 0; i < ds.length; i++) {
      final block = t.substring(ds[i].start, i + 1 < ds.length ? ds[i + 1].start : t.length);
      final types = {for (final m in svc.allMatches(block)) m[1]!};
      if (types.isEmpty) continue;
      if (ds[i][1] == 'class' && ds[i][2] != null) {
        out.putIfAbsent(ds[i][2]!, () => {}).addAll(types);
      } else if (ds[i][1] == 'extension' && ds[i][3] == 'BuildContext') {
        // Cada membro da extensão: o serviço que a extensão inteira pede (aproximado).
        for (final g in getter.allMatches(block)) {
          final n = g[1] ?? g[2];
          if (n != null && !const {'read', 'watch', 'select', 'if', 'for', 'switch', 'return'}.contains(n)) {
            out.putIfAbsent('context.$n', () => {}).addAll(types);
          }
        }
      }
    }
  }
  return out;
}

/// As extensões do context do pacote em [dir]/lib que são um getter simples sobre o
/// Provider, reescritas para o código de fora do build:
/// `String get contentLang => watch<SettingsController>().contentLanguage;`
///   → `context.contentLang` : `context.watch<SettingsController>().contentLanguage`
/// Os tipos que são ChangeNotifier ficam com watch (o importador ouve-os: addListener);
/// os outros com read (lidos na hora, sem ouvir).
Map<String, String> extensionIndex(String dir) {
  final lib = Directory(p.join(dir, 'lib'));
  if (!lib.existsSync()) return const {};
  final files = [
    for (final f in lib.listSync(recursive: true, followLinks: false).whereType<File>())
      if (f.path.endsWith('.dart')) f.readAsStringSync(),
  ];
  // Os tipos que avisam quando mudam (ChangeNotifier / Listenable).
  final listenable = <String>{
    for (final t in files)
      for (final m in RegExp(r'class\s+(\w+)[^{]*\b(?:ChangeNotifier|ValueNotifier|Listenable)\b').allMatches(t)) m[1]!,
  };
  final out = <String, String>{};
  final ext = RegExp(r'extension\s+\w*\s*on\s+BuildContext\s*\{');
  final getter = RegExp(r'get\s+(\w+)\s*=>\s*([^;]+);');
  for (final t in files) {
    for (final e in ext.allMatches(t)) {
      // O corpo da extensão: até à chaveta que fecha.
      var depth = 0, j = e.end - 1;
      for (; j < t.length; j++) {
        if (t[j] == '{') depth++;
        if (t[j] == '}' && --depth == 0) break;
      }
      final body = t.substring(e.end, j.clamp(e.end, t.length));
      for (final g in getter.allMatches(body)) {
        final expr = g[2]!.trim();
        if (!RegExp(r'\b(?:read|watch)<').hasMatch(expr)) continue;
        // read/watch sem recetor (é a própria extensão) → context.…; watch só para os que avisam.
        final rewritten = expr
            .replaceAll(RegExp(r'\bthis\.'), 'context.')
            .replaceAllMapped(
              RegExp(r'(?<![\w.])(?:read|watch)<(\w+)>\(\)'),
              (m) => 'context.${listenable.contains(m[1]) ? 'watch' : 'read'}<${m[1]}>()',
            );
        out['context.${g[1]}'] = '($rewritten)';
      }
    }
  }
  return out;
}

/// Onde está declarada cada classe do pacote [pkg] em [dir]/lib: 'SettingsController' →
/// 'package:app/core/settings.dart' (para importar os tipos que as reescritas trazem).
Map<String, String> typeImports(String dir, String pkg) {
  final lib = Directory(p.join(dir, 'lib'));
  if (!lib.existsSync()) return const {};
  final out = <String, String>{};
  final decl = RegExp(
    r'^(?:abstract\s+|final\s+|base\s+|sealed\s+|interface\s+|mixin\s+)*(?:class|mixin|enum)\s+([A-Z]\w*)',
    multiLine: true,
  );
  for (final f in lib.listSync(recursive: true, followLinks: false).whereType<File>()) {
    if (!f.path.endsWith('.dart')) continue;
    var rel = p.relative(f.path, from: lib.path).replaceAll(r'\', '/');
    // (o runtime do DartRAD, quando o projeto importado é o próprio projeto de destino: os
    // formulários já o importam, e importado outra vez pelo pacote dava "Duplicate import")
    if (rel.startsWith('rad/')) continue;
    final text = f.readAsStringSync();
    // Um ficheiro `part of` (o database.g.dart do drift) não se importa: os tipos dele são da
    // biblioteca de que faz parte. Se a diz pelo nome e não pelo ficheiro, ficam de fora.
    final part = RegExp(r'''^part of\s+(?:['"]([^'"]+)['"]|[\w.]+)\s*;''', multiLine: true).firstMatch(text);
    if (part != null) {
      if (part[1] == null) continue;
      rel = p.posix.normalize(p.posix.join(p.posix.dirname(rel), part[1]!));
    }
    // (um ficheiro com um nome que não pode ir para uma linha import fica de fora; ver safeImportUri)
    // (codificado como o URI do analisador: um acento passa por %XX, uma aspa não)
    if (!safeImportUri(Uri(scheme: 'package', path: '$pkg/$rel').toString())) continue;
    for (final m in decl.allMatches(text)) {
      out.putIfAbsent(m[1]!, () => 'package:$pkg/$rel');
    }
  }
  return out;
}

/// `Classe.membro` → tipo declarado, para as classes de [dir]/lib (campos, getters e, com
/// "()", o que os métodos devolvem). As extensões entram com o tipo estendido
/// (`extension on BuildContext { AppL10n get l10n }` → `BuildContext.l10n`).
Map<String, String> memberTypes(String dir) {
  final lib = Directory(p.join(dir, 'lib'));
  if (!lib.existsSync()) return const {};
  final out = <String, String>{};
  for (final f in lib.listSync(recursive: true, followLinks: false).whereType<File>()) {
    if (!f.path.endsWith('.dart')) continue;
    try {
      out.addAll(_memberTypesOf(parseString(content: f.readAsStringSync(), throwIfDiagnostics: false).unit));
    } catch (_) {
      // Um ficheiro que não se lê não impede a importação.
    }
  }
  return out;
}

Map<String, String> _memberTypesOf(CompilationUnit unit) {
  final out = <String, String>{};
  String src(AstNode n) => n.toSource();
  void members(String owner, List<ClassMember> list) {
    for (final m in list) {
      if (m is FieldDeclaration && m.fields.type != null) {
        for (final v in m.fields.variables) {
          out['$owner.${v.name.lexeme}'] = src(m.fields.type!);
        }
      } else if (m is MethodDeclaration && m.returnType != null) {
        out[m.isGetter ? '$owner.${m.name.lexeme}' : '$owner.${m.name.lexeme}()'] = src(m.returnType!);
      }
    }
  }

  for (final d in unit.declarations) {
    if (d is ClassDeclaration) {
      members(d.namePart.typeName.lexeme, d.body.members);
    } else if (d is MixinDeclaration) {
      members(d.name.lexeme, d.body.members);
    } else if (d is ExtensionDeclaration) {
      final on = d.onClause?.extendedType;
      if (on != null) members(src(on).replaceFirst(RegExp(r'<.*$'), ''), d.body.members);
    }
  }
  return out;
}

/// Casa a árvore nova com a importada antes: um componente novo sem par pelo nome, do mesmo
/// tipo que um antigo que desapareceu e com quase os mesmos componentes dentro, é esse antigo
/// com outro nome: volta ao nome antigo. Muda [newRoot] (nomes e eventos); devolve novo → antigo.
Map<String, String> _keepOldNames(CompModel oldRoot, CompModel newRoot) {
  List<CompModel> all(CompModel m) => [m, for (final c in m.children) ...all(c)];
  Set<String> inside(CompModel m) => {for (final c in all(m).skip(1)) c.name};
  final olds = all(oldRoot), news = all(newRoot);
  final oldNames = {for (final o in olds) o.name}, newNames = {for (final n in news) n.name};
  final out = <String, String>{};
  final used = <String>{};
  for (final n in news) {
    if (oldNames.contains(n.name) || n.children.isEmpty) continue;
    final ni = inside(n);
    CompModel? best;
    var bestScore = 0.0;
    for (final o in olds) {
      if (o.type != n.type || newNames.contains(o.name) || used.contains(o.name) || o.children.isEmpty) continue;
      final oi = inside(o);
      final common = oi.intersection(ni).length;
      final score = common / (oi.union(ni).length);
      if (common > 0 && score > bestScore) {
        best = o;
        bestScore = score;
      }
    }
    if (best != null && bestScore >= 0.5) {
      used.add(best.name);
      out[n.name] = best.name;
    }
  }
  for (final n in news) {
    final to = out[n.name];
    if (to == null) continue;
    final from = n.name;
    n.name = to;
    for (final k in n.events.keys.toList()) {
      n.events[k] = n.events[k]!.replaceFirst(lowerFirst(from), lowerFirst(to));
    }
  }
  return out;
}

/// A linha que o importador escreve na unidade, sem o nome do produto (que pode mudar).
const _originMark = '// rad:convertido-de ';
final RegExp _originLine = RegExp('^$_originMark(\\w+)\\s*\$', multiLine: true);

/// A classe de onde uma unidade importada veio: o `// rad:convertido-de X` ou, nos projetos gravados antes
/// dele, o texto "convertido de X pelo DartRAD". null se a unidade não veio da importação.
String? originOf(String code) =>
    _originLine.firstMatch(code)?[1] ?? RegExp(r'convertido de (\w+) pelo DartRAD').firstMatch(code)?[1];

/// O que muda entre a versão importada antes e a nova: componentes a mais / a menos e se o
/// código da unidade é outro.
String _formDiff(CompModel oldRoot, CompModel newRoot, String oldCode, String newCode) {
  Set<String> names(CompModel m) => {m.name, for (final c in m.children) ...names(c)};
  // Pelo lugar na árvore e pelo tipo: o mesmo componente com outro nome é uma renomeação,
  // não um "novo" mais um "que deixou de existir".
  Map<String, CompModel> byPath(CompModel m, [String path = '']) => {
    '$path/${m.type}': m,
    for (var i = 0; i < m.children.length; i++) ...byPath(m.children[i], '$path/${m.type}.$i'),
  };
  final pa = byPath(oldRoot), pb = byPath(newRoot);
  final a = names(oldRoot), b = names(newRoot);
  final renames = <String, String>{
    for (final e in pa.entries)
      if (pb[e.key] case final n? when n.name != e.value.name && !b.contains(e.value.name) && !a.contains(n.name))
        e.value.name: n.name,
  };
  final added = (b.difference(a).difference(renames.values.toSet()).toList()..sort());
  final removed = (a.difference(b).difference(renames.keys.toSet()).toList()..sort());
  final parts = [
    if (renames.isNotEmpty) 'renomeados ${renames.entries.map((e) => '`${e.key}` → `${e.value}`').join(', ')}',
    if (added.isNotEmpty) 'componentes novos ${added.map((n) => '`$n`').join(', ')}',
    if (removed.isNotEmpty) 'componentes que deixaram de existir ${removed.map((n) => '`$n`').join(', ')}',
    if (added.isEmpty && removed.isEmpty && renames.isEmpty) 'os mesmos componentes',
    oldCode.trim() == newCode.trim() ? 'a unidade é igual' : 'a unidade mudou (ou tinha código escrito à mão)',
  ];
  return '${parts.join('; ')}.';
}

/// A pasta do pacote (a do pubspec.yaml) que contém [file], ou null.
String? _packageRoot(String file) {
  var dir = p.dirname(p.absolute(file));
  while (true) {
    if (File(p.join(dir, 'pubspec.yaml')).existsSync()) return dir;
    final up = p.dirname(dir);
    if (up == dir) return null;
    dir = up;
  }
}

/// O pacote Dart a que [file] pertence: (nome do pubspec, caminho dentro de lib/), ou
/// null se não estiver no lib/ de nenhum pacote.
(String, String)? _packageOf(String file) {
  var dir = p.dirname(p.absolute(file));
  while (true) {
    final pub = File(p.join(dir, 'pubspec.yaml'));
    if (pub.existsSync()) {
      final name = RegExp(r'^name:\s*([A-Za-z0-9_]+)', multiLine: true).firstMatch(pub.readAsStringSync())?[1];
      final lib = p.join(dir, 'lib');
      if (name == null || !p.isWithin(lib, file)) return null;
      return (name, p.relative(file, from: lib).replaceAll(r'\', '/'));
    }
    final up = p.dirname(dir);
    if (up == dir) return null;
    dir = up;
  }
}

bool _isPrivate(CompilationUnitMember d) {
  if (d is ClassDeclaration) return d.namePart.typeName.lexeme.startsWith('_');
  if (d is FunctionDeclaration) return d.name.lexeme.startsWith('_');
  if (d is TopLevelVariableDeclaration) return d.variables.variables.every((v) => v.name.lexeme.startsWith('_'));
  if (d is EnumDeclaration) return d.namePart.typeName.lexeme.startsWith('_');
  if (d is ExtensionDeclaration) return (d.name?.lexeme ?? '_').startsWith('_');
  return false;
}

/// Procura o `tabs: [...]` de uma TabBar (ou de uma barra da app com tabs) debaixo de um nó.
/// Procura o uso de um dos [names] (membros de uma classe): o nome solto (`blur`, `titulo()`) ou por
/// `this.`. Não conta o nome de um argumento (`blur: x`) nem o membro de outro objeto (`a.blur`,
/// `a?.blur`, `Classe.k`, `a.titulo()`).
/// Se a árvore de um builder escolhe pelo estado (L3: só os simples passam a componentes): um `?:`,
/// um `if` ou um `for` numa lista, um `switch` ou um `is`. Não entra nos eventos (as funções dentro
/// da árvore, `onPressed: () { if … }`), que são código e não escolhem o que se desenha.
class _BranchFinder extends RecursiveAstVisitor<void> {
  bool found = false;

  // (um evento, `onPressed: () { if … }`, é código e salta-se; outra função na árvore, um
  // itemBuilder ou um `.map((i) => …)`, desenha pelo estado: não é simples)
  @override
  void visitFunctionExpression(FunctionExpression node) {
    final p = node.parent;
    if (p is NamedArgument && p.name.lexeme.startsWith('on')) return;
    found = true;
  }

  @override
  void visitConditionalExpression(ConditionalExpression node) => found = true;

  @override
  void visitIfElement(IfElement node) => found = true;

  @override
  void visitForElement(ForElement node) => found = true;

  @override
  void visitSwitchExpression(SwitchExpression node) => found = true;

  @override
  void visitIsExpression(IsExpression node) => found = true;
}

/// Quantas vezes o nome [name] é lido (um SimpleIdentifier que não é o rótulo de um argumento).
class _NameReads extends RecursiveAstVisitor<void> {
  _NameReads(this.name);
  final String name;
  int count = 0;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name == name && node.parent is! Label) count++;
    super.visitSimpleIdentifier(node);
  }
}

/// As expressões de uma árvore que são observáveis do GetX ([positions], dos tipos resolvidos), as de
/// fora só (em `ctrl.count.value` é o `ctrl.count`). Não entra nos eventos.
class _RxFinder extends GeneralizingAstVisitor<void> {
  _RxFinder(this.positions);
  final Set<String> positions;
  final reads = <Expression>[];

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  @override
  void visitExpression(Expression node) {
    if (positions.contains('${node.offset}:${node.end}')) {
      reads.add(node);
      return;
    }
    super.visitExpression(node);
  }
}

class _OwnMemberUse extends RecursiveAstVisitor<void> {
  _OwnMemberUse(this.names);
  final Set<String> names;
  var found = false;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (found || !names.contains(node.name)) return;
    final parent = node.parent;
    if (parent is Label) return;
    if (parent is PrefixedIdentifier && identical(parent.identifier, node)) return;
    if (parent is PropertyAccess && identical(parent.propertyName, node) && parent.target is! ThisExpression) {
      return;
    }
    if (parent is MethodInvocation &&
        identical(parent.methodName, node) &&
        parent.target != null &&
        parent.target is! ThisExpression) {
      return;
    }
    found = true;
  }
}

/// Os usos de um local [name] (um widget guardado) num ramo [root] de um LayoutBuilder: quantos, e se
/// algum não é um widget solto (numa closure, ou o alvo de `.x`), que a conversão não leva.
class _LocalWidgetUses extends RecursiveAstVisitor<void> {
  _LocalWidgetUses(this.name, this.root);
  final String name;
  final Expression root;
  var count = 0;
  var unclean = false;

  void run() => root.accept(this);

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name == name && !node.inDeclarationContext()) {
      count++;
      final p = node.parent;
      if ((p is PrefixedIdentifier && identical(p.prefix, node)) ||
          (p is PropertyAccess && identical(p.target, node)) ||
          (p is MethodInvocation && identical(p.target, node))) {
        unclean = true;
      }
      for (AstNode? a = p; a != null && !identical(a, root); a = a.parent) {
        if (a is FunctionExpression) unclean = true;
      }
    }
    super.visitSimpleIdentifier(node);
  }
}

/// As navegações do go_router da app no código gerado [unit], traduzidas para o mapa de rotas do DartRAD
/// (no DartRAD não há GoRouter: `GoRouter.of(context)` rebentava ao abrir; m7-importador-100-7):
///  - `GoRouter.of(context).go(p)`/`.push(p)`, `context.go(p)`/`context.push(p)` e `r.go(p)`/`r.push(p)`
///    com `r = GoRouter.of(context)` → `Application.openRoute(p)`, só quando o resultado não se usa (uma
///    instrução solta, o corpo de uma seta ou um await solto) e sem tipo; o campo `r` sai se só servia
///    para isso, e se a atribuição está num bloco;
///  - na classe do formulário, `context.pop()` → `close()` e `GoRouterState.of(context).pathParameters`
///    → `routeParams`; o pop não, dentro de uma função com o seu `context` (o builder de um diálogo: aí o
///    pop fecha o diálogo, não o ecrã).
/// Com dúvida fica como está. Um `go` traduzido deixa em [todos] a nota de que aqui o formulário abre
/// por cima. O import do go_router sai se se traduziu alguma coisa e nada mais o usa.
String goRouterToRadRoutes(String unit, List<String> todos) {
  if (!unit.contains('GoRouter') && !RegExp(r'\bcontext\.(go|push|pop)\b').hasMatch(unit)) return unit;
  final cu = parseString(content: unit, throwIfDiagnostics: false).unit;
  // 1.ª passagem: os `r = GoRouter.of(context)` (campos, atribuições, variáveis); 2.ª: as edições.
  final decls = _GoRouterDecls();
  cu.accept(decls);
  final finder = _GoRouterFinder(unit, decls);
  cu.accept(finder);
  finder.routerEdits();
  final edits = finder.edits..sort((a, b) => a.start.compareTo(b.start));
  // (sem sobreposições: um troço dentro de outro já trocado fica com o de fora)
  final kept = <_GoEdit>[];
  for (final e in edits) {
    if (kept.isNotEmpty && e.start < kept.last.end) continue;
    kept.add(e);
  }
  if (kept.isEmpty) return unit;
  var out = unit;
  for (final e in kept.reversed) {
    out = out.substring(0, e.start) + e.text + out.substring(e.end);
  }
  if (kept.any((e) => e.go)) {
    todos.add(
      'As navegações com o `go` do go_router passaram a `Application.openRoute` (o mapa de rotas do DartRAD): '
      'no go_router o go troca a pilha de ecrãs, aqui o formulário abre por cima e o Voltar regressa.',
    );
  }
  if (!_goRouterLeft.hasMatch(out.replaceFirst(_goRouterImport, ''))) {
    out = out.replaceFirst(_goRouterImport, '');
  }
  return out;
}

final _goRouterImport = RegExp(r"^import 'package:go_router/go_router\.dart'[^;\n]*;\r?\n", multiLine: true);

/// O que ainda precisa do go_router depois da tradução (com dúvida, o import fica): os tipos dele e as
/// extensões do BuildContext com qualquer recetor (`ctx.go(`, `c.pushNamed(`…).
final _goRouterLeft = RegExp(
  r'\b(GoRouter\w*|GoRoute\w*|ShellRoute\w*|StatefulShellRoute|StatefulNavigationShell|RouteBase|GoException|'
  r'NoTransitionPage|CustomTransitionPage|TypedGoRoute|TypedShellRoute|TypedStatefulShellRoute|RouteMatch\w*|'
  r'ImperativeRouteMatch|RoutingConfig)\b|'
  r'\b\w+\.(go|push|pop|goNamed|pushNamed|pushReplacement|pushReplacementNamed|replace|replaceNamed|canPop|'
  r'namedLocation)\b',
);

/// Uma troca no código gerado.
class _GoEdit {
  _GoEdit(this.start, this.end, this.text, {this.go = false});
  final int start, end;
  final String text;

  /// Se é um `go` traduzido (para a nota da pilha).
  final bool go;
}

bool _goOfContext(Expression? e, String type) =>
    e is MethodInvocation &&
    e.methodName.name == 'of' &&
    e.target is SimpleIdentifier &&
    (e.target! as SimpleIdentifier).name == type &&
    e.argumentList.arguments.length == 1 &&
    e.argumentList.arguments.single is! NamedArgument &&
    _goIsContext(e.argumentList.arguments.single.argumentExpression);

bool _goIsContext(Expression? e) => e is SimpleIdentifier && e.name == 'context';

/// Os `r = GoRouter.of(context)`: o nome e onde está escrito (a declaração do campo ou da variável, e
/// as atribuições), mais os usos de cada nome em toda a unidade.
class _GoRouterDecls extends RecursiveAstVisitor<void> {
  final sets = <String, List<AstNode>>{};
  final fields = <String, FieldDeclaration>{};
  final uses = <String, List<SimpleIdentifier>>{};

  @override
  void visitFieldDeclaration(FieldDeclaration node) {
    final vars = node.fields.variables;
    if (!node.isStatic && vars.length == 1) {
      final type = node.fields.type?.toSource();
      if ((type == null || type == 'dynamic' || type == 'GoRouter') &&
          (vars.single.initializer == null || _goOfContext(vars.single.initializer, 'GoRouter'))) {
        fields[vars.single.name.lexeme] = node;
      }
    }
    super.visitFieldDeclaration(node);
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    final l = node.leftHandSide;
    if (l is SimpleIdentifier && _goOfContext(node.rightHandSide, 'GoRouter')) {
      (sets[l.name] ??= []).add(node);
    }
    super.visitAssignmentExpression(node);
  }

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    if (_goOfContext(node.initializer, 'GoRouter')) (sets[node.name.lexeme] ??= []).add(node);
    super.visitVariableDeclaration(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (!node.inDeclarationContext()) (uses[node.name] ??= []).add(node);
    super.visitSimpleIdentifier(node);
  }
}

class _GoRouterFinder extends RecursiveAstVisitor<void> {
  _GoRouterFinder(this.unit, this.decls);

  final String unit;
  final _GoRouterDecls decls;
  final edits = <_GoEdit>[];

  String _text(AstNode n) => unit.substring(n.offset, n.end);

  /// O caminho de um `go(p)`/`push(p)` sem tipo nem argumentos com nome, cujo resultado não se usa, e
  /// sem outra tradução lá dentro (essa faz-se, e o go fica); null com dúvida.
  Expression? _path(MethodInvocation n) {
    final a = n.argumentList.arguments;
    if (n.typeArguments != null || a.length != 1 || a.single is NamedArgument) return null;
    final p = a.single.argumentExpression;
    if (_text(p).contains('GoRouter') || RegExp(r'\bcontext\.').hasMatch(_text(p))) return null;
    return _resultUnused(n) ? p : null;
  }

  /// O nó a trocar: a chamada, ou o `await` solto à volta dela.
  static AstNode _target(MethodInvocation n) => n.parent is AwaitExpression ? n.parent! : n;

  static bool _resultUnused(MethodInvocation n) {
    final p = n.parent;
    if (p is ExpressionStatement || p is ExpressionFunctionBody) return true;
    return p is AwaitExpression && p.parent is ExpressionStatement;
  }

  void _openRoute(MethodInvocation n, Expression path) {
    final t = _target(n);
    edits.add(_GoEdit(t.offset, t.end, 'Application.openRoute(${_text(path)})', go: n.methodName.name == 'go'));
  }

  /// A classe que envolve [n] é a do formulário (`TFormX extends TFormXBase`).
  static bool _inForm(AstNode n) {
    final c = n.thisOrAncestorOfType<ClassDeclaration>();
    final sup = c?.extendsClause?.superclass.name.lexeme ?? '';
    return RegExp(r'^TForm\w*Base$').hasMatch(sup);
  }

  /// Entre [n] e a classe, uma função ou método com um parâmetro `context` (um builder: o context é o
  /// dele, não o do formulário).
  static bool _ownContext(AstNode n) {
    for (AstNode? p = n.parent; p != null && p is! ClassDeclaration; p = p.parent) {
      final ps = switch (p) {
        FunctionExpression(:final parameters) => parameters,
        MethodDeclaration(:final parameters) => parameters,
        _ => null,
      };
      if (ps != null && ps.parameters.any((x) => x.name?.lexeme == 'context')) return true;
    }
    return false;
  }

  /// Os `r = GoRouter.of(context)` que só servem para go/push traduzíveis: os usos trocam-se e as
  /// atribuições e o campo saem (com dúvida, como uma atribuição fora de um bloco, fica tudo).
  void routerEdits() {
    for (final MapEntry(key: name, value: sets) in decls.sets.entries) {
      final calls = <MethodInvocation>[];
      var ok = sets.every((s) => s is AssignmentExpression ? _removable(s.parent) : _removable(s.parent?.parent));
      final setIds = {
        for (final s in sets)
          if (s is AssignmentExpression) s.leftHandSide,
      };
      for (final u in decls.uses[name] ?? const <SimpleIdentifier>[]) {
        if (setIds.contains(u)) continue;
        final p = u.parent;
        final path = p is MethodInvocation && identical(p.target, u) && (p.methodName.name == 'go' || p.methodName.name == 'push')
            ? _path(p)
            : null;
        if (path == null) {
          ok = false;
          break;
        }
        calls.add(p! as MethodInvocation);
      }
      if (!ok) continue;
      for (final c in calls) {
        _openRoute(c, _path(c)!);
      }
      for (final s in sets) {
        edits.add(_remove(s is AssignmentExpression ? s.parent! : s.parent!.parent!));
      }
      final field = decls.fields[name];
      if (field != null) edits.add(_remove(field));
    }
  }

  /// Uma instrução que se pode tirar: num bloco (não o corpo de um if/for sem chavetas), ou um campo.
  static bool _removable(AstNode? s) =>
      (s is ExpressionStatement || s is VariableDeclarationStatement) && s!.parent is Block;

  /// Tirar [n]: a linha inteira se nada mais lá está (ou só um comentário à frente); senão, só o troço.
  _GoEdit _remove(AstNode n) {
    final lineStart = unit.lastIndexOf('\n', n.offset - 1) + 1;
    final nl = unit.indexOf('\n', n.end);
    final lineEnd = nl < 0 ? unit.length : nl + 1;
    final before = unit.substring(lineStart, n.offset), after = unit.substring(n.end, nl < 0 ? unit.length : nl);
    if (before.trim().isEmpty && (after.trim().isEmpty || after.trim().startsWith('//'))) {
      return _GoEdit(lineStart, lineEnd, '');
    }
    var end = n.end;
    while (end < unit.length && unit[end] == ' ') {
      end++;
    }
    return _GoEdit(n.offset, end, '');
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final t = node.realTarget, name = node.methodName.name;
    if ((name == 'go' || name == 'push') && (_goOfContext(t, 'GoRouter') || _goIsContext(t))) {
      final path = _path(node);
      if (path != null) {
        _openRoute(node, path);
        return;
      }
    }
    if (name == 'pop' &&
        _goIsContext(t) &&
        node.argumentList.arguments.isEmpty &&
        node.typeArguments == null &&
        _inForm(node) &&
        !_ownContext(node)) {
      edits.add(_GoEdit(node.offset, node.end, 'close()'));
      return;
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (node.propertyName.name == 'pathParameters' && _goOfContext(node.realTarget, 'GoRouterState') && _inForm(node)) {
      edits.add(_GoEdit(node.offset, node.end, 'routeParams'));
      return;
    }
    super.visitPropertyAccess(node);
  }
}

class _TabsFinder extends RecursiveAstVisitor<void> {
  ListLiteral? tabs;

  /// O widget que tem as abas (`TabBar`, ou a barra da app) e se desliza (`isScrollable: true`).
  String? owner;
  bool scrollable = false;

  void _check(String? type, ArgumentList a) {
    final t = _named(a, 'tabs');
    if (tabs != null || t is! ListLiteral) return;
    tabs = t;
    owner = type;
    final sc = _named(a, 'isScrollable');
    scrollable = sc != null && sc.toSource() != 'false';
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _check(_call(node)?.$1, node.argumentList);
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    _check(_call(node)?.$1, node.argumentList);
    super.visitMethodInvocation(node);
  }
}

/// Junta as chamadas a um widget ([type]: `Row`, `Card`…) debaixo de um nó, por ordem (as de
/// fora antes das de dentro).
class _WidgetFinder extends RecursiveAstVisitor<void> {
  _WidgetFinder(this.type);

  final String type;
  final calls = <Expression>[];

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (_call(node)?.$1 == type) calls.add(node);
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (_call(node)?.$1 == type) calls.add(node);
    super.visitMethodInvocation(node);
  }
}

/// Junta as chamadas a showDialog debaixo de um nó.
class _DialogFinder extends RecursiveAstVisitor<void> {
  final calls = <MethodInvocation>[];
  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name == 'showDialog') calls.add(node);
    super.visitMethodInvocation(node);
  }
}

/// Os diálogos abertos por um ecrã (lacuna 5 dos corpora): cada `showDialog(…, builder: (ctx) =>
/// AlertDialog(…))` com conteúdo próprio (não só um texto: esse é o confirmDlg) e sem ler nomes do
/// ecrã (campos, variáveis, `widget.x`, métodos sem alvo) passa a uma classe `DialogoN` que se junta à
/// fonte e vira um formulário de diálogo pela regra do ecrã que é um diálogo; a chamada passa a
/// `TFormDialogoN().showModal()`. Devolve (as classes, o texto da chamada → a troca). Com dúvida,
/// fica como estava.
(List<String>, Map<String, String>) _inlineDialogs(String source, {Set<String> taken = const {}}) {
  final unit = parseString(content: source, throwIfDiagnostics: false).unit;
  final declared = {for (final d in unit.declarations.whereType<ClassDeclaration>()) d.namePart.typeName.lexeme};
  final f = _DialogFinder();
  unit.accept(f);
  final classes = <String>[], subs = <String, String>{};
  var n = 0;
  for (final call in f.calls) {
    if (call.target != null) continue;
    // (a mesma chamada repetida usa o mesmo diálogo; a revisão de 0c665ee, HIGH 4)
    final callText = source.substring(call.offset, call.end);
    if (subs.containsKey(callText)) continue;
    // só com o context e o builder (um barrierDismissible, um routeSettings… perdiam-se: HIGH 1)
    final args = call.argumentList.arguments;
    if (args.any((x) => x is! NamedArgument) ||
        {for (final x in args.cast<NamedArgument>()) x.name.lexeme}.difference({'context', 'builder'}).isNotEmpty) {
      continue;
    }
    // só quando o resultado não se usa: a chamada solta, um await solto, o corpo de um => (HIGH 2)
    final up = call.parent is AwaitExpression ? call.parent!.parent : call.parent;
    if (up is! ExpressionStatement && up is! ExpressionFunctionBody) continue;
    // só dentro de uma classe de ecrã (fora dela, o diálogo ficava um ecrã que ninguém abre: HIGH 3)
    AstNode? at = call;
    while (at != null && at is! ClassDeclaration) {
      at = at.parent;
    }
    final owner = at is ClassDeclaration ? at : null;
    final sup = owner?.extendsClause?.superclass.name.lexeme;
    if (owner == null || (sup != 'StatelessWidget' && sup != 'State')) continue;
    // os nomes do ecrã (campos, métodos, getters): lidos no diálogo, mesmo que um closure lá dentro os
    // volte a declarar, deixam-no como estava (MEDIUM 7)
    final members = <String>{
      for (final m in owner.body.members)
        if (m is FieldDeclaration)
          for (final v in m.fields.variables) v.name.lexeme
        else if (m is MethodDeclaration)
          m.name.lexeme,
    };
    final b = args
        .cast<NamedArgument>()
        .where((x) => x.name.lexeme == 'builder')
        .map((x) => x.argumentExpression)
        .firstOrNull;
    if (b is! FunctionExpression || (b.parameters?.parameters.length ?? 0) != 1) continue;
    final body = b.body;
    final dlg = switch (body) {
      ExpressionFunctionBody() => body.expression,
      BlockFunctionBody() when body.block.statements.length == 1 && body.block.statements.single is ReturnStatement =>
        (body.block.statements.single as ReturnStatement).expression,
      _ => null,
    };
    final c = dlg == null ? null : _call(dlg);
    if (c == null || c.$1 != 'AlertDialog' || c.$2 != null) continue;
    final content = _named(c.$3, 'content');
    final cc = content == null ? null : _call(content);
    if (cc == null || cc.$1 == 'Text') continue;
    final param = b.parameters!.parameters.single.name?.lexeme ?? '_';
    final free = _FreeNames();
    dlg!.accept(free);
    // (o this, os nomes do ecrã, e o context do ecrã quando o parâmetro tem outro nome: HIGH 5, MEDIUM 9)
    if (free.usesThis ||
        free.names.any((x) => members.contains(x)) ||
        (param != 'context' && free.names.contains('context')) ||
        free.names.any((x) => x != param && x != 'context' && !free.declared.contains(x))) {
      continue;
    }
    // (o nome evita as classes da fonte e os formulários já tomados noutros ficheiros: MEDIUM 10)
    var name = 'Dialogo${++n}';
    while (declared.contains(name) || taken.contains('formdialogo$n')) {
      name = 'Dialogo${++n}';
    }
    // (o parâmetro troca-se pelos nós da AST, nunca num texto ou num rótulo: MEDIUM 8)
    var code = source.substring(dlg.offset, dlg.end);
    if (param != 'context' && param != '_') {
      for (final id in free.reads.where((x) => x.name == param).toList()..sort((x, y) => y.offset - x.offset)) {
        final at = id.offset - dlg.offset;
        code = code.replaceRange(at, at + param.length, 'context');
      }
    }
    classes.add(
      'class $name extends StatelessWidget {\n  const $name({super.key});\n\n  @override\n'
      '  Widget build(BuildContext context) => $code;\n}',
    );
    subs[callText] = 'TForm$name().showModal()';
  }
  return (classes, subs);
}

/// Onde o corpo de uma função lê o parâmetro [name] (os offsets dos nomes soltos, também dentro de
/// textos `'$name'`). Uma função de dentro com um parâmetro do mesmo nome tapa-o: não se desce
/// nela. Uma declaração do mesmo nome noutro sítio do corpo marca [redeclared].
class _ParamUses extends RecursiveAstVisitor<void> {
  _ParamUses(this.name, {this.local});
  final String name;
  final VariableDeclaration? local;
  final offsets = <int>[];
  var redeclared = false;

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (node.parameters?.parameters.any((p) => p.name?.lexeme == name) ?? false) return;
    super.visitFunctionExpression(node);
  }

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    if (node.name.lexeme == name && !identical(node, local)) redeclared = true;
    super.visitVariableDeclaration(node);
  }

  @override
  void visitDeclaredIdentifier(DeclaredIdentifier node) {
    if (node.name.lexeme == name) redeclared = true;
    super.visitDeclaredIdentifier(node);
  }

  @override
  void visitDeclaredVariablePattern(DeclaredVariablePattern node) {
    if (node.name.lexeme == name) redeclared = true;
    super.visitDeclaredVariablePattern(node);
  }

  @override
  void visitCatchClause(CatchClause node) {
    if (node.exceptionParameter?.name.lexeme == name || node.stackTraceParameter?.name.lexeme == name) {
      redeclared = true;
    }
    super.visitCatchClause(node);
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    if (node.name.lexeme == name) redeclared = true;
    super.visitFunctionDeclaration(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final p = node.parent;
    // (o nome de um membro, também numa cascata `x..snapshot()`, de um construtor nomeado, de um
    // rótulo ou de um break/continue não é o parâmetro: LOW do N4)
    final member =
        (p is PropertyAccess && identical(p.propertyName, node)) ||
        (p is PrefixedIdentifier && identical(p.identifier, node)) ||
        (p is MethodInvocation && identical(p.methodName, node) && p.realTarget != null) ||
        p is Label ||
        p is ConstructorName ||
        p is BreakStatement ||
        p is ContinueStatement;
    if (!member && node.name == name && node.offset >= (local?.end ?? 0)) offsets.add(node.offset);
    super.visitSimpleIdentifier(node);
  }
}

/// Os nomes soltos (minúsculos) que um pedaço de código lê, e os que ele próprio declara.
/// Se um corpo usa algum de [nomes] (um identificador com esse nome, em qualquer sítio): o listener de um BlocConsumer
/// com o context, o Navigator, o ScaffoldMessenger ou um diálogo fica no host (fatia B da m4-importador-1-4-4).
class _UsaNomes extends RecursiveAstVisitor<void> {
  _UsaNomes(this.nomes);
  final Set<String> nomes;
  bool found = false;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (nomes.contains(node.name)) found = true;
  }
}

class _FreeNames extends RecursiveAstVisitor<void> {
  final names = <String>{}, declared = <String>{};

  /// Os nós dos nomes soltos lidos (para trocar o parâmetro pelos offsets).
  final reads = <SimpleIdentifier>[];

  /// Se o código usa o `this` (ou o `super`): um membro do ecrã que a classe nova não tem.
  var usesThis = false;

  @override
  void visitThisExpression(ThisExpression node) {
    usesThis = true;
    super.visitThisExpression(node);
  }

  @override
  void visitSuperExpression(SuperExpression node) {
    usesThis = true;
    super.visitSuperExpression(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final p = node.parent;
    final member =
        (p is PropertyAccess && identical(p.propertyName, node)) ||
        (p is PrefixedIdentifier && identical(p.identifier, node)) ||
        (p is MethodInvocation && identical(p.methodName, node) && p.target != null) ||
        p is Label;
    if (!member && RegExp(r'^[a-z_$]').hasMatch(node.name)) {
      names.add(node.name);
      reads.add(node);
    }
    super.visitSimpleIdentifier(node);
  }

  @override
  void visitFormalParameterList(FormalParameterList node) {
    for (final x in node.parameters) {
      if (x.name != null) declared.add(x.name!.lexeme);
    }
    super.visitFormalParameterList(node);
  }

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    declared.add(node.name.lexeme);
    super.visitVariableDeclaration(node);
  }
}

/// Junta as variáveis declaradas num padrão (`(icon, key)`, `(:name, :age)`).
class _PatternVars extends RecursiveAstVisitor<void> {
  _PatternVars(this.out);
  final List<DeclaredVariablePattern> out;
  @override
  void visitDeclaredVariablePattern(DeclaredVariablePattern node) => out.add(node);
}

/// Os nomes que [d] declara (vazio nas extensões: usam-se sem os dizer).
Set<String> _declaredNames(CompilationUnitMember d) => switch (d) {
  ClassDeclaration() => {d.namePart.typeName.lexeme},
  FunctionDeclaration() => {d.name.lexeme},
  TopLevelVariableDeclaration() => {for (final v in d.variables.variables) v.name.lexeme},
  EnumDeclaration() => {d.namePart.typeName.lexeme},
  _ => const {},
};

/// Os identificadores privados (`_x`) que aparecem em [code] (também dentro de `'$_x'`).
Set<String> _privateIds(String code) => {for (final m in RegExp(r'(?<!\w)_\w+').allMatches(code)) m[0]!};

/// Tira a indentação comum das linhas (depois da 1.ª) e indenta com [pad].
String _reindent(String code, String pad) {
  final lines = code.trim().split('\n');
  if (lines.length == 1) return lines.first;
  var min = 1 << 20;
  for (final l in lines.skip(1)) {
    if (l.trim().isEmpty) continue;
    final n = l.length - l.trimLeft().length;
    if (n < min) min = n;
  }
  if (min == 1 << 20) min = 0;
  return [
    lines.first.trim(),
    for (final l in lines.skip(1)) l.trim().isEmpty ? '' : '$pad${l.substring(min)}',
  ].join('\n');
}

/// A expressão devolvida por um build (=> x ou o último return).
Expression? _returned(FunctionBody body) {
  if (body is ExpressionFunctionBody) return body.expression;
  if (body is BlockFunctionBody) {
    final returns = body.block.statements.whereType<ReturnStatement>();
    return returns.isEmpty ? null : returns.last.expression;
  }
  return null;
}

/// (Tipo, construtor nomeado, argumentos) de uma chamada de widget:
/// `Column(...)`, `const Text(...)`, `Image.asset(...)`.
/// O nome do widget que a raiz [r] de um build cria (`MaterialApp`, `Scaffold`…), ou null.
String? _rootCallName(Expression r) => _call(r.unParenthesized)?.$1;

(String, String?, ArgumentList)? _call(Expression e) {
  // O widget que o analisador resolveu (m.Card, uma subclasse sem build): m4-importador-1-1-21.
  if (_resolvedCalls['${e.offset}:${e.end}'] case final canon?) {
    final args = switch (e) {
      InstanceCreationExpression() => e.argumentList,
      MethodInvocation() => e.argumentList,
      _ => null,
    };
    if (args != null) {
      final dot = canon.indexOf('.');
      return dot < 0 ? (canon, null, args) : (canon.substring(0, dot), canon.substring(dot + 1), args);
    }
  }
  if (e is InstanceCreationExpression) {
    // Sem resolver os tipos, `const SizedBox.shrink()` lê-se como o tipo `shrink` do prefixo de
    // import `SizedBox`: um "prefixo" com maiúscula e um nome com minúscula é Tipo.construtor.
    final t = e.constructorName.type;
    final prefix = t.importPrefix?.name.lexeme;
    if (prefix != null &&
        e.constructorName.name == null &&
        RegExp(r'^[A-Z]').hasMatch(prefix) &&
        RegExp(r'^[a-z]').hasMatch(t.name.lexeme)) {
      return (prefix, t.name.lexeme, e.argumentList);
    }
    return (t.name.lexeme, e.constructorName.name?.name, e.argumentList);
  }
  if (e is MethodInvocation) {
    final t = e.target;
    // (também os widgets privados do ficheiro: _SeriesHeader(...))
    if (t == null && RegExp(r'^_?[A-Z]').hasMatch(e.methodName.name)) return (e.methodName.name, null, e.argumentList);
    if (t is SimpleIdentifier && RegExp(r'^[A-Z]').hasMatch(t.name)) return (t.name, e.methodName.name, e.argumentList);
  }
  return null;
}

Expression? _named(ArgumentList a, String name) {
  for (final x in a.arguments) {
    if (x is NamedArgument && x.name.lexeme == name) return x.argumentExpression;
  }
  return null;
}

Expression? _positional(ArgumentList a, int i) {
  final pos = [
    for (final x in a.arguments)
      if (x is! NamedArgument) x.argumentExpression,
  ];
  return i < pos.length ? pos[i] : null;
}

String? _string(Expression? e) {
  if (e is SimpleStringLiteral) return e.value;
  if (e is AdjacentStrings) {
    final parts = [for (final s in e.strings) _string(s)];
    return parts.contains(null) ? null : parts.join();
  }
  return null;
}

double? _number(Expression? e) {
  if (e is IntegerLiteral) return e.value?.toDouble();
  if (e is DoubleLiteral) return e.value;
  if (e is PrefixExpression && e.operator.lexeme == '-') {
    final v = _number(e.operand);
    return v == null ? null : -v;
  }
  return null;
}

/// O fator que um TLabel pode guardar sem avaliar o código do projeto.
double? _escalaLinearTexto(Expression e) {
  final escala = e.unParenthesized;
  bool tipoTextScaler(Expression? alvo) =>
      alvo is SimpleIdentifier && alvo.name == 'TextScaler' ||
      alvo is PrefixedIdentifier && alvo.identifier.name == 'TextScaler';
  if (escala is DotShorthandPropertyAccess && escala.propertyName.name == 'noScaling' ||
      escala is PrefixedIdentifier && tipoTextScaler(escala.prefix) && escala.identifier.name == 'noScaling' ||
      escala is PropertyAccess && tipoTextScaler(escala.target) && escala.propertyName.name == 'noScaling') {
    return 1;
  }
  final argumentos = switch (escala) {
    DotShorthandConstructorInvocation() when escala.constructorName.name == 'linear' => escala.argumentList,
    DotShorthandInvocation() when escala.memberName.name == 'linear' => escala.argumentList,
    MethodInvocation() when tipoTextScaler(escala.target) && escala.methodName.name == 'linear' => escala.argumentList,
    _ => switch (_call(escala)) {
      ('TextScaler', 'linear', final args) => args,
      _ => null,
    },
  };
  if (argumentos == null || argumentos.arguments.length != 1) return null;
  return _number(_positional(argumentos, 0)?.unParenthesized);
}

bool? _bool(Expression? e) => e is BooleanLiteral ? e.value : null;

/// O que vem depois do último ponto: `CrossAxisAlignment.start` → 'start'; também com o atalho
/// do ponto do Dart 3.10, `.start` (o material_ui escreve assim: m4-importador-1-2-21, grupo A).
String? _enumValue(Expression? e) {
  if (e is PrefixedIdentifier) return e.identifier.name;
  if (e is PropertyAccess) return e.propertyName.name;
  if (e is DotShorthandPropertyAccess) return e.propertyName.name;
  return null;
}

const _materialColors = {
  // (o transparente: compass_app_app, m4-importador-1-2-17)
  'transparent': '#00000000',
  'white': '#FFFFFF',
  'black': '#000000',
  'red': '#F44336',
  'pink': '#E91E63',
  'purple': '#9C27B0',
  'deepPurple': '#673AB7',
  'indigo': '#3F51B5',
  'blue': '#2196F3',
  'lightBlue': '#03A9F4',
  'cyan': '#00BCD4',
  'teal': '#009688',
  'green': '#4CAF50',
  'lightGreen': '#8BC34A',
  'lime': '#CDDC39',
  'yellow': '#FFEB3B',
  'amber': '#FFC107',
  'orange': '#FF9800',
  'deepOrange': '#FF5722',
  'brown': '#795548',
  'grey': '#9E9E9E',
  'blueGrey': '#607D8B',
  'white70': '#B3FFFFFF',
  'black54': '#8A000000',
  'black87': '#DD000000',
  // (os outros translúcidos do Flutter, com os valores dele: a borda `Colors.black12` do cartão
  // do FormPhotoDetails do desktop_photo_search ficava por converter)
  'black12': '#1F000000',
  'black26': '#42000000',
  'black38': '#61000000',
  'black45': '#73000000',
  'white10': '#1AFFFFFF',
  'white12': '#1FFFFFFF',
  'white24': '#3DFFFFFF',
  'white30': '#4DFFFFFF',
  'white38': '#62FFFFFF',
  'white54': '#8AFFFFFF',
  'white60': '#99FFFFFF',
};

const _textSizes = {
  'displayLarge': 57,
  'displayMedium': 45,
  'displaySmall': 36,
  'headlineLarge': 32,
  'headlineMedium': 28,
  'headlineSmall': 24,
  'titleLarge': 22,
  'titleMedium': 16,
  'titleSmall': 14,
  'bodyLarge': 16,
  'bodyMedium': 14,
  'bodySmall': 12,
  'labelLarge': 14,
  'labelMedium': 12,
  'labelSmall': 11,
};

/// A altura de linha dos estilos do tema do Material 3 (a `height` × o tamanho).
const _textLineHeights = {
  'displayLarge': 64,
  'displayMedium': 52,
  'displaySmall': 44,
  'headlineLarge': 40,
  'headlineMedium': 36,
  'headlineSmall': 32,
  'titleLarge': 28,
  'titleMedium': 24,
  'titleSmall': 20,
  'bodyLarge': 24,
  'bodyMedium': 20,
  'bodySmall': 16,
  'labelLarge': 20,
  'labelMedium': 16,
  'labelSmall': 16,
};

/// O espaço entre letras dos estilos do tema do Material 3 (`typography.dart` do Flutter 3.47.8),
/// em píxeis; os que não estão aqui têm 0. (O bodyLarge com 0,5: sem ele o texto partia numa linha
/// a menos, o Login e a Privacidade de uma app real.)
const _textLetterSpacing = {
  'displayLarge': -0.25,
  'titleMedium': 0.15,
  'titleSmall': 0.1,
  'labelLarge': 0.1,
  'labelMedium': 0.5,
  'labelSmall': 0.5,
  'bodyLarge': 0.5,
  'bodyMedium': 0.25,
  'bodySmall': 0.4,
};

/// A `height` dos estilos do tema do Material 3 (`typography.dart` do Flutter 3.47.8,
/// englishLike2021): a altura da linha é o tamanho × isto (titleMedium 16 × 1,50 = 24).
const _textHeightFactors = {
  'displayLarge': 1.12,
  'displayMedium': 1.16,
  'displaySmall': 1.22,
  'headlineLarge': 1.25,
  'headlineMedium': 1.29,
  'headlineSmall': 1.33,
  'titleLarge': 1.27,
  'titleMedium': 1.50,
  'titleSmall': 1.43,
  'bodyLarge': 1.50,
  'bodyMedium': 1.43,
  'bodySmall': 1.33,
  'labelLarge': 1.43,
  'labelMedium': 1.33,
  'labelSmall': 1.45,
};

/// O peso da letra dos estilos do tema do Material 3 que não são 400 (os titleMedium, titleSmall
/// e label*: 500). Os headline*, o titleLarge, os body* e os display* têm 400.
const _textWeights = {'titleMedium': 500, 'titleSmall': 500, 'labelLarge': 500, 'labelMedium': 500, 'labelSmall': 500};

typedef _SideDestination = ({String label, String icon, String? selectedIcon, String? badge, bool badgeDot});
typedef _HeaderBackground = ({String? color, Expression? liveColor, String? picture});

class _Converter {
  _Converter(this.src, this.formName, this.sourceImport, this.local);

  /// O código do ficheiro. Só muda pelo [_renameBinding], com nomes do mesmo comprimento (os
  /// offsets do AST continuam certos).
  String src;

  /// A fonte é uma parte de outra biblioteca (`part of`): não tem imports seus.
  late final bool _partOf = RegExp(r'^\s*part\s+of\b', multiLine: true).hasMatch(src);

  /// As classes do mesmo ficheiro (para pôr no lugar widgets simples dele).
  final Map<String, ClassDeclaration> local;
  final _inlining = <String>{};
  final String formName;
  final String? sourceImport;

  int converted = 0, hosted = 0, hostedWidgets = 0;

  /// Quantos widgets há num pedaço de código que fica num TWidgetHost (construtores
  /// com maiúscula: Column(, ListTile(, Icon(…), para a percentagem não enganar.
  int _widgetsIn(String code) =>
      RegExp(r'\b[A-Z][A-Za-z0-9_]*(?:\.[a-z]\w*)?\(').allMatches(code).length.clamp(1, 1 << 20);
  final todos = <String>[];

  /// As raízes dos hosts, ao lado das notas (ver [ImportedScreen.hostRoots]).
  final hostRoots = <HostRoot>[];
  final names = <String>{};
  final updates = <String>[]; // linhas do _updateTexts()
  final createLines = <String>[]; // linhas extra do formCreate (builders dos hosts)

  /// O texto com que os campos começam (o `text:` dos controllers): no formCreate antes do que
  /// era o initState, como no Flutter (os campos do State inicializam-se antes dele; uma
  /// atribuição no initState ganha).
  final startLines = <String>[];

  /// Os initialData dos FutureBuilders: no OnCreate depois do initState (o initialData lia-se no
  /// primeiro build, com os campos `late` do initState já prontos), antes do primeiro load.
  final initialLines = <String>[];

  /// Campos/variáveis cujo nome choca com um membro do TForm (color → colorValue).
  final renames = <String, String>{};

  /// Parâmetros do widget com o mesmo nome de um campo do State (`late int selectedIndex;` no
  /// State, iniciado com `widget.selectedIndex`). No formulário os dois viviam na mesma classe e
  /// davam uma definição duplicada. Com o mesmo tipo e sem valor inicial, o campo do State sai e
  /// fica só o parâmetro ([mergedParams]); senão o parâmetro muda de nome ([paramClashes]:
  /// `widget.x` → `xParam`).
  final mergedParams = <String>{};
  final paramClashes = <String>{};

  /// O nome do campo que guarda o parâmetro [name] do widget.
  String _paramField(String name) => paramClashes.contains(name) ? '${_rn(name)}Param' : _rn(name);

  /// O construtor do widget do ecrã, quando só recebe `this.x`: (classe, [(nomeado, nome)]).
  /// Serve para refazer o widget onde o original o passava inteiro (`_Barra(widget: widget)`).
  (String, List<(bool, String)>)? widgetCtor;

  /// Validators dos TextFormField: componente → código do validator (para o _validate()).
  final validators = <String, String>{};

  /// Avisos de navegação já dados (um por destino), para não repetir.
  final _navNotes = <String>{};

  /// `context.watch<T>()` → campo que o formulário ouve: tipo → nome do campo.
  final watched = <String, String>{};

  /// Serviços pedidos ao Provider (`context.read/watch<T>`): a app tem de os fornecer.
  final services = <String>{};

  /// `context.watch<T>()` → `_t` (um campo lido no OnCreate e ouvido com addListener),
  /// para o código que corre fora do build (eventos, _updateTexts). No build o
  /// watch fazia o ecrã refazer-se; aqui é o listener que chama _updateTexts.
  /// Objetos que o próprio ecrã cria e fornece pelo Provider (`ChangeNotifierProvider<_NowPlaying>(
  /// create: …, child: …)`): tipo → (classe do provider, como se chega ao objeto aqui). No
  /// formulário é um campo (`_nowPlaying`); numa moldura, `(form as TFormMusic)._nowPlaying`.
  Map<String, (String, String)> selfProvided = {};

  /// A raiz do build que se está a converter (a App só passa a TFormHost quando é ela).
  Expression? _buildRootExpr;

  /// Os ecrãs desta importação: a classe do widget → o nome do formulário (o home de uma App).
  Map<String, String> screenForms = {};

  /// As classes desta importação cujo build devolve um MaterialApp/CupertinoApp/WidgetsApp.
  Set<String> appRoots = {};

  /// O tema da App que o projeto sabe guardar (ver [ImportedScreen.appTheme]).
  Map<String, String> appTheme = {};

  /// O formulário que o home de um `MaterialApp`/`CupertinoApp` à raiz mostra (DECISÃO A de 10/12),
  /// ou null se fica no host: só com os argumentos que não escolhem o que se mostra (key, title,
  /// theme, darkTheme, themeMode, debugShowCheckedModeBanner, color) e um `home: X()` sem argumentos,
  /// com X outro ecrã desta importação que não seja a própria App nem outra App (o ciclo).
  String? _appHome(ArgumentList a) {
    const ok = {'key', 'title', 'theme', 'darkTheme', 'themeMode', 'debugShowCheckedModeBanner', 'color', 'home'};
    if (a.arguments.any((x) => x is! NamedArgument || !ok.contains(x.name.lexeme))) return null;
    final home = _named(a, 'home');
    final c = home == null ? null : _call(home);
    if (c == null || c.$2 != null || c.$3.arguments.isNotEmpty) return null;
    final own = _widgetClass?.namePart.typeName.lexeme ?? _buildClass?.namePart.typeName.lexeme;
    if (c.$1 == own || appRoots.contains(c.$1)) return null;
    return screenForms[c.$1];
  }

  /// O tema de uma App ([theme], o `theme:` dela) no que o projeto guarda: a cor principal
  /// (`colorSchemeSeed`, `ColorScheme.fromSeed(seedColor:)`, o `primaryColor` do Cupertino) e o modo
  /// (`brightness`). O resto (useMaterial3, fontFamily, temas não literais…) volta numa lista, para a nota.
  (Map<String, String>, List<String>) _appThemeOf(Expression? theme) {
    if (theme == null) return (const {}, const []);
    final c = _call(theme);
    if (c == null || !const {'ThemeData', 'CupertinoThemeData'}.contains(c.$1) || c.$2 != null) {
      return (const {}, ['o tema não é um ThemeData escrito no sítio']);
    }
    final out = <String, String>{}, rest = <String>[];
    for (final x in c.$3.arguments) {
      if (x is! NamedArgument) continue;
      final n = x.name.lexeme, v = x.argumentExpression;
      String? seed;
      if (n == 'colorSchemeSeed' || n == 'primaryColor') seed = color(v, quiet: true);
      if (n == 'colorScheme') {
        final cs = _call(v);
        if (cs != null && cs.$1 == 'ColorScheme' && cs.$2 == 'fromSeed') {
          seed = color(_named(cs.$3, 'seedColor'), quiet: true);
          // (os outros argumentos do fromSeed, o brightness ou a variante, o projeto não guarda)
          if (cs.$3.arguments.any((x) => x is NamedArgument && x.name.lexeme != 'seedColor')) rest.add('colorScheme');
        }
      }
      // (só uma cor escrita, #AARRGGBB: um nome do tema, `clPrimary`, não é uma cor do projeto)
      if (seed != null && !seed.startsWith('#')) {
        rest.add(n);
        continue;
      }
      if (seed != null) {
        out['seedColor'] = seed;
        continue;
      }
      if (n == 'brightness' && RegExp(r'(^|\.)(dark|light)$').hasMatch(text(v))) {
        out['themeMode'] = text(v).endsWith('dark') ? 'dark' : 'light';
        continue;
      }
      rest.add(n);
    }
    return (out, rest);
  }

  /// A classe do formulário de topo (as molduras chegam aos campos dele por `form as …`).
  String topFormClass = '';

  /// Os tipos reais do ficheiro de origem (package:analyzer com o pub get dele), por posição.
  /// Vazio sem pub get ou sem SDK: aí ficam as deduções de [_inferType].
  ResolvedTypes resolved = ResolvedTypes.empty;

  /// Os imports dos tipos resolvidos que o código gerado escreveu (partilhado com os cartões e
  /// as molduras; a unidade de topo escreve-os).
  Set<String> resolvedImports = {};

  /// Membros que o conv acrescenta à unidade (campos dos objetos fornecidos pelo ecrã).
  final extraMembers = <String>[];

  /// Os títulos das abas da TabBar do DefaultTabController à volta (para o TabBarView).
  List<Expression?> _tabCaptions = [];

  /// O nome do ícone de cada Tab (`Tab(icon: Icon(Icons.x))`), ou null; do mesmo sítio dos [_tabCaptions].
  List<String?> _tabIcons = [];

  /// O separador em que o DefaultTabController à volta abre (`initialIndex:` escrito, um inteiro), ou
  /// null (m4-importador-1-3-30).
  int? _tabInitial;

  /// Como é essa barra: as abas repartem a largura (a TabBar do Flutter que não desliza) e a
  /// largura máxima dela, se está num widget da app que a centra.
  bool _tabsFill = false;
  double? _tabBarMaxWidth;

  /// A faixa das abas do widget da app que tem a TabBar: TabBarMargin, TabBarHeight,
  /// TabBarMarginTop e TabBarMarginBottom (ver o índice das larguras).
  Map<String, Object?> _tabStrip = const {};

  /// Os embrulhos do ecrã que ficam por fora da página (L2), do de fora para o de dentro: o código
  /// original de cada um, com o filho trocado por [_aroundSlot].
  final aroundCode = <String>[];

  /// O lugar do filho no código de um embrulho, até se juntarem todos no buildAround.
  static const _aroundSlot = 'dartradAroundPage__';

  /// Os embrulhos que só fornecem ou só ouvem (L2): à raiz do build vão para o buildAround.
  static const _stateWrappers = {
    'BlocProvider', 'MultiBlocProvider', 'RepositoryProvider', 'MultiRepositoryProvider', //
    'BlocListener', 'MultiBlocListener', 'MultiProvider', 'StoreProvider',
  };

  /// Se o embrulho [e] (do tipo [type], com o filho [child]) vai para o buildAround: regista o código
  /// dele em [aroundCode] e uma nota, e devolve true (quem chama converte só o filho). Fica no host
  /// (false) sem filho, ou quando o código à volta do filho lê uma variável do build (por fora da
  /// página ela ainda não existe: o buildAround corre antes do OnCreate e do _prepareBuild).
  bool _wrapAround(Expression e, String type, Expression? child) {
    if (child == null || child.offset < e.offset || child.end > e.end) return false;
    final whole = text(e);
    final before = whole.substring(0, child.offset - e.offset);
    final after = whole.substring(child.end - e.offset);
    final outside = '$before $after';
    // Os campos que ainda não têm valor quando o buildAround corre (antes do OnCreate): os `late`, e
    // num State os que não começam com um valor (atribuídos no initState). Os que têm valor inicial
    // e os parâmetros do widget (copiados no construtor) já existem. (Info 2 da Segurança do L2)
    final cls = _buildClass;
    final unready = <String>{
      if (cls != null)
        for (final f in cls.body.members.whereType<FieldDeclaration>())
          if (!f.isStatic)
            for (final v in f.fields.variables)
              if (f.fields.isLate || (_widgetClass != null && v.initializer == null)) v.name.lexeme,
    };
    // (também depois de um `$`: um `'$n'` numa string lê a variável n)
    for (final m in RegExp(r'(?<![\w.])([A-Za-z_]\w*)').allMatches(outside)) {
      if (buildLocals.contains(m[1]) || unready.contains(m[1])) return false;
    }
    aroundCode.add('$before$_aroundSlot$after');
    converted++;
    todos.add(
      'O `$type` ficou à volta do formulário (buildAround, na unidade), com o código original: o filho '
      'passou a componentes e o OnCreate, os eventos e os TWidgetHost continuam a encontrá-lo. O '
      'buildAround não se refaz quando o formulário muda: se ele lê um campo que muda (um .value), revê.',
    );
    return true;
  }

  /// O buildAround da unidade: os [aroundCode] uns dentro dos outros, com a página no fim.
  String? _buildAroundMember() {
    if (aroundCode.isEmpty) return null;
    var code = 'page';
    for (final w in aroundCode.reversed) {
      code = w.replaceFirst(_aroundSlot, code);
    }
    return '/// Os embrulhos do ecrã original (providers e listeners), por fora da página: ficam na árvore\n'
        '  /// em execução, por cima do contexto do formulário.\n'
        '  @override\n'
        '  Widget buildAround(BuildContext context, Widget page) {\n'
        '    return ${_reindent(code, '    ')};\n'
        '  }';
  }

  /// Regista [t] como fornecido pelo ecrã: as leituras (`context.watch<T>()`, `read`,
  /// `Provider.of<T>(…)`) passam a [ref].
  void _provide(String t, String ptype, String ref) {
    selfProvided[t] = (ptype, ref);
    final et = RegExp.escape(t);
    _subs[RegExp('\\b\\w+\\.(?:watch|read)<$et>\\(\\)')] = ref;
    _subs[RegExp('\\bProvider\\.of<$et>\\([^()]*\\)')] = ref;
  }

  /// Os "tem a certeza?" feitos à mão → confirmDlg do DartRAD:
  ///   showDialog`<bool>`(context: c, builder: (ctx) => AlertDialog(title: Text(T), content: Text(M),
  ///     actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(C)),
  ///               FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(K))]))
  ///   → confirmDlg(T, M, confirm: K, cancel: C)   (devolve bool: `ok != true` continua certo)
  /// Fica registado como troca no código (_subs). Devolve quantos converteu.
  int _confirmDialogs(AstNode root) {
    final f = _DialogFinder();
    root.accept(f);
    var n = 0;
    for (final call in f.calls) {
      final b = _named(call.argumentList, 'builder');
      final body = b is FunctionExpression ? b.body : null;
      final dlg = body is ExpressionFunctionBody ? _call(body.expression) : null;
      if (dlg == null || dlg.$1 != 'AlertDialog') continue;
      Expression? textOf(Expression? w) {
        final c = w == null ? null : _call(w);
        return c != null && c.$1 == 'Text' ? _positional(c.$3, 0) : null;
      }

      final title = textOf(_named(dlg.$3, 'title'));
      final msg = textOf(_named(dlg.$3, 'content'));
      final actions = _named(dlg.$3, 'actions');
      if (msg == null || actions is! ListLiteral || actions.elements.length != 2) continue;
      String? yes, no;
      var destructive = false;
      for (final el in actions.elements) {
        final btn = el is Expression ? _call(el) : null;
        final press = btn == null ? null : _named(btn.$3, 'onPressed');
        final label = btn == null ? null : textOf(_named(btn.$3, 'child'));
        if (press == null || label == null) break;
        final pt = text(press);
        if (RegExp(r'\bpop\((?:\w+,\s*)?true\)').hasMatch(pt)) {
          yes = text(label);
          destructive = text(btn!.$3).contains('.error');
        } else if (RegExp(r'\bpop\((?:\w+,\s*)?false\)|\bpop\(\w*\)').hasMatch(pt)) {
          no = text(label);
        }
      }
      if (yes == null || no == null) continue;
      final repl =
          'confirmDlg(${title == null ? "''" : text(title)}, ${text(msg)}, confirm: $yes, cancel: $no'
          '${destructive ? ', destructive: true' : ''})';
      _subs[RegExp(RegExp.escape(text(call)))] = repl;
      n++;
    }
    return n;
  }

  void _addStoreBinding(String state, String store, String vm) {
    extraMembers.add('''void Function()? _cancelStore;
  bool _storeOpened = false;

  void _readStore(Store<$state> next) {
    _cancelStore?.call();
    $store = next;
    $vm = ${vm}Of();
  }

  void _listenStore() {
    final sub = listenStream($store.onChange, (_) {
      $vm = ${vm}Of();
      _updateTexts();
    });
    _cancelStore = () { stopListeningStream(sub); };
    _storeOpened = true;
  }

  void _bindStore(Store<$state> next) {
    _readStore(next);
    _listenStore();
  }

  @override
  Widget buildAround(BuildContext context, Widget page) {
    final next = StoreProvider.of<$state>(context, listen: true);
    // O primeiro OnCreate faz a ligação. Numa remontagem, ler antes de
    // desenhar e só adiar a subscrição até a página reabrir os streams.
    if (!_storeOpened) return page;
    if (_cancelStore == null) {
      final initial = next.state;
      _readStore(next);
      _updateTexts();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted || _cancelStore != null || !identical(next, $store)) return;
        if (!identical(initial, next.state)) {
          _readStore(next);
          _updateTexts();
        }
        _listenStore();
      });
    } else if (!identical(next, $store)) {
      _bindStore(next);
      _updateTexts();
    }
    return page;
  }''');
  }

  /// Se o tipo [t] lido por `context.watch<T>()` é um Bloc ou Cubit (pelos tipos resolvidos, ou
  /// porque é o B de um `BlocBuilder<B, S>`): o formulário ouve-o com o listenStream, não com o
  /// addListener (L1 e L3 das bibliotecas de estado).
  bool _isStreamable(String t) => resolved.streamables.contains(t) || _blocTypes.contains(t);

  /// Os tipos que um `BlocBuilder<B, S>` convertido (L3) ou um embrulho à raiz (L2: o T de um
  /// `BlocProvider<T>`, ou o tipo do `create:`) dizem que são um Bloc.
  final _blocTypes = <String>{};

  /// Os listeners dos BlocConsumer convertidos (fatia B da m4-importador-1-4-4), pelo tipo do Bloc: cada um é
  /// (o listenWhen em código ou null, o listener em código). O formCreate dá-os na subscrição do Bloc, ANTES do
  /// _updateTexts (a ordem do Flutter), com o «anterior» a começar no estado do momento da subscrição.
  final _ouvintes = <String, List<(String?, String)>>{};

  /// Quantos StoreConnector já passaram a componentes (os campos do 2.º são `_store2`, `_vm2`…).
  int _storeConnectors = 0;
  String? _storeModel;

  /// Um `StoreConnector<S, VM>(converter: (store) => …, builder: (context, vm) => árvore)` simples
  /// (L3), sem efeitos (a guarda do caso): a árvore, os tipos, os campos do store e do vm, o código
  /// do converter já com o campo do store, e as trocas dos parâmetros do builder. Null se fica no
  /// host: outros argumentos (distinct, onInit, ignoreChange…), a árvore escolhe pelo vm, ou o nome
  /// de um parâmetro aparece fora do builder.
  ({_StateL4 l4, String state, String vmType, String store, String vm, String convert, Map<String, String> params})?
  _storeConnector(Expression e, ArgumentList a) {
    final targs = e is InstanceCreationExpression
        ? e.constructorName.type.typeArguments?.arguments
        : (e is MethodInvocation ? e.typeArguments?.arguments : null);
    if (targs == null || targs.length != 2) return null;
    final state = text(targs[0]), vmType = text(targs[1]);
    if (!RegExp(r'^[A-Z][\w<>, ?]*$').hasMatch(state) || !RegExp(r'^[A-Z][\w<>, ?]*$').hasMatch(vmType)) return null;
    if (a.arguments.any((p) => p is! NamedArgument || !const {'key', 'converter', 'builder'}.contains(p.name.lexeme))) {
      return null;
    }
    final conv = _named(a, 'converter'), fn = _named(a, 'builder');
    if (conv is! FunctionExpression || fn is! FunctionExpression) return null;
    final cb = conv.body;
    final cps = conv.parameters?.parameters.map((p) => p.name?.lexeme ?? '_').toList() ?? const [];
    final ps = fn.parameters?.parameters.map((p) => p.name?.lexeme ?? '_').toList() ?? const [];
    if (cps.length != 1 || ps.length != 2) return null;

    // Só o bloco síncrono que devolve VM.fromStore(parâmetro). Não deslocar
    // inicializações, efeitos ou leituras de variáveis do bloco para o formulário.
    bool storeFactory(BlockFunctionBody body) {
      final parameter = cps.single;
      if (body.isAsynchronous || body.isGenerator || parameter == '_' || parameter == vmType) return false;
      final statements = body.block.statements;
      if (statements.length != 1 || statements.single is! ReturnStatement) return false;
      final value = (statements.single as ReturnStatement).expression;
      final ArgumentList args;
      if (value is MethodInvocation && value.target is SimpleIdentifier) {
        if ((value.target as SimpleIdentifier).name != vmType ||
            value.methodName.name != 'fromStore' ||
            value.operator?.lexeme != '.' ||
            value.typeArguments != null) {
          return false;
        }
        args = value.argumentList;
      } else if (value is InstanceCreationExpression) {
        final ctor = value.constructorName;
        if (ctor.type.toSource() != vmType || ctor.name?.name != 'fromStore' || value.isConst) return false;
        args = value.argumentList;
      } else {
        return false;
      }
      return args.arguments.length == 1 &&
          args.arguments.single is SimpleIdentifier &&
          (args.arguments.single as SimpleIdentifier).name == parameter;
    }

    if (cb is! ExpressionFunctionBody &&
        (cb is! BlockFunctionBody || isFrame || !identical(e, _buildRootExpr) ||
            _named(a, 'key') != null || !storeFactory(cb))) {
      return null;
    }
    // (L4, m4-importador-1-2-4: o corpo pode escolher pelo vm com ?:, if e returns antecipados)
    final l4 = stateBranches(fn, 'StoreConnector');
    if (l4 == null) return null;
    final cls = _buildClass;
    if (cls == null) return null;
    RegExp word(String n) => RegExp('(?<![\\w.])${RegExp.escape(n)}(?![\\w])');
    final sfx = _storeConnectors == 0 ? '' : '${_storeConnectors + 1}';
    final store = '_store$sfx', vm = '_vm$sfx';
    final convert = cb is ExpressionFunctionBody
        ? (cps[0] == '_' ? text(cb.expression) : text(cb.expression).replaceAll(word(cps[0]), store))
        : '$vmType.fromStore($store)';
    final params = <String, String>{};
    for (final (i, n) in ps.indexed) {
      if (n == '_') continue;
      final repl = i == 0 ? 'context' : vm;
      if (n == repl) continue;
      if (!_onlyInside(fn, n)) return null;
      params[n] = repl;
    }
    return (l4: l4, state: state, vmType: vmType, store: store, vm: vm, convert: convert, params: params);
  }

  /// Um `Obx(() => árvore)` do GetX simples (L3, condição 2 do Líder), sem efeitos (a guarda do caso):
  /// a árvore e os observáveis que ela lê (pelos tipos resolvidos: os subtipos do RxInterface do
  /// get), cada um um nome do formulário (`ctrl.count`), cujo `.stream` o formulário ouve. Null se
  /// fica no host: sem os tipos, sem observáveis, a árvore escolhe pelo estado, ou um observável
  /// é uma variável do build.
  ({Expression body, List<String> rx})? _obx(ArgumentList a) {
    if (resolved.rx.isEmpty || a.arguments.length != 1) return null;
    final fn = a.arguments.single;
    if (fn is! FunctionExpression || (fn.parameters?.parameters.isNotEmpty ?? true)) return null;
    final fb = fn.body;
    if (fb is! ExpressionFunctionBody) return null;
    final body = fb.expression;
    final branches = _BranchFinder();
    body.accept(branches);
    if (branches.found) return null;
    final found = _RxFinder(resolved.rx);
    body.accept(found);
    final reads = <String>[];
    for (final r in found.reads) {
      final t = text(r);
      final root = t.split('.').first;
      // (a raiz tem de ser um campo do ecrã: uma variável do build ou de uma função não existe no OnCreate)
      if (!RegExp(r'^[A-Za-z_]\w*(\.[A-Za-z_]\w*)*$').hasMatch(t) || !stateFields.contains(root) || buildLocals.contains(root)) {
        return null;
      }
      if (!reads.contains(t)) reads.add(t);
    }
    if (reads.isEmpty) return null;
    return (body: body, rx: reads);
  }

  /// Se o parâmetro [n] de [fn] só aparece no ficheiro inteiro como a declaração dele e lido no corpo
  /// de [fn] (L3: a troca do nome vale para o código todo do formulário). Uma string com a palavra, um
  /// argumento com esse rótulo (`n: …`) ou outro uso noutra classe fazem o texto contar mais: false.
  ///
  /// [tambem]: outras funções do mesmo widget que declaram o seu parâmetro com o mesmo nome (o listener e o
  /// listenWhen de um BlocConsumer, fatia B da m4-importador-1-4-4): as ocorrências lá dentro também contam como
  /// «dentro»; o código delas guarda-se com os parâmetros renomeados ([_blocConsumerOuvinte]).
  bool _onlyInside(FunctionExpression fn, String n, {List<FunctionExpression> tambem = const []}) {
    final all = RegExp('(?<![\\w.])${RegExp.escape(n)}(?![\\w])').allMatches(src).length;
    final reads = _NameReads(n);
    fn.body.accept(reads);
    var extra = 0;
    for (final f in tambem) {
      if (!(f.parameters?.parameters.any((p) => p.name?.lexeme == n) ?? false)) continue;
      final r = _NameReads(n);
      f.body.accept(r);
      extra += 1 + r.count;
    }
    return all == 1 + reads.count + extra;
  }

  /// Regista as trocas dos parâmetros de um builder convertido (L3): o `$n` de uma string passa a
  /// `${…}`, depois o nome solto.
  void _builderParams(Map<String, String> params) {
    for (final MapEntry(key: n, value: repl) in params.entries) {
      _subs[RegExp('\\\$${RegExp.escape(n)}(?![\\w])')] = '\${$repl}';
      _subs[RegExp('(?<![\\w.\$])${RegExp.escape(n)}(?![\\w])')] = repl;
    }
  }

  /// O que um builder simples (L3) precisa para passar a componentes, sem efeitos (a guarda do
  /// caso): a árvore do corpo, a fonte ouvida (o tipo T), se é um Bloc, e as trocas dos parâmetros
  /// do builder (o valor e o contexto) pelo que o formulário tem. Null se fica no host: não é
  /// simples (escolhe pelo estado: if, ?:, switch, is, um for), usa o child pré-construído, dá o
  /// bloc à mão, ou o nome de um parâmetro aparece também fora do builder (a troca é no código todo
  /// do formulário).
  ({_StateL4 l4, String source, bool bloc, Map<String, String> params})? _stateBuilder(
    String type,
    Expression e,
    ArgumentList a,
  ) {
    final targs = e is InstanceCreationExpression
        ? e.constructorName.type.typeArguments?.arguments
        : (e is MethodInvocation ? e.typeArguments?.arguments : null);
    final want = type == 'Consumer' ? 1 : 2;
    if (targs == null || targs.length != want) return null;
    final source = text(targs.first);
    if (!RegExp(r'^[A-Z]\w*$').hasMatch(source)) return null;
    final allowed = switch (type) {
      // (sem o buildWhen: o formulário mostraria também os estados que ele rejeitava; fica no host)
      'BlocBuilder' => const {'key', 'builder'},
      // (o BlocConsumer: o builder como o do BlocBuilder; o listener e o listenWhen vão para a subscrição, ver
      // [_blocConsumerOuvinte]; o buildWhen e o bloc: ficam no host, como no BlocBuilder)
      'BlocConsumer' => const {'key', 'builder', 'listener', 'listenWhen'},
      'Selector' => const {'key', 'builder', 'selector'},
      _ => const {'key', 'builder'},
    };
    if (a.arguments.any((p) => p is! NamedArgument || !allowed.contains(p.name.lexeme))) return null;
    final fn = _named(a, 'builder');
    if (fn is! FunctionExpression) return null;
    final ps = fn.parameters?.parameters.map((p) => p.name?.lexeme ?? '_').toList() ?? const [];
    if (ps.length != (type == 'BlocBuilder' || type == 'BlocConsumer' ? 2 : 3)) return null;
    // (L4, m4-importador-1-2-4: o corpo pode escolher pelo estado com ?:, if e returns antecipados)
    final l4 = stateBranches(fn, type);
    if (l4 == null) return null;
    // O child pré-construído (o terceiro parâmetro do Consumer e do Selector) não existe no formulário.
    final cls = _buildClass;
    if (cls == null) return null;
    RegExp word(String n) => RegExp('(?<![\\w.])${RegExp.escape(n)}(?![\\w])');
    if (ps.length == 3 && ps[2] != '_' && word(ps[2]).allMatches(text(fn.body)).isNotEmpty) return null;
    final field = '_${lowerFirst(source)}';
    String? value;
    if (type == 'BlocBuilder' || type == 'BlocConsumer') {
      value = '$field.state';
    } else if (type == 'Consumer') {
      value = field;
    } else {
      final sel = _named(a, 'selector');
      if (sel is! FunctionExpression || sel.body is! ExpressionFunctionBody) return null;
      final sps = sel.parameters?.parameters.map((p) => p.name?.lexeme ?? '_').toList() ?? const [];
      if (sps.length != 2) return null;
      final selBody = text((sel.body as ExpressionFunctionBody).expression);
      // (o contexto do selector não existe no formulário)
      if (sps[0] != '_' && word(sps[0]).hasMatch(selBody)) return null;
      value = '(${sps[1] == '_' ? selBody : selBody.replaceAll(word(sps[1]), field)})';
    }
    final params = <String, String>{};
    for (final (i, n) in ps.indexed) {
      if (n == '_' || i > 1) continue;
      final repl = i == 0 ? 'context' : value;
      if (n == repl) continue;
      // (o nome só pode aparecer dentro do builder: a troca vale para o código todo; num BlocConsumer, também no
      // listener e no listenWhen que o declaram, cujo código vai com os parâmetros renomeados)
      final ouvintes = [
        if (type == 'BlocConsumer')
          for (final k in const ['listener', 'listenWhen'])
            if (_named(a, k) case final FunctionExpression f) f,
      ];
      if (!_onlyInside(fn, n, tambem: ouvintes)) return null;
      params[n] = repl;
    }
    return (l4: l4, source: source, bloc: type == 'BlocBuilder' || type == 'BlocConsumer', params: params);
  }

  /// O listener (e o listenWhen) de um `BlocConsumer<B, S>` para a subscrição do Bloc no formCreate (fatia B da
  /// m4-importador-1-4-4), ou null se o BlocConsumer fica no host: o listener não é uma função escrita ali com 2
  /// parâmetros; lê o context, o Navigator, o ScaffoldMessenger ou abre um diálogo (sem equivalentes no formulário:
  /// ordem do Líder); o listenWhen não é `(anterior, atual) => expressão`; ou a barreira do texto-fonte recusa um deles.
  (String?, String)? _blocConsumerOuvinte(ArgumentList a) {
    final l = _named(a, 'listener');
    if (l is! FunctionExpression) return null;
    final ps = l.parameters?.parameters.map((p) => p.name?.lexeme ?? '_').toList() ?? const <String>[];
    if (ps.length != 2) return null;
    final usa = _UsaNomes({if (ps[0] != '_') ps[0], 'Navigator', 'ScaffoldMessenger', 'showDialog', 'showModalBottomSheet'});
    l.body.accept(usa);
    if (usa.found) return null;
    final codL0 = fonte(l, _Grau.escopo, onde: 'listener do BlocConsumer', avisa: false);
    if (codL0 == null) return null;
    // (os parâmetros com nomes próprios: a troca global do parâmetro do builder, o mesmo `state` muitas vezes, não
    // pode tocar no código do listener)
    String renomeia(String cod, List<String> de, List<String> para) {
      var r = cod;
      for (var i = 0; i < de.length; i++) {
        if (de[i] == '_') continue;
        r = r.replaceAll(RegExp('(?<![\\w.])${RegExp.escape(de[i])}(?![\\w])'), para[i]);
      }
      return r;
    }

    final codL = renomeia(codL0, ps, const ['ctxDoOuvinte', 'estadoDoOuvinte']);
    final w = _named(a, 'listenWhen');
    if (w == null) return (null, codL);
    if (w is! FunctionExpression || w.body is! ExpressionFunctionBody || (w.parameters?.parameters.length ?? 0) != 2) {
      return null;
    }
    final codW0 = fonte(w, _Grau.escopo, onde: 'listenWhen do BlocConsumer', avisa: false);
    if (codW0 == null) return null;
    final pw = w.parameters!.parameters.map((p) => p.name?.lexeme ?? '_').toList();
    return (renomeia(codW0, pw, const ['anteriorDoOuvinte', 'atualDoOuvinte']), codL);
  }

  /// Os Blocs que o embrulho [e] (do tipo [type]) fornece: ver [_blocTypes].
  Set<String> _providedBlocs(String type, Expression e) {
    final out = <String>{};
    void one(Expression x) {
      final targs = x is InstanceCreationExpression
          ? x.constructorName.type.typeArguments?.arguments
          : (x is MethodInvocation ? x.typeArguments?.arguments : null);
      if (targs != null && targs.length == 1) {
        final t = text(targs.single);
        if (RegExp(r'^[A-Z]\w*$').hasMatch(t)) out.add(t);
        return;
      }
      final c = _call(x);
      final create = c == null ? null : _named(c.$3, 'create');
      final body = create is FunctionExpression ? create.body : null;
      final made = body is ExpressionFunctionBody ? body.expression : null;
      final m = made == null ? null : RegExp(r'^([A-Z]\w*)\s*\(').firstMatch(text(made));
      if (m != null) out.add(m[1]!);
    }

    if (type == 'BlocProvider') one(e);
    if (type == 'MultiBlocProvider') {
      final list = _named(_call(e)!.$3, 'providers');
      if (list is ListLiteral) {
        for (final el in list.elements.whereType<Expression>()) {
          if (_call(el)?.$1 == 'BlocProvider') one(el);
        }
      }
    }
    return out;
  }

  String _unwatch(String code) {
    for (final e in selfProvided.entries) {
      final et = RegExp.escape(e.key);
      code = code
          .replaceAll(RegExp('\\b\\w+\\.(?:watch|read)<$et>\\(\\)'), e.value.$2)
          .replaceAll(RegExp('\\bProvider\\.of<$et>\\([^()]*\\)'), e.value.$2);
    }
    // Extensões do context simples (context.contentLang) → a expressão delas, com watch para os
    // ChangeNotifier (que a seguir viram campos ouvidos) e read para os outros.
    for (final e in extensions.entries) {
      final re = RegExp('${RegExp.escape(e.key)}\\b(?!\\s*[(=])');
      if (!re.hasMatch(code)) continue;
      code = code.replaceAll(re, e.value);
      // Os tipos que a expressão traz (watch<SettingsController>…) precisam de import.
      extTypes.addAll(RegExp(r'<([A-Z]\w*)>').allMatches(e.value).map((m) => m[1]!));
    }
    // context.read<T>() e também leituras indiretas (c.read<T>(), ctx.watch<T>()).
    for (final m in RegExp(r'\b\w+\.(?:read|watch)<([A-Z]\w*)>\(\)').allMatches(code)) {
      services.add(m[1]!);
    }
    return code.replaceAllMapped(RegExp(r'context\.watch<([A-Z]\w*)>\(\)'), (m) {
      final t = m[1]!;
      return watched.putIfAbsent(t, () => '_${lowerFirst(t)}');
    });
  }

  /// Assinala a navegação copiada tal e qual (go_router, Navigator), uma vez por chamada. A nota só
  /// leva o nome da chamada, sem os argumentos (m4-importador-1-2-32: no lote 61 a mesma navegação
  /// dava duas notas no animations_example, com trechos diferentes).
  void _noteNavigation(String code) {
    for (final m in RegExp(
      r'(context\.(?:push|go|pushReplacement|replace)|Navigator\.(?:of\(context\)\.)?push\w*)\(([^\n]{0,60})',
    ).allMatches(code)) {
      if (_navNotes.add(m[1]!)) {
        todos.add(
          'Navegação copiada tal e qual: ${_Fonte._notaSegura(m[1]!)}. Num formulário DartRAD abre o destino com '
          '`TFormDestino().show()` (ou `(TFormDestino()..id = id).show()`); com o go_router da app, confirma '
          'que o MaterialApp.router tem o navigatorKey: radNavigatorKey.',
        );
      }
    }
  }

  String _rn(String name) => renames[name] ?? name;
  final handlers = <String, String>{}; // nome → corpo
  final controllers = <String, String>{}; // controller → campo do TEdit

  String text(AstNode n) => src.substring(n.offset, n.end);

  /// Dá ao parâmetro ou à variável [name] (declarada em [at]) de [fn] um nome do mesmo comprimento,
  /// que não aparece em mais lado nenhum do ficheiro, e troca-o no [src] onde a função o lê. Null se
  /// não há nome livre ou se o corpo volta a declarar [name] (fica no host).
  String? _renameBinding(FunctionExpression fn, int at, String name, {VariableDeclaration? local}) {
    // (sem o `$` antes: um nome que o ficheiro só usa num texto `'$nome'` também está tomado)
    bool free(String c) => !RegExp('(?<!\\w)${RegExp.escape(c)}(?![\\w\$])').hasMatch(src);
    // Nomes de uma letra: outra letra, menos as que o código gerado usa (o `catch (e)` dos loaders,
    // os índices; MEDIUM 1 do N4). Mais compridos: os últimos 1 a 3 caracteres trocados por dígitos.
    Iterable<String> candidates() sync* {
      if (name.length == 1) {
        for (final c in 'abcdfghjlmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('')) {
          yield c;
        }
        return;
      }
      for (var k = 1; k <= 3 && k < name.length; k++) {
        final head = name.substring(0, name.length - k);
        for (var n = 2; n < 1000 && n.toString().length <= k; n++) {
          yield '$head${n.toString().padLeft(k, '0')}';
        }
      }
    }

    final fresh = candidates()
        .where((c) => c != name && RegExp(r'^[A-Za-z_$][\w$]*$').hasMatch(c) && free(c))
        .firstOrNull;
    if (fresh == null) return null;
    final uses = _ParamUses(name, local: local);
    fn.body.accept(uses);
    if (uses.redeclared) return null;
    final b = StringBuffer();
    var last = 0;
    for (final o in [at, ...uses.offsets]..sort()) {
      b
        ..write(src.substring(last, o))
        ..write(fresh);
      last = o + name.length;
    }
    b.write(src.substring(last));
    src = b.toString();
    return fresh;
  }

  String _builderName(VariableDeclaration v) => src.substring(v.name.offset, v.name.end);

  /// Um campo criado para o builder não pode esconder o membro que fornece
  /// os dados. Só se mudam os usos da variável no próprio bloco, pelos nós
  /// da árvore. A chamada ao Future pode vir de um import sem tipos resolvidos.
  bool _renameBuilderLocals(FunctionExpression fn, List<VariableDeclarationStatement> locals,
      {Expression? future, Expression? initial}) {
    if (locals.isEmpty) return true;
    final external = _FreeNames();
    future?.accept(external);
    initial?.accept(external);
    final unit = fn.thisOrAncestorOfType<CompilationUnit>();
    final taken = <String>{
      ...external.names, ...formMembers, ..._builderLocals, ...buildLocals, ...declaredTypes.keys,
      if (unit != null)
        for (final declaration in unit.declarations) ..._declaredNames(declaration),
      for (final cls in [_buildClass, _widgetClass, ..._ownerClasses].nonNulls)
        for (final member in cls.body.members)
          if (member is MethodDeclaration) member.name.lexeme
          else if (member is FieldDeclaration)
            for (final field in member.fields.variables) field.name.lexeme,
    };
    for (final statement in locals) {
      for (final v in statement.variables.variables) {
        final name = _builderName(v);
        if (taken.add(name)) continue;
        // Num bloco interior, o âmbito termina antes do fim do builder.
        if (statement.parent?.parent != fn.body || v.name.lexeme != name) return false;
        final fresh = _renameBinding(fn, v.name.offset, name, local: v);
        if (fresh == null || !taken.add(fresh)) return false;
      }
    }
    return true;
  }

  /// Nome de componente livre a partir de [base]. [bare]: o nome já diz o que é (LabelTitulo,
  /// ListaStudies): o primeiro fica sem número e só o segundo igual leva 2 (assim acrescentar
  /// outro componente não renumera os que já existem).
  String unique(String base, {bool bare = false}) {
    var b = base.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (b.isEmpty || !RegExp(r'^[A-Za-z]').hasMatch(b)) b = 'C$b';
    if (bare && !names.contains(b.toLowerCase()) && b.toLowerCase() != formName.toLowerCase()) {
      names.add(b.toLowerCase());
      return b;
    }
    var n = bare ? 2 : 1;
    var name = '$b$n';
    while (names.contains(name.toLowerCase()) || name.toLowerCase() == formName.toLowerCase()) {
      n++;
      name = '$b$n';
    }
    names.add(name.toLowerCase());
    return name;
  }

  /// Nome a partir de um texto: 'Guardar alterações' → BtnGuardarAlteracoes. Sem texto literal,
  /// a partir de [from], o que o código mostra ou liga: `l10n.settingsTitle` → LabelSettingsTitle,
  /// `t('leader.login')` → LabelLeaderLogin, o controller `_email` → EditEmail, `Icons.search` →
  /// IconSearch. Sem nada disso, genérico e numerado (Label1).
  String named(String prefix, String? caption, {Expression? from}) {
    if ((caption == null || caption.trim().isEmpty) && from != null) caption = _exprCaption(from);
    if (caption == null || caption.trim().isEmpty) return unique(prefix);
    // camelCase → palavras (settingsTitle → settings title).
    caption = caption.replaceAllMapped(RegExp(r'(?<=[a-z0-9])(?=[A-Z])'), (_) => ' ');
    const acc = {
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
      'é': 'e',
      'ê': 'e',
      'í': 'i',
      'ó': 'o',
      'ô': 'o',
      'õ': 'o',
      'ú': 'u',
      'ç': 'c',
    };
    final words = caption
        .toLowerCase()
        .split('')
        .map((ch) => acc[ch] ?? ch)
        .join()
        .split(RegExp(r'[^a-z0-9]+'))
        .where((w) => w.isNotEmpty)
        .take(3)
        .map(upperFirst)
        .join();
    return words.isEmpty ? unique(prefix) : unique('$prefix$words', bare: true);
  }

  /// O que uma expressão não literal mostra, para dar nome: a chave de uma tradução
  /// (`t('leader.title')`, `l10n.settingsTitle`), o último nome de um caminho (`_email`,
  /// `church.name` → name, `Icons.search` → search). null se não houver nada de útil.
  String? _exprCaption(Expression e) {
    final x = e.unParenthesized;
    if (x is MethodInvocation) {
      final key = _string(_positional(x.argumentList, 0));
      if (key != null && RegExp(r'^[\w.\-]+$').hasMatch(key)) return key.replaceAll(RegExp(r'[.\-]'), ' ');
      return x.methodName.name == 'toString' ? null : x.methodName.name;
    }
    if (x is StringInterpolation) {
      final ids = [
        for (final el in x.elements)
          if (el is InterpolationExpression) _exprCaption(el.expression),
      ].nonNulls;
      return ids.firstOrNull;
    }
    // _busy ? 'A gravar…' : 'Salvar nova senha' → o rótulo mais completo (o do estado normal).
    if (x is ConditionalExpression) {
      final options = [x.thenExpression, x.elseExpression].map((b) => _string(b) ?? _exprCaption(b)).nonNulls.toList()
        ..sort((a, b) => b.length.compareTo(a.length));
      return options.firstOrNull;
    }
    final ids = RegExp(r'[A-Za-z_]\w*')
        .allMatches(text(x))
        .map((m) => m[0]!)
        .where((w) => !const {'widget', 'this', 'context', 'l10n', 'Icons', 'value', 'text', 'toString'}.contains(w));
    // snake_case → palavras (lock_outline → lock outline → LockOutline); o _ inicial sai.
    final last = ids.lastOrNull?.replaceAll(RegExp(r'^_+'), '').replaceAll('_', ' ').trim();
    return last == null || last.isEmpty ? null : last;
  }

  /// [quiet]: sem a nota quando não converte (para quem só pergunta se a cor cabe).
  String? color(Expression? e, {bool quiet = false}) {
    if (e == null) return null;
    if (e is MethodInvocation && e.methodName.name == 'Color' && e.target == null ||
        e is InstanceCreationExpression && e.constructorName.type.name.lexeme == 'Color') {
      final a = e is MethodInvocation ? e.argumentList : (e as InstanceCreationExpression).argumentList;
      final v = _positional(a, 0);
      if (v is IntegerLiteral && v.value != null) {
        return '#${v.value!.toRadixString(16).padLeft(8, '0').toUpperCase()}';
      }
    }
    final t = text(e);
    final m = RegExp(r'^Colors\.(\w+?)(?:\.shade\d+|\[\d+\])?$').firstMatch(t);
    if (m != null && _materialColors.containsKey(m[1])) return _materialColors[m[1]];
    // (as duas cores fixas do Cupertino; as do sistema, systemBackground e outras, mudam com o tema e ficam com a
    // nota: m4-importador-1-2-17)
    final cupertino = RegExp(r'^CupertinoColors\.(white|black)$').firstMatch(t);
    if (cupertino != null) return cupertino[1] == 'white' ? '#FFFFFF' : '#000000';
    // (uma constante de cor da app, `AppColors.grey1`: flutter_import_cores.dart, m4-importador-1-2-17)
    if (cardWidgets['$t#argb'] case final argb?) return '#${argb.toInt().toRadixString(16).padLeft(8, '0').toUpperCase()}';
    // (também `scheme.x` com `final scheme = Theme.of(context).colorScheme;` no ficheiro: a pílula
    // "Encerrado" dos Avisos perdia o fundo)
    final v = RegExp(r'^(\w+)\.(\w+)$').firstMatch(t);
    final viaVar =
        v != null &&
        RegExp('\\b(?:final|var|ColorScheme)\\s+${RegExp.escape(v[1]!)}\\s*=\\s*[^;]*\\bcolorScheme\\s*;')
            .hasMatch(src);
    final s = viaVar ? RegExp(r'\.(\w+)$').firstMatch(t) : RegExp(r'colorScheme\.(\w+)$').firstMatch(t);
    if (s != null) {
      final name = 'cl${upperFirst(s[1]!)}';
      if (radColorValues.containsKey(name)) return name;
    }
    if (!quiet) todos.add('Cor `$t` não convertida (ficou a do tema).');
    return null;
  }

  /// Uma cor condicional `cond ? corA : corB` com as duas cores que o [color] converte (do ColorScheme, `Colors.x`,
  /// constantes): o desenho fica com a do «senão» em [props][[key]] e o código dá a escolhida em [alvo]
  /// (`labelX.fontColor`, `iconX.iconColor`), no _updateTexts ou no updateCard de um cartão, com a mesma condição
  /// pela barreira do texto-fonte (m4-importador-1-4-20, a Exceção 5 do lote 95: o separador escolhido do
  /// FormBibleHome de uma app real). false se não é isso ou não se converte: quem chama deixa a nota de sempre.
  bool _corCondicional(Expression? e, String alvo, Map<String, Object?> props, String key) {
    final x = e?.unParenthesized;
    if (x is! ConditionalExpression) return false;
    final a = color(x.thenExpression, quiet: true), c = color(x.elseExpression, quiet: true);
    if (a == null || c == null) return false;
    final cond = fonte(x.condition, _Grau.escopo, onde: alvo, avisa: false);
    if (cond == null) return false;
    // (`#RRGGBB` sem o alfa, como as do _materialColors: opaca, `FF` à frente; sem ele a cor ficava transparente)
    String codigo(String cor) {
      if (!cor.startsWith('#')) return cor;
      final h = cor.substring(1);
      return 'const Color(0x${h.length == 6 ? 'FF$h' : h})';
    }
    props[key] = c;
    updates.add('$alvo = ($cond) ? ${codigo(a)} : ${codigo(c)};');
    return true;
  }

  /// Se [e] é uma cor que vem do código e se sabe que é uma Color: um parâmetro ou campo do widget
  /// (`widget.backgroundColor`, `backgroundColor`). Não uma do tema nem uma escrita (essas o
  /// [color] converte), nem uma expressão (um ternário, uma chamada): essas ficam com a nota.
  bool _liveColor(Expression? e) {
    final x = e?.unParenthesized;
    if (_schemeAliasColor(x) != null) return true;
    // (uma variável local do build não existe no _updateTexts: fica com a nota)
    final isField =
        (x is SimpleIdentifier && !buildLocals.contains(x.name)) ||
        (x is PrefixedIdentifier && x.prefix.name == 'widget');
    if (!isField) return false;
    final t = _inferType(x);
    return t == 'Color' || t == 'Color?';
  }

  /// Se [e] é uma medida que vem do código e se pode dar no _updateTexts (ou no cartão): um campo, um
  /// parâmetro (`largura`) ou `widget.x`, de um tipo numérico não nulo.
  bool _liveNumber(Expression? e) {
    final x = e?.unParenthesized;
    final isField =
        (x is SimpleIdentifier && !buildLocals.contains(x.name)) ||
        (x is PrefixedIdentifier && x.prefix.name == 'widget');
    if (!isField) return false;
    final t = _inferType(x);
    return t == 'double' || t == 'int' || t == 'num';
  }

  /// Dá ao painel [m] a cor [e] que vem do código, no _updateTexts (ver [_liveColor]).
  void _setLiveColor(Map<String, Object?> m, Expression? e) {
    if (e == null) return;
    // (o nome do esquema sai da tabela do importador; o resto passa pela barreira do texto-fonte,
    // m4-importador-1-2-31; recusada, a cor do desenho fica)
    final cod = _schemeAliasColor(e.unParenthesized) ??
        fonte(e, _Grau.escopo, onde: '${lowerFirst(m['name']! as String)}.color');
    if (cod == null) return;
    (m['props']! as Map<String, Object?>).remove('Color');
    updates.add('${lowerFirst(m['name']! as String)}.color = $cod;');
  }

  /// `scheme.surface` com `final scheme = widget.scheme;` no build, sendo `scheme` um campo ColorScheme do widget: a
  /// cor do esquema que o ecrã recebe (`widget.scheme.surface`), não a do tema da app. O material_3_demo/
  /// FormSchemePreview mostra os esquemas claro e escuro: com a do tema, o fundo da caixa ficava errado.
  /// (m4-importador-1-1-48) null se [x] não for isso.
  String? _schemeAliasColor(Expression? x) {
    if (x is! PrefixedIdentifier || !buildLocals.contains(x.prefix.name)) return null;
    final init = buildLocalInits[x.prefix.name];
    final f = init == null ? null : RegExp(r'^widget\.(\w+)$').firstMatch(init);
    if (f == null || declaredTypes[f[1]] != 'ColorScheme') return null;
    return '$init.${x.identifier.name}';
  }

  /// Padding de EdgeInsets.all/symmetric/only/fromLTRB (o maior lado).
  /// Um número escrito, ou o nome de uma constante numérica de topo (`smallSpacing`, deste ou de
  /// outro ficheiro da app, ver [numericConsts]). Para as margens: `EdgeInsets.symmetric(vertical:
  /// smallSpacing)` perdia-se, e as secções do material_3_demo ficavam 10 px acima.
  /// (com o pub get, o valor de uma const de qualquer ficheiro: m4-importador-1-1-21)
  /// (só números finitos: um `double.infinity` resolvido como constante não é uma medida, ver
  /// [_infinite])
  double? _numC(Expression? e) {
    final v =
        _number(e) ??
        (e == null ? null : resolved.constantAt(e.offset, e.end)) ??
        (e is SimpleIdentifier ? cardWidgets['${e.name}#num'] : null);
    return v != null && v.isFinite ? v : null;
  }

  /// Se [e] é o infinito positivo (`double.infinity`, escrito ou como constante resolvida): numa
  /// medida quer dizer «ocupar o pai» nesse sentido.
  bool _infinite(Expression? e) {
    if (e == null) return false;
    final u = e.unParenthesized;
    return text(u) == 'double.infinity' || resolved.constantAt(u.offset, u.end) == double.infinity;
  }

  /// As caixas com uma medida infinita (o SizedBox ou o Container que as tem → o que pedem): o
  /// [conv] aplica-o ao componente que sair dela, seja qual for o caminho.
  final _fillsParent = Map<Expression, ({bool w, bool h, bool row})>.identity();

  /// O componente [m] ocupa o pai no sentido infinito de [fill] (DECISÃO do Líder, 10/12). No eixo
  /// do contentor (a largura numa linha, a altura numa coluna) é a fração 1 do espaço
  /// (WidthFactor/HeightFactor); no eixo de lado, esticar-se (AlignSelf asStretch). A medida
  /// fixa que o componente tivesse nesse sentido deixa de contar e sai.
  void _fillParent(Map<String, Object?> m, ({bool w, bool h, bool row}) fill) {
    final props = m['props'];
    if (props is! Map<String, Object?>) return;
    if (fill.w) {
      props.remove('Width');
      if (fill.row) {
        props['WidthFactor'] = 1;
      } else {
        props['AlignSelf'] = 'asStretch';
      }
    }
    if (fill.h) {
      props.remove('Height');
      if (fill.row) {
        props['AlignSelf'] = 'asStretch';
      } else {
        props['HeightFactor'] = 1;
      }
    }
  }

  double? padding(Expression? e) {
    final c = _typedCall(e, 'EdgeInsets');
    if (c == null) return null;
    final (_, ctor, a) = c;
    final nums = [for (final x in a.arguments) _numC(x.argumentExpression)].whereType<double>();
    if (nums.isEmpty) return null;
    if (ctor == 'all') return nums.first;
    return nums.reduce((x, y) => x > y ? x : y);
  }

  /// Props de letra a partir de style: TextStyle(...) ou textTheme.x?.copyWith(...).
  ///
  /// A altura da linha (Font.LineHeight, em píxeis): a do estilo do tema (o tamanho × a `height`
  /// dele) ou a do `height:` escrito; um `copyWith(fontSize:)` mantém a `height` do estilo. Sem
  /// estilo nem `height:`, não se põe (fica a altura natural da letra, como no Text sem estilo).
  ///
  /// [vivo]: o nome do TLabel no código; com ele, uma cor condicional do estilo dá-se em código
  /// ([_corCondicional], m4-importador-1-4-20). Sem ele fica a nota de sempre.
  void textStyle(Expression? e, Map<String, Object?> props, {String? vivo}) {
    _textStyleInto(e, props);
    if (props.remove('_corViva') case final Expression ce) {
      if (vivo == null || !_corCondicional(ce, '$vivo.fontColor', props, 'Font.Color')) color(ce);
    }
    final factor = props.remove('_height');
    if (factor is double) {
      final size = (props['Font.Size'] as num?) ?? 14;
      final lh = size * factor;
      props['Font.LineHeight'] = lh == lh.roundToDouble() ? lh.round() : double.parse(lh.toStringAsFixed(2));
    }
  }

  void _textStyleInto(Expression? e, Map<String, Object?> props) {
    if (e == null) return;
    var expr = e;
    // (um estilo guardado numa variável local do build: o valor dela)
    if (expr is SimpleIdentifier) {
      if (localStyles[expr.name] case final v?) expr = v;
    }
    if (expr is MethodInvocation && expr.methodName.name == 'copyWith') {
      _textStyleInto(expr.target, props);
      final a = expr.argumentList;
      _styleArgs(a, props);
      return;
    }
    final theme = _themeStyleName(expr);
    if (theme != null && _textSizes.containsKey(theme)) {
      props['Font.Size'] = _textSizes[theme];
      // (sem negrito: no Material 3 os headline* e o titleLarge têm peso 400 e os titleMedium,
      // titleSmall e label*, 500, que vai para o Font.Weight. O negrito só entra quando o código
      // o pede, com 600 ou mais.)
      final weight = _textWeights[theme];
      if (weight != null) props['Font.Weight'] = weight;
      props['_height'] = _textHeightFactors[theme];
      final ls = _textLetterSpacing[theme];
      if (ls != null) props['Font.LetterSpacing'] = ls;
      return;
    }
    // Os estilos do tema do iOS (CupertinoTheme.of(context).textTheme.navLargeTitleTextStyle): as medidas do
    // CupertinoTextThemeData do SDK. Sem elas o texto ficava com a letra da página do iOS (17): o contador do
    // cupertino_ui FormNavBarExample3, 34 no original (m4-importador-1-3-34).
    if (_cupertinoTextStyles[theme ?? ''] case final cup?) {
      props.addAll(cup);
      return;
    }
    final c = _call(expr);
    if (c != null && c.$1 == 'TextStyle') _styleArgs(c.$3, props);
  }

  /// As medidas dos estilos do CupertinoTextThemeData (cupertino/text_theme.dart do SDK), em props de letra:
  /// o título grande da barra (34, w700, 0,38, CupertinoSystemDisplay) e o do meio (17, w600, −0,41).
  static const _cupertinoTextStyles = <String, Map<String, Object>>{
    'navLargeTitleTextStyle': {
      'Font.Size': 34,
      'Font.Bold': true,
      'Font.LetterSpacing': 0.38,
      'Font.Name': 'CupertinoSystemDisplay',
    },
    'navTitleTextStyle': {
      'Font.Size': 17,
      'Font.Bold': true,
      'Font.Weight': 600,
      'Font.LetterSpacing': -0.41,
      'Font.Name': 'CupertinoSystemText',
    },
  };

  void _styleArgs(ArgumentList a, Map<String, Object?> props) {
    final size = _number(_named(a, 'fontSize'));
    if (size != null) props['Font.Size'] = size;
    final height = _number(_named(a, 'height'));
    if (height != null) props['_height'] = height;
    // (`letterSpacing: x` escrito ganha ao do estilo; um 0 escrito fica a 0, para a letra do iOS,
    // −0,41, não o pisar depois: a revisão da m4-importador-1-1-14)
    final ls = _number(_named(a, 'letterSpacing'));
    if (ls != null) props['Font.LetterSpacing'] = ls == ls.roundToDouble() ? ls.round() : ls;
    final w = _enumValue(_named(a, 'fontWeight'));
    if (w != null) {
      // FontWeight.w500, .w600, .bold (700), .normal (400): de 600 para cima é negrito; o peso
      // exato vai para o Font.Weight quando não é o do negrito (700) nem o normal (400).
      final n = switch (w) {
        'bold' => 700,
        'normal' => 400,
        _ => int.tryParse(w.replaceFirst('w', '')) ?? 400,
      };
      props['Font.Bold'] = n >= 600;
      props.remove('Font.Weight');
      if (n != 700 && n != 400) props['Font.Weight'] = n;
    }
    if (_enumValue(_named(a, 'fontStyle')) == 'italic') props['Font.Italic'] = true;
    final ce = _named(a, 'color');
    final cx = ce?.unParenthesized;
    // (uma cor condicional com as duas cores convertíveis: o [textStyle] decide, com o nome do TLabel; não sai daqui)
    if (cx is ConditionalExpression && color(cx.thenExpression, quiet: true) != null && color(cx.elseExpression, quiet: true) != null) {
      props['_corViva'] = ce;
    } else {
      final col = color(ce);
      if (col != null) props['Font.Color'] = col;
    }
    final fam = _string(_named(a, 'fontFamily'));
    if (fam != null) props['Font.Name'] = fam;
  }

  /// O espaço que uma imagem ocupa, pelos argumentos [a] do Image:
  ///  - `errorBuilder` que devolve um SizedBox vazio: a imagem que falha (ou ainda não chegou)
  ///    não ocupa lugar → HideWhenEmpty;
  ///  - `width: double.infinity` sem `height`: enche a largura e a altura é a das proporções
  ///    dela → AutoSize (o Height fica para o aviso de erro).
  void _imageSpace(ArgumentList a, Map<String, Object?> props) {
    final onError = _named(a, 'errorBuilder');
    final body = onError is FunctionExpression ? _returned(onError.body) : null;
    final c = body == null ? null : _call(body);
    if (c != null && c.$1 == 'SizedBox' && (c.$2 == 'shrink' || (c.$2 == null && c.$3.arguments.isEmpty))) {
      props['HideWhenEmpty'] = true;
    }
    final width = _named(a, 'width');
    if (_named(a, 'height') == null && width != null && text(width) == 'double.infinity') props['AutoSize'] = true;
  }

  /// Um handler (onPressed: ...) → procedimento de evento. Devolve o nome.
  String? handler(Expression? e, String compName, String event, {String? param, String? replaceParamWith}) {
    if (e == null || e is NullLiteral) return null;
    // onPressed: _busy ? null : _save  →  handler _save + btn.enabled = !(_busy)
    if (e is ConditionalExpression && (e.thenExpression is NullLiteral || e.elseExpression is NullLiteral)) {
      final nullThen = e.thenExpression is NullLiteral;
      if (fonte(e.condition, _Grau.escopo, onde: '${lowerFirst(compName)}.enabled') case final cond?) {
        updates.add('${lowerFirst(compName)}.enabled = ${nullThen ? '!($cond)' : cond};');
      }
      return handler(
        nullThen ? e.elseExpression : e.thenExpression,
        compName,
        event,
        param: param,
        replaceParamWith: replaceParamWith,
      );
    }
    final name = '${lowerFirst(compName)}${event.substring(2)}';
    // (a barreira de INTEGRIDADE, m4-importador-1-2-33: o procedimento fica, vazio, e o botão ligado)
    if (!integro(e, onde: name)) {
      handlers[name] = '{\n  }';
      return name;
    }
    String body;
    var isAsync = false;
    if (e is FunctionExpression) {
      isAsync = e.body.isAsynchronous;
      final b = e.body;
      final params = e.parameters?.parameters ?? const [];
      var code = b is BlockFunctionBody
          ? text(b.block).substring(1, text(b.block).length - 1).trim()
          : b is ExpressionFunctionBody
          ? '${text(b.expression)};'
          : '';
      // O parâmetro do callback (o valor novo) passa a ser a propriedade do componente.
      if (params.isNotEmpty && replaceParamWith != null) {
        final p = params.first.name?.lexeme;
        if (p != null && p != '_') {
          // (o `bool?` de uma caixa passa a `checked`, que nunca é nulo: `v ?? false` ficava
          // com código morto, e um aviso na análise)
          final orBool = replaceParamWith.endsWith('.checked') ? r'(\s*\?\?\s*(true|false)\b)?' : '';
          // (`'$value'` numa string: sem chavetas, `'$edit1.text'` lia só o edit1. Numa só passagem:
          // uma segunda lia o `text` de `edit1.text` e dava `edit1.edit1.text`, o HIGH 2 da Segurança)
          // (o parâmetro não vem depois de um ponto: em `_campo.value = value` o `.value` é do campo, não o parâmetro;
          // ficava `_campo.switch1.checked`, m5-ide-1-3-78; mas o spread `...p` troca-se: um ou dois pontos, não três)
          final ep = RegExp.escape(p);
          code = code.replaceAllMapped(
            RegExp('\\\$$ep(?![\\w\$])|(?<![\\w\$])(?<!(?<!\\.)\\.{1,2})$ep(?![\\w\$])!?$orBool'),
            (m) => m[0]!.startsWith(r'$') ? '\${$replaceParamWith}' : replaceParamWith,
          );
        }
      }
      body = code;
    } else if (e is SimpleIdentifier || e is PrefixedIdentifier || e is PropertyAccess) {
      // Um parâmetro do widget que pode ser nulo (VoidCallback? onTap) chama-se com ?.call.
      final call = nullableNames.contains(text(e)) ? '?.call' : '';
      body = replaceParamWith == null ? '${text(e)}$call();' : '${text(e)}$call($replaceParamWith);';
      // Puxar para atualizar: espera pelo carregamento (o indicador fica até acabar).
      if (event == 'OnRefresh' && replaceParamWith == null) {
        body = 'await $body';
        isAsync = true;
      }
    } else {
      body = '(${text(e)})?.call();';
      todos.add('`$compName.$event`: o handler era uma expressão; confirma `$name`.');
    }
    // O procedimento é um método (ou uma closure no formCreate): o if que guardava o botão já
    // não o rodeia, por isso as variáveis testadas levam `!`.
    body = _promoteHere(body, locals: true);
    handlers[name] = '${isAsync ? 'async ' : ''}{\n    ${_reindent(body, '    ')}\n  }';
    return name;
  }

  /// Texto do Caption: literal fica no .rform; senão vai para o _updateTexts().
  String? caption(Expression? e, String compName) {
    if (e == null) return null;
    final s = _string(e);
    if (s != null) return s;
    if (fonte(e, _Grau.escopo, onde: '${lowerFirst(compName)}.caption') case final cod?) updates.add('${lowerFirst(compName)}.caption = $cod;');
    return '';
  }

  /// Os valores por omissão do construtor sem nome de [c] (`this.height = 260`): parâmetro →
  /// o código do valor. Ficam de fora os que usam nomes privados do ficheiro original, a que o
  /// formulário não chega.
  Map<String, String> _ctorDefaults(ClassDeclaration c) {
    final ctor = c.body.members.whereType<ConstructorDeclaration>().where((x) => x.name == null).firstOrNull;
    final out = <String, String>{};
    for (final fp in ctor?.parameters.parameters ?? const <FormalParameter>[]) {
      final dc = fp.defaultClause;
      final name = fp.name?.lexeme;
      if (dc == null || name == null || fp is SuperFormalParameter) continue;
      final value = text(dc.value);
      if (!RegExp(r'(?<![\w.])_\w').hasMatch(value)) out[name] = value;
    }
    return out;
  }

  /// O campo do formulário que era um parâmetro do widget. Com valor por omissão no construtor
  /// do original (`this.height = 260`), o campo começa com ele, como lá; sem ele é `late`, e
  /// quem abre o formulário tem de o dar.
  String _paramDecl(String type, String name, String? def, bool isFrame) => def != null
      ? '$type $name = $def; // era um parâmetro do widget (com este valor por omissão): muda-o antes de show()'
      : 'late $type $name; // era um parâmetro do widget: ${isFrame ? 'vem no construtor' : 'dá-lhe o valor antes de show()'}';

  /// O ficheiro original usa `package:material_ui` (o Material fora do SDK do Flutter).
  late final bool _materialUi = src.contains("'package:material_ui/");

  /// O código de um host com o Material de que os widgets dele precisam. No original era o
  /// Scaffold do ecrã que o dava; o formulário (do runtime, que é do Flutter) dá o Material do
  /// Flutter, que para os widgets de `package:material_ui` é outra classe: "No Material widget
  /// found". Só nesses ficheiros o host leva o seu, transparente.
  String _onMaterial(String code) => _materialUi ? 'Material(type: MaterialType.transparency, child: $code)' : code;

  /// A escala de um FittedBox cujo filho é uma caixa com medida escrita (`FittedBox(fit:
  /// BoxFit.fitWidth, child: Container(width: 902, …))`): o valor do ScaleContent e a medida, que é o
  /// tamanho do desenho que o runtime escala (TBoxStyle). null quando o filho não tem medida escrita
  /// (fica como antes), o fit não se conhece, o alinhamento não é o do meio (o runtime escala ao
  /// meio) ou há outros argumentos. (m4-importador-1-1-48)
  ({String scale, num? width, num? height})? _fittedDesign(Expression e) {
    final c = _call(e);
    if (c == null || c.$2 != null) return null;
    for (final a in c.$3.arguments) {
      if (a is! NamedArgument || !const {'fit', 'child', 'alignment', 'key'}.contains(a.name.lexeme)) return null;
    }
    final align = _named(c.$3, 'alignment');
    if (align != null && text(align) != 'Alignment.center') return null;
    final fitE = _named(c.$3, 'fit');
    final fit = fitE == null ? 'contain' : RegExp(r'^BoxFit\.(\w+)$').firstMatch(text(fitE))?[1];
    const scales = {
      'contain': 'csContain',
      'fill': 'csFill',
      'cover': 'csCover',
      'fitWidth': 'csFitWidth',
      'fitHeight': 'csFitHeight',
      'scaleDown': 'csScaleDown',
    };
    final scale = scales[fit];
    final child = _named(c.$3, 'child');
    final cc = child == null ? null : _call(child);
    if (scale == null || cc == null || cc.$2 != null || !const {'Container', 'SizedBox'}.contains(cc.$1)) return null;
    final w = _number(_named(cc.$3, 'width')), h = _number(_named(cc.$3, 'height'));
    if (w == null && h == null) return null;
    return (scale: scale, width: w, height: h);
  }

  /// O painel do [_fittedDesign]: a caixa convertida (ou um painel à volta dela) com o ScaleContent e
  /// a medida do desenho. Numa coluna, o FittedBox recebe uma largura solta e fica com a medida do
  /// filho: só reduz quando o desenho não cabe, nunca amplia, seja qual for o fit (o
  /// constrainSizeAndAttemptToPreserveAspectRatio). É o csScaleDown, com o painel esticado para ter
  /// a largura da coluna. (MEDIUM da Segurança no b799ac7f: com o fit do original e o painel
  /// esticado, um desenho de 120 px numa coluna de 400 ficava 3,3 vezes maior.) Numa linha a largura
  /// não tem limite e o painel fica com a medida do desenho, à escala 1, como o FittedBox.
  Map<String, Object?> _fittedPanel(Expression e, ({String scale, num? width, num? height}) d, {required bool row}) {
    final m = conv(_named(_call(e)!.$3, 'child')!, row: row);
    // Na raiz do build de um ecrã (não de uma moldura, que entra numa coluna solta: MEDIUM 1 da Segurança
    // no a84e1b39) a página dá ao FittedBox as duas medidas: ele escala com o fit do original e põe o
    // desenho ao meio. O ScaleContent vai para um painel sem cor que enche a página (_fillSoft) e a
    // caixa com a cor fica lá dentro, na medida do desenho: a cor só pinta a área escalada e a escala
    // cabe nas duas medidas, como no Flutter (MEDIUM 2: sem o alClient, um desenho alto passava da página).
    if (!row && !isFrame && _fittedAtBuildRoot(e)) {
      final inner = (m['props'] ??= <String, Object?>{}) as Map<String, Object?>;
      if (d.width != null) inner['Width'] = _whole(d.width!);
      if (d.height != null) {
        inner['Height'] = _whole(d.height!);
        inner['AutoSize'] = false;
      }
      final shell = <String, Object?>{
        'type': 'TFlowPanel',
        'name': unique('Escala', bare: true),
        'props': <String, Object?>{
          'Padding': 0,
          'Gap': 0,
          'AlignItems': 'faStretch',
          'ScaleContent': d.scale,
          if (d.width != null) 'Width': _whole(d.width!),
          'AlignSelf': 'asStretch',
        },
        'children': [m],
      };
      _scaleShells.add(shell);
      converted++;
      return shell;
    }
    final panel = m['type'] == 'TFlowPanel'
        ? m
        : <String, Object?>{
            'type': 'TFlowPanel',
            'name': unique('Escala', bare: true),
            'props': <String, Object?>{'Padding': 0, 'Gap': 0, 'AlignItems': 'faStretch'},
            'children': [m],
          };
    final p = panel['props']! as Map<String, Object?>;
    p['ScaleContent'] = row ? d.scale : 'csScaleDown';
    if (d.width != null) p['Width'] = _whole(d.width!);
    if (d.height != null) {
      p['Height'] = _whole(d.height!);
      p['AutoSize'] = false;
    }
    if (!row) p['AlignSelf'] = 'asStretch';
    converted++;
    return panel;
  }

  /// Os painéis de fora do FittedBox na raiz (_fittedPanel): enchem a página, mas o desenho lá dentro
  /// fica com a sua medida (o _fillSoft não desce neles).
  final _scaleShells = Set<Map<String, Object?>>.identity();

  /// [e] é a raiz do build, ou o filho de um Theme que é a raiz (o Theme é atravessado).
  bool _fittedAtBuildRoot(Expression e) {
    final r = _buildRootExpr;
    if (r == null) return false;
    if (identical(e, r)) return true;
    final c = _call(r);
    return c != null && c.$1 == 'Theme' && c.$2 == null && identical(_named(c.$3, 'child')?.unParenthesized, e);
  }

  /// [e] é um filho direto da lista `children:` de uma Row (sem Expanded, Flexible ou caixa com largura pelo
  /// meio, que dão à coluna uma largura: MEDIUM da Segurança no 1a2944cf).
  bool _directRowChild(Expression e) {
    final list = e.parent;
    final arg = list?.parent;
    if (list is! ListLiteral || arg is! NamedArgument || arg.name.lexeme != 'children') return false;
    final call = arg.parent?.parent;
    final name = call is MethodInvocation
        ? (call.target == null ? call.methodName.name : null)
        : (call is InstanceCreationExpression ? call.constructorName.type.name.lexeme : null);
    return name == 'Row';
  }

  /// Numa linha, uma Column só de widgets da app (TWidgetHost) e espaçadores fica, no Flutter, com a largura
  /// do filho mais largo. Com os 360 de omissão, as quatro colunas de ColorBox de 208 px do
  /// material_3_demo/FormSchemePreview davam 1440 px num desenho de 902, e as da direita ficavam fora da
  /// vista (24 textos cortados, com e sem o ScaleContent). A coluna e os hosts ficam com a largura do
  /// conteúdo (ContentWidth). (m4-importador-1-1-48)
  void _hostColumnInRow(Map<String, Object?> props, List<Map<String, Object?>> kids) {
    bool spacer(Map<String, Object?> k) =>
        k['type'] == 'TPanel' && (k['name'] as String? ?? '').startsWith('Spacer') && k['children'] == null;
    bool host(Map<String, Object?> k) {
      final p = k['props'] as Map<String, Object?>?;
      return k['type'] == 'TWidgetHost' && p != null && p['Align'] == null && !_fixedWidth.contains(k);
    }

    // (também as linhas e colunas só de hosts e espaçadores, a qualquer profundidade: no SchemePreview a 1.ª coluna
    // tem linhas de ColorBox, e com os 360 as linhas espremiam as caixas e os rótulos partiam-se em duas linhas)
    bool layout(Map<String, Object?> k) {
      final kk = (k['children'] as List?)?.cast<Map<String, Object?>>() ?? const <Map<String, Object?>>[];
      return k['type'] == 'TFlowPanel' && kk.isNotEmpty && kk.every((c) => host(c) || spacer(c) || layout(c));
    }

    if (props['ContentWidth'] == true || !kids.any((k) => host(k) || layout(k))) return;
    if (!kids.every((k) => host(k) || spacer(k) || layout(k))) return;
    props['ContentWidth'] = true;
    if (props['AlignItems'] == 'faStretch') props['AlignItems'] = 'faStart';
    for (final k in kids.where(host)) {
      (k['props']! as Map<String, Object?>)['ContentWidth'] = true;
    }
  }

  /// [e] pode ir inteiro para um TWidgetHost: não usa nenhuma variável Widget do build que
  /// virou (ou pode virar) componentes, seja escolhida por ifs (`Widget body; if (…) body = …`)
  /// ou guardada numa variável (`final body = SingleChildScrollView(…)`). Convertida noutro
  /// sítio, a declaração sai do código e o host não compilava ("Undefined name 'body'").
  bool _hostable(Expression e) {
    final code = text(e);
    if (_usesBranchVar(code)) return false;
    // (usada como widget, `child: body`; não a leitura de uma propriedade dela, `appBar.preferredSize`,
    // nem o nome de um argumento, `body: …`)
    return !localWidgets.keys.any((v) => RegExp('(?<![\\w.])${RegExp.escape(v)}(?![\\w.:])').hasMatch(code));
  }

  /// [e] é um widget sem layout lá dentro: um texto, um ícone ou uma imagem.
  bool _leafWidget(Expression? e) {
    final c = e == null ? null : _call(e);
    return c != null && const {'Text', 'SelectableText', 'RichText', 'Icon', 'Image', 'FlutterLogo'}.contains(c.$1);
  }

  /// [e] é um Stack com pelo menos um filho Positioned (Positioned, Positioned.fill,
  /// AnimatedPositioned, PositionedDirectional…).
  /// Os 9 alinhamentos com nome do Flutter → o TLayerAlign do TLayerPanel; null para outro.
  static String? _layerAlign(Expression? e) {
    final m = e == null ? null : RegExp(r'^(?:const\s+)?Alignment\.(\w+)$').firstMatch(e.toSource());
    final n = m?[1];
    if (n == null) return null;
    const names = {
      'topLeft', 'topCenter', 'topRight', 'centerLeft', 'center', 'centerRight', 'bottomLeft', //
      'bottomCenter', 'bottomRight',
    };
    return names.contains(n) ? 'la${n[0].toUpperCase()}${n.substring(1)}' : null;
  }

  /// (as propriedades do TLayerPanel, as camadas: o filho e as Layer* dele) de um Stack com os
  /// argumentos [a], pela assinatura final do Produto (m4-importador-1-1-23); null quando alguma coisa
  /// não cabe (com dúvida, o Stack fica no host): um argumento que não seja alignment, fit,
  /// clipBehavior ou children; um alinhamento sem nome; ifs, fors ou spreads nos filhos; um Positioned
  /// com um valor que não é um número escrito, o fromRect, ou um directional que não seja LTR.
  (Map<String, Object?>, List<(Expression, Map<String, Object?>)>)? _layerStack(ArgumentList a) {
    if (a.arguments.any((x) => x is! NamedArgument)) return null;
    final named = {for (final x in a.arguments.cast<NamedArgument>()) x.name.lexeme: x.argumentExpression};
    if (named.keys.toSet().difference({'alignment', 'fit', 'clipBehavior', 'children'}).isNotEmpty) return null;
    final panel = <String, Object?>{};
    if (named['alignment'] != null) {
      final al = _layerAlign(named['alignment']);
      if (al == null) return null;
      if (al != 'laTopLeft') panel['Alignment'] = al;
    }
    if (named['fit'] != null) {
      final f = _enumValue(named['fit']);
      if (f == 'expand') {
        panel['Fit'] = 'lfExpand';
      } else if (f != 'loose') {
        return null;
      }
    }
    if (named['clipBehavior'] != null) {
      final c = _enumValue(named['clipBehavior']);
      if (c == 'none') {
        panel['ClipLayers'] = false;
      } else if (c == null) {
        return null;
      }
    }
    final kids = named['children'];
    if (kids is! ListLiteral || kids.elements.any((x) => x is! Expression)) return null;
    final layers = <(Expression, Map<String, Object?>)>[];
    for (final el in kids.elements.cast<Expression>()) {
      final k = _call(el);
      // (o curto do degrau 6) um filho posicionado de outra espécie (AnimatedPositioned,
      // PositionedTransition…) só funciona direto num Stack; numa camada rebentava ("Incorrect use of
      // ParentDataWidget", o animations e o padroes): fica host
      if (k != null && k.$1 != 'Positioned' && k.$1 != 'PositionedDirectional' && k.$1.contains('Positioned')) {
        return null;
      }
      final isPos = k != null && (k.$1 == 'Positioned' || k.$1 == 'PositionedDirectional');
      if (isPos) {
        final (type, ctor, args) = k;
        if (ctor == 'fromRect' || ctor == 'fromRelativeRect') return null;
        final layer = <String, Object?>{};
        if (ctor == 'fill') {
          layer.addAll({'LayerLeft': 0, 'LayerTop': 0, 'LayerRight': 0, 'LayerBottom': 0});
        }
        final directional = type == 'PositionedDirectional' || ctor == 'directional';
        Expression? child;
        for (final x in args.arguments) {
          if (x is! NamedArgument) return null;
          final key = x.name.lexeme;
          final v = x.argumentExpression;
          if (key == 'child') {
            child = v;
            continue;
          }
          if (key == 'key') return null;
          if (key == 'textDirection') {
            if (_enumValue(v) != 'ltr') return null;
            continue;
          }
          final prop = switch (key) {
            'left' => 'LayerLeft',
            'top' => 'LayerTop',
            'right' => 'LayerRight',
            'bottom' => 'LayerBottom',
            'width' => 'LayerWidth',
            'height' => 'LayerHeight',
            'start' when directional => 'LayerLeft',
            'end' when directional => 'LayerRight',
            _ => null,
          };
          final n = _number(v);
          if (prop == null || n == null) return null;
          layer[prop] = _whole(n);
        }
        // (o .directional sem o textDirection escrito: com dúvida, fica)
        if (ctor == 'directional' && !args.arguments.any((x) => x is NamedArgument && x.name.lexeme == 'textDirection')) {
          return null;
        }
        if (child == null) return null;
        // (o curto do degrau 6) uma camada sem largura (nem width nem as duas arestas) com um widget da
        // app: a largura dele perdia-se no cartão e a camada ficava sem limite ("BoxConstraints forces
        // an infinite width", o FormTiltedCards do compass): fica host
        final freeWidth = !layer.containsKey('LayerWidth') &&
            !(layer.containsKey('LayerLeft') && layer.containsKey('LayerRight'));
        final appChild = _call(child);
        if (freeWidth && appChild != null && local.containsKey(appChild.$1)) return null;
        // (a revisão de fb8096d) o -1 escrito é o "sem valor" do TLayerPanel e soltava a camada; e as três
        // de um eixo juntas são um assert no Flutter: com dúvida, host
        if (layer.values.any((v) => v == -1)) return null;
        // (left + right + width juntos: no TLayerPanel mandam as arestas, a assinatura do Produto)
        // O tamanho escrito do filho (um SizedBox ou um Container com números): dentro do painel o Width e
        // o Height dele não contam, por isso vai para as Layer*, se o Positioned não as der
        final ck = _call(child);
        if (ck != null && (ck.$1 == 'SizedBox' || ck.$1 == 'Container') && ck.$2 == null) {
          final w = _number(_named(ck.$3, 'width')), h = _number(_named(ck.$3, 'height'));
          if (w != null && w >= 0 && !layer.containsKey('LayerWidth') && !layer.containsKey('LayerRight')) {
            layer['LayerWidth'] = _whole(w);
          }
          if (h != null && h >= 0 && !layer.containsKey('LayerHeight') && !layer.containsKey('LayerBottom')) {
            layer['LayerHeight'] = _whole(h);
          }
        }
        layers.add((child, layer));
        continue;
      }
      // Um Align com nome, só com o alignment e o child: o LayerAlign da camada.
      if (k != null && k.$1 == 'Align' && k.$2 == null) {
        final na = {
          for (final x in k.$3.arguments)
            if (x is NamedArgument) x.name.lexeme: x.argumentExpression,
        };
        final al = _layerAlign(na['alignment']);
        if (al != null && na.length == 2 && na['child'] != null && k.$3.arguments.length == 2) {
          // (a omissão é o laInherit: até o laTopLeft se escreve)
          layers.add((na['child']!, {'LayerAlign': al}));
          continue;
        }
      }
      layers.add((el, const <String, Object?>{}));
    }
    return (panel, layers);
  }

  bool _positionedStack(Expression e) {
    final c = _call(e);
    if (c == null || c.$1 != 'Stack') return false;
    final kids = _named(c.$3, 'children');
    if (kids is! ListLiteral) return false;
    return kids.elements.any((el) {
      final k = el is Expression ? _call(el) : null;
      return k != null && k.$1.contains('Positioned');
    });
  }

  /// O filho de um Center que é uma coluna com um filho que enche (`Center(child: Column(
  /// children: [Expanded(child: lista)]))`): no Flutter a coluna ocupa a altura toda do Center.
  /// Sem Align, ficava do tamanho do conteúdo e o filho que enche sem altura ("Vertical viewport
  /// was given unbounded height").
  Map<String, Object?> _fillsCenter(Map<String, Object?> m) {
    final p = m['props'] as Map<String, Object?>?;
    final kids = m['children'];
    if (m['type'] == 'TFlowPanel' &&
        p != null &&
        p['Direction'] != 'fdRow' &&
        p['Align'] == null &&
        kids is List &&
        // (ou reparte o que sobra: uma Column do Flutter ocupa a altura toda do Center, e é
        // nela que o `mainAxisAlignment` põe os filhos a meio; do tamanho do conteúdo, o
        // Justify não tinha o que repartir)
        (p['Justify'] != null || kids.any((k) => k is Map && (k['props'] as Map?)?['Align'] == 'alClient'))) {
      p['Align'] = 'alClient';
    }
    return m;
  }

  /// [e] escolhe entre ecrãs inteiros de outros ficheiros (`switch (x) { A => const TableExample(), … }`, ou um
  /// ternário): dois ou mais ramos, todos um widget sem argumentos de uma classe que não é deste ficheiro. Cada um é uma
  /// página, que no Flutter tem a altura do sítio; num host com autoSize, o Scaffold dela ficava sem tamanho
  /// (two_dimensional_scrollables/table_explorer e tree_explorer; m4-importador-1-3-38).
  bool _switchesPages(Expression e) {
    final x = e.unParenthesized;
    final branches = <Expression>[
      if (x is SwitchExpression) ...x.cases.map((c) => c.expression),
      if (x is ConditionalExpression) ...[x.thenExpression, x.elseExpression],
    ];
    if (branches.length < 2) return false;
    return branches.every((b) {
      final c = _call(b);
      return c != null && c.$2 == null && !local.containsKey(c.$1) && c.$3.arguments.isEmpty;
    });
  }

  /// Se [child] usa um widget do próprio ficheiro que lê o DefaultTabController de cima, pelo código dele ou pelo do
  /// State dele: `DefaultTabController.of(…)` ou `.maybeOf(…)` (m4-importador-1-3-38).
  bool _readsTabController(Expression child) {
    final reads = RegExp(r'\bDefaultTabController\s*\.\s*(maybeOf|of)\s*\(');
    final used = text(child);
    for (final MapEntry(key: name, value: cls) in local.entries) {
      final code = text(cls);
      if (!reads.hasMatch(code)) continue;
      // (um State<W> conta pelo W)
      final widget = RegExp(r'extends\s+State<\s*(\w+)\s*>').firstMatch(code)?.group(1) ?? name;
      if (RegExp('\\b${RegExp.escape(widget)}\\s*[(<.]').hasMatch(used)) return true;
    }
    return false;
  }

  /// [e] é, ou tem logo dentro (só com widgets de um filho pelo meio), um widget que precisa de
  /// altura dada por quem está à volta e que fica num host: uma grelha, um carrossel, páginas.
  bool _needsHeightInside(Expression e) {
    Expression? cur = e;
    for (var depth = 0; cur != null && depth < 4; depth++) {
      final c = _call(cur);
      if (c == null) return false;
      if (const {'GridView', 'CarouselView', 'PageView', 'TabBarView', 'NavigationRail', 'TableView', 'TreeView'}
          .contains(c.$1)) {
        return true;
      }
      cur = _named(c.$3, 'child');
    }
    return false;
  }

  /// [e] é um Stack desses, ou tem-no logo dentro, só com widgets de um filho pelo meio
  /// (`DefaultTextStyle(style: …, child: Stack(…))`, um Padding, um Center).
  bool _positionedStackInside(Expression e) {
    Expression? cur = e;
    for (var depth = 0; cur != null && depth < 4; depth++) {
      if (_positionedStack(cur)) return true;
      final c = _call(cur);
      cur = c == null ? null : _named(c.$3, 'child');
    }
    return false;
  }

  /// Se [e] tem uma lista que rola (precisa de uma altura limitada de quem a tem por cima).
  static final _scrollers = RegExp(
    r'\b(GridView|ListView|CustomScrollView|PageView|SingleChildScrollView|TabBarView|NestedScrollView|'
    r'ReorderableListView|CupertinoScrollbar|Scrollbar|TableView|TreeView)\b',
  );
  bool _scrollsIn(Expression e) => _scrollers.hasMatch(text(e));

  /// O código de um host cujo widget é um sliver (SliverList, CupertinoSliverNavigationBar…, que
  /// o original tinha num CustomScrollView): um host é uma caixa, e um sliver numa caixa
  /// rebenta ("expected a child of type RenderBox"). Leva a sua lista à volta, do tamanho do
  /// conteúdo e sem rolar (quem rola é a página).
  String _boxed(Expression e, String code) {
    final c = _call(e);
    if (c == null || !RegExp(r'^(Cupertino)?Sliver').hasMatch(c.$1)) return code;
    return 'CustomScrollView(shrinkWrap: true, primary: false, '
        'physics: const NeverScrollableScrollPhysics(), slivers: [$code])';
  }

  /// O widget da raiz de um host, para o relatório: `Card`, `ListView.builder`, ou o começo do código.
  static String _rootWidget(Expression e) {
    final x = e.unParenthesized;
    if (x is InstanceCreationExpression) {
      final ctor = x.constructorName.name?.name;
      final t = x.constructorName.type.name.lexeme;
      return ctor == null ? t : '$t.$ctor';
    }
    if (x is MethodInvocation) {
      final t = x.target;
      if (t == null) return x.methodName.name;
      if (t is SimpleIdentifier && RegExp(r'^[A-Z]').hasMatch(t.name)) return '${t.name}.${x.methodName.name}';
    }
    final first = x.toSource().split('\n').first;
    return first.length > 40 ? '${first.substring(0, 40)}…' : first;
  }

  /// Porque [e] fica num host opaco, quando quem o pôs lá não o disse (a lista 3.5 do parecer de
  /// 08/12): a origem do widget não se resolve aqui, desenho próprio, interface nativa, um builder
  /// (código que corre ao desenhar), ou um widget sem regra de conversão.
  String _opaqueCause(Expression e) {
    final c = _call(e);
    if (c == null) {
      return e is SimpleIdentifier || e is PrefixedIdentifier || e is PropertyAccess
          ? 'a origem do widget não se resolve aqui: é uma variável ou um parâmetro'
          : 'o widget vem de uma expressão sem origem resolvida';
    }
    final type = c.$1;
    if (type == 'CustomPaint') return 'desenho próprio (CustomPaint): não corresponde a componentes';
    if (const {'AndroidView', 'UiKitView', 'AppKitView', 'PlatformViewLink', 'HtmlElementView'}.contains(type)) {
      return 'interface nativa (platform view)';
    }
    final builder = c.$3.arguments.map((a) => a.argumentExpression).whereType<FunctionExpression>().any(_returnsWidget);
    if (builder) return 'tem um builder: código que corre ao desenhar';
    return 'o widget `$type` está sem regra de conversão';
  }

  /// Se a função [f] devolve um widget (uma criação, ou um ternário de criações).
  bool _returnsWidget(FunctionExpression f) {
    final r = _returned(f.body);
    return r != null && (_isWidgetCreation(r) || (r is ConditionalExpression && _isWidgetCreation(r.thenExpression)));
  }

  /// Onde o host desenha uma lista de widgets: o [pai] é 'Wrap' ou 'Row' quando a lista eram os
  /// filhos de um deles (com o `spacing:` e o `runSpacing:` escritos no original); senão uma coluna
  /// esticada. (Numa coluna os chips de um Wrap ficavam uns por baixo dos outros: o
  /// FormActionChoiceExample do material_ui, m4-importador-1-3-17.)
  String _listaNoHost(String lista, String? pai) {
    final spacing = _spacing, runSpacing = _runSpacing;
    final args = [
      if (spacing != null) 'spacing: ${_whole(spacing)}',
      if (pai == 'Wrap' && runSpacing != null) 'runSpacing: ${_whole(runSpacing)}',
      'children: $lista',
    ].join(', ');
    return switch (pai) {
      'Wrap' => 'Wrap($args)',
      'Row' => 'Row(mainAxisSize: MainAxisSize.min, $args)',
      _ => 'Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: $lista)',
    };
  }

  Map<String, Object?> host(Expression e, {
    String? why, _CorpoDeScaffold? corpoDeScaffold, String? listaDe, Expression? corpoComIntervalos,
  }) {
    hosted++;
    hostedWidgets += _widgetsIn(text(e));
    // HostStudyTile, HostBibleView…: o nome diz o que lá está.
    final what = e is SimpleIdentifier ? e.name : (_call(e)?.$1 ?? '');
    final name = unique('Host${_capName(what)}', bare: _capName(what).isNotEmpty);
    // (a barreira de INTEGRIDADE, m4-importador-1-2-33: o host fica, vazio)
    var recusado = !integro(e, onde: name);
    if (corpoDeScaffold == null && !recusado) {
      final child = _structuredChild(e);
      if (child != null) return _structuredHost(e, child, name, why);
      if (_slotHost(e, name) case final m?) return m;
    }
    // Uma lista de widgets (final children = <Widget>[…]) não é um widget: vai numa coluna.
    // O mesmo para uma lista calculada (`children: x.map(...).toList()`) ou literal.
    final isList =
        (e is SimpleIdentifier && (declaredTypes[e.name]?.startsWith('List<') ?? false)) ||
        e is ListLiteral ||
        (e is MethodInvocation && e.methodName.name == 'toList' && e.argumentList.arguments.isEmpty);
    final extract = !recusado && selfWrapped.isEmpty;
    final icon = extract && what == 'ListScaffold' ? _listButtonIcon(e) : null;
    final pieces = <(Expression, bool)>[
      if (icon != null) (icon, true),
      if (extract && what == 'LayoutBuilder')
        for (final gap in _layoutGaps(e, lowerFirst(name))) (gap, true),
      if (extract && what == 'EditScaffold')
        for (final gap in _editCardGaps(e)) (gap, false),
      if (extract && corpoDeScaffold == _CorpoDeScaffold.material) ..._materialBodyGaps(e),
      if (extract && corpoComIntervalos != null)
        for (final gap in _materialBodyGaps(corpoComIntervalos))
          // Uma chamada sem const pode ser um método homónimo da classe.
          if (gap.$1 is InstanceCreationExpression && _construtorSemPrefixo(gap.$1, 'SizedBox')) gap,
    ];
    final parts = <Map<String, Object?>>[];
    final slots = <String>[];
    var original = text(e);
    for (final (piece, row) in pieces) {
      final slot = icon != null ? 'iconeFlutuante' : 'intervalo${slots.length + 1}';
      final part = conv(piece, row: row);
      final props = part['props']! as Map<String, Object?>;
      props['Slot'] = slot;
      if (icon != null) props['ParentFont'] = true;
      parts.add(part);
      slots.add(slot);
      hostedWidgets -= _widgetsIn(text(piece));
    }
    // Cortar do fim para o início conserva as posições da árvore original.
    for (var i = pieces.length - 1; i >= 0; i--) {
      final piece = pieces[i].$1;
      final child = "${lowerFirst(name)}.buildSlot(context, '${slots[i]}')";
      // O botão fornece o IconTheme. A caixa de 24 do slot cortaria o
      // ícone num tema de 32. Preservar também o slot vazio ou com vários filhos.
      original = original.replaceRange(
        piece.offset - e.offset,
        piece.end - e.offset,
        icon != null
            ? 'switch ($child) { final SizedBox box => box.child, final other => other }'
            : '$child ?? const SizedBox.shrink()',
      );
    }
    var code = isList ? _listaNoHost(original, listaDe) : _promoteHere(original, locals: true);
    // Uma variável do build que os ifs embrulham em si mesma já não existe: vale o valor inicial.
    for (final w in selfWrapped.entries) {
      if (recusado) break;
      final self = RegExp('(?<![\\w.\$])${RegExp.escape(w.key)}(?![\\w]|\\s*:)');
      if (e != w.value && self.hasMatch(code)) {
        if (!integro(w.value, onde: name)) {
          recusado = true;
          break;
        }
        final initial = _promoteHere(text(w.value), locals: true);
        code = code.replaceAllMapped(self, (_) => initial);
      }
    }
    // O builder tem de devolver um Widget: `null` (o ramo vazio de um ternário) e um
    // `Widget?` opcional (child: legend) mostram-se como nada.
    if (e is NullLiteral || recusado) {
      code = 'const SizedBox.shrink()';
    } else {
      // `legend` ou `widget.legend`, declarado com "?" e sem o `!` da promoção.
      final optional = e is SimpleIdentifier
          ? e.name
          : (e is PrefixedIdentifier && e.prefix.name == 'widget' ? e.identifier.name : null);
      if (optional != null && code == text(e) && (declaredTypes[optional]?.endsWith('?') ?? false)) {
        code = '$code ?? const SizedBox.shrink()';
      }
    }
    if (!recusado) code = _aroundHost(_boxed(e, code));
    if (corpoDeScaffold == _CorpoDeScaffold.material) code = 'Align(alignment: Alignment.topLeft, child: $code)';
    if (corpoDeScaffold == _CorpoDeScaffold.cupertino) {
      code = 'DefaultTextStyle(style: CupertinoTheme.of(context).textTheme.textStyle, '
          'child: Align(alignment: AlignmentDirectional.topStart, child: $code))';
    }
    createLines.add('${lowerFirst(name)}.builder = (context) => ${_onMaterial(code)};');
    // (sem causa dada por quem o pôs num host, diz-se a causa: a lista 3.5 do parecer de 08/12)
    final cause = why ?? _opaqueCause(e);
    // (a nota cita a origem pelo _notaSegura: parecer (c) da Segurança, m4-importador-1-2-33)
    if (!recusado) todos.add('$name mostra o código original ($cause): ${_Fonte._notaSegura(text(e))}.');
    hostRoots.add(HostRoot(host: name, widget: _rootWidget(e), cause: cause, offset: e.offset));
    final hostM = <String, Object?>{
      'type': 'TWidgetHost',
      'name': name,
      'props': {
        'AutoSize': true,
        'Width': 360,
        'Height': 120,
        'SemanticLabel': '',
        // O ramo vazio de um ternário (`aviso ? Icon(…) : null`) não ocupa nada: numa linha, sem
        // isto, ficava com os 360 de largura e as colunas ao lado deixavam de caber.
        if (e is NullLiteral) 'ContentWidth': true,
        if (slots.isNotEmpty) 'Slots': slots,
      },
      if (parts.isNotEmpty) 'children': parts,
    };
    // (um viewport, ou um ecrã inteiro de outro ficheiro, que precisam da altura de quem está à volta: ver _fillStates)
    if (_needsHeightInside(e) || _switchesPages(e)) _viewportHosts.add(hostM);
    return hostM;
  }

  /// Os hosts cujo widget é um viewport (uma grelha, uma tabela, uma árvore: [_needsHeightInside]).
  /// Em último numa coluna que enche, enchem a altura que sobra, como o TScrollBox (m4-importador-1-3-38).
  final _viewportHosts = Set<Map<String, Object?>>.identity();

  /// O Align exterior continua a soltar as restrições do corpo (1-5-7).
  /// Percorre só a composição estática, na ordem da fonte. Um Align do
  /// autor ou um builder interrompe a descida nesse ramo.
  Iterable<(Expression, bool)> _materialBodyGaps(Expression e) sync* {
    if (e is InstanceCreationExpression && e.isConst) return;
    final call = _call(e);
    if (call == null || call.$2 != null) return;
    final type = call.$1;
    if (const {'Center', 'SafeArea', 'Padding', 'SingleChildScrollView'}.contains(type)) {
      final child = _named(call.$3, 'child');
      if (child != null) yield* _materialBodyGaps(child);
      return;
    }
    if (type != 'Row' && type != 'Column') return;
    final row = type == 'Row';
    final list = _named(call.$3, 'children');
    if (list is! ListLiteral || list.isConst || list.typeArguments?.toSource() != '<Widget>') return;
    for (final child in list.elements.whereType<Expression>()) {
      final box = _call(child);
      if (box == null || box.$1 != 'SizedBox') {
        yield* _materialBodyGaps(child);
        continue;
      }
      if (box.$2 != null || box.$3.arguments.length != 1) continue;
      final size = _named(box.$3, row ? 'width' : 'height');
      if (size == null) continue;
      final n = _literalNumber(size);
      if (n != null && n.isFinite && n > 0 && n == n.toInt()) yield (child, row);
    }
  }

  /// Mantém o formulário, a deslocação, os campos e a ação de guardar no
  /// contexto original. Só separam os intervalos diretos do cartão (1-5-4).
  List<Expression> _editCardGaps(Expression e) {
    ArgumentList? args(Expression? x, String type) {
      if (x == null || (x is InstanceCreationExpression && x.isConst)) return null;
      final call = _call(x);
      if (call == null || call.$1 != type || call.$2 != null) return null;
      return call.$3;
    }

    Iterable<Expression> children(ArgumentList? a, {bool explicit = false}) {
      if (a == null) return const [];
      final list = _named(a, 'children');
      if (list is! ListLiteral || list.isConst) return const [];
      // Num widget da aplicação não há garantia de que o tipo inferido
      // aceite o Widget devolvido por buildSlot.
      if (explicit && list.typeArguments?.toSource() != '<Widget>') return const [];
      return list.elements.whereType<Expression>();
    }

    final scaffold = args(e, 'EditScaffold');
    if (scaffold == null) return const [];
    final tabs = args(_named(scaffold, 'body'), 'AppTabForm');
    final gaps = <Expression>[];
    for (final page in children(tabs)) {
      for (final card in children(args(page, 'ScrollableListView'))) {
        for (final item in children(args(card, 'FormCard'), explicit: true)) {
          final box = _call(item);
          if (box == null || box.$1 != 'SizedBox' || box.$2 != null || box.$3.arguments.length != 1) continue;
          final h = _number(_named(box.$3, 'height'));
          if (h != null && h.isFinite && h > 0 && h == h.toInt()) gaps.add(item);
        }
      }
    }
    return gaps;
  }

  /// Só o ícone simples. A condição, o botão e o gesto ficam na lista original.
  Expression? _listButtonIcon(Expression e) {
    if (e is InstanceCreationExpression && e.isConst) return null;
    final list = _call(e);
    if (list == null || list.$2 != null) return null;
    final choice = _named(list.$3, 'floatingActionButton');
    if (choice is! ConditionalExpression) return null;
    final button = choice.thenExpression;
    if (button is InstanceCreationExpression && button.isConst) return null;
    final fab = _call(button);
    if (fab == null || fab.$1 != 'FloatingActionButton' || fab.$2 != null) return null;
    final child = _named(fab.$3, 'child');
    if (child == null || _iconName(child) == null) return null;
    final icon = _call(child);
    if (icon == null || icon.$1 != 'Icon' || icon.$2 != null) return null;
    final col = _named(icon.$3, 'color');
    if (icon.$3.arguments.length != (col == null ? 1 : 2)) return null;
    if (col != null && (col is! PrefixedIdentifier || col.prefix.name != 'Colors' || color(col, quiet: true) == null)) {
      return null;
    }
    return child;
  }

  /// As linhas responsivas do InvoiceNinja (1-5-3). A condição estrita, o
  /// contexto e os gestos ficam no builder. Só saem caixas de largura literal
  /// diretamente na linha, sem chave, filho, altura ou lista constante.
  List<Expression> _layoutGaps(Expression e, String ref) {
    final call = _call(e);
    if (call == null || call.$2 != null) return const [];
    final (body, before, ps) = _builderItem(_named(call.$3, 'builder'));
    if (body is! ConditionalExpression || before.isNotEmpty || ps.length != 2) return const [];
    final limits = ps.last.name?.lexeme;
    if (ps.first.name?.lexeme != 'context' || limits == null || limits == ref) return const [];
    final test = body.condition;
    if (test is! BinaryExpression || test.leftOperand.toSource() != '$limits.maxWidth') return const [];
    if (!const {'>', '>=', '<', '<='}.contains(test.operator.lexeme)) return const [];

    List<Expression> inRow(Expression branch) {
      var current = branch;
      while (true) {
        if (current is InstanceCreationExpression && current.isConst) return const [];
        final c = _call(current);
        if (c == null || c.$2 != null) return const [];
        if (c.$1 == 'Row') {
          final list = _named(c.$3, 'children');
          if (list is! ListLiteral || list.isConst) return const [];
          // buildSlot devolve Widget?. A alternativa para o intervalo oculto
          // não torna a expressão num SizedBox para uma lista mais restrita.
          final types = list.typeArguments?.arguments;
          if (types != null && (types.length != 1 || types.single.toSource() != 'Widget')) return const [];
          final gaps = <Expression>[];
          for (final child in list.elements.whereType<Expression>()) {
            final box = _call(child);
            if (box == null || box.$1 != 'SizedBox' || box.$2 != null || box.$3.arguments.length != 1) continue;
            final width = _number(_named(box.$3, 'width'));
            // Width é inteiro no .g.dart. Um intervalo de 7,5 perderia meio píxel.
            if (width != null && width.isFinite && width > 0 && width == width.toInt()) gaps.add(child);
          }
          return gaps;
        }
        if (c.$1 != 'InkWell' && c.$1 != 'Padding') return const [];
        final child = _named(c.$3, 'child');
        if (child == null) return const [];
        current = child;
      }
    }

    return [...inRow(body.thenExpression), ...inRow(body.elseExpression)];
  }

  /// Os embrulhos que podem ser host estruturado (m4-importador-1-1-18): dão tamanho, caixa,
  /// transformação ou animação ao filho, sem lhe mudar a letra nem o tema (um botão ou um widget
  /// do Cupertino passam o estilo do texto ao filho, que um TLabel não herdava: ficam opacos).
  /// (Sem o ConstrainedBox e o LimitedBox: dão a altura a uma grelha ou a um carrossel, que no host
  /// inteiro enche a coluna com o alTop; estruturado, perdia-o. Sem o FittedBox, o AspectRatio e o
  /// InteractiveViewer: dão ao filho limites que a coluna do buildChild não aceita, um infinito ou uma
  /// altura que um Stack lá dentro tem de ter; no completo de 26ae79f, 9 ecrãs deixavam de abrir
  /// ("BoxConstraints forces an infinite width", "Stack requires bounded constraints"). Ficam
  /// opacos até o host estruturado lhes dar os limites certos: DECISÃO do Líder. O AnimatedContainer
  /// também: com tamanho, um PageView ou um Stack lá dentro ficavam sem altura, o FormExpandCard.)
  static const _structuredWrappers = {
    'Dismissible', //
    'Opacity', 'AnimatedOpacity', 'Transform', 'RotatedBox', 'ClipOval', 'ClipPath', 'Hero',
    'AnimatedPadding', 'AnimatedAlign', 'AnimatedSize', 'FadeTransition', 'ScaleTransition',
    'SlideTransition', 'SizeTransition', 'RotationTransition', 'Visibility',
  };

  /// O `child:` de [e] quando o host pode ser estruturado: um embrulho de [_structuredWrappers]
  /// com um widget no child e mais nenhum argumento que seja um widget ou um builder; null senão.
  Expression? _structuredChild(Expression e) {
    final c = _call(e);
    if (c == null || !_structuredWrappers.contains(c.$1)) return null;
    final child = _named(c.$3, 'child');
    if (child == null || _call(child) == null) return null;
    // (com argumentos posicionais fica opaco: estes embrulhos só têm argumentos com nome)
    if (c.$3.arguments.any((x) => x is! NamedArgument)) return null;
    for (final x in c.$3.arguments.whereType<NamedArgument>()) {
      final v = x.argumentExpression;
      if (identical(v, child)) continue;
      if (v is FunctionExpression || _isWidgetCreation(v)) return null;
    }
    return child;
  }

  /// As raízes que podem ir para um ramo de um host estruturado de vários ramos: os contentores de
  /// layout. Um texto, um ícone ou um botão soltos ficam no código: o TLabel escreve a letra toda e
  /// não herda o estilo que o widget de fora lhes desse (o DefaultTextStyle).
  static const _slotRoots = {
    'Column', 'Row', 'Container', 'Padding', 'Card', 'SizedBox', 'Stack', 'Wrap', 'Center', 'Align',
    'DecoratedBox', 'ListView', 'GridView',
  };

  /// Os widgets de fora que passam o estilo do texto ou dos ícones aos ramos (botões, tiles, barras,
  /// chips, diálogos, o Cupertino): ficam opacos, pela mesma razão de [_slotRoots].
  static final _passesStyle = RegExp(
    r'Button|Tile|Chip|Bar$|BarItem|Tab|Dialog|SnackBar|Banner|Tooltip|Badge|Menu|Stepper|Cupertino|DefaultTextStyle|IconTheme',
  );

  /// O host estruturado de vários ramos (peça 2 do parecer de 08/12, fatia 3): um widget sem regra
  /// cujos argumentos são widgets pelo tipo DECLARADO do parâmetro (ResolvedTypes.slots, só com o
  /// pub get) fica com o construtor de fora em código, e cada argumento-widget com uma raiz de layout
  /// num ramo: um Widget ou Widget? com `buildSlot(context, 'nome')`, uma lista de widgets com
  /// `buildSlotList(context, 'nome')`. O resto (os outros argumentos, os builders, os textos
  /// soltos) fica no código. null quando não há ramos: o host fica opaco.
  ///
  /// Num widget que passa o estilo ([_passesStyle]), os ramos levam ParentFont (o TLabel herda o
  /// DefaultTextStyle e o TIcon o IconTheme, como os filhos dele no Flutter; DECISÃO do Líder de
  /// 08/12) e só abrem com o que o ParentFont representa: ver [_styledBranch].
  Map<String, Object?>? _slotHost(Expression e, String name) {
    if (_resolvedSlots.isEmpty) return null;
    final c = _call(e);
    if (c == null) return null;
    final styled = _passesStyle.hasMatch(c.$1);
    // (um ramo com uma lista que rola fica no host: a altura dela vinha do widget de fora, o
    // ConstrainedBox do FormRail, e num painel ficava sem limite; o curto do degrau 1)
    bool layoutRoot(Expression x) =>
        !_scrollsIn(x) && (styled ? _styledBranch(x) : _slotRoots.contains(_call(x)?.$1) || chartSlot(x));
    // (o ramo convertido, com ParentFont em cada texto e ícone quando o widget passa o estilo)
    Map<String, Object?> branch(Expression x) {
      final m = conv(x);
      if (styled) _markParentFont(m);
      return m;
    }

    // (início, fim, o código que fica no lugar, o ramo, os componentes do ramo)
    final cuts = <(int, int, String, String, List<Map<String, Object?>>)>[];
    final ref = lowerFirst(name);
    for (final a in c.$3.arguments.whereType<NamedArgument>()) {
      final v = a.argumentExpression;
      final slot = a.name.lexeme;
      final kind = _resolvedSlots['${v.offset}:${v.end}'];
      if ((kind == 'widget' || kind == 'widget?' || kind == 'preferredSize') && layoutRoot(v)) {
        final m = branch(v);
        (m['props']! as Map<String, Object?>)['Slot'] = slot;
        final call = "$ref.buildSlot(context, '$slot')";
        cuts.add((v.offset, v.end, kind == 'widget?' ? call : '$call!', slot, [m]));
      } else if (kind == 'widgets' &&
          v is ListLiteral &&
          v.elements.isNotEmpty &&
          v.elements.every((x) => x is Expression && layoutRoot(x))) {
        final ms = [for (final x in v.elements.cast<Expression>()) branch(x)];
        for (final m in ms) {
          (m['props']! as Map<String, Object?>)['Slot'] = '$slot[]';
        }
        cuts.add((v.offset, v.end, "$ref.buildSlotList(context, '$slot')", slot, ms));
      }
    }
    if (cuts.isEmpty) return null;
    var code = text(e);
    for (final (start, end, inPlace, _, _) in cuts.reversed) {
      code = code.substring(0, start - e.offset) + inPlace + code.substring(end - e.offset);
      hostedWidgets -= _widgetsIn(src.substring(start, end));
    }
    // (sem o `const` à frente: com o buildSlot(context) lá dentro já não é constante)
    code = _promoteHere(code, locals: true).replaceFirst(RegExp(r'^\s*const\s+'), '');
    // (um sliver, o CupertinoSliverNavigationBar do cupertino_gallery, vai numa lista como no host de
    // sempre: numa caixa rebentava, "expected a child of type RenderBox"; o curto do degrau 1)
    createLines.add('$ref.builder = (context) => ${_onMaterial(_aroundHost(_boxed(e, code)))};');
    todos.add(
      '$name mostra o widget de fora (`${c.$1}`); os ramos ${cuts.map((x) => '`${x.$4}`').join(', ')} foram '
      'convertidos em componentes.',
    );
    // (os ramos que o host tem, pela ordem: o codegen recusa um filho num ramo que não esteja na lista
    // Slots, o PORTÃO 8b1321a; 'acoes[]' para uma lista)
    final slots = <String>{
      for (final x in cuts)
        for (final m in x.$5) ((m['props']! as Map<String, Object?>)['Slot']! as String),
    }.toList();
    return {
      'type': 'TWidgetHost',
      'name': name,
      'props': <String, Object?>{'AutoSize': true, 'Width': 360, 'Height': 120, 'SemanticLabel': '', 'Slots': slots},
      'children': [for (final x in cuts) ...x.$5],
    };
  }

  /// O corpo de um itemBuilder [ib] (`(context, i) => X`): o widget do item, as variáveis antes do
  /// return de um bloco (`final a = an[i]; return ListTile(…);`) e os parâmetros. Sem uma
  /// expressão, ou com outra coisa no bloco, o widget é null.
  (Expression?, List<Statement>, List<FormalParameter>) _builderItem(Expression? ib) {
    if (ib is! FunctionExpression) return (null, const [], const []);
    final ps = ib.parameters?.parameters ?? const <FormalParameter>[];
    final body = ib.body;
    if (body is ExpressionFunctionBody) return (body.expression, const [], ps);
    if (body is BlockFunctionBody) {
      final st = body.block.statements;
      final before = st.isEmpty ? const <Statement>[] : st.sublist(0, st.length - 1);
      if (st.isNotEmpty &&
          st.last is ReturnStatement &&
          before.every((s) => s is VariableDeclarationStatement || s is PatternVariableDeclarationStatement)) {
        return ((st.last as ReturnStatement).expression, before, ps);
      }
    }
    return (null, const [], ps);
  }

  /// As medidas do TItemGrid a partir de um gridDelegate escrito no sítio: a do número de colunas
  /// (Columns) ou a da largura máxima da célula (MaxItemWidth), com os espaços (Spacing entre
  /// colunas, RunSpacing entre linhas; 0 sem estarem escritos, como no Flutter), a razão da célula
  /// (ItemAspectRatio, 1 por omissão no Flutter) e a altura fixa (ItemHeight). null se o delegate não
  /// estiver escrito no sítio ou tiver um valor que não é um número escrito: aí fica no host.
  Map<String, Object?>? _gridDelegate(Expression? d) {
    final c = d == null ? null : _call(d);
    if (c == null || c.$2 != null) return null;
    final fixed = c.$1 == 'SliverGridDelegateWithFixedCrossAxisCount';
    if (!fixed && c.$1 != 'SliverGridDelegateWithMaxCrossAxisExtent') return null;
    final out = <String, Object?>{'Spacing': 0, 'RunSpacing': 0};
    for (final x in c.$3.arguments) {
      if (x is! NamedArgument) return null;
      final v = _number(x.argumentExpression);
      if (v == null || v < 0) return null;
      final key = switch (x.name.lexeme) {
        'crossAxisCount' when fixed => 'Columns',
        'maxCrossAxisExtent' when !fixed => 'MaxItemWidth',
        'mainAxisSpacing' => 'RunSpacing',
        'crossAxisSpacing' => 'Spacing',
        'childAspectRatio' => 'ItemAspectRatio',
        'mainAxisExtent' => 'ItemHeight',
        _ => null,
      };
      if (key == null) return null;
      out[key] = _whole(v);
    }
    if (fixed && out['Columns'] == null) return null;
    if (!fixed && out['MaxItemWidth'] == null) return null;
    // (sem altura nem razão escritas, a célula do Flutter é quadrada)
    if (out['ItemHeight'] == null && out['ItemAspectRatio'] == null) out['ItemAspectRatio'] = 1;
    return out;
  }

  /// O widget que um `Builder(builder: …)` devolve, quando se pode converter no lugar dele (ver o
  /// caso do Builder no conv); null senão.
  ///
  /// Com [layout], o builder de um LayoutBuilder (`(context, constraints) => X`): as restrições não
  /// podem ser lidas no corpo (m4-importador-1-1-25, B2: os que não as leem são um Builder).
  Expression? _builderChild(Expression? builder, {bool layout = false}) {
    final (child, prelude, ps) = _builderItem(builder);
    if (child == null || prelude.isNotEmpty || ps.length != (layout ? 2 : 1)) return null;
    final name = ps.first.name?.lexeme ?? '_';
    final body = text(child);
    if (layout) {
      final cons = ps.last.name?.lexeme ?? '_';
      // (também numa interpolação, `'$c'`, e a seguir a `..`/`...`; só o `_` é wildcard: no Dart 3.7 o
      // `__` é um nome que se lê; a revisão de 727e5f1)
      final read = RegExp('(?:(?<![\\w.])|(?<=\\.\\.))${RegExp.escape(cons)}(?![\\w\$])');
      if (cons != '_' && read.hasMatch(body)) return null;
    }
    if (name != '_' && name != 'context' && RegExp('(?<![\\w.\$])${RegExp.escape(name)}(?![\\w\$])').hasMatch(body)) {
      return null;
    }
    // (o que o corpo procura pelo contexto pode ter sido criado por cima, no próprio build: um
    // Theme, um MediaQuery, um DefaultTextStyle, que o importador atravessa sem os dados, ou um
    // Scaffold, um Navigator, um Focus; com o contexto do formulário via outro. Qualquer `X.of`,
    // `X.maybeOf`, `X.algoOf` (também partido em linhas) ou procura de antepassado: fica no host.
    // A revisão de d5d5ecf, HIGH 1 e MEDIUM 2 a 4)
    if (RegExp(r'\b[A-Z]\w*\s*\.\s*(?:of|maybeOf|\w+Of)\s*(?:<[^>]*>)?\s*\(').hasMatch(body) ||
        RegExp(r'\b(?:dependOnInheritedWidgetOfExactType|getInheritedWidgetOfExactType|findAncestor\w*)\b').hasMatch(body)) {
      return null;
    }
    return child;
  }

  /// As curvas do Flutter que o runtime tem (TAnimationCurve, lote m4m7 do Produto): Curves.x → acX.
  static const _curves = {
    'linear', 'ease', 'easeIn', 'easeOut', 'easeInOut', 'fastOutSlowIn', 'decelerate', 'bounceOut', //
    'elasticOut',
  };

  /// A duração e a curva de um widget Animated* atravessado ([type], com os argumentos [a]) no
  /// componente [m]: AnimationDuration em milissegundos, de uma `Duration(…)` escrita no sítio, e
  /// AnimationCurve de uma das [_curves]. Uma duração que não está escrita no sítio (uma constante,
  /// uma conta) fica sem animação, com a nota; uma curva fora da lista fica a linear, com a nota.
  void _animation(Map<String, Object?> m, String type, ArgumentList a) {
    final p = m['props'] as Map<String, Object?>?;
    if (p == null || m['type'] == 'TWidgetHost') return;
    final d = _named(a, 'duration');
    final dc = d == null ? null : _call(d);
    int? ms;
    if (dc != null && dc.$1 == 'Duration' && dc.$2 == null && dc.$3.arguments.every((x) => x is NamedArgument)) {
      const unit = {'microseconds': 0.001, 'milliseconds': 1, 'seconds': 1000, 'minutes': 60000};
      var total = 0.0;
      for (final x in dc.$3.arguments.cast<NamedArgument>()) {
        final k = unit[x.name.lexeme];
        final v = _number(x.argumentExpression);
        if (k == null || v == null) {
          total = -1;
          break;
        }
        total += v * k;
      }
      if (total >= 0) ms = total.round();
    }
    if (ms == null) {
      if (d != null) {
        todos.add('${m['name']}: a duração do `$type` (${_Fonte._notaSegura(text(d))}) não está escrita no sítio: ficou sem animação.');
      }
      return;
    }
    if (ms > 0) p['AnimationDuration'] = ms;
    final c = _named(a, 'curve');
    if (c == null) return;
    final cv = RegExp(r'^Curves\.(\w+)$').firstMatch(text(c))?[1];
    if (cv != null && _curves.contains(cv)) {
      if (cv != 'linear') p['AnimationCurve'] = 'ac${cv[0].toUpperCase()}${cv.substring(1)}';
    } else {
      todos.add('${m['name']}: a curva do `$type` (${_Fonte._notaSegura(text(c))}) não está no runtime: ficou a linear.');
    }
  }

  /// Os widgets que um ramo de um widget que passa o estilo pode ter: textos, ícones e o layout
  /// simples à volta deles. Um botão, um campo ou um switch lá dentro têm a letra deles, que o
  /// ParentFont não representa.
  static const _styledWidgets = {'Text', 'Icon', 'Column', 'Row', 'Padding', 'SizedBox', 'Center', 'Align'};

  /// Se [x] pode ser um ramo com ParentFont: só os [_styledWidgets], sem ifs, fors, spreads nem
  /// ternários, e com a letra que o ParentFont representa. Com ParentFont, um valor igual à omissão
  /// conta como não escrito (o runtime não força o 14, o peso normal, o itálico desligado, nem o
  /// ícone de 24): o Text que os escreve, ou que tira o estilo de outro sítio (o tema), e o Icon com
  /// size: 24 ficam no código. Com dúvida, no código.
  bool _styledBranch(Expression x) {
    final c = _call(x);
    if (c == null || c.$2 != null || !_styledWidgets.contains(c.$1)) return false;
    final ok = <bool>[true];
    x.accept(_StyledBranchCheck(this, ok));
    return ok.single;
  }

  /// Um número escrito como literal (`14`, `1.5`, `-0.5`), ou null: uma constante, uma conta ou
  /// um valor do tema não se sabe ao certo, e com ParentFont o valor perdido herdava-se do pai.
  static num? _literalNumber(Expression v) => switch (v) {
    IntegerLiteral(:final value?) => value,
    DoubleLiteral(:final value) => value,
    PrefixExpression(:final operator, :final operand) when operator.lexeme == '-' => switch (_literalNumber(operand)) {
      final n? when operand is! PrefixExpression => -n,
      _ => null,
    },
    _ => null,
  };

  /// O valor de um enum escrito (`FontWeight.bold`, também com prefixo: `ui.FontWeight.bold`), ou
  /// null se [v] não for um valor de [type].
  String? _enumOf(Expression v, String type) =>
      RegExp('^(?:\\w+\\.)?$type\\.(\\w+)\$').firstMatch(text(v))?[1];

  /// Se o TextStyle escrito [s] só tem partes que o ParentFont representa. Lista branca (revisão
  /// do lote, HIGH 1 e 2): o tamanho, o peso, o itálico, a cor, a família, a altura da linha e o
  /// espaçamento, cada um escrito por extenso, e nenhum igual à omissão (o 14, o peso normal, sem
  /// itálico, o espaçamento 0), que o ParentFont não força. A altura só com o tamanho escrito: sem
  /// ele, o importador calculava-a sobre 14 e o runtime dividia pelo tamanho herdado. Qualquer
  /// outra coisa (`inherit: false`, um sublinhado, uma sombra, um valor numa constante) fica no
  /// código.
  bool _parentFontStyle(Expression s) {
    final c = _call(s);
    if (c == null || c.$1 != 'TextStyle' || c.$2 != null) return false;
    final args = c.$3.arguments;
    if (args.any((a) => a is! NamedArgument)) return false;
    final named = {for (final a in args.cast<NamedArgument>()) a.name.lexeme: a.argumentExpression};
    for (final MapEntry(key: k, value: v) in named.entries) {
      final ok = switch (k) {
        'fontSize' => switch (_literalNumber(v)) { final n? => n > 0 && n != 14, null => false },
        'fontWeight' => switch (_enumOf(v, 'FontWeight')) {
          final w? => w != 'normal' && w != 'w400',
          null => false,
        },
        'fontStyle' => _enumOf(v, 'FontStyle') == 'italic',
        'color' => color(v, quiet: true) != null,
        'fontFamily' => _string(v) != null,
        'height' => _literalNumber(v) != null && named.containsKey('fontSize'),
        'letterSpacing' => switch (_literalNumber(v)) { final n? => n != 0, null => false },
        _ => false,
      };
      if (!ok) return false;
    }
    return true;
  }

  /// Se o Icon com os argumentos [a] só escreve o que o ParentFont representa: o tamanho por
  /// extenso e diferente dos 24 (o conversor punha 24 a um tamanho que não lê, e com ParentFont o
  /// 24 é "não escrito"), a cor que se converte, e a etiqueta. Mais nada (revisão, HIGH 1).
  bool _parentFontIcon(ArgumentList a) {
    for (final x in a.arguments.whereType<NamedArgument>()) {
      final v = x.argumentExpression;
      final ok = switch (x.name.lexeme) {
        'size' => switch (_literalNumber(v)) { final n? => n > 0 && n != 24, null => false },
        'color' => color(v, quiet: true) != null,
        'semanticLabel' => true,
        _ => false,
      };
      if (!ok) return false;
    }
    return true;
  }

  /// Põe ParentFont em cada TLabel e TIcon de [m] (ver [_slotHost]).
  static void _markParentFont(Map<String, Object?> m) {
    final p = m['props'] as Map<String, Object?>?;
    if ((m['type'] == 'TLabel' || m['type'] == 'TIcon') && p != null) p['ParentFont'] = true;
    for (final k in (m['children'] as List?)?.cast<Map<String, Object?>>() ?? const <Map<String, Object?>>[]) {
      _markParentFont(k);
    }
  }

  /// O host estruturado (m4-importador-1-1-18): o widget de fora fica em código, com os argumentos
  /// dele, e o filho é convertido em componentes, que o widget mostra com `buildChild(context)`.
  /// O host conta como estruturado no portão, e os componentes do filho como nativos.
  Map<String, Object?> _structuredHost(Expression e, Expression child, String name, String? why) {
    hosted++;
    final src = text(e);
    hostedWidgets += _widgetsIn(src) - _widgetsIn(text(child));
    const mark = '__dartradChild__';
    final at = child.offset - e.offset;
    final outer = '${src.substring(0, at)}$mark${src.substring(at + child.length)}';
    // (sem o `const` à frente: com o buildChild(context) lá dentro já não é constante, e não
    // compilava, "Methods can't be invoked in constant expressions", o FormTiltedCards do compass)
    final code = _promoteHere(outer, locals: true)
        .replaceFirst(RegExp(r'^\s*const\s+'), '')
        .replaceAll(mark, '${lowerFirst(name)}.buildChild(context)');
    final kid = conv(child);
    createLines.add('${lowerFirst(name)}.builder = (context) => ${_onMaterial(_aroundHost(code))};');
    todos.add(
      '$name mostra o widget de fora (`${_call(e)!.$1}`${why == null ? '' : ', $why'}); o que está dentro foi convertido '
      'em componentes.',
    );
    return {
      'type': 'TWidgetHost',
      'name': name,
      'props': <String, Object?>{'AutoSize': true, 'Width': 360, 'Height': 120, 'SemanticLabel': ''},
      'children': [kid],
    };
  }

  /// Se o rodapé couber em controlos, junta o painel aos filhos do formulário e deixa o
  /// corpo seguir pela conversão normal. Caso contrário, o Scaffold mede o rodapé no host.
  Map<String, Object?>? _paginaComRodape(Expression raiz, ArgumentList args, List<Map<String, Object?>> filhosDaPagina) {
    final rodape = _named(args, 'persistentFooterButtons');
    final corpo = _named(args, 'body');
    if (rodape == null || rodape is NullLiteral || corpo == null) return null;
    if (args.arguments.any((a) => a is! NamedArgument ||
        !const {'body', 'persistentFooterButtons', 'persistentFooterAlignment'}.contains(a.name.lexeme))) {
      return null;
    }
    if (!_hostable(raiz) || !integro(raiz, onde: 'rodapé do Scaffold')) return null;
    final alinhamento = _named(args, 'persistentFooterAlignment')?.unParenthesized.toSource();
    final footer = switch (alinhamento) {
      null || 'AlignmentDirectional.centerEnd' => 'ffEnd',
      'AlignmentDirectional.center' || 'Alignment.center' => 'ffCenter',
      _ => null,
    };
    if (footer != null) {
      final itens = _itensRodape(rodape);
      if (itens != null) {
        filhosDaPagina.add({
          'type': 'TFlowPanel',
          'name': unique('Rodape'),
          'props': <String, Object?>{'Footer': footer, 'Padding': 0, 'Gap': 0},
          'children': [for (final construir in itens) construir()],
        });
        return null; // O corpo segue pela conversão normal de Scaffold.
      }
    }
    final pagina = _structuredHost(raiz, corpo, unique('HostPaginaRodape'), 'rodapé persistente');
    final filho = (pagina['children']! as List).single as Map<String, Object?>;
    (filho['props']! as Map)['Align'] = 'alClient';
    return pagina;
  }

  /// Confere a árvore inteira antes de criar componentes, eventos e contagens. Um
  /// elemento de coleção ou um layout desconhecido deixa o rodapé original no host.
  List<Map<String, Object?> Function()>? _itensRodape(Expression? lista) {
    if (lista is! ListLiteral || lista.elements.isEmpty) return null;
    final itens = <Map<String, Object?> Function()>[];
    for (final elemento in lista.elements) {
      if (elemento is! Expression) return null;
      final construir = _itemRodape(elemento);
      if (construir == null) return null;
      itens.add(construir);
    }
    return itens;
  }

  Map<String, Object?> Function()? _itemRodape(Expression item) {
    final chamada = _call(item);
    if (chamada == null) return null;
    final (tipo, ctor, args) = chamada;
    bool soNomes(Set<String> nomes) => args.arguments.every((a) => a is NamedArgument && nomes.contains(a.name.lexeme));
    if (tipo == 'SizedBox' && ctor == 'square' && soNomes(const {'dimension'})) {
      final lado = _number(_named(args, 'dimension'));
      if (lado == null || !lado.isFinite || lado < 0) return null;
      return () {
        converted++;
        return {
          'type': 'TFlowPanel', 'name': unique('Espaco'),
          'props': <String, Object?>{'AutoSize': false, 'Width': lado, 'Height': lado, 'Padding': 0},
        };
      };
    }
    if (ctor != null) return null;
    final overflow = tipo == 'OverflowBar';
    if (overflow || tipo == 'Row' || tipo == 'Column') {
      if (overflow) {
        if (!soNomes(const {'children', 'alignment'}) ||
            _named(args, 'alignment')?.toSource() != 'MainAxisAlignment.spaceEvenly') {
          return null;
        }
      } else if (!soNomes(const {'children', 'mainAxisSize'}) ||
          _named(args, 'mainAxisSize')?.toSource() != 'MainAxisSize.min') {
        return null;
      }
      final itens = _itensRodape(_named(args, 'children'));
      if (itens == null) return null;
      return () {
        converted++;
        return {
          'type': 'TFlowPanel',
          'name': unique(switch (tipo) {'OverflowBar' => 'BarraRodape', 'Row' => 'Linha', _ => 'Coluna'}),
          'props': <String, Object?>{
            'Direction': tipo == 'Column' ? 'fdColumn' : 'fdRow',
            'ContentWidth': true, 'AlignItems': 'faCenter', 'AutoSize': true, 'Padding': 0, 'Gap': 0,
            if (overflow) ...{'OverflowBar': true, 'Justify': 'fjSpaceEvenly', 'RunGap': 0},
          },
          'children': [for (final construir in itens) construir()],
        };
      };
    }
    switch (tipo) {
      case 'Text':
        final estilo = _named(args, 'style');
        if (_positional(args, 0) == null || args.arguments.length != (estilo == null ? 1 : 2)) return null;
        if (estilo != null) {
          final estiloTexto = _call(estilo);
          if (estiloTexto == null || estiloTexto.$1 != 'TextStyle' || estiloTexto.$2 != null ||
              estiloTexto.$3.arguments.length != 1 ||
              _named(estiloTexto.$3, 'fontStyle')?.toSource() != 'FontStyle.italic') {
            return null;
          }
        }
      case 'FilledButton' || 'TextButton':
        final filho = _named(args, 'child');
        final texto = filho == null ? null : _call(filho);
        if (!soNomes(const {'onPressed', 'child'}) || texto == null || texto.$1 != 'Text' ||
            texto.$2 != null || texto.$3.arguments.length != 1 || _positional(texto.$3, 0) == null) {
          return null;
        }
      case 'SegmentedButton':
        final segmentos = _named(args, 'segments');
        if (!soNomes(const {'segments', 'selected', 'onSelectionChanged'}) || _named(args, 'selected') == null ||
            segmentos is! ListLiteral || segmentos.elements.any((el) => el is! Expression) ||
            _segmentCells(segmentos) == null) {
          return null;
        }
      default:
        return null;
    }
    return () {
      final m = conv(item);
      final p = m['props']! as Map<String, Object?>;
      if (tipo == 'Text') {
        p['AutoSize'] = true;
        p['ParentFont'] = true;
      }
      return m;
    };
  }

  /// Variáveis do build com um widget escolhido por ifs (`Widget body; if (a) body = X;
  /// else body = Y;`): nome → ramos (condição ou null = "senão", widget).
  final branchVars = <String, List<(Expression?, Expression)>>{};

  /// As que os ifs embrulham em si mesmas (`Widget bar = X; if (a) bar = Moldura(child: bar);`):
  /// nome → o valor inicial, que é o que `bar` quer dizer dentro de cada ramo.
  final selfWrapped = <String, Expression>{};

  /// O que o ecrã põe à volta de si mesmo num return antecipado (ver _selfWrapper), com
  /// [_hostChild] no sítio do `Builder(builder: build)`: cada host leva-o à volta.
  String? _hostWrap;
  static const _hostChild = '__hostChild__';

  /// O que fica à volta do código de cada host: o que o ecrã fornece pelo Provider e o que punha
  /// à volta de si mesmo (ver _selfWrapper).
  String _aroundHost(String code) {
    for (final p in selfProvided.entries) {
      code = '${p.value.$1}<${p.key}>.value(value: ${p.value.$2}, child: $code)';
    }
    final wrap = _hostWrap;
    return wrap == null ? code : _promoteHere(wrap, locals: true).replaceFirst(_hostChild, code);
  }

  /// Se a moldura de [cls] pode receber os valores de outra (novosDe, m4-importador-1-2-7): não numa
  /// classe genérica (`ChipsInput<T>`), cujos campos têm um T que a moldura não declara (lote 67).
  static bool _novosValem(ClassDeclaration cls) => cls.namePart.typeParameters == null;

  /// Se [m] é uma coluna (um TFlowPanel em coluna, ou um painel de dentro dela com [inner]) com os 360 de
  /// omissão do Width, sem Align nem Flex e sem largura fixa: passa a ter a largura do conteúdo
  /// (ContentWidth), e diz se passou. Numa linha do Flutter, uma Column sem Expanded fica com a largura
  /// dela (m4-importador-1-3-18).
  bool _contentWidthColumn(Map<String, Object?> m, {bool inner = false}) {
    final p = m['props'] as Map<String, Object?>?;
    if (m['type'] != 'TFlowPanel' || p == null || _fixedWidth.contains(m)) return false;
    if (p['Width'] != 360 || p['Align'] != null || p['Flex'] != null || p['ContentWidth'] == true) return false;
    // (uma coluna que estica os filhos, crossAxisAlignment: stretch, fica como estava: ver o teste
    // «uma coluna de textos com crossAxisAlignment: stretch numa linha fica como estava»)
    if (!inner && (p['Direction'] != 'fdColumn' || p['AlignItems'] == 'faStretch')) return false;
    if (inner && p['Direction'] == 'fdRow') return false;
    p['ContentWidth'] = true;
    return true;
  }

  /// Se [m] é um texto que parte linhas sem largura dada (um TLabel sem AutoSize, Align nem
  /// MaxLines), ou um painel em coluna só com um desses, passa a ter a largura do conteúdo (até à
  /// do sítio): o TLabel com AutoSize, o painel com ContentWidth e encostado ao início.
  bool _contentWidthText(Map<String, Object?> m) {
    final p = m['props'] as Map<String, Object?>?;
    if (p == null || p['Align'] != null || p['ContentWidth'] == true) return false;
    if (m['type'] == 'TLabel') {
      if (p['WordWrap'] != true || p.containsKey('AutoSize') || p.containsKey('MaxLines')) return false;
      p['AutoSize'] = true;
      return true;
    }
    final kids = m['children'];
    if (m['type'] != 'TFlowPanel' || p['Direction'] == 'fdRow' || kids is! List || kids.length != 1) return false;
    if (!_contentWidthText(kids.single as Map<String, Object?>)) return false;
    p
      ..['ContentWidth'] = true
      ..['AlignItems'] = 'faStart';
    return true;
  }

  /// O lado do FloatingActionButton do Material 3 (o .extended tem 56 de altura). O .small tem
  /// 40, com a área de toque de 48 à volta no telemóvel, que é a que conta para o canto.
  static int _fabSide(String? ctor) => switch (ctor) {
    'small' => 48,
    'large' => 96,
    _ => 56,
  };

  /// `if (DefaultTabController.maybeOf(context) == null) return DefaultTabController(length: …,
  /// child: Builder(builder: build));`: o ecrã embrulha-se no que lhe falta à volta e chama o
  /// próprio build lá dentro. Esse ramo não é outra página: devolve o código do embrulho, com
  /// [_hostChild] no sítio do Builder (pela cadeia dos `child:`), ou null se [x] não é isso.
  String? _selfWrapper(Expression x) {
    for (var cur = x; ;) {
      final c = _call(cur);
      final child = c == null ? null : _named(c.$3, 'child');
      if (child == null) return null;
      final cc = _call(child);
      if (cc != null && cc.$1 == 'Builder' && cc.$2 == null) {
        final b = _named(cc.$3, 'builder');
        if (b is! SimpleIdentifier || b.name != 'build') return null;
        return text(x).replaceRange(child.offset - x.offset, child.end - x.offset, _hostChild);
      }
      cur = child;
    }
  }

  /// As variáveis do build cujos ramos estão a ser convertidos (ver selfWrapped).
  final _expanding = <String>{};

  /// Tipos que a app já fornece pelo Provider (ver providedServices).
  Set<String> provided = const {};

  /// Serviços pedidos indiretamente por classes/extensões do pacote de origem (ver serviceIndex).
  Map<String, Set<String>> indirect = const {};

  /// Extensões do context simples reescritas (ver extensionIndex): context.contentLang → (…).
  Map<String, String> extensions = const {};

  /// Onde está cada tipo do pacote de origem (ver typeImports) e os que as reescritas trouxeram.
  Map<String, String> typeImports = const {};

  /// `Classe.membro` → tipo (e `Classe.metodo()` → o que devolve), do pacote de origem e do
  /// próprio ficheiro; as extensões ficam com o tipo estendido (`BuildContext.l10n`).
  Map<String, String> memberTypes = const {};

  /// Os widgets da app que centram o conteúdo com uma largura máxima (ver [maxWidthIndex]).
  Map<String, double> maxWidths = const {};
  Map<String, String> chartCurrencies = const {};

  /// Os widgets da app que põem o conteúdo num cartão, e a margem de dentro (ver [cardIndex]).
  Map<String, double> cardWidgets = const {};
  final extTypes = <String>{};

  /// Métodos do ecrã que devolvem um Widget (`Widget _body(context, d, reload)`): viram cartões.
  Map<String, MethodDeclaration> methods = const {};

  /// Um método que devolve um Widget → função de cartão com os mesmos parâmetros
  /// (`Widget _body(BuildContext context, Data d)` → `TControl _bodyCard(BuildContext context, Data d)`).
  String? _cardForMethod(MethodDeclaration md, {bool row = false}) =>
      _cardForFn('method:${md.name.lexeme}', md.name.lexeme, md.parameters, md.body, row: row);

  /// Funções locais do build que devolvem um Widget (`Widget badge(IconData i, String t) =>
  /// Row(…)`): também viram cartões. Num cartão a função fica LOCAL a ele (vê as variáveis
  /// do build do cartão, como o theme); no formulário, é um método como os outros.
  final localFns = <String, FunctionDeclaration>{};

  /// Variáveis do build que guardam um widget (`final content = Padding(…)`): onde são usadas
  /// na árvore, converte-se o valor (a declaração fica, como estava).
  final localWidgets = <String, Expression>{};

  /// Variáveis do build que guardam um estilo de texto (`const titleStyle = TextStyle(…)`, ou
  /// `final t = Theme.of(context).textTheme.titleLarge`): um `Text(x, style: titleStyle)` lê o
  /// valor. Sem isto o texto ficava com a letra de omissão (o título do date_planner, 14 em vez
  /// de 22 em negrito, e a linha de baixo 6 acima).
  final localStyles = <String, Expression>{};

  /// O `RadioGroup(groupValue: v, onChanged: f)` à volta do que se está a converter: os
  /// RadioListTile lá dentro vão buscar o grupo e o onChanged a ele.
  (Expression?, Expression?)? radioGroup;

  /// As variáveis de [localWidgets] que foram de facto convertidas no sítio onde se usam: a
  /// declaração delas sai do código (o valor já são componentes).
  final inlinedWidgets = <String>{};

  static Map<String, Expression> _styleVars(Iterable<Statement> stmts) => {
    for (final s in stmts.whereType<VariableDeclarationStatement>())
      for (final v in s.variables.variables)
        // (só `final` e `const`: um `var` que se reatribui teria outro estilo mais à frente)
        if (v.initializer case final init?
            when (v.isFinal || v.isConst) &&
                (_call(init)?.$1 == 'TextStyle' ||
                    // (o estilo, `…textTheme.titleLarge`, ou o próprio textTheme, `final t =
                    // Theme.of(context).textTheme;`: ver [_themeStyleName])
                    RegExp(r'textTheme(\s*\.\s*\w+)?$').hasMatch(init.toSource())))
          v.name.lexeme: init,
  };

  static Map<String, Expression> _widgetVars(Iterable<Statement> stmts) => {
    for (final s in stmts.whereType<VariableDeclarationStatement>())
      for (final v in s.variables.variables)
        if (v.initializer case final init? when _isWidgetCreation(init)) v.name.lexeme: init,
  };

  static bool _isWidgetCreation(Expression e) {
    // (com o pub get, o tipo diz: primeiro o declarado do parâmetro onde o argumento entra, depois
    // o da própria expressão; m4-importador-1-1-21, ponto 5.3 do parecer)
    if (_resolvedSlots['${e.offset}:${e.end}'] case final s?) return s != 'nenhum';
    if (_resolvedWidgetness['${e.offset}:${e.end}'] case final w?) return w;
    final c = _call(e);
    if (c == null || const {'of', 'maybeOf'}.contains(c.$2)) return false;
    const notWidgets = {
      'TextStyle',
      'EdgeInsets',
      'EdgeInsetsDirectional',
      'BorderRadius',
      'Radius',
      'Color',
      'Duration',
      'BoxDecoration',
      'Size',
      'Offset',
      'DateTime',
      'Uri',
      'RegExp',
      'TextEditingController',
      'GlobalKey',
      'ValueKey',
      'Key',
      'FocusNode',
      'ScrollController',
      'BoxConstraints',
      'Border',
      'BorderSide',
    };
    return RegExp(r'^[A-Z]').hasMatch(c.$1) && !notWidgets.contains(c.$1);
  }

  String? _cardForLocalFn(FunctionDeclaration fd, {bool row = false}) {
    final fname = _cardForFn(
      // (as funções locais só valem dentro do cartão onde estão: a chave é deste conversor)
      'local:${identityHashCode(this)}:${fd.name.lexeme}',
      fd.name.lexeme,
      fd.functionExpression.parameters,
      fd.functionExpression.body,
      local: inCard,
      row: row,
      // (a função local vê as variáveis do build: `final t = Theme.of(context).textTheme;`
      // e depois `Widget k(…) => Text(r, style: t.labelMedium)`, o _BaseCartao de uma app real)
      styles: localStyles,
    );
    return fname;
  }

  /// As funções locais que devolvem Widget de uma lista de instruções do build.
  static Map<String, FunctionDeclaration> _widgetFns(Iterable<Statement> stmts) => {
    for (final s in stmts.whereType<FunctionDeclarationStatement>())
      if (RegExp(r'^Widget\??$').hasMatch(s.functionDeclaration.returnType?.toSource() ?? ''))
        s.functionDeclaration.name.lexeme: s.functionDeclaration,
  };

  /// Um `return` que sai do build antes do fim (direto, ou num if/bloco); os de funções e
  /// closures lá dentro (o builder de um FutureBuilder) não contam.
  static bool _returnsEarly(Statement s) => switch (s) {
    ReturnStatement() => true,
    IfStatement() => _returnsEarly(s.thenStatement) || (s.elseStatement != null && _returnsEarly(s.elseStatement!)),
    Block() => s.statements.any(_returnsEarly),
    _ => false,
  };

  String? _cardForFn(
    String key,
    String baseName,
    FormalParameterList? params,
    FunctionBody body, {
    bool local = false,
    bool row = false,
    Map<String, Expression> styles = const {},
  }) {
    // (numa linha ou num Wrap, a variante para uma linha: ver [_cardForClass])
    final cacheKey = row ? '$key#row' : key;
    if (cards.containsKey(cacheKey)) return cards[cacheKey];
    if (_inlining.contains(key) || params == null) return null;
    Expression? root;
    var prelude = <Statement>[];
    if (body is ExpressionFunctionBody) {
      root = body.expression;
    } else if (body is BlockFunctionBody) {
      final st = body.block.statements;
      if (st.isEmpty || st.last is! ReturnStatement || st.take(st.length - 1).any(_returnsEarly)) {
        return null;
      }
      root = (st.last as ReturnStatement).expression;
      prelude = st.take(st.length - 1).toList();
    }
    if (root == null) return null;
    final p = text(params);
    final base = baseName.replaceFirst(RegExp(r'^_+'), '');
    final suffix = row ? 'CardRow' : 'Card';
    final fname = local ? '$base$suffix' : '_$base$suffix';
    cards[cacheKey] = fname;
    _inlining.add(key);
    final ok = _cardFunction(
      fname,
      p.substring(1, p.length - 1),
      root,
      prelude: prelude,
      row: row,
      styles: styles,
    );
    _inlining.remove(key);
    if (ok == null) {
      cards.remove(cacheKey);
    } else if (local) {
      _keepItemLocal();
    }
    return ok;
  }

  /// Membros próprios do BuildContext (e do provider): não são extensões da app.
  static const _contextMembers = {
    'read',
    'watch',
    'select',
    'mounted',
    'widget',
    'size',
    'owner',
    'debugDoingBuild',
    'findRenderObject',
    'findAncestorWidgetOfExactType',
    'findAncestorStateOfType',
    'findRootAncestorStateOfType',
    'findAncestorRenderObjectOfType',
    'dependOnInheritedWidgetOfExactType',
    'getInheritedWidgetOfExactType',
    'visitAncestorElements',
    'visitChildElements',
    'dispatchNotification',
    'describeElement',
    'push',
    'go',
    'pop',
    'pushReplacement',
    'replace',
    'canPop',
    'goNamed',
    'pushNamed',
  };

  /// Profundidade de ramos de estado (para saber se um loader está dentro de um ramo).
  int _branchDepth = 0;

  /// Os Listenable que o formulário ouve no lugar de um ListenableBuilder: o campo de cada um
  /// (`_listenable`, `_listenable2`…). Cada um tem um contador de avisos (`_listenableVersion`)
  /// e um método (`_listenableChanged`) que o formulário liga no _updateTexts (com o _listenTo)
  /// e desliga no OnClose.
  final listened = <String>[];

  /// Os contadores de avisos dos Listenable à volta do que se está a converter (o builder de um
  /// ListenableBuilder): entram na chave dos cartões e das listas feitos lá dentro, que assim se
  /// refazem quando o Listenable avisa, como o builder fazia, e só nessa altura.
  final _listenVersions = <String>[];

  /// As variáveis dos builders convertidos que passaram a campos do formulário.
  final _builderLocals = <String>{};

  /// [key] (a chave de um _put) com os contadores de [_listenVersions].
  String _versioned(String? key) {
    if (key == null) return 'null';
    if (_listenVersions.isEmpty || !key.endsWith(']')) return key;
    final v = _listenVersions.join(', ');
    return key == 'const []' ? '[$v]' : '${key.substring(0, key.length - 1)}, $v]';
  }

  /// `ListenableBuilder(listenable: L, builder: (context, child) { … }, child: C)` convertido no
  /// sítio: o formulário ouve o L (a partir do primeiro _updateTexts; larga-o no OnClose) e
  /// refaz os textos quando ele avisa; o que o builder devolvia vira componentes, com um ramo por `return` antecipado.
  /// As variáveis do builder passam a campos, calculados antes dos ramos. O `child` (construído
  /// uma vez no original) entra no ramo que o devolve.
  ///
  /// Devolve o componente, ou o motivo por que o original fica inteiro num TWidgetHost (onde a
  /// conversão não manteria o comportamento do original).
  /// [animated]: é um `AnimatedBuilder(animation: L, …)`, o nome antigo do mesmo widget. Tanto
  /// serve para ouvir um ValueNotifier como uma animação: só se converte quando se sabe o tipo
  /// do que ele ouve e não é uma animação.
  /// As trocas do valor de um ValueListenableBuilder (o nome → `X.value`) que o [_listenableBuilder]
  /// prepara; quem o chama regista-as no _subs só quando a conversão vingou.
  Map<RegExp, String> _valueSubs = {};

  (Map<String, Object?>?, String?) _listenableBuilder(
    ArgumentList a,
    bool row, {
    bool animated = false,
    bool value = false,
  }) {
    final what = animated ? 'AnimatedBuilder' : (value ? 'ValueListenableBuilder' : 'ListenableBuilder');
    final listenable = _named(a, animated ? 'animation' : (value ? 'valueListenable' : 'listenable'));
    final builder = _named(a, 'builder'), child = _named(a, 'child');
    if (listenable == null || builder is! FunctionExpression) return (null, null);
    final ps = builder.parameters?.parameters ?? const <FormalParameter>[];
    if (ps.length != (value ? 3 : 2)) return (null, null);
    // Um cartão é uma função (não tem OnClose onde largar o Listenable) e uma moldura não tem os
    // eventos do formulário: ficava a ouvir depois de fechada.
    if (inCard || isFrame) return (null, 'num cartão ou numa moldura não há OnClose onde largar o Listenable');
    // Um ficheiro `part of` não tem imports seus: a unidade não vê o Flutter nem as extensões da
    // biblioteca, e o código convertido nomeia-os (Listenable, VoidCallback; o wonderous no completo
    // de 6b33da4d, +8 erros num ecrã que já não compilava). Fica no host, como antes do VLB (os
    // ListenableBuilder e AnimatedBuilder ficam como estavam na base).
    if (value && _partOf) return (null, 'o ficheiro é um `part of`: a unidade não tem os imports da biblioteca');
    final body = builder.body;
    int uses(String? n, AstNode where) {
      if (n == null || n == '_') return 0;
      final f = _NameUses(n);
      where.accept(f);
      return f.count;
    }

    final ctx = ps[0].name?.lexeme;
    if (ctx != 'context' && uses(ctx, body) > 0) return (null, 'o builder dá outro nome ao context');
    // (o listenable vai para o _updateTexts pela barreira do texto-fonte; recusado, fica no host)
    final lt = fonte(listenable, _Grau.escopo, onde: '$what.listenable', avisa: false);
    if (lt == null) return (null, 'o ${animated ? 'animation' : 'listenable'} não passou a barreira do texto-fonte');
    // Uma animação avisa a cada quadro: refazer os textos do formulário 60 vezes por segundo
    // não é o que o original fazia (só redesenhava o builder).
    // (o mesmo para o que desliza: um ScrollController avisa a cada quadro do deslize)
    // Com Listenable.merge([a, b]) conta cada um dos da lista.
    final lx = listenable.unParenthesized;
    final merged = lx is MethodInvocation && lx.methodName.name == 'merge' && text(lx.target ?? lx) == 'Listenable'
        ? lx.argumentList.arguments.firstOrNull
        : null;
    final heard = merged is ListLiteral ? merged.elements.whereType<Expression>().toList() : [listenable];
    final heardTypes = [for (final h in heard) _inferType(h) ?? ''];
    final perFrame = RegExp(
      r'^(Animation|AnimationController|CurvedAnimation|ScrollController|PageController|TabController)\b',
    );
    if (heardTypes.any(perFrame.hasMatch)) {
      return (null, 'o ${animated ? 'animation' : 'listenable'} é uma animação, que avisa a cada quadro');
    }
    if (animated &&
        (merged is ListLiteral && heard.length != merged.elements.length ||
            heardTypes.any((t) => t.isEmpty || t == 'dynamic'))) {
      return (null, 'não se sabe se o animation é uma animação (que avisa a cada quadro) ou um notifier');
    }
    final locals = <VariableDeclarationStatement>[];
    final List<(Expression?, Expression)>? branches = body is ExpressionFunctionBody
        ? [(null, body.expression)]
        : body is BlockFunctionBody
        ? earlyReturns(body.block, locals: locals)
        : null;
    if (branches == null) return (null, 'o builder faz mais do que escolher o que devolve');
    // O `child`: só quando é devolvido inteiro (`return child!;`). Dentro de outro widget
    // (`Opacity(child: child)`) não há expressão para pôr no lugar dele.
    final childName = ps[value ? 2 : 1].name?.lexeme;
    // O valor do ValueListenableBuilder (fase 3): passa a `X.value` no código todo do formulário, só
    // quando o notifier é um nome do formulário e o nome do valor não aparece mais nenhures no
    // ficheiro (a troca é global).
    _valueSubs = {};
    if (value) {
      // (um tipo que não se sabe pode ser uma animação, que avisa a cada quadro: no host)
      // (sem os tipos, o valor inicial do campo diz se é um notifier: `final x = ValueNotifier(…)`)
      final init = stateFieldInits[lt];
      final known = init != null && RegExp(r'^(ValueNotifier|TextEditingController)\b').hasMatch(text(init));
      if (!known && heardTypes.any((t) => t.isEmpty || t == 'dynamic' || t.startsWith('Animation'))) {
        return (null, 'não se sabe se o valueListenable é uma animação (que avisa a cada quadro) ou um notifier');
      }
      final v = ps[1].name?.lexeme;
      if (v != null && v != '_' && uses(v, body) > 0) {
        final root = lt.split('.').first;
        if (!RegExp(r'^[A-Za-z_]\w*(\.[A-Za-z_]\w*)*$').hasMatch(lt) || !stateFields.contains(root)) {
          return (null, 'o valueListenable não é um campo do formulário');
        }
        // (nomes que o código gerado também usa, como o `(value)` dos eventos: a troca é global)
        if (const {'value', 'sender', 'item', 'index', 'context', 'e', 'i'}.contains(v)) {
          return (null, 'o nome do valor (`$v`) é um dos que o código gerado também usa');
        }
        final all = RegExp('(?<![\\w.])${RegExp.escape(v)}(?![\\w])').allMatches(src).length;
        if (all != 1 + uses(v, body)) return (null, 'o nome do valor (`$v`) aparece também fora do builder');
        // (`v == null` e `v!` não promovem num `X.value`: não compilava com um T anulável)
        if (RegExp('(?<![\\w.])${RegExp.escape(v)}\\s*([!=]=\\s*null|!(?!=)|\\?\\.)').hasMatch(text(body))) {
          return (null, 'o valor é comparado com null (num `X.value` não promove)');
        }
        // (registam-se já, porque a conversão do builder passa o código por elas; quem chama tira-as
        // se ele acabar no host: ver o caso do ValueListenableBuilder)
        _valueSubs = {
          RegExp('\\\$${RegExp.escape(v)}(?![\\w])'): '\${$lt.value}',
          RegExp('(?<![\\w.\$])${RegExp.escape(v)}(?![\\w])'): '$lt.value',
        };
        _subs.addAll(_valueSubs);
      }
    }
    bool isChild(Expression x) {
      var e = x.unParenthesized;
      if (e is PostfixExpression && e.operator.lexeme == '!') e = e.operand.unParenthesized;
      return e is SimpleIdentifier && e.name == childName;
    }

    var list = branches;
    if (uses(childName, body) > 0) {
      final whole = branches.where((b) => isChild(b.$2)).length;
      if (child == null || whole != uses(childName, body)) {
        return (null, 'o builder usa o `$childName` dentro de outro widget');
      }
      list = [for (final (c, x) in branches) (c, isChild(x) ? child : x)];
    }
    // As variáveis do builder → campos do formulário (como as do build(); flutter_import_estado.dart).
    final before = src;
    if (!_renameBuilderLocals(builder, locals)) {
      src = before;
      return (null, 'uma variável do builder não pode ter um nome só dela');
    }
    final bf = builderFields(locals, what);
    if (bf.why != null) {
      src = before;
      return (null, bf.why);
    }
    final fields = bf.fields, assigns = bf.assigns;
    declaredTypes.addAll(bf.types);
    _builderLocals.addAll(bf.names);
    final field = '_listenable${listened.isEmpty ? '' : listened.length + 1}';
    listened.add(field);
    extraMembers
      ..addAll(fields)
      ..add('Listenable? $field; // era o que um $what ouvia: o formulário ouve-o')
      ..add('int ${field}Version = 0; // conta os avisos do $field (chave do que o builder refazia)')
      ..add(
        '/// O $field avisou: o que o builder do $what mostrava refaz-se.\n'
        '  void ${field}Changed() {\n'
        '    ${field}Version++;\n'
        '    if (mounted) _updateTexts();\n'
        '  }',
      );
    todos.add(
      'O `$what` de `$lt` foi convertido: o formulário ouve-o (`$field`, ligado no _updateTexts e '
      'largado no OnClose) e refaz os textos quando ele avisa.',
    );
    // Liga-se no _updateTexts, como o ListenableBuilder fazia em cada build: o listenable pode
    // ser uma variável do build() (`final settings = Scope.of(context).settings;`), que no
    // OnCreate ainda não existe, e pode passar a ser outro objeto. Dentro de um ramo de estado,
    // só com ele à vista. Depois, as variáveis do builder, antes dos ramos dele.
    updates
      ..add('$field = _listenTo($field, $lt, ${field}Changed);')
      ..addAll(assigns);
    _listenVersions.add('${field}Version');
    try {
      return (list.length == 1 ? conv(list.single.$2, row: row) : _branches(list, row: row), null);
    } finally {
      _listenVersions.removeLast();
    }
  }

  /// Campos e parâmetros do widget declarados com "?" (por ex. `VoidCallback? onTap`).
  final nullableNames = <String>{};

  /// Os tipos que o original declara (nome → tipo): campos, parâmetros do widget, variáveis
  /// do build (declaradas ou deduzidas) e, com "()" no fim, o que os métodos devolvem. Para
  /// não pôr `dynamic` onde o original dizia o tipo.
  final declaredTypes = <String, String>{};

  /// O tipo dos elementos de [iter] (`List<Study> studies` → Study, `c.sections` →
  /// LeaderSection), ou dynamic.
  String _elementType(Expression? iter) {
    final t = _inferType(iter);
    final m = t == null ? null : RegExp(r'^(?:List|Iterable|Set)<(.+)>$').firstMatch(t);
    return m?[1] ?? 'dynamic';
  }

  static final _genericContainer = RegExp(r'^(Row|Column|Card|Box|Grupo|Center|Scroll|Tap|TileText|Secao)\d+$');

  /// Dá aos contentores genéricos o nome do 1.º componente com nome que têm dentro (Row1 com
  /// o LabelAviso → RowAviso). Os de página (filhos diretos do formulário) chamam-se pelo papel
  /// (ScrollPagina) e os que têm uma lista pela lista (ScrollSections): o 1.º filho de uma página
  /// muda com facilidade e renomeava-a. Muda [m] (e os nomes dos eventos); devolve antigo → novo.
  Map<String, String> _nameContainers(Map<String, Object?> m) {
    final out = <String, String>{};
    bool contentful(String n) => !RegExp(r'^[A-Z][a-z]*\d*$').hasMatch(n) && !_genericContainer.hasMatch(n);
    String? firstContent(Map<String, Object?> n) {
      for (final k in (n['children'] as List? ?? const []).cast<Map<String, Object?>>()) {
        final name = k['name']! as String;
        if (contentful(name)) return name;
        final deeper = firstContent(k);
        if (deeper != null) return deeper;
      }
      return null;
    }

    void walk(Map<String, Object?> n, {bool page = false}) {
      final name = n['name']! as String;
      final g = _genericContainer.firstMatch(name);
      if (g != null) {
        final kids = (n['children'] as List? ?? const []).cast<Map<String, Object?>>();
        final lista = kids.map((k) => k['name']! as String).where((k) => k.startsWith('Lista')).firstOrNull;
        final inner = page ? 'XPagina' : (lista ?? firstContent(n));
        // LabelAviso → Aviso; ListaStudies → Studies; o número do fim também sai.
        final suffix = inner?.replaceFirst(RegExp(r'^[A-Z][a-z]*'), '').replaceFirst(RegExp(r'\d+$'), '');
        if (suffix != null && suffix.isNotEmpty) {
          final fresh = unique('${g[1]}$suffix', bare: true);
          names.remove(name.toLowerCase());
          n['name'] = fresh;
          out[name] = fresh;
          final ev = (n['events'] as Map?)?.cast<String, String>();
          if (ev != null) {
            n['events'] = {
              for (final e in ev.entries) e.key: e.value.replaceFirst(lowerFirst(name), lowerFirst(fresh)),
            };
          }
        }
      }
      for (final k in (n['children'] as List? ?? const []).cast<Map<String, Object?>>()) {
        walk(k, page: identical(n, m) && (k['props'] as Map?)?['Align'] == 'alClient');
      }
    }

    walk(m);
    return out;
  }

  /// Nome → tipo dos parâmetros de uma função (`{required Study study, int n}`), sem os dynamic.
  static Map<String, String> _paramTypes(String params) {
    final out = <String, String>{};
    var depth = 0, start = 0;
    final parts = <String>[];
    final s = params.replaceAll(RegExp(r'[{}\[\]]'), ' ');
    for (var i = 0; i < s.length; i++) {
      final c = s[i];
      if (c == '<' || c == '(') depth++;
      if (c == '>' || c == ')') depth--;
      if (c == ',' && depth == 0) {
        parts.add(s.substring(start, i));
        start = i + 1;
      }
    }
    parts.add(s.substring(start));
    for (final part in parts) {
      final m = RegExp(r'^\s*(?:required\s+)?(?:final\s+)?(.+?)\s+(\w+)\s*(?:=.*)?$').firstMatch(part);
      if (m != null && m[1] != 'dynamic' && !m[1]!.startsWith('this.')) out[m[2]!] = m[1]!.trim();
    }
    return out;
  }

  /// O tipo do membro [m] (`sections`, ou `load()` para um método) num valor do tipo [t].
  String? _member(String? t, String m) {
    if (t == null || t == 'dynamic') return null;
    final nullable = t.endsWith('?');
    final full = t.replaceFirst(RegExp(r'\?$'), '');
    final base = full.replaceFirst(RegExp(r'<.*$'), '');
    String? r = memberTypes['$base.$m'];
    // Os membros mais comuns das coleções.
    final elem = RegExp(r'^(?:List|Iterable|Set)<(.+)>$').firstMatch(full)?[1];
    if (r == null && elem != null) {
      r = switch (m) {
        'first' || 'last' || 'single' => elem,
        'length' => 'int',
        'isEmpty' || 'isNotEmpty' => 'bool',
        'toList()' || 'where()' || 'take()' || 'skip()' => 'List<$elem>',
        _ => null,
      };
    }
    if (r == null) return null;
    return nullable && !r.endsWith('?') ? '$r?' : r;
  }

  /// O T de um `Future<T>` dado por [f] (um campo `Future<T> _future`, um método `Future<T> _load()`).
  String? _futureType(Expression? f) {
    // (o tipo que o Dart dá ao future, quando o há: um `servico.guardar()` de outro ficheiro é um
    // Future<void> que o texto não diz, e o `_fbData = await …` não compilava; MEDIUM 4 de bbd550b2)
    if (f != null && !resolved.isEmpty) {
      final x = f.unParenthesized;
      final rt = resolved.at(f.offset, f.end) ?? resolved.at(x.offset, x.end);
      final m = rt == null ? null : RegExp(r'^Future<(.+)>\??$').firstMatch(rt);
      if (rt != null && m != null) {
        resolvedImports.addAll(resolved.imports[rt] ?? const {});
        return m[1];
      }
    }
    String? t;
    if (f is SimpleIdentifier) {
      t = declaredTypes[f.name] ?? declaredTypes['${f.name}()'];
    } else if (f is MethodInvocation && f.target == null) {
      t = declaredTypes['${f.methodName.name}()'];
    } else if (f is PrefixedIdentifier && f.prefix.name == 'widget') {
      t = declaredTypes[f.identifier.name];
    }
    return t == null ? null : RegExp(r'^Future<(.+)>\??$').firstMatch(t)?[1];
  }

  /// O tipo de [e], quando se vê sem análise (literais, construtores, `watch<T>()`, widget.x,
  /// comparações…). null = não se sabe.
  /// O tipo de [e] se veio do analisador do Dart e é anulável (`Notice?`); null se não houver
  /// tipos resolvidos ou se o tipo não é anulável. Com tipos reais, um anulável fica `T?`
  /// (com `!` onde o original o promovia); deduzido, ficava dynamic.
  String? _resolvedNullable(Expression? e) {
    if (e == null || resolved.isEmpty) return null;
    final x = e.unParenthesized;
    final rt = resolved.at(e.offset, e.end) ?? resolved.at(x.offset, x.end);
    if (rt == null || !rt.endsWith('?') || rt == 'dynamic' || rt.startsWith('Null')) return null;
    resolvedImports.addAll(resolved.imports[rt] ?? const {});
    return rt;
  }

  String? _inferType(Expression? e) {
    final x = e?.unParenthesized;
    // O tipo que o Dart dá (com o pub get do projeto de origem), quando o há.
    if (e != null && !resolved.isEmpty) {
      final rt = resolved.at(e.offset, e.end) ?? (x == null ? null : resolved.at(x.offset, x.end));
      if (rt != null) {
        resolvedImports.addAll(resolved.imports[rt] ?? const {});
        return rt;
      }
    }
    const ofTypes = {
      'Theme': 'ThemeData',
      'MediaQuery': 'MediaQueryData',
      'Navigator': 'NavigatorState',
      'ScaffoldMessenger': 'ScaffoldMessengerState',
    };
    switch (x) {
      case null:
        return null;
      case StringLiteral():
        return 'String';
      case IntegerLiteral():
        return 'int';
      case DoubleLiteral():
        return 'double';
      case BooleanLiteral() || IsExpression():
        return 'bool';
      case PrefixExpression(operator: final op) when op.lexeme == '!':
        return 'bool';
      case BinaryExpression(operator: final op):
        final o = op.lexeme;
        if (const {'==', '!=', '<', '>', '<=', '>=', '&&', '||'}.contains(o)) return 'bool';
        if (o == '??') return _inferType(x.rightOperand);
        if (o == '+') {
          final l = _inferType(x.leftOperand), r = _inferType(x.rightOperand);
          return l == r ? l : (l == 'String' || r == 'String' ? 'String' : null);
        }
        return null;
      case InstanceCreationExpression():
        return text(x.constructorName.type);
      case MethodInvocation():
        final n = x.methodName.name;
        final targs = x.typeArguments?.arguments;
        if ((n == 'watch' || n == 'read') && targs != null && targs.length == 1) return text(targs.single);
        if (n == 'toString') return 'String';
        final tg = x.target;
        if (n == 'of' && tg is SimpleIdentifier && ofTypes.containsKey(tg.name)) return ofTypes[tg.name];
        if (tg == null && RegExp(r'^[A-Z]').hasMatch(n)) {
          return '$n${x.typeArguments == null ? '' : text(x.typeArguments!)}';
        }
        if (tg == null) return declaredTypes['$n()'];
        // Estático (AppL10n.of(context)) ou de um valor de tipo conhecido (c.load()).
        if (tg is SimpleIdentifier && RegExp(r'^[A-Z]').hasMatch(tg.name) && !declaredTypes.containsKey(tg.name)) {
          return memberTypes['${tg.name}.$n()'];
        }
        final r = _member(_inferType(tg), '$n()');
        return r != null && x.operator?.lexeme == '?.' && !r.endsWith('?') ? '$r?' : r;
      case PrefixedIdentifier():
        final n = x.identifier.name;
        if (x.prefix.name == 'widget') return declaredTypes[n];
        final viaMember = _member(_inferType(x.prefix), n);
        if (viaMember != null) return viaMember;
        if (n == 'length') return 'int';
        if (n == 'isEmpty' || n == 'isNotEmpty') return 'bool';
        return null;
      case PropertyAccess():
        final n = x.propertyName.name;
        final r = _member(_inferType(x.target), n);
        if (r != null) return x.operator.lexeme == '?.' && !r.endsWith('?') ? '$r?' : r;
        if (n == 'length') return 'int';
        if (n == 'isEmpty' || n == 'isNotEmpty') return 'bool';
        return null;
      case SimpleIdentifier():
        if (x.name == 'context') return 'BuildContext';
        return declaredTypes[x.name];
      case ConditionalExpression():
        final a = x.thenExpression, b = x.elseExpression;
        if (a is NullLiteral) {
          final t = _inferType(b);
          return t == null || t == 'dynamic' || t.endsWith('?') ? t : '$t?';
        }
        if (b is NullLiteral) {
          final t = _inferType(a);
          return t == null || t == 'dynamic' || t.endsWith('?') ? t : '$t?';
        }
        final ta = _inferType(a);
        return ta != null && ta == _inferType(b) ? ta : null;
      case ListLiteral(typeArguments: final ta?) when ta.arguments.length == 1:
        return 'List<${text(ta.arguments.single)}>';
      default:
        return null;
    }
  }

  /// Substituições no código copiado (por ex. `snap.data` → `_fbData` de um FutureBuilder).
  final _subs = <RegExp, String>{};

  /// Substituições com o que foi apanhado (`err is T ? err` → `err is T ? (err as T)`).
  final _casts = <RegExp, String Function(Match)>{};

  /// Métodos _fbLoad() gerados a partir de FutureBuilder e as chamadas no formCreate.
  final loaders = <String>[];
  final loaderCalls = <String>[];

  /// Ramos de estado → um painel com um componente por ramo, cada um com Visible em
  /// código (no _updateTexts): o 1.º ramo cuja condição é verdadeira fica à vista. O que
  /// cada ramo calcula (textos, imagens…) só corre quando ele está à vista (por ex.
  /// `snap.data!` só no ramo dos dados). [build] converte o ramo.
  ///
  /// O ramo à vista calcula-se uma vez, numa variável com nome (`final estadoDados = loading
  /// ? 0 : erro != null ? 1 : 2;`), e cada ramo compara-se com ela: sem as condições negadas
  /// dos ramos anteriores repetidas em cada um. [hint] dá o nome ao painel (EstadosDados).
  /// [recusado]: uma condição não passou a barreira do texto-fonte ([_Fonte.fonte]): o painel fica,
  /// sem o ramo à vista nem o que cada ramo calcula (os componentes ficam como no desenho).
  Map<String, Object?> _branchPanel(
    List<(String?, Map<String, Object?> Function())> list, {
    bool row = false,
    String hint = '',
    bool recusado = false,
  }) {
    converted++;
    final name = unique('Estados${_capName(hint)}', bare: _capName(hint).isNotEmpty);
    final state = 'estado${name.substring('Estados'.length)}';
    final kids = <Map<String, Object?>>[];
    final built = <(String?, Map<String, Object?>, List<String>)>[];
    final previous = <String>[];
    for (final (cond, build) in list) {
      final before = updates.length;
      _branchDepth++;
      // Dentro do ramo: a condição dele é verdadeira e as dos anteriores falsas (para os `!`).
      final g = (_guardTrue.length, _guardFalse.length);
      if (cond != null) _guardTrue.add(cond);
      _guardFalse.addAll(previous);
      final m = build();
      _guardTrue.length = g.$1;
      _guardFalse.length = g.$2;
      _branchDepth--;
      final inner = [
        for (final u in updates.sublist(before)) _promote(u, [?cond], previous),
      ];
      updates.removeRange(before, updates.length);
      built.add((cond, m, inner));
      kids.add(m);
      if (cond != null) previous.add(cond);
    }
    if (built.length == 1 && built.single.$1 == null) {
      // Um só ramo, sempre à vista.
      updates.addAll(built.single.$3);
    } else if (!recusado) {
      // (a) ? 0 : 1 numa linha; com mais ramos, um por linha (como o dart format).
      final parts = <String>[];
      var hasDefault = false;
      // Os parâmetros do cartão (locais, promovíveis) com `x!` numa condição anterior avaliada por
      // inteiro (sem &&, || nem ?): nas seguintes já estão promovidos e o `!` sobra (o aviso
      // UNNECESSARY_NON_NULL_ASSERTION do portão 38a94cb9).
      final promoted = <String>{};
      for (var i = 0; i < built.length; i++) {
        var c = built[i].$1;
        if (c != null && promoted.isNotEmpty) {
          c = c.replaceAllMapped(
            RegExp('(?<![\\w.\$])(${promoted.map(RegExp.escape).join('|')})!(?!=)'),
            (m) => m[1]!,
          );
        }
        // (nem closures nem strings: um x! dentro de `=>`, `{` ou aspas não corre com a condição)
        if (c != null && !RegExp(r'''&&|\|\||\?|=>|\{|'|"''').hasMatch(c)) {
          promoted.addAll([
            for (final m in RegExp(r'(?<![\w.$])([A-Za-z_]\w*)!(?!=)').allMatches(c))
              if (cardParams.contains(m[1])) m[1]!,
          ]);
        }
        if (c == null) {
          parts.add('$i');
          hasDefault = true;
          break;
        }
        parts.add('($c) ? $i');
      }
      if (!hasDefault) parts.add('-1');
      final chain = parts.length <= 2
          ? parts.join(' : ')
          : [for (final p in parts) p.replaceFirstMapped(RegExp(r' \? (-?\d+)$'), (m) => '\n    ? ${m[1]}')]
                .join('\n    : ');
      final legend = [for (var i = 0; i < built.length; i++) '$i = ${built[i].$2['name']}'].join(', ');
      updates.add('// Ramo à vista ($legend).\nfinal $state = $chain;');
      for (var i = 0; i < built.length; i++) {
        final (_, m, inner) = built[i];
        updates.add('${lowerFirst(m['name']! as String)}.visible = $state == $i;');
        if (inner.isNotEmpty) updates.add('if ($state == $i) {\n  ${_block(inner)}\n}');
      }
    }
    return {
      'type': 'TFlowPanel',
      'name': name,
      // (numa linha, com a largura do ramo à vista: com os 360 apertava o resto da linha, o
      // texto dos Estudos de uma app real ao lado da miniatura)
      'props': {
        'Padding': 0,
        'Gap': 0,
        'AlignItems': 'faStretch',
        'Width': 360,
        if (row) ...{'Direction': 'fdRow', 'AutoSize': true},
      },
      'children': kids,
    };
  }

  /// Para encher um sítio que enche (uma aba, uma moldura) sem fixar alturas: nos painéis de
  /// estados e nos contentores com um só filho, os filhos contentores passam a alClient. Com
  /// AutoSize, o runtime só os faz encher quando o pai lhes dá uma altura; numa lista que rola
  /// ficam do tamanho do conteúdo. (O ArchiveList, uma Column com Expanded, precisa disto.)
  void _fillSoft(Map<String, Object?> m) {
    final kids = (m['children'] as List?)?.cast<Map<String, Object?>>();
    if (kids == null || m['type'] == 'TScrollBox' || itemTemplateTypes.contains(m['type']) || m['type'] == 'TPageControl') return;
    final mp = m['props']! as Map<String, Object?>;
    if (mp['Direction'] == 'fdRow') return;
    final states = (m['name']! as String).startsWith('Estados');
    const fills = {'TWidgetHost', 'TScrollBox', 'TItemList', 'TItemGrid', 'TFlowPanel', 'TGridPanel', 'TPanel', 'TPageControl'};
    for (final k in kids) {
      if (!fills.contains(k['type']) || !(states || kids.length == 1)) continue;
      (k['props']! as Map<String, Object?>)['Align'] = 'alClient';
      // O painel de fora de um FittedBox na raiz enche; a caixa com a cor lá dentro fica com a medida do
      // desenho (a encher, a cor dela passava a ser o fundo da página: material_3_demo/FormSchemePreview).
      if (_scaleShells.contains(k)) continue;
      _fillSoft(k);
    }
  }

  /// Painéis de estados com altura dada (a página, ou dentro de um alClient dela): cada
  /// ramo que é um contentor (lista, página, host) ocupa o espaço todo (alClient, sem
  /// AutoSize), um de cada vez — numa coluna com AutoSize, um ListView/CustomScrollView
  /// ficaria com altura infinita. Desce pelos filhos alClient (também painéis de estados
  /// aninhados) e pára nos TScrollBox (aí a altura é a do conteúdo, como deve ser).
  void _fillStates(Map<String, Object?> m) {
    final kids = (m['children'] as List?)?.cast<Map<String, Object?>>();
    if (kids == null || m['type'] == 'TScrollBox' || itemTemplateTypes.contains(m['type'])) return;
    final mp = m['props']! as Map<String, Object?>;
    if ((m['name']! as String).startsWith('Estados')) {
      mp['AutoSize'] = false;
      for (final k in kids) {
        if (const {'TWidgetHost', 'TScrollBox', 'TItemList', 'TItemGrid', 'TFlowPanel', 'TGridPanel', 'TPanel'}.contains(k['type'])) {
          final kp = k['props']! as Map<String, Object?>;
          kp['Align'] = 'alClient';
          kp['AutoSize'] = false;
        }
      }
    }
    if (mp['Direction'] == 'fdRow') return; // numa linha, alClient é a largura, não a altura
    // Um painel que enche (a página, um ramo dela) com a área que rola em último (uma secção da
    // app com o título por cima, um bloco centrado): a área enche o que sobra, como no Flutter.
    // Com a altura de omissão do TScrollBox (25), as linhas ficavam escondidas.
    final last = kids.isEmpty ? null : kids.last;
    final lp = last?['props'] as Map<String, Object?>?;
    // (o mesmo com um painel de estados em último, o de um carregador: enche, e os ramos com ele)
    final lastStates = last?['type'] == 'TFlowPanel' && (last?['name'] as String? ?? '').startsWith('Estados');
    // (e com um embrulho de um filho só — um cartão, uma caixa — à volta da área que rola: o
    // `Card(child: SingleChildScrollView(…))` do form_app)
    bool wrapsScroll(Map<String, Object?> n) {
      if (n['type'] == 'TScrollBox' || itemTemplateTypes.contains(n['type'])) return true;
      // (e o host de um viewport: o TableView do two_dimensional_scrollables/FormMergedTableExample, num
      // host com AutoSize, ficava sem altura e não abria; m4-importador-1-3-38)
      if (_viewportHosts.contains(n)) return true;
      final k = (n['children'] as List?)?.cast<Map<String, Object?>>();
      final p = n['props'] as Map<String, Object?>?;
      return n['type'] == 'TFlowPanel' &&
          p?['Direction'] != 'fdRow' &&
          k != null &&
          k.length == 1 &&
          wrapsScroll(k.single);
    }

    final fills = last != null && (lastStates || wrapsScroll(last));
    if (m['type'] == 'TFlowPanel' && fills && lp != null && lp['Align'] == null) {
      lp['Align'] = 'alClient';
      if (last['type'] != 'TScrollBox' && !itemTemplateTypes.contains(last['type'])) lp['AutoSize'] = false;
    }
    for (final k in kids) {
      final kp = k['props']! as Map<String, Object?>;
      if (kp['Align'] == 'alClient') {
        if (k['type'] != 'TWidgetHost' && k['type'] != 'TScrollBox' && !itemTemplateTypes.contains(k['type'])) kp['AutoSize'] = false;
        _fillStates(k);
      }
    }
  }

  /// Tira do cartão o erro e o "a carregar" que só se escrevem e ninguém lê (o cartão não tem
  /// ramo de erro nem de espera): sem variáveis mortas e sem calar o lint unused_local_variable.
  String _dropUnread(String code) {
    var lines = code.split('\n');
    for (final v in {for (final m in RegExp(r'\bcard(?:Error|Loading)\d*\b').allMatches(code)) m[0]!}) {
      final decl = RegExp('^\\s*(?:Object\\?|bool)\\s+$v\\b.*;\\s*\$');
      final write = RegExp('^\\s*$v\\s*=\\s*[^=].*;\\s*\$');
      final reads = lines.where((l) => RegExp('\\b$v\\b').hasMatch(l) && !decl.hasMatch(l) && !write.hasMatch(l));
      if (reads.isNotEmpty) continue;
      lines = [
        for (final l in lines)
          if (RegExp('^\\s*$v\\s*=\\s*e;').hasMatch(l))
            l.replaceFirst(RegExp('$v\\s*=\\s*e;'), '// (o cartão não mostra o erro)')
          else if (!decl.hasMatch(l) && !write.hasMatch(l))
            l,
      ];
    }
    return lines.join('\n');
  }

  /// As condições que guardam o que se está a converter (os ifs dos filhos e os ramos de
  /// estado à volta): verdadeiras e falsas.
  final _guardTrue = <String>[];

  /// Os parâmetros do cartão que este conversor está a fazer: são locais, o Dart promove-os
  /// sozinho (um `!` a mais era um aviso).
  final cardParams = <String>{};

  /// As variáveis NÃO `final` do build do cartão (`int? playing;` atribuída num ciclo): também
  /// são locais, e debaixo do `if` que as testa o Dart promove-as. Só dentro de uma closure é
  /// que não (uma variável atribuída perde a promoção lá dentro): aí o `!` faz falta.
  final cardVars = <String>{};
  final _guardFalse = <String>[];

  /// No build, `if (x != null) Text(x)` fazia o Dart tratar x como não nulo lá dentro; no código
  /// gerado o x é um campo (ou está num builder de host) e essa promoção perde-se. Aqui, num
  /// código que só corre com [trueConds] verdadeiras e [falseConds] falsas, as variáveis
  /// testadas (`x != null` numa verdadeira, `x == null` numa falsa) passam a `x!`.
  String _promote(String code, Iterable<String> trueConds, Iterable<String> falseConds, {bool locals = false}) {
    final names =
        <String>{
          for (final c in trueConds)
            if (!c.contains('||'))
              for (final m in RegExp(r'(?<![\w.$])([A-Za-z_]\w*)\s*!=\s*null').allMatches(c)) m[1]!,
          for (final c in falseConds)
            if (!c.contains('&&'))
              for (final m in RegExp(r'(?<![\w.$])([A-Za-z_]\w*)\s*==\s*null').allMatches(c)) m[1]!,
        }..removeWhere((n) {
          final t = declaredTypes[n];
          return n == 'this' ||
              (!locals && cardParams.contains(n)) ||
              (t != null && t != 'dynamic' && !t.endsWith('?'));
        });
    if (names.isEmpty) return code;
    final re = RegExp(
      // (sem `!` em: x!, x == / x != / x = …, x ?? / x?., x++, e `x:` — o rótulo de um argumento)
      '(?<![\\w.\$])(${names.map(RegExp.escape).join('|')})(?![\\w!]|\\s*(?:[!=]=|=(?!=)|\\?\\?|\\?\\.|\\+\\+|--|:(?!:)))',
    );
    final inClosures = locals ? const <String>{} : names.intersection(cardVars);
    return bangIdentifiers(code, names, onlyInClosures: inClosures) ?? code.replaceAllMapped(re, (m) => '${m[1]}!');
  }

  /// [_promote] com as guardas do sítio onde se está (para o código dos TWidgetHost).
  String _promoteHere(String code, {bool locals = false}) =>
      _guardTrue.isEmpty && _guardFalse.isEmpty ? code : _promote(code, _guardTrue, _guardFalse, locals: locals);

  /// Linhas de código para dentro de um bloco `{ }`: TODAS as linhas indentadas (também as de
  /// dentro de ifs aninhados, que antes ficavam encostadas).
  String _block(List<String> lines) => lines.map((l) => l.replaceAll('\n', '\n  ')).join('\n  ');

  /// Nomes dos campos e do método de um loader. Num cartão são locais e não podem tapar os do
  /// formulário (_fbData, _fbLoad…): cardData, loadCard…
  (String, String, String, String) _loaderNames(String sfx) => inCard
      ? ('cardData$sfx', 'cardError$sfx', 'cardLoading$sfx', 'loadCard$sfx')
      : ('_fbData$sfx', '_fbError$sfx', '_fbLoading$sfx', '_fbLoad$sfx');

  /// O _fbLoad() de um FutureBuilder (ou de um loader da app): os campos dos dados, do erro e
  /// do "a carregar" e o método que carrega e refaz os textos, chamado no OnCreate.
  /// Com [shown] (o campo que guarda o Future que está à vista), o Future é um campo do ecrã:
  /// o _updateTexts recomeça o load quando o ecrã o troca, como o FutureBuilder fazia, e o
  /// resultado de um Future que entretanto foi trocado deita-se fora. [maybeNull]: esse campo
  /// pode ser null (ainda não se pediu nada).
  void _addLoader(
    String origin,
    String t,
    String futureCode,
    (String, String, String, String) names,
    List<String> assigns, {
    String? shown,
    bool maybeNull = false,
    Expression? initial,
    Expression? futureExpr,
  }) {
    final (data, error, loading, load) = names;
    // O initialData: uma vez, antes do primeiro load. Dentro de um ramo, quando o ramo aparece
    // (o FutureBuilder só nascia aí); senão no OnCreate, depois do initState.
    final initialCode = initial == null ? null : text(initial);
    final first = initialCode == null || t == 'void' ? null : '$data = $initialCode; // o initialData do FutureBuilder';
    if (first != null && (shown == null ? _branchDepth == 0 : true)) initialLines.add(first);
    if (first != null) {
      // (LOW 7 da Segurança: no Flutter a expressão corria em cada build)
      todos.add('O initialData do $origin (${_Fonte._notaSegura(initialCode ?? '')}) lê-se uma vez, antes do primeiro `$load()`.');
    }
    // Um Future<void> não dá dados: o loader só espera e guarda o erro (`void? x` não compila).
    final isVoid = t == 'void';
    // (um Future que não se conhece pode ser um Future<void>: o `as dynamic` deixa ler um void, que
    // atribuído sem ele dava use_of_void_result; MEDIUM 4 de bbd550b2)
    final asDynamic = t == 'dynamic' ? ' as dynamic' : '';
    final dataField = isVoid ? '' : '${t == 'dynamic' || t.endsWith('?') ? t : '$t?'} $data;\n  ';
    final kept = isVoid ? '`$loading` e `$error`' : '`$loading`, `$error` e `$data`';
    if (shown != null) {
      loaders.add('''${dataField}Object? $error;
  bool $loading = ${!maybeNull};
  Object? $shown; // o Future que está à vista: quando o ecrã o troca, o _updateTexts recomeça o $load()

  /// Era o $origin: carrega, guarda o resultado (ou o erro) e refaz os textos. Recomeça sozinho
  /// quando `$futureCode` passa a ser outro Future (ver o _updateTexts). Como no $origin,
  /// enquanto o Future novo não acaba ficam os dados (ou o erro) do anterior.
  Future<void> $load() async {
    final asked = $futureCode;
    $shown = asked;
    $loading = ${maybeNull ? 'asked != null' : 'true'};
    _updateTexts();${maybeNull ? '\n    if (asked == null) return;' : ''}
    try {
      ${isVoid ? 'await asked;' : 'final got = await asked;'}
      if (!identical($shown, asked)) return; // entretanto o ecrã trocou de Future${isVoid ? '' : '\n      $data = got$asDynamic;'}
      $error = null;
    } catch (e) {
      if (!identical($shown, asked)) return;
      $error = e;${isVoid ? '' : '\n      $data = null;'}
    }
    $loading = false;
    if (mounted) _updateTexts();
  }''');
      // (no OnCreate não é preciso chamar: o primeiro _updateTexts vê que o Future é outro)
      // ([futureExpr] vai para o _updateTexts pela barreira do texto-fonte; recusado, o load corre uma
      // vez, no OnCreate, e já não recomeça quando o ecrã troca de Future)
      if ((futureExpr == null ? null : fonte(futureExpr, _Grau.escopo, onde: '$load()')) case final cod?) {
        updates.add('if (!identical($shown, $cod)) $load(); // o ecrã trocou de Future: recomeça');
      } else {
        loaderCalls.add('$load();');
      }
      todos.add(
        'O $origin virou `$load()`, com $kept: o _updateTexts chama-o quando '
        '${_Fonte._notaSegura(futureCode)} passa a ser outro Future (por ex. no "Tentar de novo", com uma nova atribuição).',
      );
      return;
    }
    loaders.add('''${dataField}Object? $error;
  bool $loading = true;

  /// Era o $origin: carrega, guarda o resultado (ou o erro) e refaz os textos.
  /// Para "Tentar de novo", chama $load() outra vez.
  Future<void> $load() async {
    $loading = true;
    $error = null;
    _updateTexts();
    try {
      ${isVoid ? '' : '$data = '}await ($futureCode)${isVoid ? '' : asDynamic};
      ${assigns.join('\n      ')}
    } catch (e) {
      $error = e;${isVoid ? '' : '\n      $data = null; // como no FutureBuilder: com o erro não há dados'}
    }
    $loading = false;
    if (mounted) _updateTexts();
  }''');
    if (_branchDepth == 0) {
      loaderCalls.add('$load();');
    } else {
      // Dentro de um ramo de estado: só carrega quando esse ramo fica à vista (o código do
      // ramo corre no _updateTexts, só com o ramo visível), uma vez.
      final started = '${load}Started';
      loaders.add('bool $started = false; // o $load() já foi chamado');
      // (o initialData vai para o _updateTexts pela barreira do texto-fonte; recusado, os dados
      // começam vazios)
      final firstHere = first == null || fonte(initial!, _Grau.escopo, onde: '$data (initialData)') == null ? null : first;
      updates.add('if (!$started) {\n  $started = true;${firstHere == null ? '' : '\n  $firstHere'}\n  Future.microtask($load);\n}');
    }
    todos.add(
      'O $origin virou `$load()` (${inCard
          ? 'num cartão: chamado quando o cartão é criado'
          : _branchDepth == 0
          ? 'chamado no OnCreate'
          : 'chamado quando o ramo dele fica à vista'}), '
      'com $kept; para voltar a carregar (por ex. num botão "Tentar de novo"), chama `$load()`.',
    );
  }

  /// Uma condição que tem de valer ([must]) ou de não valer, em código: `x`, `!x`, `x == null`…
  String _guard(String cond, bool must) {
    final c = cond.trim();
    final cmp = RegExp(r'^([\w.]+) (==|!=) null$').firstMatch(c);
    if (cmp != null) return must ? c : '${cmp[1]} ${cmp[2] == '==' ? '!=' : '=='} null';
    final simple = RegExp(r'^!?[\w.]+$').hasMatch(c);
    if (must) return simple ? c : '($c)';
    return c.startsWith('!') && simple ? c.substring(1) : (simple ? '!$c' : '!($c)');
  }

  /// Ramos de widgets (condição em código ou null = "senão"). O painel toma o nome de [hint]
  /// ou, sem ele, do que a 1.ª condição testa (`_loading` → EstadosLoading).
  /// (as condições vão para o _updateTexts pela barreira do texto-fonte; o texto delas também guarda
  /// o código dos hosts, que fica como estava)
  Map<String, Object?> _branches(List<(Expression?, Expression)> list, {bool row = false, String? hint}) {
    final recusado = list.any((x) => x.$1 != null && fonte(x.$1!, _Grau.escopo, onde: 'condição de um ramo') == null);
    return _branchPanel(
      [for (final (c, e) in list) (c == null ? null : text(c), () => conv(e, row: row))],
      row: row,
      hint: hint ?? _condHint(list.firstOrNull?.$1),
      recusado: recusado,
    );
  }

  /// O que uma condição testa, para dar nome ao painel: `auth.isAdmin` → IsAdmin,
  /// `_items.isEmpty` → Items, `snap.hasError` → HasError.
  String _condHint(Expression? c) {
    if (c == null) return '';
    final paths = RegExp(r'[A-Za-z_]\w*(?:[?!]?\.[A-Za-z_]\w*)*').allMatches(text(c)).map((m) => m[0]!);
    for (final path in paths) {
      final parts = path
          .split(RegExp(r'[?!]?\.'))
          .where((p) => !const {'widget', 'this', 'context'}.contains(p))
          .toList();
      if (parts.isEmpty) continue;
      // isEmpty/isNotEmpty/length dizem pouco: o nome é o da coleção.
      final last = parts.length > 1 && const {'isEmpty', 'isNotEmpty', 'length'}.contains(parts.last)
          ? parts[parts.length - 2]
          : parts.last;
      if (const {'null', 'true', 'false'}.contains(last)) continue;
      return last;
    }
    return '';
  }

  /// [s] como parte de um nome de componente: `_seriesHeader` → SeriesHeader, `d.items` → Items.
  String _capName(String s) {
    final last = RegExp(r'[A-Za-z_]\w*').allMatches(s).map((m) => m[0]!).lastOrNull ?? '';
    final clean = last.replaceAll('_', '');
    return clean.isEmpty ? '' : clean[0].toUpperCase() + clean.substring(1);
  }

  /// `a ? X : b ? Y : Z` → [(a, X), (b, Y), (null, Z)].
  List<(Expression?, Expression)> _ternary(ConditionalExpression e) {
    final out = <(Expression?, Expression)>[(e.condition, e.thenExpression)];
    var rest = e.elseExpression;
    while (rest is ParenthesizedExpression) {
      rest = rest.expression;
    }
    if (rest is ConditionalExpression) {
      out.addAll(_ternary(rest));
    } else {
      out.add((null, rest));
    }
    return out;
  }

  /// Os ramos de um corpo com returns antecipados (`if (loading) return A; if (error)
  /// return B; return C;`), ou null se o corpo tiver outra coisa que não se saiba ramificar.
  /// [locals] recebe as declarações de variáveis do corpo (para o chamador as tratar).
  /// Com [guards], aceita também variáveis DENTRO de um ramo (`if (erro) { final e = …; return
  /// X; }`) e diz, para cada variável, as condições que levam até ela: (condição, o que tem de
  /// valer). Uma cadeia `if … else if … else` conta como returns antecipados seguidos.
  List<(Expression?, Expression)>? earlyReturns(
    Block block, {
    List<VariableDeclarationStatement>? locals,
    Map<VariableDeclarationStatement, List<(Expression, bool)>>? guards,
  }) {
    final out = <(Expression?, Expression)>[];
    final before = <Expression>[]; // as condições dos returns que já ficaram para trás
    // O que um ramo devolve: `return X;`, `{ return X; }` ou, com [guards], `{ final a = …; return X; }`.
    Expression? returned(Statement t, Expression? cond) {
      if (t is ReturnStatement) return t.expression;
      if (t is! Block || t.statements.isEmpty) return null;
      final last = t.statements.last;
      if (last is! ReturnStatement || last.expression == null) return null;
      final vars = t.statements.take(t.statements.length - 1).toList();
      if (vars.isEmpty) return last.expression;
      if (locals == null || guards == null || vars.any((v) => v is! VariableDeclarationStatement)) return null;
      for (final v in vars.cast<VariableDeclarationStatement>()) {
        locals.add(v);
        guards[v] = [for (final c in before) (c, false), if (cond != null) (cond, true)];
      }
      return last.expression;
    }

    for (final s in block.statements) {
      if (s is ReturnStatement && s.expression != null) {
        out.add((null, s.expression!));
        return out;
      }
      if (s is IfStatement) {
        Statement? cur = s;
        while (cur is IfStatement) {
          if (cur.caseClause != null) return null;
          final ret = returned(cur.thenStatement, cur.expression);
          if (ret == null) return null;
          out.add((cur.expression, ret));
          before.add(cur.expression);
          cur = cur.elseStatement;
        }
        if (cur == null) continue;
        // o `else` final: é o que sobra
        final ret = returned(cur, null);
        if (ret == null) return null;
        out.add((null, ret));
        return out;
      }
      if (s is VariableDeclarationStatement && locals != null) {
        locals.add(s);
        guards?[s] = [for (final c in before) (c, false)];
        continue;
      }
      return null;
    }
    return null;
  }

  /// Funções de cartão já geradas (classe ou id → nome) e o código delas (vai para a unidade).
  /// Cartões já feitos (widget ou método → função). Partilhado com os cartões de dentro: um
  /// _NoticeCard usado em duas listas faz-se uma vez só.
  Map<String, String> cards = {};

  /// Os cartões em código (funções, como em [cards]) cujo componente de topo é uma linha, um
  /// `Padding(Row(…))`. No Flutter uma Row enche a largura da coluna, e numa coluna a moldura do
  /// cartão também enche (alTop), em vez dos 360: as linhas do _Rodape de uma app real, num SizedBox de
  /// 420, ficavam com 360 ao centro. Partilhado com os cartões de dentro, como [cards].
  Set<String> rowCards = {};
  final cardCode = <String>[];

  /// Campos `static` dos widgets que viraram cartões (`static const nomes = {...}` de um
  /// _Revisao): o build do cartão usa-os pelo nome, por isso vão para o formulário.
  Set<String> cardStatics = {};
  int _items = 0;

  /// Este conversor está a fazer um cartão: as funções de item que criar ficam LOCAIS ao
  /// cartão (veem os parâmetros dele, por ex. o petList de _cardBuildPetList(petList)).
  bool inCard = false;
  final localItems = <String>[];

  /// Este conversor está a fazer uma moldura (TFrame): o formulário dono é `form`, não `this`.
  bool isFrame = false;

  /// O que um `PopScope(canPop: false, …)` à volta do Scaffold fazia quando o Voltar não fechava:
  /// vai para o OnCloseQuery do formulário (`formCloseQuery`), que diz `canClose = false`.
  String? _popQuery;

  /// Numa moldura: o formulário onde ela está já tem a barra dele (uma AppBar, ou o título de uma
  /// moldura de fora). A moldura não lhe mexe (ver o título grande no convert).
  bool hostBar = false;

  /// O formulário (ou a moldura) que se está a converter tem barra de título: passa às molduras que
  /// se criam no corpo dele ([hostBar]).
  bool _pageBar = false;
  String get _formRef => isFrame ? 'form' : 'this';

  /// Molduras feitas dos widgets privados com estado próprio (partilhadas com os cartões e as
  /// outras molduras): widget → classe (null = não deu), o código das classes e os imports.
  Map<String, String?> frames = {};
  List<String> frameClasses = [];
  Set<String> frameImports = {};

  /// Um widget privado com estado (`_InviteForm`: controllers, campos, métodos com setState)
  /// → uma moldura TFrameInviteForm: o State convertido como um formulário (componentes,
  /// _updateTexts, handlers), mas numa classe que se põe dentro de outro formulário e guarda o
  /// seu estado. Devolve o nome da classe, ou null se não der (fica num TWidgetHost).
  /// Se [code] usa uma variável Widget do build que virou painel de estados (e por isso já
  /// não existe no código): aí não se pode passar a uma moldura.
  bool _usesBranchVar(String code) =>
      branchVars.keys.any((v) => RegExp('(?<![\\w.])${RegExp.escape(v)}(?![\\w])').hasMatch(code));

  String? _frameForClass(ClassDeclaration cls) {
    final name = cls.namePart.typeName.lexeme;
    if (frames.containsKey(name)) return frames[name];
    // Também um StatelessWidget que não dá cartão (ouve um serviço com context.watch): a
    // moldura ouve-o pelo formulário dono.
    final sup = cls.extendsClause?.superclass.name.lexeme;
    if (sup != 'StatefulWidget' && sup != 'StatelessWidget') return null;
    final st = sup == 'StatelessWidget'
        ? cls
        : local.values.where((c) {
            final s = c.extendsClause?.superclass;
            final arg = s?.typeArguments?.arguments.firstOrNull;
            return s?.name.lexeme == 'State' && arg is NamedType && arg.name.lexeme == name;
          }).firstOrNull;
    final build = st?.body.members.whereType<MethodDeclaration>().where((m) => m.name.lexeme == 'build').firstOrNull;
    final root = build == null ? null : _returned(build.body);
    if (st == null || root == null) return frames[name] = null;
    // O construtor da moldura: o formulário e os parâmetros do widget (só `this.x`).
    final ctor = cls.body.members.whereType<ConstructorDeclaration>().where((c) => c.name == null).firstOrNull;
    final fps = <FieldFormalParameter>[];
    for (final fp in ctor?.parameters.parameters ?? const <FormalParameter>[]) {
      if (fp is SuperFormalParameter) continue;
      if (fp is! FieldFormalParameter || fp.isOptionalPositional) return frames[name] = null;
      fps.add(fp);
    }
    final fname = 'Frame${name.replaceAll('_', '')}';
    final cls2 = formClassName(fname);
    frames[name] = cls2; // antes de converter: evita ciclos
    final sub = _Converter(src, fname, sourceImport, local)
      ..provided = provided
      ..indirect = indirect
      ..extensions = extensions
      ..typeImports = typeImports
      ..memberTypes = memberTypes
      ..maxWidths = maxWidths
      ..chartCurrencies = chartCurrencies
      ..cardWidgets = cardWidgets
      ..isFrame = true
      ..hostBar = hostBar || _pageBar
      ..resolved = resolved
      // (os Blocs que a raiz fornece, L2: a moldura ouve-os com o listenStream; io_flip 7c3ecabc)
      .._blocTypes.addAll(_blocTypes)
      ..resolvedImports = resolvedImports
      ..topFormClass = topFormClass
      ..frames = frames
      ..frameClasses = frameClasses
      ..frameImports = frameImports
      ..names.addAll(names);
    // O que o formulário fornece chega à moldura pelo formulário dono.
    for (final p in selfProvided.entries) {
      sub._provide(p.key, p.value.$1, isFrame ? p.value.$2 : '(form as $topFormClass).${p.value.$2}');
    }
    final ImportedScreen sc;
    try {
      sc = sub.convert(st, root, cls, const [], const []);
    } catch (_) {
      return frames[name] = null;
    }
    names.addAll(sub.names);
    // A moldura não tem as propriedades nem os eventos de um formulário (Caption, OnCreate…):
    // o formCreate corre no construtor.
    sc.form.props.clear();
    sc.form.events.clear();
    var base = generateFormBase(sc.form);
    base = base
        .substring(base.indexOf('abstract class'))
        .replaceFirst('extends TForm {', 'extends TFrame {')
        .replaceFirst('  ${cls2}Base() {', '  ${cls2}Base(super.form) {');
    final code = sc.code;
    final start = code.indexOf('class $cls2 extends ${cls2}Base {');
    final end = start < 0 ? -1 : code.indexOf('\n}\n', start);
    if (end < 0) return frames[name] = null;
    // Os parâmetros do construtor: `this.x`; se o campo mudou de nome (onClose → onCloseValue,
    // por chocar com o TForm), o parâmetro fica com o nome do widget e copia-se para o campo.
    final fieldTypes = {
      for (final f in cls.body.members.whereType<FieldDeclaration>())
        for (final v in f.fields.variables) v.name.lexeme: f.fields.type == null ? 'dynamic' : text(f.fields.type!),
    };
    final pos = <String>[], named = <String>[], copies = <String>[];
    // (o novosDe: copia os campos de outra moldura da mesma classe; m4-importador-1-2-7)
    final novosSet = <String>[];
    for (final fp in fps) {
      final n = fp.name.lexeme, r = sub.renames[n] ?? n;
      final dc = fp.defaultClause;
      final def = dc == null ? '' : ' = ${text(dc.value)}';
      final decl = r == n ? 'this.$n$def' : '${fieldTypes[n] ?? 'dynamic'} $n$def';
      if (r != n) copies.add('    $r = $n;\n');
      novosSet.add('    this.$r = o.$r;\n');
      if (fp.isNamed) {
        named.add('${fp.isRequiredNamed ? 'required ' : ''}$decl');
      } else {
        pos.add(decl);
      }
    }
    final params = [...pos, if (named.isNotEmpty) '{${named.join(', ')}}'].join(', ');
    // O pai mudou o valor de um argumento (um int, outro objeto): no Flutter o State ficava e o build
    // corria com o widget novo. A moldura copia os campos da nova (que o _put constrói uma vez, com os
    // argumentos escritos só aí) e refresca os textos, sem ser refeita: o que se escreveu num campo dela
    // e a rolagem ficam (m4-importador-1-2-7). Numa classe genérica não (os campos têm um T que a moldura
    // não declara: refaz-se como antes; lote 67).
    final novosDe = fps.isEmpty || !_novosValem(cls)
        ? ''
        : '  /// O formulário que a mostra mudou o valor de um argumento: os campos recebem os da moldura\n'
              '  /// nova [o] e os textos refazem-se; esta não se refaz, e o estado dela fica (m4-importador-1-2-7).\n'
              '  bool novosDe($cls2 o) {\n${novosSet.join()}    parentChanged();\n    return true;\n  }\n\n';
    final body = code.substring(start, end + 2);
    // A moldura que lê um objeto fornecido pelo formulário (o _nowPlaying) ouve-o.
    final listen = [
      for (final p in sub.selfProvided.values)
        // (pelo listenTo: o release() larga-o quando o _put tira a moldura, MEDIUM C da Segurança)
        if (body.contains(p.$2)) '    listenTo(${p.$2}, _updateTexts);\n',
    ].join();
    final unitCls = body.replaceFirst(
      'class $cls2 extends ${cls2}Base {\n',
      'class $cls2 extends ${cls2}Base {\n  $cls2(super.form${params.isEmpty ? '' : ', $params'}) {\n'
          '${copies.join()}    formCreate(this);\n    onLocaleChange = formLocaleChange;\n$listen  }\n\n'
          '$novosDe',
    );
    frameClasses.add(
      // (o nome sem _: um `_InviteForm` no comentário mantinha a classe viva no fecho do código morto)
      '/// Moldura feita do widget ${name.replaceAll('_', '')} do original (tinha estado próprio): os componentes, o\n'
      '/// estado e o código dele, dentro do formulário.\n$base\n$unitCls',
    );
    for (final l in code.split('\n')) {
      if (l.startsWith('import ') && (l.contains('(tipo deduzido)') || l.contains('(da extensão do context)'))) {
        frameImports.add(l);
      }
    }
    extTypes.addAll(sub.extTypes);
    todos.addAll([
      for (final t in sc.todos)
        if (!t.startsWith('Ficou de fora') && !t.startsWith('Os parâmetros do widget')) '$cls2 (de `$name`): $t',
    ]);
    hostRoots.addAll([for (final h in sc.hostRoots) h.renamed('$cls2.${h.host}')]);
    converted += sc.converted;
    hosted += sc.hosted;
    hostedWidgets += sc.hostedWidgets;
    return cls2;
  }

  /// O `spacing:` da Row/Column/Wrap cujos filhos se estão a converter (vale entre os itens de
  /// uma Lista lá dentro).
  double? _spacing;

  /// O `runSpacing:` escrito do Wrap cujos filhos se estão a converter (o RunGap da Lista dos
  /// itens de um `for` lá dentro, como o do próprio Wrap).
  double? _runSpacing;

  /// A largura apertada do Expanded chega à raiz do cartão, mesmo através de
  /// um Padding. Um Center ou SizedBox pode dar outras restrições ao filho.
  bool _cartaoEmExpandedHorizontal(Expression cartao) {
    AstNode atual = cartao;
    while (true) {
      final pai = atual.parent;
      if (pai is ParenthesizedExpression) {
        atual = pai;
        continue;
      }
      if (pai is! NamedArgument || pai.name.lexeme != 'child') return false;
      final construtor = pai.parent?.parent;
      if (construtor is! Expression) return false;
      final chamada = _call(construtor);
      if (chamada == null || chamada.$2 != null) return false;
      if (chamada.$1 == 'Expanded') return true;
      if (chamada.$1 == 'Flexible') return _enumValue(_named(chamada.$3, 'fit')) == 'tight';
      if (chamada.$1 != 'Padding') return false;
      atual = construtor;
    }
  }

  /// Depois de criar uma função de item: dentro de um cartão passa a local.
  void _keepItemLocal() {
    if (inCard && cardCode.isNotEmpty) localItems.add(cardCode.removeLast());
  }

  /// Converte [root] numa função que cria os componentes em código e os devolve (um
  /// "cartão"): `TControl _cardX(params) { …; return painel; }`. Os textos e os eventos
  /// ficam lá dentro (com os parâmetros da função). Devolve null se o conteúdo precisar de
  /// coisas de formulário (FutureBuilder, Provider ouvido, variáveis Widget com ifs).
  /// A raiz [m] de um cartão numa linha ([row]): um host fica com a largura do widget
  /// (ContentWidth), como os hosts que são filhos da própria linha. Com os 360 do Width, os 8
  /// botões das cores do date_planner/FormSymbolEditor (CupertinoButton num host, um por item)
  /// faziam 2880 px numa linha de 768: "A RenderFlex overflowed by 2832 pixels".
  Map<String, Object?> _rowHostRoot(Map<String, Object?> m, bool row) {
    final p = m['props'] as Map<String, Object?>?;
    if (row && m['type'] == 'TWidgetHost' && p != null && p['Align'] != 'alClient' && !_fixedWidth.contains(m)) {
      p['ContentWidth'] = true;
    }
    return m;
  }

  /// O leading ou o trailing de uma CupertinoNavigationBar como botões da barra de título (TButton
  /// com InTitleBar): um `CupertinoButton(child: Text(…), onPressed: …)`, ou um `c ? A : B` de dois
  /// desses (cada um visível no seu caso). null se for outra coisa (fica a nota). Ficavam de fora,
  /// e os textos sumiam do ecrã (Cancel, Add/Edit/Done do date_planner/FormEventEditor).
  /// Põe TitleBarSide = tsLeading em cada botão de [m] (o leading da barra do iOS).
  static void _leadingSide(Map<String, Object?> m) {
    final p = m['props'] as Map<String, Object?>?;
    if ((m['type'] == 'TButton' || m['type'] == 'TIconButton') && p != null) p['TitleBarSide'] = 'tsLeading';
    for (final k in (m['children'] as List?)?.cast<Map<String, Object?>>() ?? const <Map<String, Object?>>[]) {
      _leadingSide(k);
    }
  }

  List<Map<String, Object?>>? _iosBarButtons(Expression x) {
    // (primeiro só se olha, sem efeitos: um ramo convertido e o outro não deixava nos updates o
    // caption, o enabled e o visible de um botão que não entra, e o código não compilava)
    if (!_iosBarFits(x)) return null;
    if (x is ConditionalExpression) {
      final yes = _iosBarButtons(x.thenExpression)!, no = _iosBarButtons(x.elseExpression)!;
      final cond = text(x.condition);
      updates
        ..add('${lowerFirst(yes.single['name']! as String)}.visible = $cond;')
        ..add('${lowerFirst(no.single['name']! as String)}.visible = !($cond);');
      return [...yes, ...no];
    }
    final c = _call(x);
    if (c == null || c.$1 != 'CupertinoButton' || c.$2 != null) return null;
    final child = _named(c.$3, 'child');
    final cc = child == null ? null : _call(child);
    // (um Row com um ícone e um texto, o "< Date Planner" de voltar: fica o texto, com a nota)
    var label = cc != null && cc.$1 == 'Text' && cc.$2 == null ? _positional(cc.$3, 0) : null;
    final rowKids = cc != null && cc.$1 == 'Row' && _named(cc.$3, 'children') is ListLiteral
        ? (_named(cc.$3, 'children')! as ListLiteral).elements.whereType<Expression>().toList()
        : const <Expression>[];
    final rowTexts = [for (final k in rowKids) if (_call(k) case ('Text', null, _)) _call(k)!];
    if (label == null && rowTexts.length == 1) {
      label = _positional(rowTexts.single.$3, 0);
      todos.add('O ícone do botão da barra do iOS (${_Fonte._notaSegura(text(child!))}) ficou de fora: o botão tem só o texto.');
    }
    if (label == null) return null;
    converted++;
    final name = unique('Btn${_capName(_string(label) ?? '')}');
    final h = handler(_named(c.$3, 'onPressed'), name, 'OnClick');
    return [
      {
        'type': 'TButton',
        'name': name,
        'props': <String, Object?>{'Caption': caption(label, name), 'InTitleBar': true},
        if (h != null) 'events': {'OnClick': h},
      },
    ];
  }

  /// Se [x] dá botões da barra do iOS (ver [_iosBarButtons]), sem converter nada: um
  /// `CupertinoButton` cujo child é um `Text(…)` (não um Text.rich) ou um Row com um só Text, ou um
  /// `c ? A : B` de dois destes.
  bool _iosBarFits(Expression x) {
    if (x is ConditionalExpression) {
      return x.thenExpression is! ConditionalExpression &&
          x.elseExpression is! ConditionalExpression &&
          _iosBarFits(x.thenExpression) &&
          _iosBarFits(x.elseExpression);
    }
    final c = _call(x);
    if (c == null || c.$1 != 'CupertinoButton' || c.$2 != null) return false;
    final child = _named(c.$3, 'child');
    final cc = child == null ? null : _call(child);
    if (cc == null) return false;
    if (cc.$1 == 'Text' && cc.$2 == null) return _positional(cc.$3, 0) != null;
    final kids = cc.$1 == 'Row' ? _named(cc.$3, 'children') : null;
    if (kids is! ListLiteral) return false;
    final texts = [
      for (final k in kids.elements.whereType<Expression>())
        if (_call(k) case ('Text', null, final a)) _positional(a, 0),
    ];
    return texts.length == 1 && texts.single != null;
  }

  String? _cardFunction(
    String fname,
    String params,
    Expression root, {
    List<Statement> prelude = const [],
    List<String> preludeCode = const [],
    Set<String> nullable = const {},
    bool row = false,
    Map<String, Expression> styles = const {},
  }) => _cardFrom(
    fname,
    params,
    (sub) => sub._rowHostRoot(sub.conv(root, row: row), row),
    prelude: prelude,
    preludeCode: preludeCode,
    nullable: nullable,
    reads: [root],
    styles: styles,
  );

  /// Como [_cardFunction], com o conteúdo dado por [build] (um widget ou um elemento de lista:
  /// `...[A, B]`, `if (c) A else B`).
  String? _cardFrom(
    String fname,
    String params,
    Map<String, Object?> Function(_Converter sub) build, {
    List<Statement> prelude = const [],
    List<String> preludeCode = const [],
    Set<String> nullable = const {},
    List<AstNode> reads = const [],
    Map<String, Expression> styles = const {},
  }) {
    // (a barreira de INTEGRIDADE, m4-importador-1-2-33: as linhas antes do return, que o cartão
    // copia; sem cartão, o widget fica num TWidgetHost, que tem a barreira dele)
    for (final s in prelude) {
      if (!integro(s, onde: fname)) return null;
    }
    final sub = _Converter(src, formName, sourceImport, local)
      ..provided = provided
      ..methods = methods
      ..inCard = true
      .._items = _items
      .._ownerClasses = [_buildClass, _widgetClass, ..._ownerClasses]
      // O mesmo contexto do formulário: as trocas do loader (_gen++ → _fbLoad…), as extensões
      // do context e onde estão os tipos.
      .._subs.addAll(_subs)
      ..extensions = extensions
      ..typeImports = typeImports
      ..memberTypes = memberTypes
      ..maxWidths = maxWidths
      ..chartCurrencies = chartCurrencies
      ..cardWidgets = cardWidgets
      ..indirect = indirect
      .._inlining.addAll(_inlining)
      ..nullableNames.addAll(nullable)
      // O cartão só existe onde estava (dentro dos ifs e depois dos returns antecipados): as
      // guardas de lá valem cá dentro (por ex. nos procedimentos de evento do cartão).
      .._guardTrue.addAll(_guardTrue)
      .._guardFalse.addAll(_guardFalse)
      ..isFrame = isFrame
      ..stateFields = stateFields
      ..buildLocals = buildLocals
      ..buildLocalInits = buildLocalInits
      ..buildLocalForSources = buildLocalForSources
      ..buildDerived = buildDerived
      ..chaveRecusada = chaveRecusada
      ..cardReads = cardReads
      ..cardBodies = cardBodies
      ..resolved = resolved
      .._blocTypes.addAll(_blocTypes)
      ..resolvedImports = resolvedImports
      ..cards = cards
      ..rowCards = rowCards
      ..topFormClass = topFormClass
      ..selfProvided = selfProvided
      ..frames = frames
      ..frameClasses = frameClasses
      ..frameImports = frameImports
      ..cardStatics = cardStatics
      ..declaredTypes.addAll(declaredTypes)
      // Os parâmetros do cartão (LeaderSection section) também têm tipo: um ciclo lá dentro
      // (for (final s in section.studies)) deduz o dos itens.
      ..declaredTypes.addAll(_paramTypes(params))
      ..cardParams.addAll(_paramTypes(params).keys)
      // Nomes únicos também entre o formulário e os cartões (um host1 local não tapa o do formulário).
      ..names.addAll(names);
    // As variáveis com widgets e as funções locais que devolvem Widget do build do cartão.
    sub.localWidgets.addAll(_widgetVars(prelude));
    // (os estilos de fora, [styles], são os do build de uma função local, que os vê; os do
    // próprio cartão ganham)
    sub.localStyles
      ..addAll(styles)
      ..addAll(_styleVars(prelude));
    // As variáveis `final` do build do cartão são locais: o Dart promove-as sozinho (também nos
    // builders dos hosts), um `!` a mais era um aviso.
    sub.cardParams.addAll([
      for (final st in prelude.whereType<VariableDeclarationStatement>())
        if (st.variables.isFinal || st.variables.isConst)
          for (final v in st.variables.variables) v.name.lexeme,
    ]);
    sub.cardVars.addAll([
      for (final st in prelude.whereType<VariableDeclarationStatement>())
        if (!st.variables.isFinal && !st.variables.isConst)
          for (final v in st.variables.variables) v.name.lexeme,
    ]);
    sub.localFns.addAll(_widgetFns(prelude));
    final m = build(sub);
    // Um cartão com um viewport num host (uma árvore, uma tabela, uma grelha) enche o sítio onde o põem, e o host
    // enche-o, como na página (_fillStates): com autoSize, o TreeView do two_dimensional_scrollables/simple_tree no
    // cartão do `_getTree()` ficava sem altura e o ecrã não abria (m4-importador-1-3-38). Um viewport sem altura não
    // abre em sítio nenhum: o cartão sem ele fica como estava.
    final mp0 = m['props'] as Map<String, Object?>?;
    if (sub._viewportHosts.isNotEmpty && m['type'] == 'TFlowPanel' && mp0 != null && mp0['Direction'] != 'fdRow') {
      mp0['Align'] ??= 'alClient';
      sub._fillStates(m);
    }
    // (o cartão que é só o host de um viewport, ou de um ecrã escolhido entre vários: enche também)
    if (mp0 != null && m['type'] == 'TWidgetHost' && sub._viewportHosts.contains(m)) {
      mp0['Align'] ??= 'alClient';
      mp0['AutoSize'] = false;
    }
    if (_rowRoot(m)) rowCards.add(fname);
    names.addAll(sub.names);
    // Extensões do context no código do cartão: com read (o cartão é refeito quando o
    // formulário se atualiza; ouvir é com o formulário).
    String ext(String s) {
      for (final e in extensions.entries) {
        final re = RegExp('${RegExp.escape(e.key)}\\b(?!\\s*[(=])');
        if (!re.hasMatch(s)) continue;
        s = s.replaceAll(re, e.value.replaceAll('context.watch<', 'context.read<'));
        extTypes.addAll(RegExp(r'<([A-Z]\w*)>').allMatches(e.value).map((m) => m[1]!));
      }
      return s;
    }

    for (var i = 0; i < sub.updates.length; i++) {
      sub.updates[i] = ext(sub.updates[i]);
    }
    for (final k in sub.handlers.keys.toList()) {
      sub.handlers[k] = ext(sub.handlers[k]!);
    }
    extTypes.addAll(sub.extTypes);
    _items = sub._items; // _item1, _item2… únicos também entre cartões
    // (Um FutureBuilder no cartão é aceite: o cartão carrega sozinho, ver abaixo.)
    if (sub.watched.isNotEmpty || sub.branchVars.isNotEmpty) return null;
    // Cartões dentro de cartões: vão todos para a unidade.
    for (final e in sub.cards.entries) {
      cards.putIfAbsent(e.key, () => e.value);
    }
    cardCode.addAll(sub.cardCode.where((c) => !cardCode.contains(c)));
    converted += sub.converted;
    hosted += sub.hosted;
    hostedWidgets += sub.hostedWidgets;
    todos.addAll(sub.todos);
    hostRoots.addAll(sub.hostRoots);
    final model = CompModel.fromJson(m);
    final b = StringBuffer()
      ..writeln('/// Cartão feito em código (era um widget Flutter): cria os componentes e devolve-os.')
      ..writeln('  TControl $fname($params) {');
    for (final s in preludeCode) {
      b.writeln('    $s');
    }
    for (final s in prelude) {
      // (as variáveis com widgets que viraram componentes já não fazem falta)
      if (s is VariableDeclarationStatement &&
          s.variables.variables.every((v) => sub.inlinedWidgets.contains(v.name.lexeme))) {
        continue;
      }
      b.writeln('    ${_reindent(sub.adaptCode(ext(text(s))), '    ')}');
    }
    // Funções de item e cartões locais (veem os parâmetros deste cartão e as variáveis do
    // build dele, por isso vêm depois delas).
    for (final f in sub.localItems) {
      b.writeln('    ${f.trim().replaceAll('\n  ', '\n    ')}');
    }
    for (final l in componentConstructionCode(model)) {
      b.writeln('    $l');
    }
    // Um FutureBuilder dentro do cartão (por ex. a miniatura): o _fbLoad e os campos dele ficam
    // LOCAIS ao cartão, e os textos num _updateTexts local, chamado agora e quando os dados chegam.
    // Ordem (as funções locais só se usam depois de declaradas): os campos do loader, o
    // _updateTexts local e só depois o _fbLoad (que chama o _updateTexts).
    final loads = sub.loaders.isNotEmpty;
    final loaderFns = <String>[];
    if (loads) {
      for (final l in sub.loaders) {
        final code = sub.adaptCode(l).trim();
        final i = code.indexOf('/// Era o');
        b.writeln('    ${(i < 0 ? code : code.substring(0, i)).trim().replaceAll('\n  ', '\n    ')}');
        if (i >= 0) loaderFns.add(code.substring(i).replaceAll('\n  ', '\n    '));
      }
      b.writeln('    void updateCard() {');
    }
    // Sem loaders, as linhas vivas também vão numa updateCard(), que o _put chama quando o pai muda
    // um argumento por dentro (a mesma lista, o mesmo objeto) sem refazer o cartão
    // (m4-importador-1-1-49). Não quando leem uma variável do prelúdio: essa calcula-se ao criar o
    // cartão, e refrescar mostrava o valor velho; aí o cartão fica como antes.
    final preludeNames = [
      for (final s in prelude)
        if (s is VariableDeclarationStatement)
          for (final v in s.variables.variables) v.name.lexeme,
    ];
    final readsPrelude = preludeNames.any(
      (n) => sub.updates.any((u) => RegExp('(?<![\\w.\$])${RegExp.escape(n)}(?![\\w\$])').hasMatch(u)),
    );
    // (nem quando uma linha viva tem um `!`: dentro da updateCard() o dropPromotedBangs já não vê a
    // promoção que o prelúdio fez, e o `!` que sobrava dava um aviso de non-null desnecessário; esse
    // cartão fica como antes, refeito pela chave. Limite escrito na m4-importador-1-1-49.)
    final bangs = RegExp(r'[\w)\]]!(?!=)');
    final refreshable = !loads && sub.updates.isNotEmpty && !readsPrelude && !sub.updates.any(bangs.hasMatch);
    if (refreshable) b.writeln('    void updateCard() {');
    final ind = loads || refreshable ? '      ' : '    ';
    for (final u in sub.updates) {
      b.writeln('$ind${sub.adaptCode(u).replaceAll('\n', '\n$ind')}');
    }
    if (refreshable) {
      b
        ..writeln('    }')
        ..writeln('    updateCard();');
    }
    if (loads) {
      b.writeln('    }');
      for (final f in loaderFns) {
        b.writeln('    $f');
      }
      b.writeln('    _updateTexts();');
      for (final c in sub.loaderCalls) {
        b.writeln('    $c // o cartão carrega os dados dele');
      }
    }
    void events(Map<String, Object?> n) {
      final ev = (n['events'] as Map?)?.cast<String, String>() ?? const {};
      for (final e in ev.entries) {
        final body = sub.handlers[e.value];
        if (body != null) {
          b.writeln('    ${fieldName(n['name']! as String)}.${lowerFirst(e.key)} = (sender) ${sub.adaptCode(body)};');
        }
      }
      for (final k in (n['children'] as List? ?? const []).cast<Map<String, Object?>>()) {
        events(k);
      }
    }

    events(m);
    for (final l in sub.createLines) {
      b.writeln('    ${sub.adaptCode(l)}');
    }
    if (refreshable || (loads && !readsPrelude)) {
      b.writeln('    _refreshers[${fieldName(m['name']! as String)}] = updateCard;');
    }
    b
      ..writeln('    return ${fieldName(m['name']! as String)};')
      ..write('  }');
    // Com dados próprios, o cartão refaz-se a si mesmo (updateCard), não ao formulário.
    final code = loads ? _dropUnread(b.toString().replaceAll(RegExp(r'\b_updateTexts\b'), 'updateCard')) : b.toString();
    cardCode.add(code);
    // Para as chaves das listas e dos cartões que o usam: o código dele e o que lê do contexto.
    cardBodies[fname] = code;
    final finder = _AmbientFinder((n) => fonte(n, _Grau.escopo, onde: 'chave', avisa: false));
    for (final n in [...prelude, ...reads]) {
      n.accept(finder);
    }
    cardReads[fname] = finder.found;
    if (finder.recusou) chaveRecusada.add(fname);
    return fname;
  }

  /// Um widget sem estado do ficheiro → função de cartão com os parâmetros do construtor
  /// (`_SeriesHeader({required this.series})` → `_cardSeriesHeader({required Series series})`).
  ///
  /// [row]: o cartão está numa linha ou num Wrap (a variante `…Row`, convertida como filho de uma
  /// linha: uma coluna de textos fica com a largura do conteúdo, como no Flutter, e não com 360).
  String? _cardForClass(ClassDeclaration cls, {bool row = false}) {
    final className = cls.namePart.typeName.lexeme;
    final name = row ? '$className#row' : className;
    if (cards.containsKey(name)) return cards[name];
    // StatelessWidget, ou StatefulWidget cujo State não guarda nada (sem campos nem outros
    // métodos além do build): o build do State usa widget.x, que no cartão é o parâmetro x.
    var buildCls = cls;
    final sup = cls.extendsClause?.superclass.name.lexeme;
    if (sup == 'StatefulWidget') {
      final st = local.values.where((c) {
        final s = c.extendsClause?.superclass;
        final arg = s?.typeArguments?.arguments.firstOrNull;
        return s?.name.lexeme == 'State' && arg is NamedType && arg.name.lexeme == className;
      }).firstOrNull;
      if (st == null ||
          st.body.members.any((m) => m is FieldDeclaration || (m is MethodDeclaration && m.name.lexeme != 'build'))) {
        return null;
      }
      buildCls = st;
    } else if (sup != 'StatelessWidget') {
      return null;
    } else if (cls.body.members.any((m) => m is MethodDeclaration && !m.isStatic && m.name.lexeme != 'build')) {
      // Métodos e getters além do build (elevationCards(…)): o cartão não os teria; uma
      // moldura leva a classe toda.
      return null;
    }
    final build = buildCls.body.members
        .whereType<MethodDeclaration>()
        .where((m) => m.name.lexeme == 'build')
        .firstOrNull;
    final body = build?.body;
    Expression? root;
    var prelude = <Statement>[];
    if (body is ExpressionFunctionBody) {
      root = body.expression;
    } else if (body is BlockFunctionBody) {
      final st = body.block.statements;
      if (st.isEmpty || st.last is! ReturnStatement || st.take(st.length - 1).any(_returnsEarly)) {
        return null; // returns antecipados: fica num TWidgetHost
      }
      root = (st.last as ReturnStatement).expression;
      prelude = st.take(st.length - 1).toList();
    }
    if (root == null) return null;
    // Parâmetros: os do construtor, com o tipo dos campos (this.x → Tipo x); sem a key.
    final fieldTypes = {
      for (final f in cls.body.members.whereType<FieldDeclaration>())
        for (final v in f.fields.variables) v.name.lexeme: f.fields.type == null ? 'dynamic' : text(f.fields.type!),
    };
    final ctor = cls.body.members.whereType<ConstructorDeclaration>().where((c) => c.name == null).firstOrNull;
    final pos = <String>[], opt = <String>[], named = <String>[];
    for (final fp in ctor?.parameters.parameters ?? const <FormalParameter>[]) {
      // (analyzer 14: o valor por omissão está em defaultClause; não há DefaultFormalParameter)
      final dc = fp.defaultClause;
      final def = dc == null ? '' : ' = ${text(dc.value)}';
      String? decl;
      if (fp is FieldFormalParameter) {
        decl = '${fieldTypes[fp.name.lexeme] ?? 'dynamic'} ${fp.name.lexeme}$def';
      } else if (fp is RegularFormalParameter) {
        decl = text(fp).replaceFirst(RegExp(r'^required\s+'), ''); // já traz o tipo e o valor por omissão
      }
      if (decl == null) continue; // super.key
      if (fp.isNamed) {
        named.add('${fp.isRequiredNamed ? 'required ' : ''}$decl');
      } else if (fp.isOptionalPositional) {
        opt.add(decl);
      } else {
        pos.add(decl);
      }
    }
    final params = [
      ...pos,
      if (opt.isNotEmpty) '[${opt.join(', ')}]',
      if (named.isNotEmpty) '{${named.join(', ')}}',
    ].join(', ');
    final fname = '_card${className.replaceAll('_', '')}${row ? 'Row' : ''}';
    // (a barreira de INTEGRIDADE, m4-importador-1-2-33: os parâmetros e os campos estáticos que o
    // cartão copia; sem cartão, o widget fica num TWidgetHost, que tem a barreira dele)
    if (ctor != null && !integro(ctor.parameters, onde: className)) return null;
    for (final f in cls.body.members.whereType<FieldDeclaration>().where((f) => f.isStatic)) {
      if (!integro(f, onde: className)) return null;
    }
    cards[name] = fname; // antes de converter: evita ciclos
    _inlining.add(className);
    final ok = _cardFunction(
      fname,
      params,
      root,
      prelude: prelude,
      nullable: {
        for (final e in fieldTypes.entries)
          if (e.value.endsWith('?')) e.key,
      },
      row: row,
    );
    _inlining.remove(className);
    if (ok == null) {
      cards.remove(name);
    } else {
      for (final f in cls.body.members.whereType<FieldDeclaration>().where((f) => f.isStatic)) {
        cardStatics.add(text(f));
      }
    }
    return ok;
  }

  /// `for (final s in itens) X` e `...itens.map((s) => X)` → um painel "Lista" que o
  /// _updateTexts enche com um cartão por item. null se não se souber converter.
  ///
  /// Também `for (var i = 0; i < n; i++) X` (um cartão por índice) e, quando os filhos não são
  /// uma lista escrita, `children: itens.map((s) => X).toList()`. [wrap]: o pai é um Wrap (os
  /// itens mudam de linha); [spacing]: o `spacing:` do pai, que também vale entre os itens.
  Map<String, Object?>? _listOf(CollectionElement el, bool row, {bool wrap = false, double? spacing}) {
    String? v, iter, vType;
    String? count; // for (var i = 0; i < count; i++): o ciclo é por índice
    Expression? iterExpr, countExpr;
    Expression? item;
    CollectionElement? itemEl; // corpo que não é um só widget: ...[A, B] / if (c) A else B
    final destructure = <String>[]; // for (final (c, link) in contactos) → final (c, link) = entry;
    if (el is ForElement && _indexedFor(el) != null) {
      (v, count) = _indexedFor(el)!;
      countExpr = ((el.forLoopParts as ForPartsWithDeclarations).condition! as BinaryExpression).rightOperand;
      vType = 'int';
      if (el.body is Expression) {
        item = el.body as Expression;
      } else if (_mappable(el.body)) {
        itemEl = el.body;
      }
    } else if (el is ForElement &&
        (el.forLoopParts is ForEachPartsWithDeclaration || el.forLoopParts is ForEachPartsWithPattern)) {
      final parts = el.forLoopParts;
      if (parts is ForEachPartsWithDeclaration) {
        v = parts.loopVariable.name.lexeme;
        iter = text(parts.iterable);
        iterExpr = parts.iterable;
        final lt = parts.loopVariable.type;
        vType = lt == null ? null : text(lt);
      } else if (parts is ForEachPartsWithPattern) {
        v = 'entry';
        iter = text(parts.iterable);
        iterExpr = parts.iterable;
        destructure.add('final ${text(parts.pattern)} = entry;');
      }
      if (el.body is Expression) {
        item = el.body as Expression;
      } else if (_mappable(el.body)) {
        itemEl = el.body;
      }
    } else if (el is SpreadElement || el is Expression) {
      var x = el is SpreadElement ? el.expression : el as Expression;
      if (x is MethodInvocation && x.methodName.name == 'toList' && x.target != null) x = x.target!;
      if (x is MethodInvocation && x.methodName.name == 'map' && x.target != null) {
        final fn = x.argumentList.arguments.firstOrNull;
        final fe = fn is FunctionExpression ? fn : null;
        final ps = fe?.parameters?.parameters ?? const [];
        if (fe != null && ps.length == 1 && fe.body is ExpressionFunctionBody) {
          v = ps.single.name?.lexeme;
          iter = text(x.target!);
          iterExpr = x.target;
          final pt = ps.single is RegularFormalParameter ? (ps.single as RegularFormalParameter).type : null;
          vType = pt == null ? null : text(pt);
          item = (fe.body as ExpressionFunctionBody).expression;
        }
      }
    }
    if (v == null || (iter == null && count == null) || (item == null && itemEl == null)) return null;
    // Numa linha (Row, Wrap) cada item tem a largura do conteúdo. Um item que é um de vários
    // vira um painel de estados, que tem largura fixa: os botões de um Wrap ficavam um por
    // linha (o grupo de links da Música de uma app real), e os botões perdiam a legenda. Fica num
    // host, nas três formas: por índice, `children: xs.map(…)` e `for (final x in xs)`.
    if (row && _oneOfSeveral(item ?? itemEl!)) return null;
    // O espaço entre os itens: o `spacing:` do pai; senão o que os itens têm no original.
    // (sem nada que o diga, 0: no Flutter os itens de um `for` são filhos da lista onde está, sem
    // espaço próprio; o 8 de omissão dava +8 entre cada estudo e cada membro, numa app real)
    final gap = spacing ?? (item == null ? null : _itemGap(item)) ?? 0;
    String? call;
    final c = item == null ? null : _call(item);
    final cls = c == null ? null : local[c.$1];
    // O texto do ciclo vai para o _updateTexts pela barreira do texto-fonte (o iterável, o limite e os
    // argumentos do cartão); recusado, a lista fica vazia, como no desenho.
    var passa = (iterExpr == null || fonte(iterExpr, _Grau.escopo, onde: 'lista ($v)') != null) &&
        (countExpr == null || fonte(countExpr, _Grau.escopo, onde: 'lista ($v)') != null);
    if (cls != null && destructure.isEmpty) {
      final ca = c!.$3;
      final argsCod = passa ? fonteArgs(ca, onde: 'lista ($v)', semKey: true) : null;
      passa = argsCod != null;
      final args = argsCod ?? '';
      final fname = _cardForClass(cls, row: row || wrap);
      if (fname != null) {
        call = '$fname($args)';
      } else if (!_usesBranchVar(text(c.$3))) {
        // Cada item com estado próprio: uma moldura por item (_MemberCard por membro).
        final frame = _frameForClass(cls);
        if (frame != null) call = '$frame($_formRef${args.isEmpty ? '' : ', $args'})';
      }
    }
    if (call == null) {
      final fname = '${inCard ? '' : '_'}item${++_items}'; // num cartão é uma função local
      final ok = item != null
          ? _cardFunction(
              fname,
              '${vType ?? _elementType(iterExpr)} $v',
              item,
              preludeCode: destructure,
              row: row || wrap,
              styles: localStyles,
            )
          : _cardFrom(
              fname,
              '${vType ?? _elementType(iterExpr)} $v',
              (sub) => sub._rowHostRoot(sub._elementMap(itemEl!, row, gap: _whole(gap)), row || wrap),
              preludeCode: destructure,
              reads: [itemEl!],
              styles: localStyles,
            );
      if (ok == null) return null;
      _keepItemLocal();
      call = '$fname($v)';
    }
    // Chave: os próprios itens (só se refaz a lista quando eles mudam); se os itens leem o estado,
    // refaz-se sempre.
    final fn = RegExp(r'^(\w+)\(').firstMatch(call)?[1];
    if (count != null) {
      // Por índice: a chave é a coleção de `x.length` (como no ListView.builder), mais o que o
      // item lê; com outro limite (um número, uma conta) refaz-se sempre.
      final countSrc = RegExp(r'^([\w.!?]+)\.length$').firstMatch(count)?[1];
      return _listPanel(
        passa ? 'for (var $v = 0; $v < $count; $v++) $call' : null,
        row,
        key: countSrc == null || fn == null ? null : _listKey(fn, 'k', countSrc, args: cls == null ? null : c?.$3),
        hint: count.replaceFirst(RegExp(r'\.length$'), ''),
        gap: gap,
        wrap: wrap,
      );
    }
    // (o item é um cartão chamado com argumentos: o que eles leem também conta)
    final key = fn == null ? '[for (final $v in $iter) $v]' : _listKey(fn, v, iter!, args: cls == null ? null : c?.$3);
    return _listPanel(passa ? 'for (final $v in $iter) $call' : null, row, key: key, hint: iter!, gap: gap, wrap: wrap);
  }

  /// A altura do `SizedBox(height: N)` que o separatorBuilder devolve, ou null (outro separador).
  /// `ListView.builder` / `.separated` num TItemList (m4-importador-1-1-15, fatia 3): o corpo do
  /// itemBuilder convertido é o modelo do item (edita-se no designer); o `itemCount` vai para a
  /// lista (escrito, ou no _updateTexts); o que o item lê do índice (`items[i].nome`) vai para o
  /// `onItem`, com `item['Nome']` no lugar do componente e `final i = item.index;`; o separador do
  /// `.separated` é o Gap (SizedBox com altura) ou a linha (Divider).
  /// null quando o modelo não cabe: o corpo tem eventos (os handlers precisariam do índice), um
  /// host, um cartão em código ou outra coisa no _updateTexts além de pôr valores nos componentes
  /// do modelo. Aí desfaz-se o que a conversão acrescentou, e fica a Lista de cartões em código.
  Map<String, Object?>? _itemList(
    Expression e,
    ArgumentList a,
    String ctor,
    Expression count,
    Expression itemExpr,
    List<Statement> itemPrelude,
    String? ctxName,
    String iName,
  ) {
    // (eventos: onTap, onPressed, onChanged…; sem converter, para não deixar métodos a meio)
    if (RegExp(r'\bon[A-Z]\w*\s*:').hasMatch(text(itemExpr))) return null;
    final sep = ctor == 'separated' ? _named(a, 'separatorBuilder') : null;
    final sepText = sep == null ? '' : text(sep);
    final divider = RegExp(r'\bDivider\(').hasMatch(sepText);
    final gap = sep == null || divider ? null : _separatorGap(sep);
    if (sep != null && !divider && gap == null) return null;
    final nUpdates = updates.length, nCreate = createLines.length, nTodos = todos.length;
    final nRoots = hostRoots.length;
    final nInitial = initialLines.length; // (N2 da Segurança: o initialData de um FutureBuilder do item)
    final src0 = src; // (LOW-1 do N4: o snapshot trocado de um FutureBuilder do item volta ao nome dele)
    final conv0 = converted, hosted0 = hosted, hostedWidgets0 = hostedWidgets;
    // (o que os builders do L3 registam também se desfaz: os campos, as trocas dos parâmetros e o que
    // o formulário ouve; sem isto o caminho de baixo convertia-os outra vez com outros nomes)
    final nExtra = extraMembers.length, stores0 = _storeConnectors;
    final subs0 = Map.of(_subs), blocs0 = Set.of(_blocTypes), watched0 = Map.of(watched);
    final services0 = Set.of(services);
    // (os cartões que a tentativa cria também se desfazem: sem isto, o caminho de baixo encontrava-os
    // na cache e já não contava os nós deles, o FormHome do testing_app 8 -> 3 convertidos)
    final cards0 = Map.of(cards), rowCards0 = {...rowCards}, statics0 = {...cardStatics};
    final bodies0 = Map.of(cardBodies), nCardCode = cardCode.length;
    // (m4-importador-1-3-41: o que um FutureBuilder do item regista também se desfaz, como no recuo da B1; e o
    // modelo não serve se o regista: o loader seria do formulário, com um só _fbData e o índice fora do item)
    final nLoaders = loaders.length, nLoaderCalls = loaderCalls.length, nStart = startLines.length;
    final types0 = Map.of(declaredTypes), handlers0 = Map.of(handlers);
    final m = conv(itemExpr);
    final added = updates.sublist(nUpdates);
    // Os componentes do modelo: nome no código (labelNome) → (Nome, TLabel).
    final parts = <String, (String, String)>{};
    void walk(Map<String, Object?> c) {
      parts[lowerFirst(c['name']! as String)] = (c['name']! as String, c['type']! as String);
      for (final k in (c['children'] as List?)?.cast<Map<String, Object?>>() ?? const <Map<String, Object?>>[]) {
        walk(k);
      }
    }

    walk(m);
    var events = false;
    void hasEvents(Map<String, Object?> c) {
      if ((c['events'] as Map?)?.isNotEmpty ?? false) events = true;
      for (final k in (c['children'] as List?)?.cast<Map<String, Object?>>() ?? const <Map<String, Object?>>[]) {
        hasEvents(k);
      }
    }

    hasEvents(m);
    final assigns = RegExp(r'^(\w+)\.\w+ = [^\n]*;$');
    final fits = hosted == hosted0 &&
        hostedWidgets == hostedWidgets0 &&
        createLines.length == nCreate &&
        loaders.length == nLoaders &&
        loaderCalls.length == nLoaderCalls &&
        startLines.length == nStart &&
        !events &&
        m['type'] != 'TWidgetHost' &&
        added.every((u) => parts.containsKey(assigns.firstMatch(u)?[1]));
    if (!fits) {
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
      handlers
        ..clear()
        ..addAll(handlers0);
      return null;
    }
    updates.length = nUpdates;
    converted++;
    final name = unique('ItemList');
    final list = lowerFirst(name);
    final n = _number(count);
    if (n == null) { if (fonte(count, _Grau.escopo, onde: '$list.itemCount') case final cod?) updates.add('$list.itemCount = $cod;'); }
    // (os itens leem o estado: a cada _updateTexts refazem-se os que se veem, como o ListView.builder
    // no setState; sem isto, um favorito marcado só aparecia quando o itemCount mudava)
    if (added.isNotEmpty || itemPrelude.isNotEmpty) updates.add('$list.refresh();');
    // As linhas do item, com o componente do item no lugar do campo: (item['LabelNome'] as TLabel).
    String inItem(String u) => u.replaceAllMapped(
      RegExp('(?<![\\w.\$])(${parts.keys.map(RegExp.escape).join('|')})(?![\\w\$])'),
      (x) => "(item['${parts[x[1]]!.$1}'] as ${parts[x[1]]!.$2})",
    );
    final body = [
      'final $iName = item.index;',
      if (ctxName != null && ctxName != '_' && ctxName != 'context') 'final $ctxName = context;',
      for (final s in itemPrelude) text(s),
      for (final u in added) inItem(u),
    ];
    if (added.isNotEmpty || itemPrelude.isNotEmpty) {
      createLines.add('$list.onItem = (item) {\n  ${body.join('\n  ')}\n};');
    }
    return {
      'type': 'TItemList',
      'name': name,
      'props': <String, Object?>{
        'ItemCount': ?(n == null ? null : _whole(n)),
        'Separator': divider ? 'isDivider' : (gap != null ? 'isGap' : 'isNone'),
        // (a altura do Divider escrita, ou os 16 dele)
        if (divider) 'SeparatorSize': _whole(_dividerHeight(sep!) ?? 16),
        if (gap != null) 'SeparatorSize': _whole(gap),
        'Padding': padding(_named(a, 'padding')) ?? 0,
        ..._paddingProps(_named(a, 'padding'), top: true),
        // (entre os itens de um .builder, o espaço do original: 0, ou 8 para um widget da app que pode
        // trazer a margem dele, como na Lista de cartões; no .separated é o do separador)
        'Gap': sep == null ? _whole(_itemGap(itemExpr) ?? 8) : 0,
        'AlignItems': 'faStretch',
      },
      'children': [m],
    };
  }

  /// A altura escrita no `Divider(height: h)` que um separatorBuilder devolve, ou null.
  num? _dividerHeight(Expression builder) {
    final body = builder is FunctionExpression ? builder.body : null;
    final x = body is ExpressionFunctionBody
        ? body.expression
        : (body is BlockFunctionBody && body.block.statements.lastOrNull is ReturnStatement
              ? (body.block.statements.last as ReturnStatement).expression
              : null);
    final c = x == null ? null : _call(x);
    return c == null || c.$1 != 'Divider' ? null : _number(_named(c.$3, 'height'));
  }

  double? _separatorGap(Expression? builder) {
    final sep = builder is FunctionExpression ? _returned(builder.body) : null;
    final c = sep == null ? null : _call(sep);
    if (c == null || c.$1 != 'SizedBox' || _named(c.$3, 'child') != null) return null;
    return _number(_named(c.$3, 'height'));
  }

  /// O item é um de vários: `if (c) A else B`, `c ? A : B`, ou um widget do ficheiro cujo build
  /// devolve um destes.
  bool _oneOfSeveral(CollectionElement el, [int depth = 0]) {
    if (el is IfElement) return true;
    if (el is! Expression || depth > 4) return false;
    final x = el.unParenthesized;
    if (x is ConditionalExpression) return true;
    final cls = local[_call(x)?.$1];
    final build = cls?.body.members.whereType<MethodDeclaration>().where((m) => m.name.lexeme == 'build').firstOrNull;
    final root = build == null ? null : _returned(build.body);
    return root != null && _oneOfSeveral(root, depth + 1);
  }

  /// `for (var i = 0; i < n; i++)`: (a variável, o limite). null se o ciclo não for assim.
  (String, String)? _indexedFor(ForElement el) {
    final parts = el.forLoopParts;
    if (parts is! ForPartsWithDeclarations) return null;
    final vs = parts.variables.variables;
    final cond = parts.condition;
    if (vs.length != 1 || parts.updaters.length != 1 || cond is! BinaryExpression) return null;
    final i = vs.single.name.lexeme;
    final init = vs.single.initializer;
    final left = cond.leftOperand;
    final up = text(parts.updaters.single).replaceAll(' ', '');
    if (init == null || text(init) != '0') return null;
    if (cond.operator.lexeme != '<' || left is! SimpleIdentifier || left.name != i) return null;
    if (up != '$i++' && up != '++$i') return null;
    // (o limite não pode depender do índice)
    if (RegExp('\\b${RegExp.escape(i)}\\b').hasMatch(text(cond.rightOperand))) return null;
    return (i, text(cond.rightOperand));
  }

  /// O espaço que os itens de uma lista têm entre si no original, quando se sabe: 0 (os filhos
  /// de uma coluna, de uma linha ou de um ListView ficam encostados), 8 se cada item é um Card
  /// (a margem de 4 que o Card tem à volta). null = não se sabe (um widget da app de outro
  /// ficheiro, que pode trazer a sua margem): fica o espaço de omissão da Lista.
  double? _itemGap(Expression item, [int depth = 0]) {
    final c = _call(item);
    if (c == null || depth > 4) return null;
    final (type, ctor, a) = c;
    // (o espaço entre cartões é a Margin de cada um: 4 de cada lado por omissão)
    if (type == 'Card') return ctor != null ? null : 0;
    // Uma caixa sem margem: os itens ficam encostados.
    if (type == 'Container' && ctor == null && _named(a, 'margin') == null) return 0;
    // À volta de um filho, sem margem própria: conta o filho.
    if (const {
      'Padding',
      'InkWell',
      'GestureDetector',
      'Semantics',
      'Dismissible',
      'Tooltip',
      'SliverToBoxAdapter',
    }.contains(type)) {
      final child = _named(a, 'child');
      return child == null ? 0 : _itemGap(child, depth + 1);
    }
    if (const {
      'ListTile',
      'CheckboxListTile',
      'SwitchListTile',
      'RadioListTile',
      'Text',
      'Icon',
      'TextButton',
      'ElevatedButton',
      'FilledButton',
      'OutlinedButton',
      'IconButton',
      'Row',
      'Column',
      'Wrap',
      'SizedBox',
      'Divider',
      'Chip',
      'ActionChip',
      'FilterChip',
      'ChoiceChip',
      'InputChip',
      'Expanded',
      'Flexible',
    }.contains(type)) {
      return 0;
    }
    // Um widget do ficheiro: conta o que o build dele devolve.
    final cls = local[type];
    final build = cls?.body.members.whereType<MethodDeclaration>().where((m) => m.name.lexeme == 'build').firstOrNull;
    final root = build == null ? null : _returned(build.body);
    return root == null ? null : _itemGap(root, depth + 1);
  }

  /// O painel "Lista" enchido no _updateTexts com `[<for>]` (um cartão por item). [key] = os
  /// dados de que a lista depende (null = refaz sempre). [gap]: o espaço entre os itens (null =
  /// o de omissão, 8). [wrap]: os itens mudam de linha, como no Wrap onde estavam. [forClause] null:
  /// o texto do ciclo não passou a barreira do texto-fonte, e o painel fica vazio, como no desenho.
  Map<String, Object?> _listPanel(
    String? forClause,
    bool row, {
    String? key,
    String hint = '',
    double? gap,
    bool wrap = false,
  }) {
    final name = unique('Lista${_capName(hint)}', bare: _capName(hint).isNotEmpty);
    // (com a chave, os itens refrescam-se quando um muda por dentro, `item.feito = true; setState(…)`:
    // a chave compara-os um a um e fica igual; MEDIUM da Segurança, m4-importador-1-1-49)
    if (forClause != null) {
      updates.add(
        '_put(${lowerFirst(name)}, ${key == null ? 'null' : _versioned(key)}, () => [$forClause]${key == null ? '' : ', refresh: true'});',
      );
    }
    return {
      'type': 'TFlowPanel',
      'name': name,
      'props': {
        'Padding': 0,
        // (inteiro quando o é: 8, não 8.0)
        'Gap': gap == null ? 8 : (gap == gap.truncateToDouble() ? gap.toInt() : gap),
        // (num Wrap, os itens de cada linha ficam em cima, como os filhos do próprio Wrap)
        'AlignItems': wrap ? 'faStart' : 'faStretch',
        'Width': 360,
        if (row) 'Direction': 'fdRow',
        if (wrap) 'Wrap': true,
        if (wrap && _runSpacing != null) 'RunGap': _whole(_runSpacing!),
      },
      'children': <Map<String, Object?>>[],
    };
  }

  /// Um elemento de uma lista de filhos que se sabe pôr como componente: um widget,
  /// `...[A, B]` (vira um grupo) ou um if/else desses. Os `for` ficam de fora.
  bool _mappable(CollectionElement el) =>
      el is Expression ||
      // um for dentro de um grupo/else (secções com os estudos, contactos, histórico)
      _listable(el) ||
      (el is SpreadElement &&
          el.expression is ListLiteral &&
          (el.expression as ListLiteral).elements.every(_mappable)) ||
      // if (x case final y?) declara uma variável para o ramo: não é uma condição de Visible.
      (el is IfElement &&
          el.caseClause == null &&
          _mappable(el.thenElement) &&
          (el.elseElement == null || _mappable(el.elseElement!)));

  /// [gap]: o Gap do painel onde o elemento fica. Os filhos de um `...[A, B]` são, no Flutter,
  /// filhos dessa coluna: o grupo leva o mesmo espaço (sem ele ficava o 8 do TFlowPanel).
  /// [cross]: o AlignItems desse painel. Numa coluna que não estica, o grupo fica com a largura
  /// dela (alTop) e alinha os filhos como ela (sem isto ficava com os 360 do Width, e um texto lá
  /// dentro partia as linhas aí: a prévia dos Avisos a 1280 px).
  Map<String, Object?> _elementMap(CollectionElement el, bool row, {Object? gap, Object? cross}) {
    if (el is Expression) return conv(el, row: row);
    if (el is ForElement) return _listOf(el, row) ?? _hostElement(el, row);
    if (el is SpreadElement) {
      converted++;
      final narrow = !row && cross != null && cross != 'faStretch';
      final props = <String, Object?>{
        'Padding': 0,
        'AlignItems': narrow ? cross : 'faStretch',
        'Width': 360,
        if (row) 'Direction': 'fdRow',
        'Gap': ?gap,
        if (narrow) 'Align': 'alTop',
      };
      final kids = _children(el.expression, row, props);
      return {'type': 'TFlowPanel', 'name': unique('Grupo'), 'props': props, 'children': kids};
    }
    final i = el as IfElement;
    return _branchPanel(
      [
        (text(i.expression), () => _elementMap(i.thenElement, row)),
        if (i.elseElement != null) (null, () => _elementMap(i.elseElement!, row)),
      ],
      row: row,
      hint: _condHint(i.expression),
      recusado: fonte(i.expression, _Grau.escopo, onde: 'condição de um ramo') == null,
    );
  }

  /// Converte um widget. [row]: está dentro de uma linha. Uma caixa com uma medida infinita ocupa o
  /// pai no componente que sair dela (ver [_fillParent]).
  Map<String, Object?> conv(Expression e, {bool row = false, bool expandidoNaLinha = false}) {
    final m = _convWidget(e, row: row, expandidoNaLinha: expandidoNaLinha);
    _layoutSeenConv(this, e, m); // (a B1 do LayoutBuilder: flutter_import_layout.dart)
    final fill = _fillsParent.remove(e);
    if (fill != null) _fillParent(m, fill);
    return m;
  }

  Map<String, Object?> _convWidget(Expression e, {required bool row, required bool expandidoNaLinha}) {
    if (e is ParenthesizedExpression) {
      return conv(e.expression, row: row, expandidoNaLinha: expandidoNaLinha);
    }
    // Uma lista de widgets (o ramo de um `List<Widget> body` escolhido por ifs): um grupo.
    if (e is ListLiteral) {
      converted++;
      final props = <String, Object?>{
        'Padding': 0,
        'AlignItems': 'faStretch',
        'Width': 360,
        if (row) 'Direction': 'fdRow',
        // (os filhos da lista entram, no Flutter, na lista onde ela é espalhada, `...body`: sem
        // espaço próprio; com o 8 de omissão do TFlowPanel ficavam afastados, os Avisos de
        // uma app real. Antes dos filhos, para um `if (c) ...[ ]` lá dentro herdar o 0.)
        'Gap': 0,
      };
      final kids = _children(e, row, props);
      return {'type': 'TFlowPanel', 'name': unique('Grupo'), 'props': props, 'children': kids};
    }
    // a ? X : Y → dois componentes, cada um à vista no seu caso.
    if (e is ConditionalExpression) return _branches(_ternary(e), row: row);
    // Variável do build escolhida por ifs (Widget body; if (…) body = …).
    if (e is SimpleIdentifier && branchVars.containsKey(e.name)) {
      // Dentro de um ramo que a embrulha em si mesma (bar = Moldura(child: bar)), `bar` é o
      // valor inicial; converter outra vez os ramos não acabava.
      final initial = selfWrapped[e.name];
      if (initial != null && _expanding.contains(e.name)) return conv(initial, row: row);
      _expanding.add(e.name);
      try {
        return _branches(branchVars[e.name]!, row: row, hint: e.name);
      } finally {
        _expanding.remove(e.name);
      }
    }
    // Um espaçador numa constante de topo da app (`colDivider`, ver [spacerConsts]): o SizedBox.
    if (e is SimpleIdentifier && !localWidgets.containsKey(e.name)) {
      final h = cardWidgets['${e.name}#sizedH'], w = cardWidgets['${e.name}#sizedW'];
      if (h != null || w != null) {
        final box = h != null ? 'height: ${_whole(h)}' : 'width: ${_whole(w!)}';
        final decl = parseString(content: 'final x = SizedBox($box);').unit.declarations.single;
        return conv((decl as TopLevelVariableDeclaration).variables.variables.single.initializer!, row: row);
      }
    }
    // Um widget guardado numa variável do build (final content = Padding(…)): converte-se o
    // valor dela, no sítio onde é usada.
    if (e is SimpleIdentifier && localWidgets.containsKey(e.name) && !_inlining.contains('var:${e.name}')) {
      _inlining.add('var:${e.name}');
      inlinedWidgets.add(e.name);
      final m = conv(localWidgets[e.name]!, row: row);
      _inlining.remove('var:${e.name}');
      return m;
    }
    // Um método do ecrã (ou uma função local do build) que devolve um Widget: um cartão em
    // código, montado no _updateTexts.
    final localFn = e is MethodInvocation && e.target == null ? localFns[e.methodName.name] : null;
    if (e is MethodInvocation && e.target == null && (methods.containsKey(e.methodName.name) || localFn != null)) {
      // (numa linha ou num Wrap, a variante para uma linha, com a largura do conteúdo: os KPI do
      // _BaseCartao de uma app real, `Widget k(…) => Column(…)` num Wrap, ficavam um por linha)
      final preenche = row && _cartaoEmExpandedHorizontal(e);
      final linhaSolta = row && !preenche;
      final fname = localFn != null
          ? _cardForLocalFn(localFn, row: linhaSolta)
          : _cardForMethod(methods[e.methodName.name]!, row: linhaSolta);
      if (fname != null) {
        final name = unique('Cartao${_capName(e.methodName.name)}', bare: true);
        // (os argumentos vão para o _updateTexts pela barreira do texto-fonte; recusado um, o painel
        // fica vazio, como no desenho)
        if (fonteArgs(e.argumentList, onde: '${lowerFirst(name)} (argumentos)') case final args?) {
          final alinhar = preenche ? '..align = TAlign.alClient' : '';
          updates.add(
            '_put(${lowerFirst(name)}, ${_versioned(_cardKey(fname, e.argumentList))}, () => [$fname($args)$alinhar]'
            '${_mutableArgs(e.argumentList) ? ', refresh: true' : ''});',
          );
        }
        return {
          'type': 'TFlowPanel',
          'name': name,
          'props': {
            'Padding': 0,
            'AlignItems': 'faStretch',
            'Width': 360,
            if (row) ...{'Direction': 'fdRow', 'ContentWidth': true},
            // (numa coluna, um cartão com uma linha no topo enche a largura: ver [rowCards])
            if (!row && rowCards.contains(fname)) 'Align': 'alTop',
          },
          'children': <Map<String, Object?>>[],
        };
      }
    }
    final c = _call(e);
    if (c == null) return host(e);
    final (type, ctor, a) = c;
    Expression? arg(String n) => _named(a, n);
    final tituloAlternado = type == 'SwitchListTile' && ctor == null ? _tituloAlternadoDoSwitch(arg('title')) : null;

    switch ((type, ctor)) {
      case ('Column', null) || ('Row', null) || ('Wrap', null):
        converted++;
        final isRow = type != 'Column';
        final cross = _enumValue(arg('crossAxisAlignment'));
        final props = <String, Object?>{
          'Direction': isRow && type == 'Row' ? 'fdRow' : (type == 'Wrap' ? 'fdRow' : 'fdColumn'),
          if (type == 'Wrap') 'Wrap': true,
          // O Wrap do Flutter muda de linha na largura que lhe dão (e fica com a da linha mais
          // larga); com os 360 de omissão mudava antes, e os chips do material_3_demo/FormChips
          // passavam para a linha de baixo a 1280 px (+58). Fica com a largura do conteúdo, até à
          // do sítio. (Numa linha não: ali a largura do sítio não tem limite.)
          if (type == 'Wrap' && !row) 'ContentWidth': true,
          'Padding': 0,
          'AlignItems': switch (cross) {
            'stretch' => 'faStretch',
            'start' || 'baseline' => 'faStart',
            'end' => 'faEnd',
            // (o Wrap, sem crossAxisAlignment, põe os filhos de cada linha em cima, não ao
            // centro: no _Resumo de uma app real, os KPI de duas linhas desciam 8 px para o centro da
            // linha do de três)
            null when type == 'Wrap' => 'faStart',
            _ => isRow ? 'faStretch' : 'faCenter', // numa linha, faStretch = ao centro
          },
          'Width': 360,
        };
        // O que sobra no sentido em que os filhos fluem (`mainAxisAlignment` da Row e da Column,
        // `alignment` do Wrap): o Justify. Só conta onde o painel é maior do que o conteúdo, como
        // no Flutter. Uma Column com `mainAxisSize: min` fica do tamanho dos filhos: não leva.
        final mainName = type == 'Wrap' ? 'alignment' : 'mainAxisAlignment';
        final shrinks = type == 'Column' && _enumValue(arg('mainAxisSize')) == 'min';
        switch (_enumValue(arg(mainName))) {
          case 'center' when !shrinks:
            props['Justify'] = 'fjCenter';
          case 'end' when !shrinks:
            props['Justify'] = 'fjEnd';
          case 'spaceBetween' when !shrinks:
            props['Justify'] = 'fjSpaceBetween';
          // (o espaço também nas pontas: metade no spaceAround, igual no spaceEvenly; o TFlowPanel tem-nos
          // desde a m4-importador-1-2-28. Antes ficavam ao início, com uma nota: m4-importador-1-2-35)
          case 'spaceAround' when !shrinks:
            props['Justify'] = 'fjSpaceAround';
          case 'spaceEvenly' when !shrinks:
            props['Justify'] = 'fjSpaceEvenly';
        }
        // (também uma constante de topo, `spacing: smallSpacing`: com o _number ficava Gap 0, e as
        // linhas de chips do material_3_demo/FormChips ficavam 10 px mais juntas)
        final spacing = _numC(arg('spacing'));
        // O espaço entre as linhas de um Wrap (`runSpacing:`) é outro: o RunGap. Sem ele escrito
        // fica o -1 do RunGap, o Gap, como antes. (m4-importador-1-1-3: os KPI do _BaseCartao e do
        // _Resumo de uma app real, spacing 28/32 e runSpacing 10/12, desciam 18 e 20 px na 2.ª linha)
        final runSpacing = type == 'Wrap' ? _numC(arg('runSpacing')) : null;
        if (runSpacing != null) props['RunGap'] = _whole(runSpacing);
        final outer = _spacing, outerRun = _runSpacing;
        _spacing = spacing;
        _runSpacing = runSpacing;
        final kids = _children(arg('children'), isRow, props);
        _spacing = outer;
        _runSpacing = outerRun;
        // Sem `spacing:` nem espaçadores que virem Gap, os filhos de uma Row/Column ficam
        // encostados: tem de ir Gap 0 escrito, senão vale o do TFlowPanel (8) e uma linha de
        // colunas com larguras à medida deixa de caber ("RenderFlex overflowed").
        props['Gap'] = spacing ?? props['Gap'] ?? 0;
        // Uma coluna só de campos de texto: no Flutter um campo enche a coluna, alinhe ela os
        // filhos como alinhar. Com os 360 de omissão numa coluna que não estica, os campos de
        // um login ficavam com 360 em vez da largura da coluna. Estica-os (com outro filho que
        // não enche, um botão ao centro, fica como estava).
        if (type == 'Column' && props['AlignItems'] != 'faStretch') {
          bool spacer(Map<String, Object?> k) =>
              k['type'] == 'TPanel' && (k['name'] as String? ?? '').startsWith('Spacer') && k['children'] == null;
          final fields = kids.where((k) => !spacer(k)).toList();
          if (fields.isNotEmpty && fields.every((k) => k['type'] == 'TEdit' || k['type'] == 'TMemo')) {
            props['AlignItems'] = 'faStretch';
          } else {
            // Com outros filhos: cada campo sem largura própria (os 360 de omissão), sozinho ou
            // numa caixa de um filho só à volta dele (um Padding), enche a largura da coluna
            // (alTop), como o TextField no Flutter. Com os 360 de omissão, a 1280 px o texto de
            // ajuda partia-se em duas linhas (a Senha de uma app real).
            bool field(Map<String, Object?> k) {
              final p = k['props'] as Map<String, Object?>?;
              if (p == null || (p['Width'] ?? 360) != 360 || p['Align'] != null) return false;
              // No TListTile Material só há Width quando a origem o pede, mesmo se for 360.
              if (k['type'] == 'TListTile' && p['Style'] != 'lsCupertino' && p.containsKey('Width')) return false;
              // (o ListTile e o Slider também enchem a coluna no Flutter: com os 360, a 1280 px o
              // título do SwitchListTile do _Controlos de uma app real partia-se em duas linhas)
              if (const {'TEdit', 'TMemo', 'TListTile', 'TTrackBar'}.contains(k['type'])) return true;
              final c = (k['children'] as List?)?.cast<Map<String, Object?>>();
              return k['type'] == 'TFlowPanel' &&
                  p['Direction'] != 'fdRow' &&
                  c != null &&
                  c.length == 1 &&
                  field(c.single);
            }

            for (final k in kids) {
              if (field(k)) (k['props']! as Map<String, Object?>)['Align'] = 'alTop';
            }
          }
        }
        // Uma coluna só de textos dentro de uma linha ou de um Wrap (o rótulo e o valor de um KPI):
        // no Flutter fica da largura do texto mais largo. Com os 360, os KPI de uma app real num Wrap
        // ficavam um por linha.
        bool wrapsText(Map<String, Object?> k) {
          final kp = k['props'] as Map<String, Object?>?;
          return k['type'] == 'TLabel' &&
              kp != null &&
              kp['WordWrap'] == true &&
              !kp.containsKey('AutoSize') &&
              !kp.containsKey('MaxLines') &&
              !kp.containsKey('Align');
        }
        // (com `crossAxisAlignment: stretch` escrito, os textos enchem a largura: fica como estava)
        if (row && type == 'Column' && cross != 'stretch' && kids.isNotEmpty && kids.every(wrapsText)) {
          for (final k in kids) {
            (k['props']! as Map<String, Object?>)['AutoSize'] = true;
          }
          props['ContentWidth'] = true;
          if (props['AlignItems'] == 'faStretch') props['AlignItems'] = 'faStart';
        }
        // Uma coluna de coisas estreitas (botões de ícone, ícones, interruptores) dentro de uma
        // linha: no Flutter fica da largura do filho mais largo. Com os 360 de omissão, quatro
        // colunas lado a lado já não cabiam ("RenderFlex overflowed by 640 pixels").
        if (row && type == 'Column') {
          final widths = [
            for (final k in kids)
              if (k['type'] != 'TWidgetHost') ((k['props'] as Map<String, Object?>?)?['Width'] as num?) ?? 360,
          ];
          if (widths.isNotEmpty && widths.every((w) => w <= 120)) {
            props['Width'] = widths.reduce((x, y) => x > y ? x : y);
          }
        }
        // (m4-importador-1-1-48: uma coluna só de widgets da app numa linha, o SchemePreview)
        if (row && type == 'Column' && _directRowChild(e)) _hostColumnInRow(props, kids);
        // Row(spaceBetween) com dois filhos, o primeiro uma coluna (o nome e o valor à esquerda,
        // um botão à direita): no Flutter a coluna fica com a largura do conteúdo e o outro filho
        // encosta ao fim. Uma coluna do DartRAD tem largura fixa, e com os 360 de omissão mais o
        // outro filho a linha já não cabia ("RenderFlex overflowed … on the right"). Fica com o
        // que sobra, que dá as mesmas posições.
        if (type == 'Row' && _enumValue(arg('mainAxisAlignment')) == 'spaceBetween' && kids.length == 2) {
          final fp = kids.first['props'] as Map<String, Object?>?;
          if (kids.first['type'] == 'TFlowPanel' &&
              fp != null &&
              fp['Direction'] == 'fdColumn' &&
              fp['Width'] == 360 &&
              !fp.containsKey('Align') &&
              const {'faStart', 'faStretch'}.contains(fp['AlignItems'])) {
            fp['Align'] = 'alClient';
          }
        }
        return {'type': 'TFlowPanel', 'name': unique(isRow ? 'Row' : 'Column'), 'props': props, 'children': kids};

      // Os builders simples das bibliotecas de estado (L3): BlocBuilder<B, S>, Consumer<T> e
      // Selector<T, S> cuja árvore não escolhe pelo estado. A árvore passa a componentes; o
      // formulário ouve a fonte (o Bloc pelo listenStream, o ChangeNotifier pelo addListener, ver
      // [watched]) e os parâmetros do builder passam ao que ele tem (o estado ao campo). Ver
      // [_stateBuilder]. Numa moldura também (m4-importador-1-2-4: ela ouve pelo listenStream e pelo
      // listenTo dela, que o release() larga); num cartão fica como estava (um cartão é uma função,
      // sem o OnCreate nem o OnClose de um formulário).
      case ('BlocBuilder' || 'BlocConsumer' || 'Consumer' || 'Selector', null)
          when !inCard && _stateBuilder(type, e, a) != null:
        final sb = _stateBuilder(type, e, a)!;
        // (fatia B da m4-importador-1-4-4: o listener do BlocConsumer vê-se antes de mexer em nada; recusado, host)
        final ouvinte = type == 'BlocConsumer' ? _blocConsumerOuvinte(a) : null;
        if (type == 'BlocConsumer' && ouvinte == null) {
          return host(e, why: 'o listener do BlocConsumer usa o context ou não passa a barreira do texto-fonte');
        }
        final volta = estadoFoto();
        converted++;
        if (sb.bloc) _blocTypes.add(sb.source);
        watched.putIfAbsent(sb.source, () => '_${lowerFirst(sb.source)}');
        services.add(sb.source);
        _builderParams(sb.params);
        todos.add(
          'O `$type<${sb.source}…>` passou a componentes: o formulário ouve o `${sb.source}` e refaz os textos '
          'quando ele muda.',
        );
        // (uma variável guardada lida fora do ramo: tudo desfeito e o builder no host, fatia A da m4-importador-1-3-4)
        final sbm = stateTree(sb.l4, row);
        if (sbm != null) {
          if (ouvinte != null) _ouvintes.putIfAbsent(sb.source, () => []).add(ouvinte);
          return sbm;
        }
        volta();
        return host(e, why: 'uma variável do builder seria lida fora do ramo onde o Flutter a calculava');

      // Obx(() => árvore) do GetX simples (L3, condição 2): a árvore em componentes e o formulário
      // ouve o `.stream` de cada observável que ela lê (o runtime só recebe um Stream: não depende
      // do get). Sem os tipos resolvidos não se sabe que observáveis lê: fica no host, com nota.
      case ('Obx', null) when !inCard && !isFrame && _obx(a) != null:
        final ob = _obx(a)!;
        converted++;
        for (final r in ob.rx) {
          createLines.add('listenStream($r.stream, (_) => _updateTexts());');
        }
        todos.add(
          'O `Obx` passou a componentes: o formulário ouve ${ob.rx.map((r) => '`$r`').join(', ')} e refaz os '
          'textos quando mudam.',
        );
        return conv(ob.body, row: row);
      case ('Obx', null) when _hostable(e):
        if (resolved.rx.isEmpty) {
          todos.add(
            'O `Obx` ficou num host: sem os tipos resolvidos (o pub get da app) não se sabe que observáveis lê, '
            'e o runtime do DartRAD não depende do get.',
          );
        }
        return host(e);

      // StoreConnector<S, VM> simples (L3): o store lido do contexto no OnCreate, o vm num campo
      // refeito pelo converter a cada mudança do store (listenStream do onChange), e a árvore em
      // componentes. Ver [_storeConnector]. Numa moldura também (o formCreate dela corre no construtor,
      // com o context do formulário, e o listenStream dela larga-se no release()); num cartão não.
      case ('StoreConnector', null) when !inCard && _storeConnector(e, a) != null:
        final sc = _storeConnector(e, a)!;
        final volta = estadoFoto();
        _storeConnectors++;
        converted++;
        extraMembers
          ..add('late Store<${sc.state}> ${sc.store}; // era o store do StoreConnector (StoreProvider.of)')
          ..add('late ${sc.vmType} ${sc.vm}; // o que o converter do StoreConnector dá; refaz-se a cada mudança')
          // (o converter escreve-se uma só vez, num método, e corre uma vez ao abrir e uma por mudança)
          ..add('${sc.vmType} ${sc.vm}Of() => ${sc.convert}; // o converter do StoreConnector');
        final factory = (_named(a, 'converter') as FunctionExpression).body is BlockFunctionBody;
        if (factory) {
          createLines.add('_bindStore(StoreProvider.of<${sc.state}>(context, listen: false));');
        } else {
          createLines
            ..add('${sc.store} = StoreProvider.of<${sc.state}>(context, listen: false);')
            ..add('${sc.vm} = ${sc.vm}Of();')
            ..add('listenStream(${sc.store}.onChange, (_) {\n  ${sc.vm} = ${sc.vm}Of();\n  _updateTexts();\n});');
          todos.add(
            'O `StoreConnector<${sc.state}, ${sc.vmType}>` passou a componentes: o formulário lê o store do '
            'contexto (a app tem de o fornecer com um StoreProvider por cima) e refaz o vm e os textos quando ele muda.',
          );
        }
        _builderParams(sc.params);
        final scm = stateTree(sc.l4, row);
        if (scm != null) {
          if (factory) {
            _storeModel = 'StoreConnector<${sc.state}, ${sc.vmType}>';
            _addStoreBinding(sc.state, sc.store, sc.vm);
          }
          return scm;
        }
        volta();
        return host(e, why: 'uma variável do builder seria lida fora do ramo onde o Flutter a calculava');

      // ChangeNotifierProvider<_NowPlaying>(create: (_) => _NowPlaying(), child: …) no próprio ecrã:
      // o formulário cria o objeto, ouve-o e dá-o aos que o leem (as leituras passam ao campo e
      // os TWidgetHost recebem-no com .value). Nos cartões e molduras fica como estava.
      case ('ChangeNotifierProvider' || 'Provider' || 'ListenableProvider', null)
          when !inCard && !isFrame && arg('create') is FunctionExpression && arg('child') != null:
        final cr = arg('create')! as FunctionExpression;
        final crBody = cr.body;
        if (crBody is! ExpressionFunctionBody) return host(e);
        final targs = e is InstanceCreationExpression
            ? e.constructorName.type.typeArguments?.arguments
            : (e is MethodInvocation ? e.typeArguments?.arguments : null);
        final t = targs != null && targs.length == 1 ? text(targs.single) : _call(crBody.expression)?.$1;
        if (t == null || !RegExp(r'^_?[A-Z]\w*$').hasMatch(t)) return host(e);
        final field = '_${lowerFirst(t.replaceAll('_', ''))}';
        final p0 = cr.parameters?.parameters.firstOrNull?.name?.lexeme;
        var create = text(crBody.expression);
        if (p0 != null && p0 != '_') create = create.replaceAll(RegExp('\\b${RegExp.escape(p0)}\\b'), 'context');
        extraMembers
          ..add('late final $t $field; // era o $type da árvore: o formulário cria-o e dá-o a quem o lê')
          ..add('int ${field}Version = 0; // conta as mudanças do $field (chave dos cartões que o leem)');
        createLines
          ..add('$field = $create;')
          ..add('$field.addListener(() => ${field}Version++);')
          ..add('$field.addListener(_updateTexts); // quando muda, os textos refazem-se');
        _provide(t, type, field);
        todos.add(
          'O `$type<$t>` do ecrã passou a um campo `$field` do formulário: as leituras dele usam o '
          'campo e os TWidgetHost recebem-no por `.value`.',
        );
        return conv(arg('child')!, row: row);
      // Um widget do próprio ficheiro, debaixo do DefaultTabController, que o lê (`DefaultTabController.of` ou
      // `.maybeOf`): no nativo não há DefaultTabController por cima (o TPageControl faz as vezes dele) e a moldura
      // dele não abria («No DefaultTabController for TFrameDefaultTabControllerListener», material_ui/
      // tab_controller.1). Fica tudo num host, com o controlador (m4-importador-1-3-38).
      case ('DefaultTabController', null) when arg('child') != null && _hostable(e) && _readsTabController(arg('child')!):
        return host(e, why: 'um widget do ficheiro lê o DefaultTabController, que no nativo não existe');
      // DefaultTabController + TabBar(tabs: [Tab(text: …)]) + TabBarView(children: […]): um
      // TPageControl com um TTabSheet por aba (os títulos vêm da TabBar).
      case ('DefaultTabController', null) when arg('child') != null:
        final finder = _TabsFinder();
        arg('child')!.accept(finder);
        // A TabBar do Flutter reparte a largura pelas abas (se não desliza); uma barra da app
        // que a centra com uma largura máxima fica ao centro com essa largura.
        _tabsFill = finder.owner != null && !finder.scrollable;
        _tabBarMaxWidth = maxWidths[finder.owner];
        num? strip(String key) {
          final v = maxWidths['${finder.owner}#$key'];
          return v == null ? null : (v == v.truncateToDouble() ? v.toInt() : v);
        }

        // A altura das abas da TabBar do Flutter (sem a de uma barra da app medida): kTabHeight 46
        // só com texto ou só com ícone, kTextAndIconTabHeight 72 com os dois. (O TabBarHeight do
        // TPageControl é o das abas, sem os 2 do indicador: com 48, medido, o texto da página ficava
        // 2 abaixo.) Com os 28 de omissão, o que vinha por baixo subia 18 (a Música do padroes).
        final tabEls = finder.tabs?.elements.whereType<Expression>() ?? const <Expression>[];
        final iconAndText = tabEls.any((t) {
          final c = _call(t);
          return c != null &&
              c.$1 == 'Tab' &&
              _named(c.$3, 'icon') != null &&
              (_named(c.$3, 'text') != null || _named(c.$3, 'child') != null);
        });
        // (só a TabBar do Flutter, com Tab(…) sem altura própria: numa barra da app, ou com
        // `Tab(height: …)`, a altura é outra)
        final flutterTabs =
            finder.owner == 'TabBar' &&
            tabEls.isNotEmpty &&
            tabEls.every((t) {
              final c = _call(t);
              return c != null && c.$1 == 'Tab' && _named(c.$3, 'height') == null;
            });
        _tabStrip = {
          'TabBarMargin': ?strip('tabMargin'),
          'TabBarHeight': ?(strip('tabHeight') ?? (flutterTabs ? (iconAndText ? 72 : 46) : null)),
          'TabBarMarginTop': ?strip('tabTop'),
          'TabBarMarginBottom': ?strip('tabBottom'),
          // A Tab(icon:, text:) do Material 3 põe o ícone por cima do texto (o TPageControl põe-o à esquerda).
          if (iconAndText) 'TabIconPosition': 'tipTop',
        };
        _tabIcons = [
          for (final el in finder.tabs?.elements ?? const <CollectionElement>[])
            if (el is Expression) () {
              final tc = _call(el);
              return tc == null || tc.$1 != 'Tab' ? null : _iconName(_named(tc.$3, 'icon'));
            }(),
        ];
        _tabCaptions = [
          for (final el in finder.tabs?.elements ?? const <CollectionElement>[])
            if (el is Expression)
              () {
                final tc = _call(el);
                if (tc == null) return el;
                final tt = _named(tc.$3, 'text');
                if (tt != null) return tt;
                final tch = _named(tc.$3, 'child');
                final tcc = tch == null ? null : _call(tch);
                return tcc != null && tcc.$1 == 'Text'
                    ? _positional(tcc.$3, 0)
                    : (tc.$1 == 'Text' ? _positional(tc.$3, 0) : null);
              }(),
        ];
        // O separador em que abre (`initialIndex: 1` nos exemplos de abas do material_ui: sem ele o
        // TPageControl abria no 0, com a página e a cor do separador escolhido de outro). Só um inteiro
        // escrito; o de fora volta depois do filho (um DefaultTabController dentro de outro).
        final tabInitial0 = _tabInitial;
        final initial = arg('initialIndex');
        _tabInitial = initial is IntegerLiteral ? initial.value : null;
        // Sem páginas (TabBarView) lá dentro, o DefaultTabController fica à volta de cada host do filho: a
        // TabBar que fica num host procura-o por cima («No TabController for TabBar» no material_ui/tab_bar.3,
        // o Scaffold num host sem ele; m4-importador-1-3-38). Com páginas, o TPageControl faz as vezes dele.
        final hostWrap0 = _hostWrap;
        final tabsInner = arg('child')!;
        if (hostWrap0 == null && !text(tabsInner).contains('TabBarView')) {
          _hostWrap = text(e).replaceRange(tabsInner.offset - e.offset, tabsInner.end - e.offset, _hostChild);
        }
        final tabsChild = conv(tabsInner, row: row);
        _hostWrap = hostWrap0;
        _tabInitial = tabInitial0;
        return tabsChild;
      case ('TabBarView', null) when arg('children') is ListLiteral:
        converted++;
        final pages = (arg('children')! as ListLiteral).elements.whereType<Expression>().toList();
        final pc = unique('Abas', bare: true);
        final sheets = <Map<String, Object?>>[];
        for (var i = 0; i < pages.length; i++) {
          final capE = i < _tabCaptions.length ? _tabCaptions[i] : null;
          final lit = _string(capE);
          final sn = named('Aba', lit, from: capE);
          if (lit == null && capE != null) { if (fonte(capE, _Grau.escopo, onde: '${lowerFirst(sn)}.caption') case final cod?) updates.add('${lowerFirst(sn)}.caption = $cod;'); }
          final m = conv(pages[i]);
          (m['props']! as Map<String, Object?>)['Align'] = 'alClient';
          _fillSoft(m);
          final tabIcon = i < _tabIcons.length ? _tabIcons[i] : null;
          sheets.add({
            'type': 'TTabSheet',
            'name': sn,
            // (uma aba só com ícone não tem texto: sem o rótulo de reserva «Aba N», que o original não desenha)
            'props': <String, Object?>{'Caption': lit ?? (tabIcon != null && capE == null ? '' : 'Aba ${i + 1}'), 'Icon': ?tabIcon},
            'children': [m],
          });
        }
        return {
          'type': 'TPageControl',
          'name': pc,
          'props': <String, Object?>{
            'Width': 360,
            'Height': 480,
            if (_tabsFill) 'TabsFill': true,
            'TabBarMaxWidth': ?(_tabsFill ? _tabBarMaxWidth : null),
            ..._tabStrip,
            // (o separador do initialIndex, se for um dos que há; o 0 é o de omissão)
            if (_tabInitial case final i? when i > 0 && i < sheets.length) 'ActivePageIndex': i,
          },
          'children': sheets,
        };
      case ('SliverPadding', null) when arg('sliver') != null:
        final m = conv(arg('sliver')!, row: row);
        final pad = padding(arg('padding'));
        if (pad != null) (m['props']! as Map<String, Object?>)['Padding'] = pad;
        _sidePadding(m['props']! as Map<String, Object?>, arg('padding'));
        return m;
      case ('SliverAppBar', _):
        final space = arg('flexibleSpace')?.unParenthesized;
        final bar = space == null ? null : _call(space);
        final args = switch (bar) {
          ('FlexibleSpaceBar', null, final arguments) => arguments,
          _ => null,
        };
        final flexibleTitle = _flexibleSpaceTitle(args);
        final bg = args == null ? null : _named(args, 'background')?.unParenthesized;
        var invalidPicture = false;
        final background = bg == null || bg is NullLiteral ? null : _headerBackground(bg, () => invalidPicture = true);
        if (invalidPicture) return host(e, why: 'o caminho da imagem não é válido');
        if (bg != null && bg is! NullLiteral && background == null) {
          todos.add('O fundo (background) do FlexibleSpaceBar ficou por converter.');
        }
        // SliverAppBar.large / .medium com um título: é o título grande do formulário
        // (LargeTitle), se a lista onde está for a página; quem tem a lista decide (ver
        // [_largeTitleOf]). Fica aqui um marcador.
        if (flexibleTitle == null && background == null &&
            (ctor == 'large' || ctor == 'medium') && _titleText(arg('title')) != null) {
          converted++;
          return {
            'type': '_LargeTitle',
            'name': '',
            'props': <String, Object?>{},
            '_large': (ctor == 'large' ? 'ltLarge' : 'ltMedium', arg('title')!),
          };
        }
        // Uma barra que se mexe ao rolar (`pinned`, `floating`, `expandedHeight`): o cabeçalho que
        // recolhe do TScrollBox (TScrollHeader), com as ações por filhos. A faixa de baixo não se
        // mexia. (m4-importador-1-1-17)
        final header = _scrollHeader(a, ctor, flexibleTitle, background, args == null ? null : _named(args, 'collapseMode'));
        if (header != null) return header;
        // O título da barra que encolhe (a página DartRAD tem a sua barra; aqui fica o texto),
        // numa faixa com as medidas da barra do Material 3: 56 de altura, o título a 16 da margem
        // e ao meio, na letra titleLarge (22, linha de 28). Só o rótulo encostado ao canto, o
        // título ficava 13 acima e o que vinha por baixo subia 33 (o Board e os Avisos do padroes).
        converted++;
        final barTitle = _titleLabel(arg('title'));
        if (barTitle != null) return _appBarStrip(barTitle, height: _number(arg('toolbarHeight')) ?? 56);
        return {
          'type': 'TPanel',
          'name': unique('Spacer'),
          'props': <String, Object?>{'Caption': '', 'BevelOuter': 'bvNone', 'Width': 8, 'Height': 8},
        };
      case ('Scaffold', null) || (_, null) when type == 'Scaffold' || _isFrame((type, ctor, a)):
        // Um Scaffold dentro da árvore (uma página privada posta no lugar, um ramo de estado):
        // o corpo, com o título da AppBar por cima. (Uma moldura da app, o mesmo, com o `title:`.)
        final frame = type != 'Scaffold';
        final sBody = arg('body');
        if (!frame && appBarBadgeNeedsHost(arg('appBar'))) {
          return host(e, why: 'a AppBar tem um distintivo que o TIconButton não representa');
        }
        if (sBody == null) return host(e);
        final ab = frame || arg('appBar') == null ? null : _call(arg('appBar')!);
        final sTitle = frame ? arg('title') : (ab != null && ab.$1 == 'AppBar' ? _named(ab.$3, 'title') : null);
        converted++;
        // O corpo enche o que fica abaixo do título (uma coluna com abas alClient dentro ficava
        // numa caixa de 360×480 em vez de ir até ao fundo da página).
        final bodyM = conv(sBody, row: row);
        (bodyM['props']! as Map<String, Object?>)['Align'] = 'alClient';
        final section = _withTitle(
          bodyM,
          sTitle,
          appBar: true,
          barHeight: ab == null ? null : (_number(_named(ab.$3, 'toolbarHeight')) ?? 56),
        );
        // A BottomAppBar fica por baixo do corpo (que enche o que sobra).
        final bottom = _bottomBar(arg('bottomNavigationBar'));
        if (bottom == null) {
          if (arg('bottomNavigationBar') != null) {
            todos.add('O bottomNavigationBar do Scaffold não foi convertido (TNavigationBar/TFormHost).');
          }
          return section;
        }
        if (identical(section, bodyM)) {
          return {
            'type': 'TFlowPanel',
            'name': unique('Secao'),
            'props': <String, Object?>{'Padding': 0, 'Gap': 0, 'AlignItems': 'faStretch', 'Width': 360},
            'children': [bodyM, bottom],
          };
        }
        (section['children']! as List).add(bottom);
        return section;
      case ('ListView' || 'SliverList', 'builder' || 'separated'):
        // ListView.builder(itemCount: n, itemBuilder: (ctx, i) => X) → TScrollBox com uma Lista
        // enchida no _updateTexts: [for (var i = 0; i < n; i++) _itemN(i)].
        final count = arg('itemCount');
        final (itemExpr, itemPrelude, ps) = _builderItem(arg('itemBuilder'));
        if (count == null || ps.length != 2 || itemExpr == null) return host(e);
        // A rolar para o lado, ou de baixo para cima (reverse: true, uma conversa): o TScrollBox
        // só rola na vertical e começa em cima. Fica inteiro num host.
        final lvDirection = arg('scrollDirection');
        final lvReverse = arg('reverse');
        if (_hostable(e) &&
            ((lvDirection != null && text(lvDirection).endsWith('.horizontal')) ||
                (lvReverse != null && text(lvReverse) != 'false'))) {
          return host(e);
        }
        final ctxName = ps[0].name?.lexeme;
        final iName = ps[1].name?.lexeme ?? 'i';
        // Um TItemList com o corpo do itemBuilder como modelo, quando ele cabe lá (ver
        // [_itemList]); senão, a Lista de cartões em código de baixo. (m4-importador-1-1-15)
        if (type == 'ListView' && !inCard && !isFrame) {
          final itemList = _itemList(e, a, ctor!, count, itemExpr, itemPrelude, ctxName, iName);
          if (itemList != null) return itemList;
        }
        final fname = '${inCard ? '' : '_'}item${++_items}'; // num cartão é uma função local
        final ok = _cardFunction(
          fname,
          'int $iName',
          itemExpr,
          prelude: itemPrelude,
          styles: localStyles,
          preludeCode: [if (ctxName != null && ctxName != '_' && ctxName != 'context') 'final $ctxName = context;'],
        );
        if (ok == null) return host(e);
        _keepItemLocal();
        converted++;
        // Chave: os itens da coleção (itemCount: x.length), mais o que o item lê do build();
        // sem ela os cartões refaziam-se a cada aviso.
        final countSrc = RegExp(r'^([\w.!?]+)\.length$').firstMatch(text(count))?[1];
        // (o itemCount vai para o _updateTexts pela barreira do texto-fonte; recusado, a lista fica vazia)
        final countCod = fonte(count, _Grau.escopo, onde: 'lista ($iName)');
        final lista = _listPanel(
          countCod == null ? null : 'for (var $iName = 0; $iName < $countCod; $iName++) $fname($iName)',
          false,
          key: countSrc == null ? null : _listKey(fname, 'k', countSrc),
          hint: text(count).replaceFirst(RegExp(r'\.length$'), ''),
          // Os itens de um ListView ficam encostados (um Card traz a margem dele); no separated,
          // o espaço é o do separador, quando é um SizedBox com altura.
          gap: ctor == 'separated' ? _separatorGap(arg('separatorBuilder')) : _itemGap(itemExpr),
        );
        // Uma lista de slivers vive dentro de uma página que já rola (CustomScrollView, uma
        // página da app com `slivers:`): é uma coluna com a altura dos cartões, não outra área
        // que rola. (Um TScrollBox dentro do da página ficava sem altura: viam-se tiras dos
        // cartões e o que vinha a seguir ficava por cima.)
        if (type == 'SliverList') return lista;
        return {
          'type': 'TScrollBox',
          'name': unique('Scroll'),
          'props': {
            'Padding': padding(arg('padding')) ?? 0,
            'AlignItems': 'faStretch',
            'Gap': ctor == 'separated' ? 8 : 0,
            ..._paddingProps(arg('padding'), top: true),
          },
          'children': [lista],
        };

      case ('ListView', null) || ('SingleChildScrollView', null):
        // A rolar para o lado (uma fila de botões mais larga do que o ecrã): o TScrollBox só
        // rola na vertical, e a linha lá dentro transbordava ("RenderFlex overflowed … on the
        // right"). Fica inteiro num host.
        final direction = arg('scrollDirection');
        final sideways = direction != null && text(direction).endsWith('.horizontal');
        // O SingleChildScrollView só com o child (e o padding): um TScrollBox com Horizontal, a
        // linha lá dentro e a altura do conteúdo (fase 2). O controller, o reverse, a physics e o
        // ListView para o lado ficam no host.
        if (sideways &&
            type == 'SingleChildScrollView' &&
            arg('child') != null &&
            a.arguments.every(
              (x) => x is NamedArgument && const {'key', 'scrollDirection', 'padding', 'child'}.contains(x.name.lexeme),
            )) {
          converted++;
          final props = <String, Object?>{'Horizontal': true, 'Padding': padding(arg('padding')) ?? 0, 'Gap': 0};
          _sidePadding(props, arg('padding'), top: true);
          final kid = conv(arg('child')!, row: true);
          // (um filho num host, uma DataTable mais larga do que o ecrã, fica com a largura do
          // conteúdo: numa largura fixa transbordava em vez de deslizar)
          if (kid['type'] == 'TWidgetHost') (kid['props']! as Map)['ContentWidth'] = true;
          return {'type': 'TScrollBox', 'name': unique('Scroll'), 'props': props, 'children': [kid]};
        }
        // (Se lá dentro há uma variável Widget do build que virou componentes, já não existe
        // para o host a usar: aí fica como estava.)
        if (sideways && _hostable(e)) {
          return host(e);
        }
        converted++;
        final props = <String, Object?>{'Padding': padding(arg('padding')) ?? 0, 'AlignItems': 'faStretch'};
        _sidePadding(props, arg('padding'), top: true);
        var kids = <Map<String, Object?>>[];
        if (type == 'ListView') {
          kids = _children(arg('children'), false, props);
        } else {
          final child = arg('child');
          final inner = child == null ? null : _call(child);
          if (inner != null && inner.$1 == 'Column') {
            final cross = _enumValue(_named(inner.$3, 'crossAxisAlignment'));
            props['AlignItems'] = cross == 'center' ? 'faCenter' : (cross == 'end' ? 'faEnd' : 'faStretch');
            kids = _children(_named(inner.$3, 'children'), false, props);
            converted++;
          } else if (child != null) {
            final p = padding(_paddingOf(child));
            if (p != null) props['Padding'] = p;
            kids = [conv(_unwrapPadding(child))];
          }
        }
        // Os filhos de um ListView (ou da Column de um SingleChildScrollView) ficam encostados,
        // como no Flutter, a não ser que haja `spacing:` ou espaçadores que virem Gap: com o Gap
        // de omissão (8) cada texto ficava 8 px abaixo do sítio.
        final column = type == 'ListView' ? null : _call(arg('child') ?? e);
        props['Gap'] ??= (column != null && column.$1 == 'Column' ? _number(_named(column.$3, 'spacing')) : null) ?? 0;
        return {'type': 'TScrollBox', 'name': unique('Scroll'), 'props': props, 'children': kids};

      case ('Padding', null):
        final child = arg('child');
        if (child == null) return host(e);
        final m = conv(child, row: row);
        final p = padding(arg('padding'));
        // Um cartão (com elevação, cor ou cantos) não leva a margem para dentro: cresceria e o
        // espaço até ao vizinho sumia (os cartões dos Estudos de uma app real, +8 e −8). Fica numa caixa.
        final cp = m['props'] as Map<String, Object?>?;
        final boxed = cp != null && (cp.containsKey('Elevation') || cp.containsKey('BorderRadius'));
        if (!boxed && (m['type'] == 'TFlowPanel' || m['type'] == 'TScrollBox')) {
          final mp = m['props']! as Map<String, Object?>;
          // Num Expanded, o painel recebe toda a largura que sobra depois das duas margens.
          // O Padding do TFlowPanel é simétrico e perderia a diferença entre esquerda e direita.
          final insets = arg('padding');
          if (expandidoNaLinha && m['type'] == 'TFlowPanel' && insets != null) {
            final lados = _edgeSides(insets);
            if (lados != null && lados.$1 != lados.$3) {
              mp.remove('ContentWidth');
              mp['Align'] = 'alClient';
              return _ladosNaLinha(m, lados, alturaEspacador: 0);
            }
          }
          // Padding(16) à volta de um bloco centrado de 560: no DartRAD a margem interior conta
          // dentro do MaxContentWidth, por isso este cresce com ela (o conteúdo fica com 560).
          final maxW = mp['MaxContentWidth'];
          final h = _verticalPadding(arg('padding'))?.$1 ?? p ?? 8;
          if (maxW is num && (mp['Padding'] ?? 0) == 0) mp['MaxContentWidth'] = maxW + 2 * h;
          // Nesta linha ou coluna o SizedBox já fixou a altura do conteúdo. Ao juntar o
          // Padding vertical ao mesmo painel, a altura total inclui também as margens de fora.
          final caixa = _call(child.unParenthesized);
          if (caixa != null && caixa.$1 == 'SizedBox' && caixa.$2 == null && mp['AutoSize'] == false) {
            final conteudo = _named(caixa.$3, 'child');
            final altura = _numC(_named(caixa.$3, 'height'));
            final margem = _cardVertical(arg('padding'));
            if (altura != null && margem != null && conteudo != null &&
                const {'Row', 'Column'}.contains(_rootCallName(conteudo))) {
              mp['Height'] = _whole(altura + margem.$1 + margem.$2);
            }
          }
          mp['Padding'] = p ?? 8;
          _sidePadding(mp, arg('padding'));
          return m;
        }
        converted++;
        // Numa linha, com a esquerda e a direita diferentes (`only(right: 12)` ao lado de uma
        // miniatura): o espaço de cada lado num espaçador, sem margem do outro (o maior nos dois
        // lados punha 12 à esquerda também).
        final sides = arg('padding') == null ? null : _edgeSides(arg('padding')!);
        if (row && sides != null && sides.$1 != sides.$3) return _ladosNaLinha(m, sides);
        // (um ícone com margem numa linha: uma caixa que encolhe ao ícone. Com 360, o ícone ao lado
        // do título de uma secção — `Row([Text(label), Padding(symmetric(horizontal: 5), Icon)])`
        // — apertava o texto, que partia em duas linhas. Só com um ícone, que tem o tamanho dele:
        // um texto ou um campo com margem, dentro de um Expanded, tem de esticar com a caixa.)
        // (a largura certa, o ícone e as margens, e não uma linha que encolhe: na linha, dois filhos
        // flexíveis repartem a largura a meias, e o título ficava com metade)
        final shrink = row && const {'TIcon', 'TIconButton'}.contains(m['type']);
        final boxProps = <String, Object?>{'Padding': p ?? 8, 'AlignItems': 'faStretch', 'Width': 360};
        _sidePadding(boxProps, arg('padding'));
        // (com o AutoSize desligado, senão a linha continua flexível; a altura também, a do ícone)
        final mp = m['props'] as Map<String, Object?>?;
        final iconW = mp?['Width'], iconH = mp?['Height'];
        final sidePad = boxProps['Padding'], vPad = boxProps['PaddingVertical'] ?? sidePad;
        if (shrink && iconW is num && iconH is num && sidePad is num && vPad is num) {
          boxProps
            ..['Direction'] = 'fdRow'
            ..['AutoSize'] = false
            ..['Width'] = _whole(iconW + 2 * sidePad)
            ..['Height'] = _whole(iconH + 2 * vPad);
        }
        return {
          'type': 'TFlowPanel',
          'name': unique('Box'),
          'props': boxProps,
          'children': [m],
        };

      case ('Center', null) || ('Align', null):
        final child = arg('child');
        if (child == null) return host(e);
        // Align(topCenter) > ConstrainedBox(maxWidth: 560) > X: o X fica centrado e com 560 no
        // máximo (uma barra, um formulário no meio de um ecrã largo). Sem isto ficava com os 360
        // de omissão. É o MaxContentWidth de um TFlowPanel.
        final boxed = _call(child);
        final boxedChild = boxed == null ? null : _named(boxed.$3, 'child');
        final maxW = boxed != null && boxed.$1 == 'ConstrainedBox' && boxed.$2 == null && boxedChild != null
            ? _maxWidthOf(_named(boxed.$3, 'constraints'))
            : null;
        final alignment = arg('alignment');
        final centered = alignment == null || RegExp(r'\.(center|topCenter|bottomCenter)$').hasMatch(text(alignment));
        if (maxW != null && centered) {
          converted += 2;
          final inner = conv(boxedChild!);
          // Uma lista que rola (um ListView) no meio: enche a altura do painel, como no Flutter.
          // Com a altura de omissão do TScrollBox cortava os campos e os botões de baixo.
          if (inner['type'] == 'TScrollBox') (inner['props']! as Map)['Align'] = 'alClient';
          return {
            'type': 'TFlowPanel',
            'name': unique('Center'),
            'props': {'Padding': 0, 'AlignItems': 'faStretch', 'Width': 360, 'MaxContentWidth': maxW},
            'children': [inner],
          };
        }
        converted++;
        final inner = _fillsCenter(conv(child));
        final ip = inner['props'] as Map<String, Object?>?;
        // Uma linha cujos filhos enchem a altura (`Row(children: [Expanded(child: Card(child: SizedBox.expand()))])`): no
        // Flutter a Row fica com a altura toda do Center. Do tamanho do conteúdo, a linha que estica os filhos ficava sem
        // altura e o ecrã não abria (material_ui/vertical_divider.1; m4-importador-1-3-38).
        if (inner['type'] == 'TFlowPanel' &&
            ip != null &&
            ip['Direction'] == 'fdRow' &&
            ip['Align'] == null &&
            RegExp(r'\bSizedBox\s*\.\s*expand\s*\(').hasMatch(text(child))) {
          ip['Align'] = 'alClient';
        }
        // Um texto sem largura dada no Center (só, ou num painel de um filho, como o Padding): o
        // Center dá-lhe a largura toda, solta, e ele fica com a de que precisa, ao centro. Com os
        // 300 de omissão (ou os 360 do painel) partia em mais linhas e o que vinha por baixo descia
        // (o dynamic_theme/FormExample: 3 linhas em vez de 1, a 1280 px).
        // (Só o Text e o Padding à volta dele: numa caixa com largura, a do SizedBox ou do
        // Container, o texto parte nessa largura, e fica como estava.)
        final tc = _call(child);
        final padded = tc != null && tc.$1 == 'Padding' ? _named(tc.$3, 'child') : null;
        if (centered && tc != null && (tc.$1 == 'Text' || (padded != null && _call(padded)?.$1 == 'Text'))) {
          _contentWidthText(inner);
        }
        // O filho de um Center ou de um Align fica com o tamanho dele. Um host preso aos 360 do
        // Width obrigava o widget a essa largura (um logótipo de 150 crescia para 360).
        if (inner['type'] == 'TWidgetHost' && ip != null && ip['Align'] != 'alClient' && !_fixedWidth.contains(inner)) {
          ip['ContentWidth'] = true;
        }
        // Align(centerLeft), Align(bottomRight)…: o lado para onde o filho encosta.
        final side = alignment == null ? '' : RegExp(r'\.(\w+)$').firstMatch(text(alignment))?[1] ?? '';
        final cross = side.endsWith('Left') || side.endsWith('Start')
            ? 'faStart'
            : side.endsWith('Right') || side.endsWith('End')
            ? 'faEnd'
            : 'faCenter';
        // Center(child: Column(…)) com a coluna a centrar os filhos: no Flutter a coluna pode
        // ir até à largura toda do Center. Presa aos 360 de omissão, um filho mais largo (um
        // título comprido numa linha) transbordava. A coluna fica com a largura do Center e
        // continua a centrar o que tem dentro.
        final wideColumn =
            type == 'Center' &&
            inner['type'] == 'TFlowPanel' &&
            ip != null &&
            ip['Direction'] == 'fdColumn' &&
            ip['AlignItems'] == 'faCenter';
        // A linha Material usa a largura disponível mesmo num Center ou Align.
        // Uma largura explícita do SizedBox continua a alinhar-se dentro do painel.
        final wideTile = inner['type'] == 'TListTile' && ip != null && ip['Style'] != 'lsCupertino' && !ip.containsKey('Width');
        // Uma Column sem `mainAxisSize: min` enche a altura do Center: os filhos ficam em cima
        // (ou onde o mainAxisAlignment dela diz), não ao meio. Era o +380 do BookDetails e do
        // AnimatedContainerDemo.
        final cc = _call(child);
        final fullColumn =
            cc != null &&
            cc.$1 == 'Column' &&
            _enumValue(_named(cc.$3, 'mainAxisSize')) != 'min' &&
            const {null, 'start'}.contains(_enumValue(_named(cc.$3, 'mainAxisAlignment')));
        return {
          'type': 'TFlowPanel',
          'name': unique('Center'),
          'props': {
            'Padding': 0,
            'AlignItems': wideColumn || wideTile ? 'faStretch' : cross,
            'Width': 360,
            // O lado vertical para onde o filho encosta: ao meio (center, centerLeft…) ou em baixo.
            // Só conta quando o painel é mais alto do que o filho (a página, um Expanded), como no
            // Flutter; antes o texto de um Center(child: Text) na página ficava em cima.
            if (!side.startsWith('top') && !fullColumn) 'Justify': side.startsWith('bottom') ? 'fjEnd' : 'fjCenter',
          },
          'children': [inner],
        };

      case ('Expanded', null) || ('Flexible', null):
        final child = arg('child');
        if (child == null) return host(e);
        final fit = arg('fit');
        final loose = type == 'Flexible' && (fit == null || !text(fit).endsWith('tight'));
        final m = conv(child, row: row, expandidoNaLinha: row && !loose);
        final mp = m['props']! as Map<String, Object?>;
        // Flexible numa linha (por ex. o texto de uma pílula): usa só o que precisa, como um
        // TLabel AutoSize ou um host com a largura do conteúdo; não estica a linha.
        if (row && loose && const {'TLabel', 'TButton', 'TChip', 'TWidgetHost'}.contains(m['type'])) {
          if (m['type'] == 'TWidgetHost') {
            mp['ContentWidth'] = true;
          } else {
            mp['AutoSize'] = true;
          }
          return m;
        }
        // (o painel de um cartão numa linha tem a largura do conteúdo; o Expanded estica-o)
        if (m['type'] == 'TFlowPanel') mp.remove('ContentWidth');
        mp['Align'] = 'alClient';
        // O `flex:` escrito divide o que sobra na proporção (Expanded(flex: 2) ao lado de um de 1:
        // dois terços); o Flexible com o fit solto de omissão usa só o que precisa, até à parte
        // dele. Sem `flex:` fica o alClient, que é o flex 1. (m4-importador-1-1-16)
        final flex = _number(arg('flex'));
        if (flex != null && flex > 0 && (flex != 1 || loose)) {
          mp['Flex'] = _whole(flex);
          if (loose) mp['FlexFit'] = 'ffLoose';
        } else if (loose && flex == null && (mp[row ? 'WidthFactor' : 'HeightFactor'] as num? ?? 0) > 0) {
          // Um FractionallySizedBox no sentido do Flexible: a caixa leva só a fração da parte, e o
          // resto fica livre (o alClient, apertado, enchia a parte toda). (m4-importador-1-1-1, o
          // platform_channels/FormPlatformImageDemo)
          mp['Flex'] = 1;
          mp['FlexFit'] = 'ffLoose';
        }
        return m;

      // LayoutBuilder(builder: (context, c) => c.maxWidth >= K ? A : B): o TLayoutBox, com os dois
      // ramos e a largura da caixa em VisibleFromWidth/VisibleUntilWidth. Só o ternário simples
      // (ou o if/return) sobre o maxWidth com uma constante; o resto fica no host, sem adivinhar.
      // (m4-importador-1-1-19)
      // Um LayoutBuilder que não lê as restrições é um Builder (m4-importador-1-1-25, B2: 100 dos 271
      // dos corpora): o filho converte-se no lugar, com as regras do Builder (sem key, sem procuras pelo
      // contexto).
      // FittedBox de uma caixa com medida escrita (o material_3_demo/SchemePreview: fitWidth de um
      // Container de 902 px, a 0,44× numa janela de 400): o painel da caixa com o ScaleContent, que o
      // runtime desenha na medida escrita e escala (m4-importador-1-1-48). Os outros FittedBox ficam
      // como antes: um scaleDown à volta de um texto ou de uma linha que cabem tem escala 1.
      // (numa coluna só com a largura escrita: com a altura também, o painel ficava com a altura do
      // desenho e o conteúdo reduzido deixava um vazio por baixo; MEDIUM da Segurança no b90c4d02)
      case ('FittedBox', null) when _fittedDesign(e) != null && (row || _fittedDesign(e)!.height == null):
        return _fittedPanel(e, _fittedDesign(e)!, row: row);
      // O fl_chart: um TChart quando os dados se calculam numa só passagem; senão o host, com a nota que
      // diz porquê (m4-importador-1-1-26, flutter_import_chart.dart).
      case ('BarChart' || 'LineChart' || 'PieChart', null) when chartPlan(e).ok:
        return chartComponent(e);
      case ('LayoutBuilder', null) when arg('key') == null && _builderChild(arg('builder'), layout: true) != null:
        return conv(_builderChild(arg('builder'), layout: true)!, row: row);

      case ('LayoutBuilder', null) when _layoutChoice(arg('builder')) != null:
        final (op, k, wide, narrow, locals) = _layoutChoice(arg('builder'))!;
        final hosted0 = hosted;
        // (o degrau 9: os widgets dos locais convertem-se onde os ramos os usam; depois, os de fora voltam)
        localWidgets.addAll(locals);
        final Map<String, Object?> mw, mn;
        try {
          mw = conv(wide);
          mn = conv(narrow);
        } finally {
          // (o _layoutChoice já recusou um nome que o build também tenha: os locais saem todos)
          locals.keys.forEach(localWidgets.remove);
        }
        (mw['props']! as Map<String, Object?>)['VisibleFromWidth'] = _whole(k);
        (mn['props']! as Map<String, Object?>)['VisibleUntilWidth'] = _whole(k);
        // (só conta como nativo com os dois ramos nativos)
        if (hosted == hosted0) converted++;
        if (op == '>' || op == '<=') {
          todos.add(
            'O LayoutBuilder (`maxWidth $op ${_whole(k)}`) passou a um TLayoutBox, que mostra o ramo largo a partir '
            'de ${_whole(k)} (inclusive): com exatamente ${_whole(k)} px de largura escolhe o outro ramo do original.',
          );
        }
        return {
          'type': 'TLayoutBox',
          'name': unique('Layout'),
          'props': <String, Object?>{'Padding': 0, 'Gap': 0, 'AlignItems': 'faStretch', 'Width': 360},
          // (pela ordem do original: com < e <= o primeiro ramo é o estreito)
          'children': op == '>=' || op == '>' ? [mw, mn] : [mn, mw],
        };

      // As contas com as restrições (`width: c.maxWidth / 2`): o TLayoutBox com o OnLayout, ou o host se a
      // tentativa não ficar toda em componentes (m4-importador-1-1-25, B1; flutter_import_layout.dart).
      case ('LayoutBuilder', null) when arg('key') == null && _hostable(e) && layoutCalc(arg('builder')) != null:
        return layoutCalcBox(layoutCalc(arg('builder'))!) ?? host(e);

      case ('GridView', 'builder') when !inCard && !isFrame && _hostable(e):
        // GridView.builder → TItemGrid: o modelo do item como no ListView.builder (o _itemList) e as
        // medidas do gridDelegate (o TItemGrid do lote m4m7 do Produto). Com dúvida, a grelha fica
        // inteira no host de baixo.
        final count = arg('itemCount');
        final (itemExpr, itemPrelude, ps) = _builderItem(arg('itemBuilder'));
        final dir = arg('scrollDirection');
        final gridProps = _gridDelegate(arg('gridDelegate'));
        if (count != null &&
            ps.length == 2 &&
            itemExpr != null &&
            gridProps != null &&
            (dir == null || !text(dir).endsWith('.horizontal')) &&
            arg('reverse') == null) {
          final list = _itemList(e, a, 'builder', count, itemExpr, itemPrelude, ps[0].name?.lexeme, ps[1].name?.lexeme ?? 'i');
          if (list != null) {
            final lp = list['props']! as Map<String, Object?>;
            for (final k in const ['Separator', 'SeparatorSize', 'Gap', 'AlignItems']) {
              lp.remove(k);
            }
            lp.addAll(gridProps);
            return {...list, 'type': 'TItemGrid'};
          }
        }
        return host(e);
      case ('GridView', _) when _hostable(e):
        // Uma grelha (GridView.count, .extent, .builder) não é uma coluna: desfeita num
        // TFlowPanel, seis ícones por linha passavam a um por linha e a página deixava de caber
        // ("A RenderFlex overflowed … on the bottom"). Fica inteira num host, que rola como rolava.
        return host(e);

      // Faixa lateral e gaveta com destinos escritos.
      case ('NavigationRail', null) || ('NavigationDrawer', null) when !inCard && _sideNavParse(type, a) != null:
        return _sideNavigation(type, a)!;
      case ('NavigationRail', null) when _hostable(e):
        final axis = _railEnumLiteral(arg('mainAxisAlignment'), 'MainAxisAlignment');
        final why = const {'spaceEvenly', 'spaceBetween', 'spaceAround'}.contains(axis)
            ? 'o alinhamento distribuído MainAxisAlignment.$axis fica no NavigationRail do Flutter'
            : 'a TNavigationRail não representa esta combinação de propriedades ou destinos';
        return host(e, why: why);
      case ('NavigationDrawer', null) when _hostable(e):
        final drawer = _gavetaComGrupos(a);
        if (drawer != null) return drawer;
        // Os destinos (NavigationDrawerDestination) só vivem dentro do NavigationDrawer: desfeito
        // numa coluna, cada um ia para um host e rebentava ("Navigation destinations need a
        // _NavigationDrawer…"). Fica inteiro num host.
        return host(e);

      // SliverGrid.count(crossAxisCount: n, children: […]) ou SliverGrid(gridDelegate: …FixedCrossAxisCount
      // (crossAxisCount: n, mainAxisExtent: h), delegate: SliverChildListDelegate([…])): uma secção
      // ssGrid do TScrollBox, com as colunas e a altura de cada item. Sem a altura escrita (com o
      // childAspectRatio a altura depende da largura) fica no host. (m4-importador-1-1-17)
      case ('SliverGrid', 'count' || null) when _gridShape(a, ctor) != null:
        final (cols, extent, items, spacing) = _gridShape(a, ctor)!;
        converted++;
        return {
          'type': 'TScrollSection',
          'name': unique('Grelha'),
          'props': <String, Object?>{
            'Kind': 'ssGrid',
            'Columns': cols,
            'ItemHeight': _whole(extent),
            'Padding': 0,
            'Gap': _whole(spacing),
          },
          'children': [for (final x in items) conv(x)],
        };

      case ('SliverFillRemaining', null) when arg('child') == null:
        // Sem filho só serve para a lista ocupar o resto: nada para mostrar. (Num host, com a
        // lista do tamanho do conteúdo à volta, rebentava: "paintedChildSize.isFinite".)
        converted++;
        return {
          'type': 'TPanel',
          'name': unique('Spacer'),
          'props': <String, Object?>{'Caption': '', 'BevelOuter': 'bvNone', 'Width': 8, 'Height': 0},
        };

      // Builder(builder: (context) => X): só dá um contexto novo, e o X converte-se como os outros
      // (lacunas dos corpora: 19 ecrãs em 2 projetos). Com dúvida fica no host: o corpo com mais do
      // que o return, o contexto com outro nome usado no corpo (o formulário não o tem), ou um
      // `.of(context)` que procura um antepassado do próprio build (Scaffold, Form, abas).
      // (com uma key, que alguém pode usar para chegar a ele, também fica)
      case ('Builder', null) when arg('key') == null && _builderChild(arg('builder')) != null:
        return conv(_builderChild(arg('builder'))!, row: row);

      // Stack com Positioned → TLayerPanel (m4-importador-1-1-23, a assinatura final do Produto): o
      // alignment, o fit e o clip no painel; cada Positioned (o .fill, o PositionedDirectional e o
      // .directional em LTR) com as Layer* na camada; um Align com nome à volta de uma camada, o
      // LayerAlign. O que não couber (um valor calculado, um alinhamento sem nome, ifs ou fors nos
      // filhos, o fromRect) fica no host de baixo, como hoje.
      case ('Stack', null) when _positionedStack(e) && _layerStack(a) != null:
        final (panel, layers) = _layerStack(a)!;
        converted++;
        // (a altura do painel: a do maior top + height das camadas, quando se sabe; a revisão, MEDIUM 3)
        num? tall;
        for (final (_, l) in layers) {
          final t = l['LayerTop'], h = l['LayerHeight'];
          if (t is num && h is num && (tall == null || t + h > tall)) tall = t + h;
        }
        if (tall != null && panel['Fit'] != 'lfExpand') panel['Height'] = _whole(tall);
        return {
          'type': 'TLayerPanel',
          'name': unique('Camadas'),
          'props': <String, Object?>{
            'Width': 360,
            if (panel['Fit'] == 'lfExpand' && !row) 'Align': 'alClient',
            ...panel,
          },
          'children': [
            // (props novas, e não um addAll: as do filho podem vir de um literal inferido como
            // Map<String, Object>, que recusa os valores Object? das Layer*; o PORTÃO 8b1321a. O
            // mesmo m fica, para quem o guarda por identidade)
            for (final (child, layer) in layers)
              () {
                final m = conv(child);
                final props = m['props'] as Map<String, Object?>? ?? const <String, Object?>{};
                m['props'] = <String, Object?>{...props, ...layer};
                return m;
              }(),
          ],
        };

      case ('Stack', null) when _positionedStack(e) && _hostable(e):
        // Um Stack com filhos Positioned (uns por cima dos outros, em sítios certos) não é uma
        // coluna: desfeito, cada Positioned ia sozinho para um host, fora do Stack ("Incorrect
        // use of ParentDataWidget"). Fica inteiro num host.
        return host(e);

      case ('Spacer', null):
        // Spacer() é um Expanded sem nada dentro: um painel vazio que ocupa o que sobra. Num
        // host ficava sem a linha à volta ("Incorrect use of ParentDataWidget").
        final peso = _numC(arg('flex'));
        converted++;
        return {
          'type': 'TPanel',
          'name': unique('Spacer'),
          'props': <String, Object?>{
            'Caption': '',
            'BevelOuter': 'bvNone',
            'Width': 8,
            'Height': 8,
            'Align': 'alClient',
            if (peso != null && peso > 1 && peso == peso.truncateToDouble()) 'Flex': peso.toInt(),
          },
        };

      case ('SizedBox', _) || ('Container', null) || ('Card', null) || ('DecoratedBox', null):
        final child = arg('child');
        final props = <String, Object?>{
          // (um Card não tem margem por dentro, como no Flutter: com os 12 que levava, os grupos de
          // cores do material_3_demo ficavam 24 mais altos e os últimos textos saíam da janela)
          'Padding': padding(arg('padding')) ?? 0,
          'AlignItems': 'faStretch',
        };
        _sidePadding(props, arg('padding'));
        // (também com uma constante: `SizedBox(width: cardWidth, child: Card(…))`, com `const
        // double cardWidth = 115`; sem ela o cartão do material_3_demo ficava com a largura toda e
        // o botão no canto saía da janela)
        // (`width: double.infinity` é «ocupar a largura do pai», não um número: o componente que
        // sair estica-se ou fica com a fração 1, no [conv]; com os tipos chegava ao Width como
        // Infinity e a gravação falhava, o finamp na medição de 10/12)
        // (o SizedBox.expand() é o mesmo que as duas a double.infinity: enche o pai; m4-importador-1-3-38. Solto numa
        // lista de filhos de uma Column ou Row, no Flutter não tem altura que encher: fica como estava)
        final expand = type == 'SizedBox' && ctor == 'expand' && e.parent is! ListLiteral;
        final fillW = expand || _infinite(arg('width')), fillH = expand || _infinite(arg('height'));
        if (fillW || fillH) _fillsParent[e] = (w: fillW, h: fillH, row: row);
        final w = fillW ? null : _numC(arg('width')), h = fillH ? null : _numC(arg('height'));
        // Um SizedBox(width: campo, child: Text(…)) sem altura (o CelNum de um projeto real, num cartão): a
        // largura que vem do código vai para o próprio texto, no _updateTexts ou no cartão; antes
        // perdia-se e o texto ficava com 300 (uma linha de seis transbordava; o degrau 8).
        final liveW = arg('width');
        if (type == 'SizedBox' &&
            w == null &&
            arg('height') == null &&
            child != null &&
            _call(child)?.$1 == 'Text' &&
            _call(child)?.$2 == null &&
            _liveNumber(liveW)) {
          final m = conv(child, row: row);
          if (m['type'] == 'TLabel') {
            if (fonte(liveW!, _Grau.escopo, onde: '${lowerFirst(m['name']! as String)}.width') case final cod?) updates.add('${lowerFirst(m['name']! as String)}.width = ($cod).toDouble();');
            (m['props']! as Map<String, Object?>)['AutoSize'] = false;
          }
          return m;
        }
        // Uma caixa com tamanho (`height: size.height`) à volta de um Stack com filhos
        // Positioned: é ela que dá o tamanho ao Stack, que sozinho num host não tem nenhum
        // ("A Stack requires bounded constraints"). Fica tudo num host, com a caixa.
        if (child != null &&
            _positionedStackInside(child) &&
            _hostable(e) &&
            (arg('width') != null || arg('height') != null)) {
          return host(e);
        }
        // Uma caixa com altura à volta de uma lista com a barra do Material 3 à cabeça
        // (`SizedBox(height: 100, child: CustomScrollView(slivers: [SliverAppBar.medium(…), …]))`):
        // não é a página do formulário. O título grande ficava um texto parado e os botões da barra
        // perdiam-se; vai inteira para um host, com a caixa.
        final cc = child == null ? null : _call(child);
        final slivers = cc == null || cc.$1 != 'CustomScrollView' ? null : _named(cc.$3, 'slivers');
        if (slivers is ListLiteral &&
            arg('height') != null &&
            slivers.elements.any((s) => s is Expression && _call(s)?.$1 == 'SliverAppBar') &&
            _hostable(e)) {
          return host(e);
        }
        if (w != null) props['Width'] = w;
        if (h != null) props['Height'] = h;
        if (type == 'Card') {
          props['BorderRadius'] = 12;
          // (o shape escrito no Card, ou o cardTheme da app: m4-importador-1-1-12)
          props.addAll(_cardBorder(arg('shape')));
          props['Elevation'] = _number(arg('elevation')) ?? 1;
          props['Color'] = color(arg('color')) ?? 'clSurfaceContainerLow';
          // (só em cima ou em baixo: num painel à volta, ver o fim; a Margin é nos quatro lados)
          final margin = _cardVertical(arg('margin')) != null ? null : _cardMargin(arg('margin'));
          if (margin != null && margin != 0) props['Margin'] = margin;
        }
        // Uma cor que vem do código (`color: widget.backgroundColor`, um parâmetro do widget): não
        // se sabe no desenho, e o painel ficava com a do tema. Passa a ser dada no _updateTexts,
        // como os textos calculados (o material_3_demo/FormRailTransition e FormBarTransition).
        Expression? liveColor;
        String? boxColor(Expression? e) {
          final live = _liveColor(e);
          final c = color(e, quiet: live);
          if (c == null && live) liveColor = e;
          return c;
        }

        final col = type == 'Container' ? boxColor(arg('color')) : null;
        if (col != null) props['Color'] = col;
        final deco = arg('decoration');
        final dc = deco == null ? null : _call(deco);
        if (dc != null && (dc.$1 == 'BoxDecoration')) {
          final bc = boxColor(_named(dc.$3, 'color'));
          if (bc != null) props['Color'] = bc;
          final br = _named(dc.$3, 'borderRadius');
          final brc = _typedCall(br, 'BorderRadius');
          final r = brc == null ? null : _number(_positional(brc.$3, 0));
          if (r != null) props['BorderRadius'] = r;
        }
        if (child == null) {
          // SizedBox sem filho: espaço vazio. No Flutter, o SizedBox (ou o .shrink()) sem uma das
          // medidas fica com 0 nela: um SizedBox.shrink() num ramo à espera, um SizedBox(width: 40)
          // numa coluna. Com os 8 de omissão, o que vinha a seguir descia 8 (o título da série dos
          // Estudos de uma app real, enquanto a imagem tema não chega). (Um Container vazio enche o
          // sítio, e o .expand também: ficam como estavam.)
          converted++;
          // (só quando a medida não está escrita: uma escrita que não é um número, `height: kGap`,
          // fica com os 8 de antes, senão o espaço sumia)
          final empty = type == 'SizedBox' && (ctor == null || ctor == 'shrink');
          final width = w ?? (empty && arg('width') == null ? 0 : 8);
          final height = h ?? (empty && arg('height') == null ? 0 : 8);
          final spacer = <String, Object?>{
            'type': 'TPanel',
            'name': unique('Spacer'),
            'props': {'Caption': '', 'BevelOuter': 'bvNone', 'Width': width, 'Height': height, ...props}
              ..remove('Padding')
              ..remove('AlignItems'),
          };
          // (uma linha ou um bloco de cor sem filho, `Container(height: 1, color: widget.c)`)
          _setLiveColor(spacer, liveColor);
          return type == 'Container' ? _margemDoContainer(spacer, arg('margin'), row: row, w: width) : spacer;
        }
        // Uma caixa com largura dada à volta de um cartão ou de outra caixa, numa linha
        // (`Wrap(children: [SizedBox(width: cardWidth, child: Card(…))])`): o cartão tem a
        // largura da caixa, não é uma linha que encolhe ao conteúdo. Convertido como linha, a
        // largura caía nela e a coluna de dentro ficava com 360 (o botão do canto saía do cartão).
        final boxed = type == 'SizedBox' && w != null && const {'Card', 'Container', 'DecoratedBox'}.contains(cc?.$1);
        final m = conv(child, row: row && !boxed);
        final simple = type == 'SizedBox' && props.length <= 4 && (props['Padding'] == 0);
        if (simple) {
          final mp = m['props']! as Map<String, Object?>;
          if (w != null) mp['Width'] = w;
          // Um host com a largura do SizedBox fica com ela: com ContentWidth, o widget de dentro
          // (o Container do CupertinoContextMenu, sem medidas) esticava à largura da coluna.
          if (w != null && m['type'] == 'TWidgetHost') {
            _fixedWidth.add(m);
            mp.remove('ContentWidth');
          }
          if (h != null) {
            mp['Height'] = h;
            // (um TFlowPanel tem AutoSize ligado por omissão: sem o desligar, a altura dada não
            // valia e o que está dentro ficava sem ela, "…incoming height constraints are unbounded")
            if (mp.containsKey('AutoSize') || m['type'] == 'TFlowPanel' ||
                (m['type'] == 'TListTile' && mp['Style'] != 'lsCupertino')) {
              mp['AutoSize'] = false;
            }
          }
          return m;
        }
        // Pílulas: Container(padding, decoration, child: Row(mainAxisSize: min, …)) → a própria
        // linha leva o padding, a cor e os cantos (e continua a encolher ao conteúdo). Num
        // TFlowPanel coluna de 360 à volta, dentro de outra linha, transbordava.
        final mp = m['props']! as Map<String, Object?>;
        if ((type == 'Container' || type == 'DecoratedBox') &&
            w == null &&
            h == null &&
            m['type'] == 'TFlowPanel' &&
            mp['Direction'] == 'fdRow' &&
            (mp['Padding'] ?? 0) == 0) {
          converted++;
          // (o AlignItems é o da linha, `crossAxisAlignment:`, não o da caixa: o rodapé de
          // uma app real, `Row(crossAxisAlignment: start)`, descia para o meio da página)
          final rowAlign = mp['AlignItems'];
          mp
            ..addAll(props)
            ..remove('AlignItems');
          if (rowAlign != null && rowAlign != 'faStretch') mp['AlignItems'] = rowAlign;
          // Margens diferentes na horizontal e na vertical (`symmetric(horizontal: 10,
          // vertical: 5)`, a pílula "Encerrado" dos Avisos): Padding e PaddingVertical.
          _sidePadding(mp, arg('padding'));
          _setLiveColor(m, liveColor);
          return type == 'Container' ? _margemDoContainer(m, arg('margin'), row: row) : m;
        }
        converted++;
        // Uma Column que reparte o que sobra (Justify) dentro de uma caixa: no Flutter ocupa a
        // altura toda da caixa (um cartão numa grelha, um Container que enche a página). Do
        // tamanho do conteúdo, não tinha o que repartir.
        if (!(row && w == null) && mp['Justify'] != null) _fillsCenter(m);
        final box = <String, Object?>{
          'type': 'TFlowPanel',
          'name': unique(type == 'Card' ? 'Card' : 'Box'),
          // Dentro de uma linha, sem largura dada: uma linha que encolhe ao conteúdo (flexível),
          // não uma coluna de 360.
          'props': row && w == null
              ? {...props, 'Direction': 'fdRow', 'AutoSize': true}
              : {'Width': w ?? 360, ...props},
          'children': [m],
        };
        // Um ícone numa caixa de tamanho fixo (Container(width: 64, height: 64, child: Icon)): no
        // Flutter o Icon enche a caixa e desenha-se ao meio; no canto, ficava 16 px acima.
        if (w != null && h != null && m['type'] == 'TIcon') {
          (box['props']! as Map<String, Object?>).addAll({
            'Justify': 'fjCenter',
            'AlignItems': 'faCenter',
            'AutoSize': false,
          });
        }
        // Uma caixa com largura e altura (`Container(width: 64, height: 64, child: …)`) tem esse tamanho,
        // como no Flutter: com o AutoSize de omissão do TFlowPanel a altura não valia e as linhas do
        // ReorderableExample4 do material_ui ficavam com os 20 do texto em vez de 64 (m4-importador-1-2-21, B).
        if (w != null && h != null) (box['props']! as Map<String, Object?>).putIfAbsent('AutoSize', () => false);
        _setLiveColor(box, liveColor);
        final vertical = type == 'Card' ? _cardVertical(arg('margin')) : null;
        if (vertical != null) return _verticalMargin(box, vertical, row: row);
        // (a margem de um Container, fora da cor e do padding dele: m4-importador-1-2-30)
        return type == 'Container' ? _margemDoContainer(box, arg('margin'), row: row && w == null, w: w) : box;

      case ('Text', 'rich'):
        // Um TextSpan com vários estilos não cabe no Caption de um TLabel (é um texto só).
        return host(e, why: 'é um texto com vários estilos (TextSpan)');

      case ('Text', _):
        final scaler = arg('textScaler')?.unParenthesized;
        final fator = scaler == null ? null : _escalaLinearTexto(scaler);
        converted++;
        final name = named('Label', _string(_positional(a, 0)), from: _positional(a, 0));
        final props = <String, Object?>{'WordWrap': true, 'Width': 300};
        if (fator == null && scaler != null && scaler is! NullLiteral) {
          todos.add('$name: a escala do texto vem de uma expressão e não foi convertida.');
        } else if (fator != null) {
          if (fator > 0 && fator <= 10) {
            props['TextScaleFactor'] = fator;
          } else {
            todos.add('$name: TextScaleFactor aceita valores maiores que 0 e até 10. Ficou com a escala do ambiente.');
          }
        }
        final cap = caption(_positional(a, 0), name);
        if (cap != null) props['Caption'] = cap;
        textStyle(arg('style'), props, vivo: lowerFirst(name));
        // (um estilo que só se sabe ao correr vai em código: m4-importador-1-2-21, grupo D)
        runtimeTextStyle(arg('style'), name, props);
        // maxLines: n com overflow: TextOverflow.ellipsis → MaxLines (o resto fica cortado com …).
        final maxLines = _number(arg('maxLines'));
        if (maxLines != null && maxLines > 0 && _enumValue(arg('overflow')) == 'ellipsis') {
          props['MaxLines'] = maxLines.toInt();
          // As linhas partem na largura do sítio onde está, como no Flutter: com a do conteúdo
          // partiam nos 300 do Width e havia uma linha a mais (a prévia dos Avisos, a 1280 px).
          // (só o Align: com AutoSize = False perdia a altura do texto e cortava)
          if (!row) props['Align'] = 'alTop';
        }
        final align = _enumValue(arg('textAlign'));
        if (align == 'center') props['Alignment'] = 'taCenter';
        if (align == 'right' || align == 'end') props['Alignment'] = 'taRightJustify';
        return {'type': 'TLabel', 'name': name, 'props': props};

      case ('ElevatedButton' || 'FilledButton' || 'OutlinedButton' || 'TextButton' || 'FloatingActionButton', _):
        final fabElevation = type == 'FloatingActionButton' ? _numC(arg('elevation')) : null;
        if (type == 'FloatingActionButton' && arg('elevation') != null && arg('elevation') is! NullLiteral &&
            (fabElevation == null || !fabElevation.isFinite || (fabElevation < 0 && fabElevation != -1)) && _hostable(e)) {
          return host(e, why: 'a elevação do FAB não é um valor fixo representável no TButton');
        }
        converted++;
        // (FilledButton.icon, .tonalIcon, FloatingActionButton.extended: o texto vem no `label`)
        final labelled = ctor == 'icon' || ctor == 'extended' || (ctor?.endsWith('Icon') ?? false);
        var child = arg(labelled ? 'label' : 'child');
        // child: _busy ? CircularProgressIndicator() : Text('Entrar') → o texto fica no
        // botão (a espera mostra-se desativando-o: btn.enabled, ou uma TProgressBar).
        if (child is ConditionalExpression) {
          final textBranch = [
            child.thenExpression,
            child.elseExpression,
          ].where((x) => _call(x)?.$1 == 'Text').firstOrNull;
          if (textBranch != null) {
            todos.add(
              'Um botão trocava o texto por outro widget (${_Fonte._notaSegura(text(child))}): ficou com o '
              'texto; para mostrar a espera, desativa-o (enabled) ou usa uma TProgressBar pbMarquee.',
            );
            child = textBranch;
          }
        }
        final label = child == null ? null : _call(child);
        final capExpr = label != null && label.$1 == 'Text' ? _positional(label.$3, 0) : null;
        // Sem texto que dê nome: o do handler (onPressed: _save → BtnSave).
        final name = named('Btn', _string(capExpr), from: capExpr ?? arg('onPressed'));
        final props = <String, Object?>{
          // O FloatingActionButton é o botão flutuante do runtime (o do Material 3: a cor, o
          // ícone de 24, os cantos e o tamanho dele). Era um TButton cheio, com o ícone de 18.
          'Style': switch (type) {
            'FloatingActionButton' => switch (ctor) {
              'small' => 'bsFabSmall',
              'large' => 'bsFabLarge',
              _ => 'bsFab',
            },
            'FilledButton' => 'bsFilled',
            'OutlinedButton' => 'bsOutlined',
            'TextButton' => 'bsText',
            _ => 'bsElevated',
          },
          'AutoSize': true,
          // (a caixa do FloatingActionButton é a dele: 56, o .small 40 e o .large 96; o .extended
          // tem 56 de altura e a largura do texto, encostado à direita da caixa)
          'Height': type == 'FloatingActionButton' ? _fabSide(ctor) : 40,
          if (fabElevation != null && fabElevation.isFinite && fabElevation >= 0) 'Elevation': _whole(fabElevation),
          // (a caixa do .extended é larga, para caber um texto comprido: o botão encosta-se à
          // direita, e a parte vazia da caixa não apanha os toques)
          'Width': type == 'FloatingActionButton' ? (ctor == 'extended' ? 360 : _fabSide(ctor)) : 160,
          // As margens, a altura e a área de toque do botão do Flutter (o FAB tem outra forma).
          if (type != 'FloatingActionButton') 'FlutterMetrics': true,
          // FilledButton.tonal / .tonalIcon: o cheio com as cores do contentor secundário.
          if (type == 'FilledButton' && (ctor?.startsWith('tonal') ?? false)) ...{
            'Color': 'clSecondaryContainer',
            'Font.Color': 'clOnSecondaryContainer',
          },
        };
        final cap = caption(capExpr, name);
        if (cap != null) props['Caption'] = cap;
        if (child != null && label?.$1 != 'Text' && !(type == 'FloatingActionButton' && _iconName(child) != null)) {
          todos.add('$name: o conteúdo do botão não era um Text (${_Fonte._notaSegura(text(child))}).');
        }
        var iconArg = arg('icon');
        // `icon: _busy ? SizedBox(…spinner…) : Icon(Icons.x)`: fica o ícone, com a nota (como no
        // texto trocado por uma espera, acima).
        if (iconArg is ConditionalExpression) {
          final iconBranch = [
            iconArg.thenExpression,
            iconArg.elseExpression,
          ].where((x) => _call(x)?.$1 == 'Icon' && _iconName(x) != null).firstOrNull;
          if (iconBranch != null) {
            todos.add(
              '$name: o ícone do botão era trocado por uma espera (${_Fonte._notaSegura(text(iconArg))}): ficou o '
              'ícone; para mostrar a espera, desativa-o (enabled) ou usa uma TProgressBar pbMarquee.',
            );
            iconArg = iconBranch;
          }
        }
        final icon = _iconName(iconArg) ?? (type == 'FloatingActionButton' ? _iconName(child) : null);
        if (icon != null) props['Icon'] = icon;
        // O ícone que depende do estado (`Icon(c ? Icons.a : Icons.b)`, `c ? Icon(a) : Icon(b)`) fica no
        // _updateTexts, como no IconButton; antes o botão ficava sem ícone e sem aviso (m4-importador-1-2-23).
        if (icon == null && iconArg != null && type != 'FloatingActionButton') {
          // (pela barreira do texto-fonte, m4-importador-1-2-31: o nome sai da tabela, só a condição
          // passa pelo ESCOPO; recusada, a barreira já deixou a nota)
          final (iconCode, iconRefused) = _iconCode(iconArg, onde: '${lowerFirst(name)}.icon');
          if (iconCode != null) {
            updates.add('${lowerFirst(name)}.icon = $iconCode;');
          } else if (!iconRefused) {
            todos.add(
              '$name: o ícone (${_Fonte._notaSegura(text(iconArg))}) não é um Icon simples: ficou sem ícone.',
            );
          }
        }
        // O lado do ícone (`iconAlignment: IconAlignment.end`, no botão ou no `styleFrom`): à
        // direita do texto, ipRight; start é o de omissão, ipLeft. (m4-importador-1-1-10)
        final alignment = _enumValue(arg('iconAlignment')) ??
            RegExp(r'iconAlignment:\s*IconAlignment\.(\w+)').firstMatch(arg('style') == null ? '' : text(arg('style')!))?[1];
        if (icon != null && alignment == 'end') props['IconPosition'] = 'ipRight';
        // style: X.styleFrom(minimumSize: const Size.fromHeight(48)): o botão do Flutter fica com a
        // largura toda e essa altura (o botão "Ler a política" da Privacidade saía estreito e com 40).
        final minSize = RegExp(r'minimumSize:\s*(?:const\s+)?Size\.fromHeight\(\s*(\d+(?:\.\d+)?)\s*\)')
            .firstMatch(arg('style') == null ? '' : text(arg('style')!));
        if (minSize != null) {
          props['Height'] = _whole(double.parse(minSize[1]!));
          props['AutoSize'] = false;
          props['Align'] = 'alTop';
          // (com o FlutterMetrics o Height é a caixa com a área de toque: a altura do botão é o
          // MinHeight)
          props['MinHeight'] = _whole(double.parse(minSize[1]!));
        }
        // minimumSize: Size(w, h): a altura mínima também (o botão de 48 do convite de uma app real).
        final minWH = RegExp(r'minimumSize:\s*(?:const\s+)?Size\(\s*\d+(?:\.\d+)?\s*,\s*(\d+(?:\.\d+)?)\s*\)')
            .firstMatch(arg('style') == null ? '' : text(arg('style')!));
        if (minWH != null) props['MinHeight'] = _whole(double.parse(minWH[1]!));
        final h = handler(arg('onPressed'), name, 'OnClick');
        if (arg('onPressed') is NullLiteral) props['Enabled'] = false;
        return {
          'type': 'TButton',
          'name': name,
          'props': props,
          if (h != null) 'events': {'OnClick': h},
        };

      // CupertinoButton(child: Text(…), onPressed: …) e o .filled: o TButton com o estilo do iOS
      // (bsCupertino, bsCupertinoFilled), que o runtime desenha com o CupertinoButton do Flutter (fase 2,
      // 10/12). Com o que o TButton não mostra (padding, minimumSize, cor, um filho que não é um Text
      // simples) fica num host, como antes (ver [_cupertinoHost]).
      case ('CupertinoButton', null || 'filled') when _cupertinoButtonFits(a):
        converted++;
        final capExpr = _positional(_call(arg('child')!)!.$3, 0)!;
        final name = named('Btn', _string(capExpr), from: capExpr);
        final props = <String, Object?>{
          'Style': ctor == 'filled' ? 'bsCupertinoFilled' : 'bsCupertino',
          'AutoSize': true,
          'FlutterMetrics': true,
          'Height': 44,
          'Width': 160,
        };
        final cap = caption(capExpr, name);
        if (cap != null) props['Caption'] = cap;
        final h = handler(arg('onPressed'), name, 'OnClick');
        if (arg('onPressed') is NullLiteral) props['Enabled'] = false;
        return {
          'type': 'TButton',
          'name': name,
          'props': props,
          if (h != null) 'events': {'OnClick': h},
        };

      // TabBar(controller: _tabs, tabs: [Tab(…), …]) solta, sem TabBarView: um TPageControl com
      // TabsOnly, ligado ao controller (ver [_tabsOnly]). Num cartão ou numa moldura fica no host.
      case ('TabBar', null) when !inCard && !isFrame && _tabBarFits(a):
        return _tabsOnly(a);
      case ('CupertinoListSection', null || 'insetGrouped'):
        final section = _cupertinoListSection(a, inset: ctor == 'insetGrouped', row: row);
        if (section != null) return section;
        break;
      // A secção dos formulários do iOS: um TListSection com FormStyle (ver [_cupertinoFormSection]).
      case ('CupertinoFormSection', null || 'insetGrouped'):
        final section = _cupertinoFormSection(a, inset: ctor == 'insetGrouped', row: row);
        if (section != null) return section;
        break;
      // CupertinoListTile com textos, ícones do Material e o forward do iOS: TListTile lsCupertino
      // (DECISÃO B do Líder, 10/12; ver [_cupertinoTile]). O resto fica no host; com um leading do
      // Cupertino, com nota (os CupertinoIcons nas propriedades de ícone são da 1.1).
      case ('CupertinoListTile', null) when _cupertinoTileFits(a):
        return _cupertinoTile(a);
      case ('CupertinoListTile', null) when _hostable(e):
        // Com um leading dos CupertinoIcons: o motivo vai na nota do host e no relatório dos hosts por
        // raiz, uma nota só por linha (o portão do lote 8 contava duas por CupertinoListTile, e a nota do
        // host dizia «sem regra de conversão», o que não é verdade aqui).
        const why = 'o ícone à esquerda é dos CupertinoIcons, que as propriedades de ícone ainda não aceitam (vem na 1.1)';
        final cupertinoLeading = arg('leading') != null && text(arg('leading')!).contains('CupertinoIcons.');
        final nTodos = todos.length, nRoots = hostRoots.length;
        final hostMap = host(e, why: cupertinoLeading ? why : null);
        if (cupertinoLeading) {
          if (!todos.skip(nTodos).any((t) => t.contains(why))) {
            // (o host estruturado e o dos ramos não põem o motivo na nota: junta-se à nota dele, sobre este
            // CupertinoListTile, em vez de uma segunda; o portão do lote 45 contava duas por linha)
            // (a nota deste host, pelo nome: um CupertinoListTile de dentro, num host próprio, tem a dele)
            final i = todos.indexWhere((t) => t.startsWith('${hostMap['name']} '), nTodos);
            final title = _string(_cupertinoTileText(arg('title'))) ?? '…';
            if (i < 0) {
              todos.add('O CupertinoListTile `$title` ficou num host: $why.');
            } else {
              todos[i] = '${todos[i]} Ficou num host porque $why.';
            }
          }
          for (var k = nRoots; k < hostRoots.length; k++) {
            final r = hostRoots[k];
            // (só o host desta linha: um host de dentro, do trailing por exemplo, guarda o motivo dele)
            if (r.host == hostMap['name'] && r.cause != why) {
              hostRoots[k] = HostRoot(host: r.host, widget: r.widget, cause: why, offset: r.offset, origin: r.origin);
            }
          }
        }
        return hostMap;

      // PopupMenuButton(itemBuilder: (_) => [PopupMenuItem(…), …]): um TPopupMenu no formulário,
      // com um TMenuItem por item, e um botão com DropDownMenu a apontar para ele (o toque abre
      // o menu por baixo do botão). Num cartão ou numa moldura fica como estava, num host: o
      // menu é um componente do formulário, e lá cada item teria de ter o seu.
      case ('PopupMenuButton', null) when !inCard && !isFrame && _hostable(e):
        final extra = a.arguments.whereType<NamedArgument>().map((n) => n.name.lexeme).toSet().difference(const {
          'key', 'itemBuilder', 'onSelected', 'icon', 'child', 'tooltip', 'enabled', 'initialValue', //
          'shape', 'color', 'elevation', 'padding', 'iconSize', 'iconColor', 'surfaceTintColor', 'shadowColor',
          'splashRadius', 'menuPadding', 'clipBehavior', 'style', 'borderRadius',
        });
        // (o TPopupMenu abre por baixo do botão: o `position: PopupMenuPosition.under` é o mesmo)
        final pos = arg('position');
        if (pos != null && text(pos) == 'PopupMenuPosition.under') extra.remove('position');
        if (extra.isNotEmpty) return host(e, why: 'o menu de um botão (DropDownMenu) não tem `${extra.first}`');
        final list = _returnedList(arg('itemBuilder'));
        if (list == null) return host(e, why: 'os itens do menu não estão escritos no sítio (são gerados em código)');
        if (list.elements.any((el) => el is ForElement || el is SpreadElement)) {
          return host(e, why: 'os itens do menu não estão escritos no sítio (são gerados em código)');
        }
        final specs = _menuSpecs(list.elements);
        if (specs == null || specs.isEmpty) {
          return host(e, why: 'um item do menu tem mais do que um texto e um ícone, que é o que um TMenuItem mostra');
        }
        final onSelected = arg('onSelected');
        final leaves = _menuLeaves(specs);
        // Um `checked:` que lê o parâmetro do itemBuilder ou uma variável do build: no _updateTexts
        // esse nome não existe.
        final ib = arg('itemBuilder');
        final ibParams = ib is FunctionExpression
            ? {for (final p in ib.parameters?.parameters ?? const <FormalParameter>[]) ?p.name?.lexeme}
            : const <String>{};
        final local = {...ibParams, ...buildLocals}..remove('_');
        for (final l in leaves) {
          final ck = l.checked;
          if (ck == null || ck is BooleanLiteral || ck is NullLiteral) continue;
          final reads = RegExp(r'(?<![\w.])([A-Za-z_]\w*)').allMatches(text(ck)).map((m) => m[1]!);
          if (reads.any(local.contains)) {
            return host(e, why: 'o `checked` de um item lê uma variável do itemBuilder ou do build');
          }
        }
        if (onSelected != null && leaves.any((s) => s.press != null || s.value == null)) {
          // O histórico fornece um onSelected vazio. A ação está no onTap de cada item.
          final body = onSelected is FunctionExpression ? onSelected.body : null;
          if (body is! BlockFunctionBody || body.block.statements.isNotEmpty) {
            return host(e, why: 'o menu tem `onSelected` e um item com `onTap` ou sem `value`');
          }
        }
        // O botão: o `child` (um texto) ou o `icon`; sem nenhum, os três pontos do Flutter.
        final btnChild = arg('child');
        final btnText = btnChild == null ? null : _call(btnChild);
        if (btnChild != null && (btnText == null || btnText.$1 != 'Text' || btnText.$2 != null)) {
          return host(e, why: 'o botão do menu não é um texto nem um ícone');
        }
        final btnIcon = arg('icon') == null ? 'more_vert' : _iconName(arg('icon'));
        if (btnChild == null && btnIcon == null) return host(e, why: 'o ícone do botão do menu depende do estado');
        converted += 1 + specs.length;
        final capExpr = btnText == null ? null : _positional(btnText.$3, 0);
        final name = capExpr == null ? unique('BtnMenu') : named('Btn', _string(capExpr), from: capExpr);
        final props = <String, Object?>{'Style': 'bsText'};
        if (capExpr == null) {
          props.addAll({'Width': 48, 'Height': 48, 'Icon': btnIcon});
          final padding = arg('padding');
          if (padding != null && _literalEdgeSides(padding) == (0.0, 0.0, 0.0, 0.0)) {
            props['Padding'] = 0;
          }
          final iconExpr = arg('icon');
          final icon = iconExpr == null ? null : _call(iconExpr);
          final iconArgs = icon != null && icon.$1 == 'Icon' ? icon.$3 : null;
          final size = _numC((iconArgs == null ? null : _named(iconArgs, 'size')) ?? arg('iconSize'));
          final paint = (iconArgs == null ? null : _named(iconArgs, 'color')) ?? arg('iconColor');
          if (size != null && size > 0) props['IconSize'] = _whole(size);
          if (color(paint, quiet: true) case final ink?) props['IconColor'] = ink;
        } else {
          // (o menu com um texto: a área do toque é a do texto, 20 px de altura, não a de um botão)
          props.addAll({'AutoSize': true, 'Height': 20, 'Width': 160, 'Caption': caption(capExpr, name)});
        }
        final tip = _string(arg('tooltip'));
        if (tip != null) props['Hint'] = tip;
        final en = arg('enabled');
        if (en is BooleanLiteral) {
          if (!en.value) props['Enabled'] = false;
        } else if (en != null) {
          if (fonte(en, _Grau.escopo, onde: '${lowerFirst(name)}.enabled') case final cod?) updates.add('${lowerFirst(name)}.enabled = $cod;');
        }
        if (arg('initialValue') != null) {
          todos.add('$name: o `initialValue` do PopupMenuButton (o item realçado ao abrir) não tem equivalente.');
        }
        final menu = _menuOf(specs, onSelected: onSelected);
        props['DropDownMenu'] = menu['name'];
        return {'type': capExpr == null ? 'TIconButton' : 'TButton', 'name': name, 'props': props, '_menu': menu};

      // MenuAnchor(builder: (context, controller, child) => <botão que abre e fecha o menu>,
      // menuChildren: [MenuItemButton(…), …]): o mesmo, com o botão do builder.
      case ('MenuAnchor', null) when !inCard && !isFrame && _hostable(e):
        final extra = a.arguments.whereType<NamedArgument>().map((n) => n.name.lexeme).toSet().difference(const {
          'key',
          'builder',
          'menuChildren',
          'style',
        });
        if (extra.isNotEmpty) return host(e, why: 'o menu de um botão (DropDownMenu) não tem `${extra.first}`');
        final builder = arg('builder');
        final kids = arg('menuChildren');
        final ctrl = builder is FunctionExpression && (builder.parameters?.parameters.length ?? 0) == 3
            ? builder.parameters!.parameters[1].name?.lexeme
            : null;
        final button = _onlyReturn(builder);
        final bc = button == null ? null : _call(button);
        if (ctrl == null ||
            bc == null ||
            kids is! ListLiteral ||
            !const {'ElevatedButton', 'FilledButton', 'OutlinedButton', 'TextButton', 'IconButton'}.contains(bc.$1) ||
            !_menuToggle(_named(bc.$3, 'onPressed'), ctrl)) {
          return host(e, why: 'o MenuAnchor não é um botão que só abre e fecha o menu');
        }
        final specs = _menuSpecs(kids.elements);
        if (specs == null || specs.isEmpty) {
          return host(e, why: 'um item do menu tem mais do que um texto e um ícone, que é o que um TMenuItem mostra');
        }
        converted += 1 + specs.length;
        final m = conv(button!, row: row);
        // O toque do botão só abria e fechava o menu: é o que o DropDownMenu faz.
        final ev = (m['events'] as Map?)?['OnClick'];
        if (ev != null) handlers.remove(ev);
        m.remove('events');
        final menu = _menuOf(specs);
        (m['props']! as Map<String, Object?>)['DropDownMenu'] = menu['name'];
        m['_menu'] = menu;
        return m;

      case ('IconButton', _):
        final originalIcon = arg('icon');
        if (buttonBadgeNeedsHost(originalIcon)) {
          return host(e, why: 'o TIconButton não representa a configuração deste Badge');
        }
        final badge = navBadge(originalIcon);
        final iconExpr = badge?.icon ?? originalIcon;
        converted++;
        final name = unique('IconBtn');
        final props = <String, Object?>{'Width': 48, 'Height': 48, 'Style': ctor == 'filled' ? 'bsFilled' : 'bsText'};
        final icon = _iconName(iconExpr);
        if (icon != null) props['Icon'] = icon;
        // O ícone que depende do estado (`Icon(c ? Icons.a : Icons.b)`, `c ? Icon(a) : Icon(b)`,
        // `Icon(variável)`) fica no _updateTexts; antes o botão ficava sem ícone.
        final (iconCode, iconRefused) = icon != null ? (null, false) : _iconCode(iconExpr, onde: '${lowerFirst(name)}.icon');
        if (iconCode != null) {
          updates.add('${lowerFirst(name)}.icon = $iconCode;');
        } else if (icon == null && iconExpr != null && !iconRefused) {
          // (a nota não copia o texto da origem: só o início dele, limpo; ajuste D da Segurança)
          todos.add(
            '$name: o ícone (${_Fonte._notaSegura(text(iconExpr))}) não é um Icon simples: ficou sem ícone.',
          );
        }
        final tipExpr = arg('tooltip');
        final tip = _string(tipExpr);
        if (tip != null) {
          props['Hint'] = tip;
        } else if (tipExpr != null && tipExpr is! NullLiteral) {
          final nullable = _inferType(tipExpr)?.endsWith('?') ?? false;
          if (fonte(tipExpr, _Grau.escopo, onde: '${lowerFirst(name)}.hint') case final cod?) updates.add('${lowerFirst(name)}.hint = $cod${nullable ? " ?? ''" : ''};');
        }
        final h = handler(arg('onPressed'), name, 'OnClick');
        final button = <String, Object?>{
          'type': 'TIconButton',
          'name': name,
          'props': props,
          if (h != null) 'events': {'OnClick': h},
        };
        return badge == null ? button : iconBadge(badge, button);

      case ('Icon', null):
        final icon = _iconName(e);
        final iconExpr = _positional(a, 0);
        // Icon(icon, …) com o ícone numa variável (um parâmetro de badge(IconData icon, …)):
        // o TIcon recebe-o em código.
        if (icon == null && iconExpr == null) return host(e);
        converted++;
        final size = _number(arg('size')) ?? 24;
        final iname = named('Icon', null, from: iconExpr);
        final props = <String, Object?>{'Icon': ?icon, 'IconSize': size, 'Width': size, 'Height': size};
        if (icon == null) { if (fonte(iconExpr!, _Grau.escopo, onde: '${lowerFirst(iname)}.icon') case final cod?) updates.add('${lowerFirst(iname)}.icon = $cod;'); }
        final ce = arg('color');
        if (ce is SimpleIdentifier) {
          if (fonte(ce, _Grau.escopo, onde: '${lowerFirst(iname)}.iconColor') case final cod?) updates.add('${lowerFirst(iname)}.iconColor = $cod;');
        } else if (!_corCondicional(ce, '${lowerFirst(iname)}.iconColor', props, 'IconColor')) {
          final col = color(ce);
          if (col != null) props['IconColor'] = col;
        }
        return {'type': 'TIcon', 'name': iname, 'props': props};

      case ('TextField' || 'TextFormField', null):
        converted++;
        final maxLines = _number(arg('maxLines'));
        final multi = (maxLines ?? 1) > 1 || arg('maxLines') is NullLiteral;
        // EditEmail (o controller _email), EditNome (labelText: 'Nome'), EditSearch (l10n.search)…
        final decArgs = arg('decoration') == null ? null : _call(arg('decoration')!)?.$3;
        final labelArg = decArgs == null ? null : (_named(decArgs, 'labelText') ?? _named(decArgs, 'hintText'));
        final name = named(multi ? 'Memo' : 'Edit', _string(labelArg), from: arg('controller') ?? labelArg);
        final props = <String, Object?>{'Width': 360, 'Height': multi ? 96 : 40};
        if (multi) {
          // maxLines: null (cresce sem limite) ou N: um TMemo que cresce com o texto.
          props['AutoSize'] = true;
          props['MaxLines'] = maxLines?.toInt() ?? 0;
          // Sem minLines, o TextField do Flutter tem logo a altura das maxLines (5 linhas com
          // maxLines: 5), e com maxLines: null começa com uma; o TMemo começava com 3 (a
          // Descrição do form_app ficava com 75 em vez de 152, e o que vinha por baixo subia 77).
          final minLines = _number(arg('minLines'));
          props['MinLines'] = (minLines ?? maxLines ?? 1).toInt();
        }
        final kb = text(arg('keyboardType') ?? arg('textInputAction') ?? e).contains('TextInputType')
            ? switch (RegExp(r'TextInputType\.(\w+)').firstMatch(text(arg('keyboardType') ?? e))?[1]) {
                'number' => text(arg('keyboardType')!).contains('decimal: true') ? 'ktDecimal' : 'ktNumber',
                'numberWithOptions' => text(arg('keyboardType')!).contains('decimal: true') ? 'ktDecimal' : 'ktNumber',
                'emailAddress' => 'ktEmail',
                'url' => 'ktUrl',
                'phone' => 'ktPhone',
                _ => null,
              }
            : null;
        if (kb != null && !multi) props['KeyboardType'] = kb;
        final deco = arg('decoration');
        final dc = deco == null ? null : _call(deco);
        // As medidas do TextField do Flutter (letra, margens, 56 px com rótulo), também no TMemo
        // (que as tem desde o a4363fa: a Descrição do form_app/FormFormWidgetsDemo ficava densa,
        // com letra 14).
        props['FlutterMetrics'] = true;
        // A moldura, o raio, o fundo e a margem da decoração (escrita no sítio, ou numa função da
        // app que a devolve: o ApiKey do dynamic_theme).
        final m3 = <String, double>{
          if (dc != null && dc.$1 == 'InputDecoration') ..._m3DecoMetrics(dc.$3),
          if (deco is MethodInvocation && deco.target == null)
            for (final k in const [
              'outlined',
              'radius',
              'filled',
              'padding',
              'padL',
              'padT',
              'padR',
              'padB',
              'paddingOther',
            ])
              k: ?cardWidgets['${deco.methodName.name}#$k'],
        };
        if (m3['outlined'] != null) props['Outlined'] = true;
        if (m3['radius'] case final r?) props['BorderRadius'] = r == r.truncateToDouble() ? r.toInt() : r;
        if (m3['filled'] != null) {
          props['Filled'] = true;
          // A cor do fundo (`fillColor`): a Color do campo; uma que não se converte fica com a nota.
          final fill = dc != null && dc.$1 == 'InputDecoration' ? color(_named(dc.$3, 'fillColor')) : null;
          if (fill != null) props['Color'] = fill;
        }
        num whole(double v) => v == v.truncateToDouble() ? v.toInt() : v;
        if (m3['padding'] case final p?) props['ContentPadding'] = whole(p);
        // Lados diferentes: um por lado (as 3 notas de um projeto real, `symmetric(vertical: 8)`).
        for (final (k, prop) in const [
          ('padL', 'ContentPaddingLeft'),
          ('padT', 'ContentPaddingTop'),
          ('padR', 'ContentPaddingRight'),
          ('padB', 'ContentPaddingBottom'),
        ]) {
          if (m3[k] case final v?) props[prop] = whole(v);
        }
        if (m3['paddingOther'] != null) {
          todos.add('$name: o contentPadding não é um EdgeInsets com números escritos (é um valor do código, ou um '
              'EdgeInsetsDirectional): ficou o do Flutter.');
        }
        if (dc != null && dc.$1 == 'InputDecoration') {
          // O labelText é o rótulo (LabelText: dentro do campo vazio, sobe para a borda ao
          // escrever); o hintText, o texto de ajuda (TextHint).
          for (final (param, prop, field) in [
            // (o TMemo também, desde o dd88015 do Produto: o "Description" do form_app perdia-se)
            ('labelText', 'LabelText', 'labelText'),
            ('hintText', 'TextHint', 'textHint'),
          ]) {
            final expr = _named(dc.$3, param);
            final value = _string(expr);
            if (value != null) {
              props[prop] = value;
            } else if (expr != null && expr is! NullLiteral) {
              // labelText: l10n.email (texto que vem do código): fica no _updateTexts.
              if (fonte(expr, _Grau.escopo, onde: '${lowerFirst(name)}.$field') case final cod?) updates.add('${lowerFirst(name)}.$field = $cod;');
            }
          }
          final helpExpr = _named(dc.$3, 'helperText');
          final help = _string(helpExpr);
          if (help != null) {
            props['HelperText'] = help;
          } else if (helpExpr != null && helpExpr is! NullLiteral) {
            // Um texto com interpolação ou das traduções ('Mínimo $n caracteres', l10n.x): fica no
            // _updateTexts (antes perdia-se).
            final nullable = _inferType(helpExpr)?.endsWith('?') ?? false;
            if (fonte(helpExpr, _Grau.escopo, onde: '${lowerFirst(name)}.helperText') case final cod?) updates.add('${lowerFirst(name)}.helperText = $cod${nullable ? " ?? ''" : ''};');
          }
          final err = _named(dc.$3, 'errorText');
          if (_string(err) != null) {
            props['ErrorText'] = _string(err);
          } else if (err != null && err is! NullLiteral) {
            if (fonte(err, _Grau.escopo, onde: '${lowerFirst(name)}.errorText') case final cod?) updates.add('${lowerFirst(name)}.errorText = $cod ?? \'\';');
          }
        }
        // A decoração de uma função da app que recebe a dica ou o rótulo (ver
        // [decorationFunctions]): o argumento nessa posição.
        // (também no TMemo: tem a dica e o rótulo desde o dd88015, e as medidas do M3 desde o
        // a4363fa)
        if (deco is MethodInvocation && deco.target == null) {
          for (final (key, prop, field) in const [
            ('hint', 'TextHint', 'textHint'),
            ('label', 'LabelText', 'labelText'),
          ]) {
            final at = cardWidgets['${deco.methodName.name}#$key']?.toInt();
            final arg = at == null ? null : _positional(deco.argumentList, at);
            if (arg == null) continue;
            final value = _string(arg);
            if (value != null) {
              props[prop] = value;
            } else {
              if (fonte(arg, _Grau.escopo, onde: '${lowerFirst(name)}.$field') case final cod?) updates.add('${lowerFirst(name)}.$field = $cod;');
            }
          }
        }
        // Palavra-passe: qualquer obscureText que não seja "false" esconde o texto (por
        // segurança, mesmo que dependa de uma variável, como o botão do "olho").
        final obscure = arg('obscureText');
        if (obscure != null && _bool(obscure) != false && !multi) {
          props['Password'] = true;
          if (_bool(obscure) == null) {
            if (fonte(obscure, _Grau.escopo, onde: '${lowerFirst(name)}.password') case final cod?) updates.add('${lowerFirst(name)}.password = $cod;');
          }
        }
        final suffix = dc == null ? null : _named(dc.$3, 'suffixIcon');
        final prefix = dc == null ? null : _named(dc.$3, 'prefixIcon');
        // Os ícones dentro do campo: prefixIcon: Icon(Icons.x) → PrefixIcon; suffixIcon:
        // Icon(Icons.x) → SuffixIcon, ou IconButton(icon: Icon(Icons.x), onPressed: f) →
        // SuffixIcon + OnSuffixClick; o olho que troca o obscureText → PasswordToggle.
        String? suffixClick;
        var suffixDone = false;
        if (prefix != null && !multi) {
          final icon = _call(prefix)?.$1 == 'Icon' ? _iconName(prefix) : null;
          if (icon != null) {
            props['PrefixIcon'] = icon;
            converted++;
          } else {
            todos.add(
              '$name: o prefixIcon (${_Fonte._notaSegura(text(prefix))}) não é um Icon(Icons.x): ficou de fora.',
            );
          }
        }
        var sc = suffix == null || multi ? null : _call(suffix);
        // Um widget do ficheiro sem estado que devolve o botão (`_ClearButton(controller: _c)`, com
        // `build` → `IconButton(icon: Icon(Icons.clear), onPressed: () => controller.clear())`):
        // conta o botão, com os argumentos no lugar dos parâmetros (o botão de limpar dos campos
        // do material_3_demo perdia-se).
        final opened = sc == null ? null : _openedLocalButton(sc);
        if (opened != null) sc = opened.$1;
        if (sc != null && sc.$1 == 'Icon' && _iconName(suffix) != null) {
          props['SuffixIcon'] = _iconName(suffix);
          converted++;
          suffixDone = true;
        } else if (sc != null && sc.$1 == 'IconButton') {
          final flag = obscure == null ? null : text(obscure).replaceFirst(RegExp(r'^!\s*'), '');
          final onPressed = _named(sc.$3, 'onPressed');
          final toggles =
              flag != null &&
              RegExp(r'^[\w.]+$').hasMatch(flag) &&
              onPressed != null &&
              text(onPressed).contains(RegExp('${RegExp.escape(flag)}\\s*=\\s*!\\s*${RegExp.escape(flag)}'));
          final icon = _named(sc.$3, 'icon');
          if (toggles) {
            // O olho: o TEdit mostra e esconde a palavra-passe sozinho; o Password fica ligado.
            props
              ..['Password'] = true
              ..['PasswordToggle'] = true;
            updates.removeWhere((u) => u.startsWith('${lowerFirst(name)}.password = '));
            converted++;
            suffixDone = true;
          } else if (icon != null && _iconName(icon) != null) {
            props['SuffixIcon'] = _iconName(icon);
            suffixClick = handler(onPressed, name, 'OnSuffixClick');
            // (o botão de um widget do ficheiro: os parâmetros dele passam a ser os argumentos)
            final body = suffixClick == null ? null : handlers[suffixClick];
            if (body != null && opened != null) {
              var b = body;
              for (final e in opened.$2.entries) {
                b = b.replaceAllMapped(RegExp('(?<![.\\w])${RegExp.escape(e.key)}\\b(?!\\s*:)'), (_) => e.value);
              }
              handlers[suffixClick!] = b;
            }
            converted++;
            suffixDone = true;
          }
        }
        if (suffix != null && !suffixDone && obscure == null && !multi) {
          todos.add(
            '$name: o suffixIcon (${_Fonte._notaSegura(text(suffix))}) não é um ícone nem um botão de ícone: ficou de fora.',
          );
        }
        if (suffix != null && !suffixDone && obscure != null) {
          // obscureText: !_show → a variável a trocar é _show (não "!_show").
          final flag = text(obscure).replaceFirst(RegExp(r'^!\s*'), '');
          final simpleVar = RegExp(r'^[\w.]+$').hasMatch(flag);
          final how = _bool(obscure) == null && simpleVar
              ? '`$flag = !$flag; _updateTexts();` (o _updateTexts já põe `${lowerFirst(name)}.password = ${text(obscure)}`)'
              : '`${lowerFirst(name)}.password = !${lowerFirst(name)}.password;`';
          todos.add(
            '$name: o botão do "olho" (suffixIcon) não foi convertido. Põe o $name numa linha (TFlowPanel '
            'fdRow) com Align = alClient e um TIconButton ao lado cujo OnClick faz $how.',
          );
        }
        final enabled = arg('enabled');
        if (_bool(enabled) == false) {
          props['Enabled'] = false;
        } else if (enabled != null && _bool(enabled) == null) {
          if (fonte(enabled, _Grau.escopo, onde: '${lowerFirst(name)}.enabled') case final cod?) updates.add('${lowerFirst(name)}.enabled = $cod;');
        }
        final validator = arg('validator');
        if (validator != null && validator is! NullLiteral) validators[name] = text(validator);
        final max = _number(arg('maxLength'));
        if (max != null) {
          props['MaxLength'] = max.toInt();
          // O TextField do Flutter mostra o contador ("0/120") por baixo, a não ser que o
          // esconda (`counterText: ''`, ou um `buildCounter`).
          final counter = dc == null ? null : _named(dc.$3, 'counterText');
          final hidden = (counter != null && _string(counter) == '') || arg('buildCounter') != null;
          // (também no TMemo, que tem o ShowCounter desde o b6f35ca do Produto: um TextField de
          // várias linhas com maxLength perdia o contador)
          if (!hidden) props['ShowCounter'] = true;
        }
        final ctl = arg('controller');
        if (ctl is SimpleIdentifier) {
          controllers[ctl.name] = lowerFirst(name);
          // O texto com que o controller começa (`final _name = TextEditingController(text:
          // 'Ana')`): fica no Text do campo (antes perdia-se e o campo abria vazio).
          final init = RegExp(
            '\\b${RegExp.escape(ctl.name)}\\s*=\\s*TextEditingController\\(\\s*text:\\s*(\'[^\'\\\\\$]*\'|"[^"\\\\\$]*")\\s*,?\\s*\\)',
          ).firstMatch(src);
          if (init != null && !multi) {
            props['Text'] = init[1]!.substring(1, init[1]!.length - 1);
          } else if (_controllerText(ctl.name) case final start?) {
            // O texto vem do código (`TextEditingController(text: widget.settings.value.baseUrl)`):
            // fica no Text do campo ao abrir (perdia-se e o campo abria vazio: a Ligação de
            // outra app real).
            startLines.add('${lowerFirst(name)}.text = ${text(start)};');
          }
          todos.add(
            'O controller `${ctl.name}` passou a ser o $name: no código copiado, `${ctl.name}.text` virou `${lowerFirst(name)}.text`.',
          );
        }
        final h = handler(arg('onChanged'), name, 'OnChange', replaceParamWith: '${lowerFirst(name)}.text');
        final hs = multi
            ? null
            : handler(
                arg('onSubmitted') ?? arg('onFieldSubmitted'),
                name,
                'OnSubmit',
                replaceParamWith: '${lowerFirst(name)}.text',
              );
        return {
          'type': multi ? 'TMemo' : 'TEdit',
          'name': name,
          'props': props,
          if (h != null || hs != null || suffixClick != null)
            'events': {'OnChange': ?h, 'OnSubmit': ?hs, 'OnSuffixClick': ?suffixClick},
        };

      case ('CheckboxListTile' || 'SwitchListTile', null) when _tileFits(type, a, tituloAlternado: tituloAlternado != null):
        converted++;
        return _listTile(type, a, tituloAlternado: tituloAlternado);

      case ('Chip' || 'ActionChip' || 'FilterChip' || 'ChoiceChip' || 'InputChip', null) when _chipFits(type, a):
        converted++;
        return _chip(type, a);

      case ('RadioListTile', null) when _tileFits(type, a) && _radioGroupOf(a) != null:
        converted++;
        return _listTile(type, a);

      // m5-ide-1-3-78: um CupertinoSwitch simples (só value e onChanged) é um TSwitch do iOS, com os 59 × 39 do SDK
      // (_kSwitchSize), em vez de um host (a -34): o runtime desenha o mesmo CupertinoSwitch.
      case ('CupertinoSwitch', null) when _cupertinoSwitchFits(a):
        converted++;
        final name = named('Switch', null);
        final props = <String, Object?>{'Width': 59, 'Height': 39, 'Style': 'swCupertino'};
        final v = arg('value');
        if (_bool(v) != null) {
          props['Checked'] = _bool(v);
        } else if (v != null) {
          // (o designer mostra o valor inicial literal do campo; o código mantém a ligação: m4-importador-1-3-39)
          if (_fieldInitialBool(v) case final ini?) props['Checked'] = ini;
          final nullable = _inferType(v)?.endsWith('?') ?? false;
          if (fonte(v, _Grau.escopo, onde: '${lowerFirst(name)}.checked') case final cod?) {
            updates.add('${lowerFirst(name)}.checked = $cod${nullable ? ' ?? false' : ''};');
          }
        }
        final h = handler(arg('onChanged'), name, 'OnClick', replaceParamWith: '${lowerFirst(name)}.checked');
        return {
          'type': 'TSwitch',
          'name': name,
          'props': props,
          if (h != null) 'events': {'OnClick': h},
        };

      case ('Checkbox' || 'Switch' || 'CheckboxListTile' || 'SwitchListTile', _):
        converted++;
        final isSwitch = type.startsWith('Switch');
        final title = arg('title');
        final t = title == null ? null : _call(title);
        final capExpr = t != null && t.$1 == 'Text' ? _positional(t.$3, 0) : null;
        final name = named(isSwitch ? 'Switch' : 'Check', _string(capExpr), from: capExpr);
        // Sem título (um Switch ou Checkbox solto) só há o quadrado: fica da largura dele, e dois
        // lado a lado cabem numa linha.
        final bare = title == null && !type.endsWith('ListTile');
        final props = <String, Object?>{
          'Width': bare ? (isSwitch ? 60 : 40) : 360,
          // A linha de um CheckboxListTile ou de um SwitchListTile tem 56 de altura (a de um
          // ListTile de uma linha); a caixa solta tem 40.
          'Height': type.endsWith('ListTile') ? 56 : 40,
          'WordWrap': isSwitch ? true : null,
        }..removeWhere((k, v) => v == null);
        if (!isSwitch) props.remove('WordWrap');
        final cap = caption(capExpr, name);
        if (cap != null) props['Caption'] = cap;
        final v = arg('value');
        if (_bool(v) != null) {
          props['Checked'] = _bool(v);
        } else if (v != null) {
          // (o designer mostra o valor inicial literal do campo; o código mantém a ligação: m4-importador-1-3-39)
          if (_fieldInitialBool(v) case final ini?) props['Checked'] = ini;
          // Um `bool?` (caixa de três estados): o estado indefinido mostra-se por marcar.
          final nullable = _inferType(v)?.endsWith('?') ?? false;
          if (fonte(v, _Grau.escopo, onde: '${lowerFirst(name)}.checked') case final cod?) updates.add('${lowerFirst(name)}.checked = $cod${nullable ? ' ?? false' : ''};');
        }
        final h = handler(arg('onChanged'), name, 'OnClick', replaceParamWith: '${lowerFirst(name)}.checked');
        final box = <String, Object?>{
          'type': isSwitch ? 'TSwitch' : 'TCheckBox',
          'name': name,
          'props': props,
          if (h != null) 'events': {'OnClick': h},
        };
        // CheckboxListTile(title:, subtitle:, secondary:): a caixa só tem um texto. Com mais do
        // que o título (a explicação por baixo, um ícone ao lado, um título que não é um texto),
        // sai a linha toda, como a de um ListTile: os textos numa coluna e a caixa ao lado, sem
        // texto. Tocar na linha marca a caixa, como no original. (Antes o `subtitle` e o
        // `secondary` caíam sem aviso.)
        final subtitle = arg('subtitle'), secondary = arg('secondary');
        if (type.endsWith('ListTile') &&
            (subtitle != null || secondary != null || (title != null && capExpr == null))) {
          converted++;
          props
            ..remove('Caption')
            ..remove('WordWrap')
            ..['Width'] = isSwitch ? 60 : 40
            ..['Height'] = 40;
          updates.removeWhere((u) => u.startsWith('${lowerFirst(name)}.caption = '));
          final tile = named('Tile', _string(capExpr), from: capExpr ?? title ?? subtitle);
          Map<String, Object?> side(Expression x) {
            final m = conv(x, row: true);
            final p = m['props'] as Map<String, Object?>?;
            if (m['type'] == 'TWidgetHost' && p != null && p['Align'] != 'alClient' && !_fixedWidth.contains(m)) {
          p['ContentWidth'] = true;
        }
            return m;
          }

          final texts = <String, Object?>{
            'type': 'TFlowPanel',
            'name': unique('TileText'),
            'props': {'Padding': 0, 'Gap': 2, 'AlignItems': 'faStretch', 'Align': 'alClient'},
            'children': [if (title != null) conv(title), if (subtitle != null) conv(subtitle)],
          };
          // A caixa fica à direita, a não ser que o original a peça à esquerda; o `secondary`
          // vai para o outro lado.
          final leading = _enumValue(arg('controlAffinity')) == 'leading';
          final other = secondary == null ? null : side(secondary);
          String? tap;
          // (o corpo do handler da caixa repete-se aqui, depois de a marcar: numa moldura ou num
          // cartão o handler não é um método que se possa chamar pelo nome)
          final onBox = h == null ? null : handlers[h];
          final open = onBox?.indexOf('{') ?? -1;
          if (onBox != null && open >= 0) {
            final c = lowerFirst(name);
            tap = '${lowerFirst(tile)}Click';
            handlers[tap] =
                '${onBox.substring(0, open + 1)}\n    if (!$c.enabled) return;\n    $c.checked = !$c.checked;${onBox.substring(open + 1)}';
          }
          return {
            'type': 'TFlowPanel',
            'name': tile,
            // (8 de margem: com a caixa, que pede 56 de altura, a linha fica com os 72 de um
            // ListTile de duas linhas)
            'props': {'Direction': 'fdRow', 'Padding': 8, 'Gap': 16, 'Width': 360, 'AlignItems': 'faCenter'},
            if (tap != null) 'events': {'OnClick': tap},
            'children': [if (leading) box else ?other, texts, if (leading) ?other else box],
          };
        }
        return box;

      case ('SegmentedButton', null):
        // As opções: uma lista escrita no sítio, com um ButtonSegment(value:, label: Text(…))
        // por elemento (dentro de um `for` ou de um `if` também). Dela tiram-se duas listas com
        // o mesmo feitio: a dos textos e a dos valores.
        final segments = arg('segments');
        final literal = segments is ListLiteral ? segments : null;
        final mapeados = literal == null ? _segmentosDeMap(segments) : null;
        if (segments == null || (literal == null && mapeados == null)) {
          return host(e, why: 'as opções do SegmentedButton não estão escritas no sítio ou não são um map simples de uma lista finita');
        }
        if (mapeados != null && arg('style') != null) return host(e, why: 'o estilo dos segmentos mapeados fica no original');
        final cells = literal == null ? const <_SegmentCell>[] : _segmentCells(literal);
        if (cells == null) {
          return host(
            e,
            why: 'um segmento tem mais do que um texto e um ícone simples, que é o que o TSegmentedButton mostra',
          );
        }
        final extra = a.arguments.whereType<NamedArgument>().map((n) => n.name.lexeme).toSet().difference(const {
          'key',
          'segments',
          'selected',
          'onSelectionChanged',
          'multiSelectionEnabled',
          'emptySelectionAllowed',
          'showSelectedIcon',
          'style',
        });
        if (extra.isNotEmpty) return host(e, why: 'o TSegmentedButton não tem `${extra.first}`');
        final multi = _bool(arg('multiSelectionEnabled')), showIcon = _bool(arg('showSelectedIcon'));
        final empty = _bool(arg('emptySelectionAllowed'));
        if ((arg('multiSelectionEnabled') != null && multi == null) ||
            (arg('showSelectedIcon') != null && showIcon == null) ||
            (arg('emptySelectionAllowed') != null && empty == null)) {
          return host(e, why: 'uma opção do SegmentedButton depende do estado');
        }
        final isMulti = multi ?? false;
        // Com uma só escolha o TSegmentedButton mostra sempre uma: "nenhuma" não tem como.
        if (!isMulti && (empty ?? false)) {
          return host(
            e,
            why: 'com `emptySelectionAllowed` pode não haver escolha, e o TSegmentedButton de uma escolha mostra sempre uma',
          );
        }
        final selected = arg('selected');
        if (selected == null) return host(e, why: 'SegmentedButton sem `selected:`');
        // `selected: {_view}`: o valor escolhido é o único elemento do Set.
        final only =
            selected is SetOrMapLiteral && selected.elements.length == 1 && selected.elements.single is Expression
            ? selected.elements.single as Expression
            : null;
        converted++;
        final name = unique('Segmented'), field = lowerFirst(name);
        final plain = cells.every((c) => !c.nested);
        final labels = mapeados?.rotulos ?? <String?>[for (final c in cells) _string(c.label)];
        // As medidas do SegmentedButton do Flutter (40 px, 48 de área de toque no telemóvel): sem
        // altura fixa, que no contentor que flui conta a do Flutter.
        final props = <String, Object?>{'Width': 360, 'FlutterMetrics': true};
        // A lista dos segmentos e o `selected:` vão para o _updateTexts pela barreira do texto-fonte (as
        // partes que se copiam saem de dentro deles); recusado, o botão fica como no desenho.
        final segmentsOk = fonte(segments, _Grau.escopo, onde: '$field.items') != null;
        final selectedCod = segmentsOk ? fonte(selected, _Grau.escopo, onde: '$field.itemIndex') : null;
        final selectedCall = selected is SimpleIdentifier || selected is PrefixedIdentifier || selected is PropertyAccess
            ? selectedCod
            : '($selectedCod)';
        String listOf(Expression Function(_SegmentCell c) pick) {
          // O texto da lista original, com cada ButtonSegment(…) trocado pela parte que interessa.
          final lista = literal!;
          var out = text(lista);
          for (final c in cells.reversed) {
            final from = c.node.offset - lista.offset, to = c.node.end - lista.offset;
            out = out.replaceRange(from, to, text(pick(c)));
          }
          return out.replaceFirst(RegExp(r'^(const\s+)?(<[^\[]*>)?\s*\['), '[').replaceAll(RegExp(r',\s*\]$'), ']');
        }

        if (plain && labels.every((l) => l != null)) {
          props['Items'] = [for (final l in labels) l!];
          // A largura só conta onde o pai não estica (uma linha, o trailing de um ListTile): com
          // os 360 de omissão o botão empurrava o resto. Fica uma estimativa por cima do que os
          // segmentos ocupam (24 de margens e 8,5 por letra; 30 de um ícone ou do ✓ da escolhida).
          // O SegmentedButton dá a todos os segmentos a largura do mais largo: com a soma de cada
          // um, os de texto mais curto davam espaço que o mais largo não tinha, e o "Month" do
          // material_3_demo/FormSegmentedButtons partia-se em duas linhas (56 de altura, não 48).
          // O ✓ fica no lugar do ícone; só ocupa espaço nos segmentos sem ícone.
          var widest = 0.0;
          for (var i = 0; i < labels.length; i++) {
            final mark = showIcon != false || (mapeados == null && cells[i].icon != null) ? 30 : 0;
            final w = 24 + 8.5 * labels[i]!.length + mark;
            if (w > widest) widest = w;
          }
          props['Width'] = (2 + widest * labels.length).ceil();
        } else if (segmentsOk) {
          updates.add('$field.items.assign(${_oneLine(listOf((c) => c.label))});');
        }
        if (cells.any((c) => c.icon != null)) props['Icons'] = [for (final c in cells) c.icon ?? ''];
        if (showIcon == false) props['ShowSelectedIcon'] = false;
        if (isMulti) props['MultiSelect'] = true;
        if (arg('style') != null) {
          todos.add('O `style:` do SegmentedButton ($name) ficou de fora: o TSegmentedButton usa o tema.');
        }
        final values = mapeados?.valores ?? _oneLine(listOf((c) => c.value));
        // O estado manda no que o botão mostra; no handler, o Set que o original recebia
        // refaz-se com os valores dos segmentos escolhidos.
        final String chosen;
        if (isMulti) {
          if (selectedCod != null) {
            updates.add(
              '$field.selectedIndexes = {for (final (i, v) in $values.indexed) if ($selectedCall.contains(v)) i};',
            );
          }
          chosen = '{for (final i in $field.selectedIndexes) $values[i]}';
        } else {
          // (o `only` está dentro do `selected`, que já passou a barreira)
          final onlyCod = only == null || selectedCod == null ? null : fonte(only, _Grau.escopo, onde: '$field.itemIndex');
          if (selectedCod != null) {
            updates.add('$field.itemIndex = $values.indexOf(${onlyCod ?? '$selectedCall.first'});');
          }
          chosen = '{$values[$field.itemIndex]}';
        }
        final change = arg('onSelectionChanged');
        final h = handler(change, name, 'OnChange', replaceParamWith: chosen);
        if (h == null) {
          props['Enabled'] = false;
        } else if (!isMulti) {
          // `{valor}.first` (o `s.first` do original) é só o valor.
          final one = chosen.substring(1, chosen.length - 1);
          handlers[h] = handlers[h]!.replaceAll(RegExp('${RegExp.escape(chosen)}\\.(first|single)\\b(?!OrNull)'), one);
        }
        return {
          'type': 'TSegmentedButton',
          'name': name,
          'props': props,
          if (h != null) 'events': {'OnChange': h},
        };

      case ('Slider', null):
        converted++;
        final name = unique('TrackBar');
        // (48: a altura do Slider do Material 3; com 40 o que vinha a seguir subia 8 px)
        final props = <String, Object?>{'Width': 360, 'Height': 48};
        final mn = _number(arg('min')), mx = _number(arg('max'));
        if (mn != null) props['Min'] = mn;
        if (mx != null) props['Max'] = mx;
        final v = arg('value');
        if (_number(v) != null) {
          props['Position'] = _number(v);
        } else if (v != null) {
          if (fonte(v, _Grau.escopo, onde: '${lowerFirst(name)}.position') case final cod?) updates.add('${lowerFirst(name)}.position = $cod;');
        }
        final h = handler(arg('onChanged'), name, 'OnChange', replaceParamWith: '${lowerFirst(name)}.position');
        return {
          'type': 'TTrackBar',
          'name': name,
          'props': props,
          if (h != null) 'events': {'OnChange': h},
        };

      case ('Image', 'asset' || 'network'):
        final path = _string(_positional(a, 0));
        if (path == null) return host(e, why: 'o caminho da imagem não era fixo');
        if (!validPicturePath(path, network: ctor == 'network')) {
          return host(e, why: 'o caminho da imagem não é válido');
        }
        converted++;
        final props = <String, Object?>{
          'Picture': path,
          'Width': _number(arg('width')) ?? 360,
          'Height': _number(arg('height')) ?? 160,
        };
        final fit = _enumValue(arg('fit'));
        if (fit != null) {
          props['Fit'] = switch (fit) {
            'cover' => 'ifCover',
            'contain' => 'ifContain',
            'fill' => 'ifFill',
            'fitWidth' => 'ifFitWidth',
            _ => 'ifAuto',
          };
        }
        if (ctor == 'asset') todos.add('Confirma que `$path` está nos assets do pubspec.');
        _imageSpace(a, props);
        return {'type': 'TImage', 'name': unique('Image'), 'props': props};

      case ('CircularProgressIndicator' || 'LinearProgressIndicator', null):
        converted++;
        final name = unique('Progress');
        final v = arg('value');
        // O circular fica no modo circular do runtime (TProgressBar.Circular), com os 36 x 36 que o
        // CircularProgressIndicator tem sem medidas (m4-importador-1-3-22); dava uma barra de 200 x 8.
        final props = type == 'CircularProgressIndicator'
            ? <String, Object?>{'Width': 36, 'Height': 36, 'Position': 0, 'Circular': true}
            : <String, Object?>{'Width': 200, 'Height': 8, 'Position': 0};
        if (v == null || v is NullLiteral) {
          props['Style'] = 'pbMarquee'; // sem valor: a barra a correr ("a trabalhar…")
        } else if (_number(v) != null) {
          props['Position'] = _number(v)! * 100;
        } else {
          // O `?? 0` só quando o valor pode ser nulo: com um tipo resolvido não anulável dava o
          // aviso dead_null_aware_expression (o curto do degrau 9, o painel_ecra de um projeto real).
          // Um nome solto ou a leitura de uma propriedade fica com o `?? 0`: o tipo registado é o
          // promovido (`double` depois de `if (p == null) return`), e no formulário o nome pode
          // ser um campo, que não promove.
          final vu = v.unParenthesized;
          final bare = vu is SimpleIdentifier || vu is PrefixedIdentifier || vu is PropertyAccess;
          final rt = resolved.isEmpty || bare ? null : (resolved.at(v.offset, v.end) ?? resolved.at(vu.offset, vu.end));
          final sure = rt != null && rt != 'dynamic' && !rt.endsWith('?') && !rt.startsWith('Null');
          if (fonte(v, _Grau.escopo, onde: '${lowerFirst(name)}.position') case final cod?) updates.add('${lowerFirst(name)}.position = ($cod${sure ? '' : ' ?? 0'}) * 100;');
        }
        return {'type': 'TProgressBar', 'name': name, 'props': props};

      case ('ExpansionTile', null):
        converted++;
        final t = arg('title') == null ? null : _call(arg('title')!);
        final titleExpr = t != null && t.$1 == 'Text' ? _positional(t.$3, 0) : null;
        final name = named('Expander', _string(titleExpr));
        // (o Gap de omissão, 8, só depois dos filhos: com espaçadores escritos fica 0)
        final props = <String, Object?>{'Width': 360, 'Padding': 8};
        final cap = caption(titleExpr, name);
        if (cap != null) props['Caption'] = cap;
        if (titleExpr == null && arg('title') != null) {
          todos.add('$name: o título do ExpansionTile não era um Text; ficou sem Caption.');
        }
        final icon = _iconName(arg('leading'));
        if (icon != null) props['Icon'] = icon;
        final open = _bool(arg('initiallyExpanded'));
        props['Expanded'] = open ?? false;
        final kids = _children(arg('children'), false, props);
        props['Gap'] ??= 8;
        final h = handler(
          arg('onExpansionChanged'),
          name,
          'OnChange',
          replaceParamWith: '${lowerFirst(name)}.expanded',
        );
        return {
          'type': 'TExpander',
          'name': name,
          'props': props,
          'children': kids,
          if (h != null) 'events': {'OnChange': h},
        };

      case ('SelectableText', null):
        converted++;
        final name = named('Label', _string(_positional(a, 0)), from: _positional(a, 0));
        final props = <String, Object?>{'WordWrap': true, 'Width': 300, 'Selectable': true};
        final cap = caption(_positional(a, 0), name);
        if (cap != null) props['Caption'] = cap;
        textStyle(arg('style'), props, vivo: lowerFirst(name));
        // (um estilo que só se sabe ao correr vai em código: m4-importador-1-2-21, grupo D)
        runtimeTextStyle(arg('style'), name, props);
        return {'type': 'TLabel', 'name': name, 'props': props};

      case ('Image', 'memory'):
        // Image.memory(bytes) → TImage com bytes em código (escondido até haver bytes).
        final bytes = _positional(a, 0);
        if (bytes == null) return host(e);
        converted++;
        final name = unique('Image');
        final props = <String, Object?>{'Width': _number(arg('width')) ?? 360, 'Height': _number(arg('height')) ?? 160};
        final fit = _enumValue(arg('fit'));
        if (fit != null) {
          props['Fit'] = switch (fit) {
            'cover' => 'ifCover',
            'contain' => 'ifContain',
            'fill' => 'ifFill',
            'fitWidth' => 'ifFitWidth',
            _ => 'ifAuto',
          };
        }
        if (fonte(bytes, _Grau.escopo, onde: '${lowerFirst(name)}.bytes') case final cod?) updates.add('${lowerFirst(name)}.bytes = $cod;');
        _imageSpace(a, props);
        return {'type': 'TImage', 'name': name, 'props': props};

      case ('AnimatedBuilder', null):
        // AnimatedBuilder a ouvir um notifier (não uma animação): o mesmo que o ListenableBuilder.
        final (m, why) = _listenableBuilder(a, row, animated: true);
        return m ?? host(e, why: why);

      case ('ListenableBuilder', null):
        // ListenableBuilder → o formulário ouve o Listenable e o builder vira componentes.
        final (m, why) = _listenableBuilder(a, row);
        return m ?? host(e, why: why);

      case ('ValueListenableBuilder', null):
        // ValueListenableBuilder → o mesmo, com o valor do builder a ler `X.value` (fase 3).
        final (m, why) = _listenableBuilder(a, row, value: true);
        // (as trocas do valor só ficam se a conversão vingou: no host o código do original fica como está)
        if (m == null) _valueSubs.keys.forEach(_subs.remove);
        _valueSubs = {};
        return m ?? host(e, why: why);

      case ('FutureBuilder', null):
        // FutureBuilder → _fbLoad(): carrega no OnCreate, guarda _fbData/_fbError/_fbLoading e
        // refaz os textos; o que o builder devolvia em cada caso vira um ramo com Visible.
        final future = arg('future');
        final builder = arg('builder');
        if (future == null || builder is! FunctionExpression) return host(e);
        final params = builder.parameters?.parameters ?? const [];
        final declared = params.length > 1 ? params[1].name : null;
        if (declared == null) return host(e);
        // (fatia A da m4-importador-1-3-4: o varrimento do fim, se uma variável do builder for lida fora do ramo,
        // desfaz tudo o que este caso fez)
        final fbVolta = estadoFoto(), fbMarca = marcas();
        // (o nome que está no código: uma tentativa desfeita do L3 pode já o ter trocado, HIGH 1 do N4)
        var snap = src.substring(declared.offset, declared.end);
        final n = loaders.length;
        final sfx = n == 0 ? '' : '${n + 1}';
        final (data, error, loading, load) = _loaderNames(sfx);
        // FutureBuilder<T>: com "const"/"new" é uma criação; sem isso, uma chamada com argumentos de tipo.
        final type = e is InstanceCreationExpression
            ? e.constructorName.type.typeArguments?.arguments.firstOrNull
            : (e is MethodInvocation ? e.typeArguments?.arguments.firstOrNull : null);
        // Sem <T>: o tipo do future (um campo Future<T> ou um método que devolve Future<T>).
        final t = type == null ? (_futureType(future) ?? 'dynamic') : text(type);
        var s = RegExp.escape(snap);
        // Future<void>: não há dados (hasData false, data null); o requireData lançava sempre.
        final isVoid = t == 'void';
        if (isVoid && RegExp('\\b$s\\.requireData\\b').hasMatch(text(builder))) {
          return host(e, why: 'o builder do FutureBuilder<void> usa o requireData');
        }
        // initialData: os dados começam nele, uma vez, antes do primeiro load (como o
        // FutureBuilder, que o dava ao builder enquanto o Future não acabava). Num cartão não há
        // OnCreate onde o pôr: fica no host.
        final initial = arg('initialData');
        if (initial != null && !isVoid && inCard) {
          return host(e, why: 'o FutureBuilder de um cartão tem initialData');
        }
        // (uma variável local do build() não existe no OnCreate; os nomes pelos nós, também os
        // de dentro de um texto `'$nome'`: LOW 6 da Segurança)
        if (initial != null && !isVoid) {
          final free = _FreeNames();
          initial.accept(free);
          if (free.names.any(buildLocals.contains)) {
            return host(e, why: 'o initialData do FutureBuilder usa uma variável do build()');
          }
        }
        // O Future é um campo do ecrã (`_future`, `widget.future`): o FutureBuilder recomeçava
        // quando ele passava a ser outro (o "tentar de novo" com `setState(() => _future =
        // _load())`), por isso o formulário vigia-o no _updateTexts. Uma chamada (`future:
        // _load()`) dava um Future novo a cada build: essa carrega uma vez, no OnCreate.
        final fx = future.unParenthesized;
        final field = fx is SimpleIdentifier
            ? (stateFields.contains(fx.name) && !buildLocals.contains(fx.name) ? fx.name : null)
            : (fx is PrefixedIdentifier && fx.prefix.name == 'widget' ? fx.identifier.name : null);
        final watch = !inCard && field != null;
        // (um Future vigiado dentro de um ramo com initialData: o load recomeça no _updateTexts, sem
        // um sítio que só corra quando o ramo aparece; fica no host, HIGH 2 da Segurança)
        // (N1: um `if (c) FutureBuilder(…)` numa lista não passa pelo _branchPanel, só deixa a
        // condição nas guardas; o initialData correria no OnCreate mesmo com o `c` falso)
        if (initial != null && !isVoid && _branchDepth == 0 && (_guardTrue.isNotEmpty || _guardFalse.isNotEmpty)) {
          return host(e, why: 'o FutureBuilder com initialData está atrás de um if');
        }
        if (initial != null && !isVoid && watch && _branchDepth > 0) {
          return host(e, why: 'o FutureBuilder com initialData está dentro de um ramo e vigia um campo');
        }
        // (as trocas de antes: um host mais abaixo repõe-nas, sem apagar as de outro FutureBuilder)
        final subs0 = Map.of(_subs);
        // N4: as trocas do snapshot são globais (o adaptCode passa por todo o código gerado). Com o
        // nome do builder (`snapshot`), apanhavam o snapshot de outro FutureBuilder com o mesmo nome,
        // num host ou num método auxiliar. O snapshot passa a ter um nome só dele, do mesmo
        // comprimento; um host mais abaixo repõe o código como estava.
        final src0 = src;
        // (o `_` não se lê: nada a trocar; LOW-2 do N4)
        if (snap == declared.lexeme && snap != '_') {
          final renamed = _renameBinding(builder, declared.offset, snap);
          if (renamed == null) {
            return host(e, why: 'o snapshot do FutureBuilder não pode ter um nome só dele');
          }
          snap = renamed;
          s = RegExp.escape(snap);
        }
        // `Future<T>? _future`: enquanto for null o FutureBuilder está em ConnectionState.none.
        final maybeNull = watch && (nullableNames.contains(field) || (declaredTypes[field]?.endsWith('?') ?? false));
        final shown = '_fbFuture$sfx';
        final snapshot = '_fbSnapshot$sfx';
        _subs.addAll({
          if (maybeNull) ...{
            RegExp('$s\\.connectionState\\s*==\\s*ConnectionState\\.none'): '$shown == null',
            RegExp('$s\\.connectionState\\s*!=\\s*ConnectionState\\.none'): '$shown != null',
            RegExp('$s\\.connectionState\\s*==\\s*ConnectionState\\.done'): '($shown != null && !$loading)',
            RegExp('$s\\.connectionState\\s*!=\\s*ConnectionState\\.done'): '($shown == null || $loading)',
          } else
            RegExp('$s\\.connectionState\\s*==\\s*ConnectionState\\.done'): '!$loading',
          RegExp('$s\\.connectionState\\s*==\\s*ConnectionState\\.(waiting|active)'): loading,
          RegExp('$s\\.connectionState\\s*!=\\s*ConnectionState\\.done'): loading,
          RegExp('!\\s*$s\\.hasData\\b'): isVoid ? 'true' : '$data == null',
          RegExp('\\b$s\\.hasData\\b'): isVoid ? 'false' : '$data != null',
          RegExp('\\b$s\\.hasError\\b'): '$error != null',
          RegExp('\\b$s\\.error\\b'): error,
          if (!isVoid) RegExp('\\b$s\\.requireData\\b'): '$data!',
          RegExp('\\b$s\\.data\\b'): isVoid ? 'null' : data,
        });
        final body = builder.body;
        final locals = <VariableDeclarationStatement>[];
        final guards = <VariableDeclarationStatement, List<(Expression, bool)>>{};
        final branches = body is ExpressionFunctionBody
            ? [(null, body.expression)]
            : body is BlockFunctionBody
            ? earlyReturns(body.block, locals: locals, guards: guards)
            : null;
        String sub(String code) {
          for (final x in _subs.entries.where((k) => k.key.pattern.contains(s))) {
            code = code.replaceAll(x.key, x.value);
          }
          return code;
        }

        if (!_renameBuilderLocals(builder, locals, future: future, initial: initial)) {
          fbVolta();
          return host(e, why: 'uma variável do builder não pode ter um nome só dela');
        }
        final rest = sub(
          [
            if (branches != null) ...[
              for (final (c, x) in branches) ...[?c, x].map(text),
              for (final l in locals) text(l),
            ],
          ].join('\n'),
        );
        // O snapshot usado inteiro (passado a um método, `_buildContent(context, snap)`, ou com
        // um membro sem tradução direta): o formulário refá-lo do que o _fbLoad() guardou. Num
        // cartão não há onde pôr esse membro: aí o FutureBuilder fica tal e qual num host.
        final whole = RegExp('\\b$s\\b').hasMatch(rest);
        // (o snapshot de um Future<void> refeito não teria dados de onde vir: fica no host)
        if (branches == null || (whole && (inCard || isVoid))) {
          _subs
            ..clear()
            ..addAll(subs0);
          src = src0;
          return host(e, why: 'o builder do FutureBuilder usa o snapshot de uma forma que não se converte');
        }
        // (`final x = snap.data;` de um Future<void> daria um campo `void`)
        if (isVoid && locals.any((l) => RegExp('\\b$s\\.data\\b').hasMatch(text(l)))) {
          _subs
            ..clear()
            ..addAll(subs0);
          src = src0;
          return host(e, why: 'o builder do FutureBuilder<void> guarda o snapshot.data numa variável');
        }
        if (whole) {
          // (só onde é código: seguido de `.`, `,` ou `)`; a declaração de um parâmetro
          // `AsyncSnapshot<T> snap` de um método do ecrã fica como está)
          _subs[RegExp('(?<![\\w\$.\'"])(?<!AsyncSnapshot(?:<[^()]*>)?\\s+)$s(?![\\w\$])(?=\\s*[.,)])')] = snapshot;
          // (e num texto, `'$snap'` e `'${snap}'`: LOW-4 do N4)
          _subs[RegExp('(?<=\\\$)$s(?![\\w\$])|(?<=\\\$\\{\\s*)$s(?=\\s*\\})')] = snapshot;
        }
        // Variáveis do builder (final items = snap.data!;) → campos, dados no _updateTexts (onde
        // o builder corria), cada uma só com as condições que no builder levavam até ela.
        final assigns = <(String, String)>[]; // (condições, atribuição)
        // `final err = snap.error;` é um Object?, e num campo o `is` já não o promove. Se o
        // builder só o usa em `err is T ? err : …` e dentro de textos (`'$err'`), o campo fica
        // Object? e leva o `as T` que a promoção dava; com outros usos fica dynamic.
        bool castable(String n) {
          final w = RegExp.escape(n);
          final all = RegExp('(?<![\\w.])$w(?!\\w)').allMatches(rest).length;
          final inText = RegExp('\\\$$w(?!\\w)|\\\$\\{$w\\}').allMatches(rest).length;
          final test = RegExp('(?<![\\w.\$])$w is ([\\w<>?,. ]+?) \\? $w(?!\\w)');
          final tested = test.allMatches(rest).length;
          // (a declaração, os textos e, por cada teste, o nome duas vezes)
          if (tested == 0 || all != 1 + inText + 2 * tested) return false;
          _casts[test] = (m) => '$n is ${m[1]} ? ($n as ${m[1]})';
          return true;
        }

        final fbNomes = <String>[], fbOk = <String>{}, fbGuardados = <String>[];
        // As variáveis do builder vão para o _updateTexts: o valor e as guardas delas pela barreira do
        // texto-fonte. Recusado um, o FutureBuilder fica no host (um campo `late` sem valor rebentava).
        final localRefused = locals.any(
          (l) => [
            for (final v in l.variables.variables) ?v.initializer,
            for (final (c, _) in guards[l] ?? const <(Expression, bool)>[]) c,
          ].any((x) => fonte(x, _Grau.escopo, onde: 'FutureBuilder', avisa: false) == null),
        );
        if (localRefused) {
          _subs
            ..clear()
            ..addAll(subs0);
          src = src0;
          return host(e, why: 'uma variável do builder do FutureBuilder não passou a barreira do texto-fonte');
        }
        for (final l in locals) {
          // final cover = snap.data!;  → o tipo é o do FutureBuilder.
          final init = l.variables.variables.first.initializer;
          final fromData = init != null && RegExp('^$s\\.(data!|requireData)\$').hasMatch(text(init));
          // (snap.data! tira o "?" ao tipo: BibleEdition? → BibleEdition)
          // (snap.data sem ! fica dynamic: anulável num campo, o `if (x == null)` do builder já
          // não o promovia e o resto do código deixava de compilar.)
          final plain = init != null && RegExp('^$s\\.data\$').hasMatch(text(init));
          // O resto: o tipo que o analisador dá. `Object?` (o snap.error) fica dynamic: num
          // campo o `is` já não o promove (`err is X ? err.message : …`).
          final inferred = init == null || fromData || plain ? null : _inferType(init);
          final lt = l.variables.type != null
              ? text(l.variables.type!)
              : fromData
              ? t.replaceFirst(RegExp(r'\?$'), '')
              // snap.data sem ! com o tipo real do analisador: T? (os ifs do builder dão o `!`).
              : plain
              ? (!resolved.isEmpty && t != 'dynamic' ? '${t.replaceFirst(RegExp(r'\?$'), '')}?' : 'dynamic')
              : (init != null && RegExp('^$s\\.error\$').hasMatch(text(init))) || (inferred ?? '').startsWith('Object')
              ? (l.variables.variables.every((v) => castable(_builderName(v))) ? 'Object?' : 'dynamic')
              : inferred == null
              ? 'dynamic'
              : inferred.endsWith('?')
              ? (_resolvedNullable(init) ?? 'dynamic')
              : inferred;
          final conds = [for (final (c, must) in guards[l] ?? const <(Expression, bool)>[]) _guard(sub(text(c)), must)]
              .join(' && ');
          for (final v in l.variables.variables) {
            // "late": só se lê no ramo dele, depois de as condições o deixarem dar.
            final decl = lt == 'dynamic' || lt.endsWith('?') ? lt : 'late $lt';
            final name = _builderName(v);
            loaders.add('$decl $name; // era uma variável do builder do FutureBuilder');
            if (v.initializer != null) assigns.add((conds, '$name = ${text(v.initializer!)};'));
            fbNomes.add(name);
            if (conds.isNotEmpty) fbGuardados.add(name);
            fbOk.add(loaders.last);
          }
        }
        _addLoader(
          'FutureBuilder',
          t,
          text(future),
          (data, error, loading, load),
          const [],
          shown: watch ? shown : null,
          maybeNull: maybeNull,
          initial: initial,
          futureExpr: future,
        );
        if (whole) {
          final state =
              '${maybeNull ? '$shown == null ? ConnectionState.none : ' : ''}'
              '$loading ? ConnectionState.waiting : ConnectionState.done';
          loaders.add('''/// O snapshot que o builder do FutureBuilder recebia, refeito do que o $load() guardou.
  AsyncSnapshot<$t> get $snapshot {
    final state = $state;
    final error = $error, data = $data;
    if (error != null) return AsyncSnapshot<$t>.withError(state, error);
    return data == null ? const AsyncSnapshot<$t>.nothing().inState(state) : AsyncSnapshot<$t>.withData(state, data);
  }''');
        }
        // (seguidas com as mesmas condições: um if só)
        for (var i = 0; i < assigns.length;) {
          final conds = assigns[i].$1;
          var j = i;
          while (j < assigns.length && assigns[j].$1 == conds) {
            j++;
          }
          final lines = [for (final a in assigns.sublist(i, j)) a.$2];
          if (conds.isEmpty) {
            updates.addAll(lines);
            fbOk.addAll(lines);
          } else {
            updates.add('if ($conds) {\n  ${lines.join('\n  ')}\n}');
            fbOk.add(updates.last);
          }
          i = j;
        }
        _builderLocals.addAll(fbNomes);
        final fbm = _branches(branches, row: row, hint: 'Dados');
        // (uma variável do builder lida fora do ramo: no OnCreate, no molde de um item, num cartão; ficava sem
        // valor, ou um `late` rebentava. Tudo desfeito e o FutureBuilder no host; LOW latente, fatia A da -4)
        if (lidaForaDoRamo(fbNomes, fbMarca, fbOk, guardados: fbGuardados, arvore: fbm)) {
          fbVolta();
          return host(e, why: 'uma variável do builder do FutureBuilder seria lida fora do ramo');
        }
        return fbm;

      case (_, _)
          when arg('load') != null &&
              arg('builder') is FunctionExpression &&
              ((arg('builder')! as FunctionExpression).parameters?.parameters.length ?? 0) >= 2:
        // Um "loader" da app (por ex. AdminLoader<T>(load: _load, builder: (context, d, reload) => …)):
        // é um FutureBuilder cujo future é load() e cujo builder recebe os dados e o reload.
        final b = arg('builder')! as FunctionExpression;
        final ps = b.parameters!.parameters;
        final dataName = ps[1].name?.lexeme;
        final reloadName = ps.length > 2 ? ps[2].name?.lexeme : null;
        final body = b.body;
        final dataExpr = body is ExpressionFunctionBody
            ? body.expression
            : (body is BlockFunctionBody ? _returned(body) : null);
        if (dataName == null || dataExpr == null || (body is BlockFunctionBody && body.block.statements.length > 1)) {
          return host(e);
        }
        final n = loaders.length;
        final sfx = n == 0 ? '' : '${n + 1}';
        final (data, error, loading, load) = _loaderNames(sfx);
        final typeArg = e is InstanceCreationExpression
            ? e.constructorName.type.typeArguments?.arguments.firstOrNull
            : (e is MethodInvocation ? e.typeArguments?.arguments.firstOrNull : null);
        final t = typeArg == null ? (_futureType(arg('load')) ?? 'dynamic') : text(typeArg);
        // (um loader de Future<void> não tem dados para dar ao builder)
        if (t == 'void') return host(e, why: 'o $type carrega um Future<void>');
        // Os dados do builder têm esse tipo (para os itens de `for (final x in d.items)`).
        if (t != 'dynamic') declaredTypes[dataName] = t;
        // Os dados e o reload do builder → o campo e o _fbLoad, SÓ no código que vem do builder
        // (métodos auxiliares com parâmetros do mesmo nome ficam como estão).
        final scoped = <RegExp, String>{
          RegExp('(?<![\\w.\$])${RegExp.escape(dataName)}(?![\\w]|\\s*:(?!:))'): t == 'dynamic' ? data : '$data!',
          if (reloadName != null) RegExp('(?<![\\w.\$])${RegExp.escape(reloadName)}(?![\\w])'): load,
        };
        String scope(String code) {
          for (final e in scoped.entries) {
            code = code.replaceAll(e.key, e.value);
          }
          return code;
        }

        // _loader.currentState?.reload() (a key do loader) → _fbLoad()
        _subs[RegExp(r'\b\w+\.currentState[?!]\.reload\(\)')] = '$load()';
        // key: ValueKey(_gen) — a app recarregava mudando a key (_gen++): passa a chamar _fbLoad().
        final keyArg = arg('key');
        final gen = keyArg == null ? null : RegExp(r'ValueKey\((\w+)\)').firstMatch(text(keyArg))?[1];
        if (gen != null) _subs[RegExp('\\b${RegExp.escape(gen)}\\+\\+;')] = '$gen++; $load();';
        final loadArg = arg('load')!;
        final futureCode = loadArg is FunctionExpression && loadArg.body is ExpressionFunctionBody
            ? text((loadArg.body as ExpressionFunctionBody).expression)
            : '${text(loadArg)}()';
        _addLoader(type, t, futureCode, (data, error, loading, load), const []);
        todos.add(
          'O `$type` foi tratado como um FutureBuilder: ${_Fonte._notaSegura(text(loadArg))} carrega, `$dataName` passou a '
          '`$data` e `${reloadName ?? 'reload'}` a `$load()`. Onde a app recarregava com a key do loader '
          '(`_loader.currentState?.reload()` ou uma ValueKey nova), chama `$load()`.',
        );
        return _branchPanel(
          [
            (
              loading,
              () {
                converted++;
                return {
                  'type': 'TProgressBar',
                  'name': unique('Carregando', bare: true),
                  'props': {'Width': 200, 'Height': 8, 'Style': 'pbMarquee'},
                };
              },
            ),
            (
              '$error != null',
              () {
                converted += 2;
                final lbl = unique('LabelErro', bare: true), btn = unique('BtnTentar', bare: true);
                updates.add("${lowerFirst(lbl)}.caption = 'Não foi possível carregar: \$$error';");
                handlers['${lowerFirst(btn)}Click'] = '{\n    $load();\n  }';
                return {
                  'type': 'TFlowPanel',
                  'name': unique('Erro', bare: true),
                  'props': {'Padding': 16, 'Gap': 8, 'AlignItems': 'faCenter', 'Width': 360},
                  'children': [
                    {
                      'type': 'TLabel',
                      'name': lbl,
                      'props': {'WordWrap': true, 'Width': 300, 'Alignment': 'taCenter', 'Font.Color': 'clError'},
                    },
                    {
                      'type': 'TButton',
                      'name': btn,
                      'props': {
                        'Caption': 'Tentar de novo',
                        'AutoSize': true,
                        'Style': 'bsOutlined',
                        'Width': 160,
                        'Height': 40,
                      },
                      'events': {'OnClick': '${lowerFirst(btn)}Click'},
                    },
                  ],
                };
              },
            ),
            (
              null,
              () {
                final u0 = updates.length, c0 = createLines.length, k0 = cardCode.length;
                final h0 = handlers.keys.toSet();
                final m = conv(dataExpr, row: row);
                // Também os cartões/itens gerados dentro do ramo dos dados (roles: d.rolesBy[…]).
                // (Só no corpo, e só se o cartão não tiver um parâmetro com esse nome: _bodyCard(…, _IntegData d)
                // usa o d dele.)
                for (var i = k0; i < cardCode.length; i++) {
                  final code = cardCode[i];
                  final sig = code.indexOf(') {');
                  if (sig < 0) continue;
                  final params = code.substring(0, sig);
                  if (RegExp('\\b${RegExp.escape(dataName)}\\b')
                      .hasMatch(params.substring(params.indexOf('TControl ')))) {
                    continue;
                  }
                  cardCode[i] = params + scope(code.substring(sig));
                }
                for (var i = u0; i < updates.length; i++) {
                  updates[i] = scope(updates[i]);
                }
                for (var i = c0; i < createLines.length; i++) {
                  createLines[i] = scope(createLines[i]);
                }
                for (final k in handlers.keys.where((k) => !h0.contains(k)).toList()) {
                  handlers[k] = scope(handlers[k]!);
                }
                return m;
              },
            ),
          ],
          row: row,
          hint: 'Dados',
        );

      // O IndexedStack e o VerticalDivider (m4-importador-1-2-5): ver flutter_import_variantes.dart.
      case ('IndexedStack', null) when indexedStackOk(e):
        return indexedStack(e, row: row);
      case ('VerticalDivider', null) when row:
        return verticalDivider(e);
      // O Badge à volta de um Icon fora da barra de navegação (m4-importador-1-2-16): o TIcon com o Badge.
      case ('Badge', null || 'count') when iconBadgeOk(e):
        final badge = navBadge(e)!;
        return iconBadge(badge, conv(badge.icon));
      case ('Divider', null):
        converted++;
        // O Divider do Flutter ocupa o `height` (16 por omissão) com a linha (`thickness`, 1) ao
        // meio. Só a linha (1 px) fazia subir 15 px tudo o que vinha a seguir.
        final dh = _number(arg('height')) ?? 16;
        final thick = _number(arg('thickness')) ?? 1;
        final line = {
          'type': 'TPanel',
          'name': unique('Divider'),
          'props': <String, Object?>{
            'Caption': '',
            'BevelOuter': 'bvNone',
            'Height': _whole(thick),
            'Width': 360,
            'Color': color(arg('color')) ?? 'clOutlineVariant',
          },
        };
        if (dh <= thick) return line;
        return {
          'type': 'TFlowPanel',
          'name': unique('Divisor'),
          'props': <String, Object?>{
            'Padding': 0,
            'Gap': 0,
            'AlignItems': 'faStretch',
            'Justify': 'fjCenter',
            'Width': 360,
            'Height': _whole(dh),
            // (com o AutoSize de omissão encolhia à linha)
            'AutoSize': false,
          },
          'children': [line],
        };

      // Uma AppBar no meio do conteúdo (não a do Scaffold, que é a barra do formulário): o leading,
      // o título e as ações só se mantêm no widget dela, num host (o TopAppBars do material_3_demo
      // perdia o BackButton e os botões das ações).
      // A classe App (MaterialApp/CupertinoApp à raiz, só com o home: X() de outro ecrã desta
      // importação): um TFormHost que mostra o formulário do X (DECISÃO A de 10/12). O tema que o
      // projeto guarda vai no appTheme; o resto, para a nota.
      // (só a App que é a raiz do build: uma dentro de outro widget fica no host, e assim o home nunca
      // aponta para uma App aninhada noutra; o ciclo, MEDIUM da Segurança)
      case ('MaterialApp' || 'CupertinoApp', null)
          when !inCard && !isFrame && identical(e, _buildRootExpr) && _appHome(a) != null:
        final target = _appHome(a)!;
        converted++;
        final name = unique('HostHome', bare: true);
        createLines.add('${lowerFirst(name)}.form = ${formClassName(target)}();');
        frameImports.add("import '${unitName(target)}.dart';");
        final (theme, rest) = _appThemeOf(arg('theme'));
        appTheme = theme;
        final lost = [...rest, if (arg('darkTheme') != null) 'darkTheme', if (arg('themeMode') != null) 'themeMode'];
        if (lost.isNotEmpty) {
          todos.add(
            'O tema da app (`$type`) tinha ${lost.map((n) => '`$n`').join(', ')}, que o projeto DartRAD não guarda: '
            'o formulário usa o tema do projeto (Projeto ▸ Tema).',
          );
        }
        todos.add(
          'O `$type` à raiz passou a um TFormHost que mostra o formulário $target (o home): o resto da app '
          '(título, tema) é o do projeto DartRAD.',
        );
        return {
          'type': 'TFormHost',
          'name': name,
          'props': <String, Object?>{'Align': 'alClient', 'Width': 360, 'Height': 400},
        };

      case ('AppBar', null) when _hostable(e):
        return host(e);

      case ('ListTile', null) when _tileFits(type, a):
        converted++;
        return _listTile(type, a);

      case ('ListTile', null):
        converted++;
        final t = arg('title') == null ? null : _call(arg('title')!);
        final titleExpr = t != null && t.$1 == 'Text' ? _positional(t.$3, 0) : null;
        // TileErrorOutline, TileLeaderNone…: o título (ou, sem ele, o ícone da esquerda).
        final name = named('Tile', _string(titleExpr), from: titleExpr ?? arg('leading'));
        final kids = <Map<String, Object?>>[];
        // O que vai à esquerda e à direita fica com a largura dele, como no ListTile: um host
        // preso aos 360 do Width esticava o widget (uma pílula de estado com 360 de largura).
        Map<String, Object?> side(Expression x) {
          final m = conv(x, row: true);
          final p = m['props'] as Map<String, Object?>?;
          if (m['type'] == 'TWidgetHost' && p != null && p['Align'] != 'alClient' && !_fixedWidth.contains(m)) {
          p['ContentWidth'] = true;
        }
          return m;
        }

        final lead = arg('leading');
        if (lead != null) kids.add(side(lead));
        final col = <Map<String, Object?>>[];
        // O título e o subtítulo com as letras do ListTile do Material 3 (bodyLarge, 16 com linha
        // de 24; bodyMedium, linha de 20), quando o Text não traz estilo próprio. Com dense, 13 e 12
        // com a mesma proporção da linha, e o subtítulo na cor onSurfaceVariant (a do ListTile;
        // o FormLinkTile de uma app real na fidelidade de 11/12).
        final denseTile = _bool(arg('dense')) == true;
        Map<String, Object?> tileText(Expression x, num size, num line, {bool subtitle = false}) {
          final m = conv(x);
          final p = m['props'] as Map<String, Object?>?;
          if (m['type'] == 'TLabel' && p != null && !p.containsKey('Font.Size')) {
            final s = denseTile ? (subtitle ? 12 : 13) : size;
            p['Font.Size'] = s;
            final l = line * s / size;
            p['Font.LineHeight'] = l == l.roundToDouble() ? l.round() : double.parse(l.toStringAsFixed(2));
          }
          if (subtitle && m['type'] == 'TLabel' && p != null && !p.containsKey('Font.Color')) {
            p['Font.Color'] = 'clOnSurfaceVariant';
          }
          // Um subtítulo que é uma coluna tem a largura do ListTile, como no Flutter: com os 360
          // do Width, o texto lá dentro partia aí (as Integrações de uma app real a 1280 px).
          if (m['type'] == 'TFlowPanel' && p != null && p['Direction'] != 'fdRow') p['Align'] = 'alTop';
          return m;
        }

        if (arg('title') != null) col.add(tileText(arg('title')!, 16, 24));
        if (arg('subtitle') != null) col.add(tileText(arg('subtitle')!, 14, 20, subtitle: true));
        // (o título e o subtítulo encostados, como no ListTile)
        kids.add({
          'type': 'TFlowPanel',
          'name': unique('TileText'),
          'props': {'Padding': 0, 'Gap': 0, 'AlignItems': 'faStart', 'Align': 'alClient'},
          'children': col,
        });
        final trail = arg('trailing');
        if (trail != null) kids.add(side(trail));
        final h = handler(arg('onTap'), name, 'OnClick');
        // As margens do ListTile do Material 3: 16 dos lados (ou as do contentPadding) e 8 em
        // cima e em baixo (o minVerticalPadding).
        final sidePad = arg('contentPadding') == null
            ? 16
            : (_tilePadding(arg('contentPadding')) ?? padding(arg('contentPadding')) ?? 16);
        // A altura do ListTile do Material 3: 8 em cima e em baixo (o minVerticalPadding) e uma
        // altura mínima com o conteúdo ao centro: 56 numa linha, 72 com subtítulo, 88 com
        // isThreeLine (48, 64 e 76 com dense). Com 14 fixos em cima e em baixo, a linha ficava 12
        // px mais alta quando o conteúdo passava dos 72 (o subtítulo em duas linhas das execuções
        // das Integrações de uma app real: 80 no original). (É a densidade padrão: num desktop com a
        // VisualDensity.compact do ThemeData, o Flutter tira 8 a cada altura mínima.)
        final dense = _bool(arg('dense')) == true;
        final minHeight = _bool(arg('isThreeLine')) == true
            ? (dense ? 76 : 88)
            : arg('subtitle') != null
            ? (dense ? 64 : 72)
            : (dense ? 48 : 56);
        return {
          'type': 'TFlowPanel',
          'name': name,
          'props': {
            'Direction': 'fdRow',
            'Padding': sidePad,
            'PaddingVertical': 8,
            'MinHeight': minHeight,
            'Gap': 16,
            'Width': 360,
          },
          if (h != null) 'events': {'OnClick': h},
          'children': kids,
        };
    }
    // Embrulhos conhecidos: atravessa-se e traduz-se o que trazem.
    final child = arg('child') ?? arg('body');
    if (child != null) {
      Map<String, Object?> through({String? todo}) {
        final m = conv(child, row: row);
        if (todo != null) todos.add(todo);
        return m;
      }

      Map<String, Object?> props(Map<String, Object?> m) => m['props']! as Map<String, Object?>;
      switch (type) {
        // Slivers com um só filho: no DartRAD a página já rola, o filho fica como está.
        case 'SliverToBoxAdapter' || 'SliverFillRemaining' || 'SliverSafeArea' || 'SliverFillViewport':
          final m = through();
          // Um ListView (ou SingleChildScrollView) dentro de um sliver: a página já rola, e um
          // TScrollBox dentro dela ficava com a altura de omissão e cortava as linhas de baixo
          // (o SliverFillRemaining(child: ListView) do cupertino_gallery). Fica uma coluna.
          // (no SliverFillRemaining não: a secção ssFill dá-lhe a altura do resto da vista, e a lista
          // rola dentro dela, como no original; em coluna transbordava, o FormWidgets do
          // cupertino_gallery 252 px)
          if (m['type'] == 'TScrollBox' && type != 'SliverFillRemaining') m['type'] = 'TFlowPanel';
          // O SliverFillRemaining enche o que sobra da vista: uma secção ssFill do TScrollBox.
          // (m4-importador-1-1-17)
          if (type == 'SliverFillRemaining') {
            converted++;
            // (a lista que rola enche a secção: com a altura de omissão do TScrollBox, 25 px, as
            // linhas ficavam escondidas, o padroes/FormFillRemainingList)
            if (m['type'] == 'TScrollBox') {
              (m['props']! as Map<String, Object?>)
                ..['Align'] = 'alClient'
                ..['AutoSize'] = false;
            }
            // (um painel também: o SliverFillRemaining dá ao filho a altura que sobra, e uma coluna com
            // `mainAxisAlignment: spaceEvenly` reparte-a. Com a altura do conteúdo, o CupertinoButton do
            // cupertino_ui/cupertino_sliver_nav_bar subia 185 a 560 px; m4-importador-1-3-32)
            if (m['type'] == 'TFlowPanel') (m['props']! as Map<String, Object?>)['Align'] = 'alClient';
            return {
              'type': 'TScrollSection',
              'name': unique('Secao'),
              'props': <String, Object?>{'Kind': 'ssFill', 'Padding': 0, 'Gap': 0},
              'children': [m],
            };
          }
          return m;
        // ConstrainedBox(constraints: BoxConstraints(maxHeight: 150), child: GridView…): é a
        // caixa que dá a altura à grelha. Atravessada, a grelha ficava sem ela ("Vertical
        // viewport was given unbounded height"). Vai com a grelha para o host.
        case 'ConstrainedBox'
            when text(arg('constraints') ?? e).contains(RegExp('[hH]eight')) &&
                _needsHeightInside(child) &&
                _hostable(e):
          return host(e);
        // FittedBox(child: <layout>): o filho desenha-se com o tamanho natural dele (um Container
        // de 902 de largura) e a caixa redu-lo à escala. Atravessada, o filho ficava com a largura
        // do formulário e as linhas lá dentro transbordavam ("RenderFlex overflowed by 730
        // pixels"). Vai inteira para um host; à volta de um texto, de um ícone ou de uma imagem
        // continua a atravessar-se.
        case 'FittedBox' when !_leafWidget(child) && _hostable(e):
          return host(e);
        // ConstrainedBox(constraints: BoxConstraints(minHeight: 72), child: Row(…)): a altura
        // mínima fica no painel (MinHeight), em vez de se perder ao atravessar a caixa.
        case 'ConstrainedBox' when _minHeightOf(arg('constraints')) != null:
          final m = through();
          if (m['type'] == 'TFlowPanel') {
            final p = props(m);
            final min = _minHeightOf(arg('constraints'))!;
            final had = p['MinHeight'];
            p['MinHeight'] = had is num && had > min ? had : min;
          }
          return m;
        // Um Material que é um cartão (`type: MaterialType.card`): desenha-se como o Card, com
        // cantos, sombra e cor. Atravessado, perdia-se o cartão e o Padding de fora juntava-se ao
        // de dentro (o ElevationCard do material_3_demo, o texto 8 acima). (Só com o tipo: um
        // Material com elevação e sem ele é muitas vezes uma barra de largura toda ou uma pílula
        // com a elevação numa condição, que de cartão de 360 ficavam pior.)
        case 'Material' when arg('type') != null && text(arg('type')!).contains('MaterialType.card'):
          converted++;
          final br = arg('borderRadius');
          final radius = br == null ? null : RegExp(r'circular\((\d+(?:\.\d+)?)\)').firstMatch(text(br));
          final r = radius == null ? 2 : num.parse(radius[1]!);
          return {
            'type': 'TFlowPanel',
            'name': unique('Card'),
            'props': <String, Object?>{
              'Padding': 0,
              'AlignItems': 'faStretch',
              'BorderRadius': r == r.truncate() ? r.toInt() : r,
              // (sem elevação, 0, como no Flutter; numa variável, a sombra de omissão de um cartão)
              'Elevation': arg('elevation') == null ? 0 : (_number(arg('elevation')) ?? 1),
              'Color': color(arg('color')) ?? 'clSurfaceContainerLow',
              if (row) ...{'Direction': 'fdRow', 'AutoSize': true} else 'Width': 360,
            },
            'children': [through()],
          };
        case 'SafeArea' ||
            'Material' ||
            'Semantics' ||
            'ConstrainedBox' ||
            'LimitedBox' ||
            'IntrinsicHeight' ||
            'FittedBox' ||
            'Hero' ||
            'Theme' ||
            'DefaultTextStyle' ||
            'MediaQuery' ||
            'Scrollbar' ||
            'KeyedSubtree' ||
            'RepaintBoundary' ||
            'AnimatedSwitcher' ||
            'AnimatedSize':
          return through();
        // IntrinsicWidth(child: Column(…)) numa linha: a coluna fica com a largura do filho mais largo
        // (ContentWidth), não com os 360 de omissão. Antes era atravessado, e as colunas de botões do
        // material_3_demo/FormButtons ficavam com 360 px cada e saíam da vista. (m4-importador-1-1-48)
        case 'IntrinsicWidth':
          final m = through();
          if (row && m['type'] == 'TFlowPanel' && props(m)['Direction'] != 'fdRow') {
            props(m)['ContentWidth'] = true;
          }
          return m;
        case 'Tooltip':
          final message = arg('message');
          final msg = _string(message);
          // Uma mensagem dinâmica só vai para o código quando é um nome simples (um campo, ou
          // `widget.x`) com o tipo conhecido: o tipo diz se leva `?? ''` (o curto do e5e7b4d, um
          // String? num String). Uma expressão composta perdia a promoção do `!` do original e a
          // precedência do `??` (o completo do 653a40d, o invoiceninja), e sem tipo o host baixava a
          // cobertura (o gallery): nesses casos atravessa sem a dica, como antes.
          final simple =
              message is SimpleIdentifier ||
              (message is PrefixedIdentifier && message.prefix.name == 'widget');
          final messageType = msg == null && simple ? _inferType(message) : null;
          final dynamicMessage = messageType != null && messageType != 'dynamic';
          final m = through();
          // (o Hint que o filho já tenha fica: no Flutter é o Tooltip de dentro que se mostra)
          if (props(m).containsKey('Hint')) return m;
          if (msg != null) {
            props(m)['Hint'] = msg;
          } else if (dynamicMessage && m['name'] is String) {
            // Uma mensagem dinâmica (traduzida, de um campo): no código, como o Visible do Visibility;
            // anulável, com `?? ''` (o padroes/FormInfoSection: String? num String).
            final nullable = messageType.endsWith('?');
            if (fonte(message!, _Grau.escopo, onde: '${lowerFirst(m['name']! as String)}.hint') case final cod?) updates.add('${lowerFirst(m['name']! as String)}.hint = $cod${nullable ? " ?? ''" : ''};');
          }
          return m;
        case 'Opacity' || 'AnimatedOpacity':
          final m = through();
          final o = _number(arg('opacity'));
          if (o != null) props(m)['Opacity'] = o;
          if (type == 'AnimatedOpacity') _animation(m, type, a);
          return m;
        case 'Visibility':
          final m = through();
          final v = arg('visible');
          if (_bool(v) == false) props(m)['Visible'] = false;
          if (v != null && _bool(v) == null) { if (fonte(v, _Grau.escopo, onde: '${lowerFirst(m['name']! as String)}.visible') case final cod?) updates.add('${lowerFirst(m['name']! as String)}.visible = $cod;'); }
          return m;
        case 'ColoredBox':
          final m = through();
          final col = color(arg('color'));
          if (col == null) return m;
          // Em ColoredBox > Material > SwitchListTile o Material desenha uma
          // superfície própria. A tinta da linha pertence a essa superfície.
          final material = _call(child.unParenthesized);
          if (m['type'] == 'TListTile' && props(m)['Color'] != null && material != null &&
              material.$1 == 'Material' && material.$2 == null && material.$3.arguments.every(
                (a) => a is NamedArgument && const {'child', 'key'}.contains(a.name.lexeme),
              )) {
            final linha = _named(material.$3, 'child');
            final tile = linha == null ? null : _call(linha.unParenthesized);
            if (tile != null && tile.$1 == 'SwitchListTile' && _named(tile.$3, 'tileColor') != null) return m;
          }
          props(m)['Color'] = col;
          return m;
        // FractionallySizedBox(widthFactor: 0.5, child: X): X com metade da largura que o contentor
        // dá (WidthFactor/HeightFactor do runtime). Antes era atravessado, e X ficava com a dele.
        // (m4-importador-1-1-16)
        case 'FractionallySizedBox'
            when _number(arg('widthFactor')) != null || _number(arg('heightFactor')) != null:
          final m = through();
          final wf = _number(arg('widthFactor')), hf = _number(arg('heightFactor'));
          if (wf != null) props(m)['WidthFactor'] = _whole(wf);
          if (hf != null) props(m)['HeightFactor'] = _whole(hf);
          return m;
        case 'ClipRRect':
          final m = through();
          final br = arg('borderRadius');
          final brc = _typedCall(br, 'BorderRadius');
          final r = brc == null ? null : _number(_positional(brc.$3, 0));
          if (r != null && (m['type'] == 'TFlowPanel' || m['type'] == 'TPanel' || m['type'] == 'TImage')) {
            props(m)['BorderRadius'] = r;
          }
          return m;
        case 'InkWell' || 'GestureDetector':
          var m = through();
          // O toque vai para o OnClick; se o filho não tiver OnClick, embrulha-se num painel.
          if (!const {'TFlowPanel', 'TPanel', 'TLabel', 'TIcon', 'TImage'}.contains(m['type'])) {
            m = {
              'type': 'TFlowPanel',
              'name': unique('Tap'),
              'props': <String, Object?>{'Padding': 0, 'Width': 360},
              'children': [m],
            };
          }
          final h = handler(arg('onTap'), m['name']! as String, 'OnClick');
          if (h != null) m['events'] = {...(m['events'] as Map? ?? const {}), 'OnClick': h};
          converted++;
          return m;
        case 'RefreshIndicator':
          final m = through();
          if (m['type'] == 'TScrollBox') _onRefresh(m, arg('onRefresh'));
          return m;
        case 'RadioGroup':
          // O grupo não tem forma: os rádios de dentro levam o GroupName e o OnChange.
          final saved = radioGroup;
          radioGroup = (arg('groupValue'), arg('onChanged'));
          final m = through();
          radioGroup = saved;
          converted++;
          return m;
      }
      // Embrulhos do Flutter que dão o tamanho ao filho (o lado de um AspectRatio, a largura e a
      // altura animadas de um AnimatedContainer): atravessados, o filho ficava sem tamanho e um
      // PageView ou um Stack lá dentro rebentava ("viewport was given unbounded height", "A Stack
      // requires bounded constraints"). Ficam inteiros num host. (O FractionallySizedBox não: é
      // uma fração do que o pai dá, e num host sem altura ficava com altura infinita.)
      if (_hostable(e) &&
          (type == 'AspectRatio' ||
              (type == 'AnimatedContainer' &&
                  (arg('width') != null || arg('height') != null || arg('constraints') != null)))) {
        return host(e);
      }
      if (_cupertinoHost(type, e)) return _cupertinoHostSized(type, e, row);
      // Widget desconhecido com um único filho (um embrulho da própria app):
      // atravessa-se, e fica a nota para rever.
      final widgetArgs = [
        for (final x in a.arguments)
          if (x is NamedArgument && _call(x.argumentExpression) != null) x,
      ];
      final provides = RegExp(r'(Provider|Consumer|Selector|Scope|Notifier|Listener|Builder)$').hasMatch(type);
      if (widgetArgs.length == 1 && RegExp(r'^[A-Z_]').hasMatch(type) && !provides) {
        final m = through(todo: 'O widget `$type` à volta foi retirado (atravessado): confirma que não fazia falta.');
        if (const {'AnimatedContainer', 'AnimatedPadding', 'AnimatedAlign'}.contains(type)) _animation(m, type, a);
        // Embrulho com puxar para atualizar (AppRefresh(onRefresh: reload, child: lista)).
        if (m['type'] == 'TScrollBox') _onRefresh(m, arg('onRefresh'));
        // Secções da app com título (AdminSection(title: 'Histórico', child: …)): o título fica.
        // Se o build da secção põe o título numa linha com ícones ao lado, a linha vem também.
        // E se o build põe o filho num Card, o cartão vem à volta dele.
        final titleParam = ['title', 'label', 'header'].where((n) => arg(n) != null).firstOrNull;
        final row = titleParam == null ? null : _sectionTitleRow(type, titleParam, a);
        final card = _sectionCard(type, widgetArgs.single.name.lexeme);
        // O filho ao centro do cartão (`Center(child: Column(…))`) é uma coluna com um filho que
        // enche a largura (alTop, como o host de um CarouselView): no Flutter a coluna fica com a
        // largura que esse filho pede, a do cartão; com os 360 dela, ao centro, o carrossel do
        // material_3_demo cortava o terceiro item a 1280 px (o texto "Item 2" em falta).
        // (pelo [_fillsWidth]: um filho que no Flutter pede a largura toda — o host de um
        // carrossel, um campo, um botão de largura infinita —, não um texto com maxLines, que tem
        // a largura do conteúdo; e não numa linha nem com ContentWidth)
        final mProps = m['props'] as Map<String, Object?>?;
        if (card != null &&
            card['AlignItems'] == 'faCenter' &&
            m['type'] == 'TFlowPanel' &&
            mProps != null &&
            mProps['Align'] == null &&
            _fillsWidth(m)) {
          mProps['Align'] = 'alTop';
        }
        final body = card == null
            ? m
            : {
                'type': 'TFlowPanel',
                'name': unique('Card'),
                'props': <String, Object?>{'Width': 360, ...card},
                'children': [m],
              };
        if (card != null) converted++;
        if (row != null) {
          return {
            'type': 'TFlowPanel',
            'name': unique('Secao'),
            // (sem espaço entre o título e o filho, como na Column da secção; a margem é a do
            // Padding à cabeça do build dela)
            'props': {'Padding': _sectionPadding(type), 'Gap': 0, 'AlignItems': 'faStretch', 'Width': 360},
            'children': [row, body],
          };
        }
        final section = _withTitle(body, titleParam == null ? null : arg(titleParam));
        if (titleParam != null && !identical(section, body)) _sectionTitleAsWritten(section, type, titleParam);
        return section;
      }
    } // Widget sem estado do mesmo ficheiro, chamado sem argumentos: põe-se no lugar.
    final localCls = local[type];
    if (localCls != null &&
        a.arguments.isEmpty &&
        localCls.extendsClause?.superclass.name.lexeme == 'StatelessWidget' &&
        !_inlining.contains(type)) {
      final b = localCls.body.members.whereType<MethodDeclaration>().where((m) => m.name.lexeme == 'build').firstOrNull;
      // Só se o build for só "return …" (ou =>): com variáveis locais ou returns
      // antecipados, embutir só o último return perdia-os (fica num TWidgetHost).
      final body = b?.body;
      final simple = body is ExpressionFunctionBody || (body is BlockFunctionBody && body.block.statements.length == 1);
      final r = b == null || !simple ? null : _returned(b.body);
      // (um build que usa um membro da classe, o `blur = false` do HomeButton, não se põe no lugar: o
      // membro não existe no ecrã; fica o cartão, com o valor da chamada; o PORTÃO 8b1321a)
      if (r != null && !_usesOwnMembers(localCls, r)) {
        _inlining.add(type);
        final m = conv(r, row: row);
        _inlining.remove(type);
        return m;
      }
    }
    // Widget sem estado do mesmo ficheiro COM argumentos (ou build com contas): um cartão em
    // código, montado no _updateTexts com os argumentos de agora.
    if (localCls != null && !_inlining.contains(type)) {
      // (numa linha ou num Wrap, a variante do cartão para uma linha, e o painel com a largura do
      // conteúdo: os KPI de uma app real num Wrap ficavam um por linha, com 360 cada)
      final preenche = row && _cartaoEmExpandedHorizontal(e);
      final fname = _cardForClass(localCls, row: row && !preenche);
      if (fname != null) {
        final name = unique('Cartao${_capName(type)}', bare: true);
        // (os argumentos vão para o _updateTexts pela barreira do texto-fonte; recusado um, o painel
        // fica vazio, como no desenho)
        if (fonteArgs(a, onde: '${lowerFirst(name)} (argumentos)', semKey: true) case final args?) {
          final alinhar = preenche ? '..align = TAlign.alClient' : '';
          updates.add(
            '_put(${lowerFirst(name)}, ${_versioned(_cardKey(fname, a))}, () => [$fname($args)$alinhar]${_mutableArgs(a) ? ', refresh: true' : ''});',
          );
        }
        return {
          'type': 'TFlowPanel',
          'name': name,
          'props': {
            'Padding': 0,
            'AlignItems': 'faStretch',
            'Width': 360,
            if (row) ...{'Direction': 'fdRow', 'ContentWidth': true},
            // (numa coluna, um cartão com uma linha no topo enche a largura: ver [rowCards]; também
            // quando é o build da classe que a enche, com os argumentos desta chamada: ver
            // [_enchesLargura])
            if (!row && (rowCards.contains(fname) || _enchesLargura(e))) 'Align': 'alTop',
          },
          'children': <Map<String, Object?>>[],
        };
      }
      // Com estado próprio (controllers, campos, métodos): uma moldura (TFrame), que guarda o
      // estado enquanto os argumentos forem os mesmos.
      // (dentro do builder de um ListenableBuilder convertido não: a moldura guarda o estado
      // enquanto os argumentos forem os mesmos e não se refazia quando o Listenable avisa. Num
      // host, o widget original redesenha-se com o formulário e mantém o estado dele.)
      final frame = _usesBranchVar(text(a)) || _listenVersions.isNotEmpty ? null : _frameForClass(localCls);
      if (frame != null) {
        final name = unique('Moldura${_capName(type)}', bare: true);
        // (os argumentos vão para o _updateTexts pela barreira do texto-fonte; recusado um, o painel
        // fica vazio, como no desenho)
        final args = fonteArgs(a, onde: '${lowerFirst(name)} (argumentos)', semKey: true);
        final create = '$frame($_formRef${args == null || args.isEmpty ? '' : ', $args'})';
        // (com um argumento que muda por dentro, a moldura refresca-se com o parentChanged e guarda o
        // estado; m4-importador-1-1-49)
        // (com a chave mudada, a moldura recebe os valores novos em vez de ser refeita: o estado dela
        // fica, como o State no Flutter. Com uma `key:` escrita no original, não: aí o Flutter recria o
        // State. m4-importador-1-2-7)
        final keyed = a.arguments.any((x) => x is NamedArgument && x.name.lexeme == 'key');
        // (os argumentos escrevem-se uma vez só, na criação: repetidos, um erro que lá houvesse contava a
        // dobrar; lote 67)
        final novos = args == null || args.isEmpty || keyed || _argsKey(a) == null || !_novosValem(localCls)
            ? ''
            : ', novos: (a, b) => a is $frame && b is $frame && a.novosDe(b)';
        if (args != null) {
          updates.add(
            _mutableArgs(a)
                ? '_put(${lowerFirst(name)}, ${_argsKey(a) ?? 'null'}, () { final f = $create; _refreshers[f] = f.parentChanged; return [f]; }, refresh: true$novos);'
                : '_put(${lowerFirst(name)}, ${_argsKey(a) ?? 'null'}, () => [$create]$novos);',
          );
        }
        final holder = <String, Object?>{
          'type': 'TFlowPanel',
          'name': name,
          'props': {'Padding': 0, 'AlignItems': 'faStretch', 'Width': 360, if (row) 'Direction': 'fdRow'},
          'children': <Map<String, Object?>>[],
        };
        if (!row) _frameHolders.add(holder);
        return holder;
      }
    }
    if (_cupertinoHost(type, e)) return _cupertinoHostSized(type, e, row);
    // Widget desconhecido com children: [...] (uma lista/página da própria app): contentor.
    // (`slivers:` também: CustomScrollView, SliverMainAxisGroup, as páginas da app com slivers)
    final kidsArg = arg('children') ?? arg('slivers');
    if (kidsArg is ListLiteral && !RegExp(r'(Provider|Consumer|Selector|Builder)$').hasMatch(type)) {
      converted++;
      final refresh = arg('onRefresh');
      // (uma secção — CupertinoListSection, CupertinoFormSection, as "…ListSection" da app — é um
      // bloco da página, não o que rola: fica um TFlowPanel, com a altura do conteúdo)
      // (um sliver que agrupa slivers — SliverMainAxisGroup — está dentro da página que rola: é
      // uma coluna; uma página da app com `slivers:` é o que rola, chame-se como se chamar)
      final isSliver = RegExp(r'^(Cupertino)?Sliver').hasMatch(type);
      // Um widget da app que devolve um Card: é um cartão com os filhos em coluna, não o que rola.
      final card = cardWidgets[type];
      final scroll =
          card == null &&
          !isSliver &&
          (refresh != null ||
              arg('slivers') != null ||
              (RegExp(r'(List|Scroll|Page|Sliver)', caseSensitive: false).hasMatch(type) && !type.endsWith('Section')));
      // Os do Flutter não têm margem nem espaço entre os filhos; os da app não se sabe, e ficam
      // os de omissão, com a nota a pedir que se confirmem.
      // (o que recebe `slivers:` entrega-os a um CustomScrollView: entre slivers não há espaço
      // nem margem que o widget possa pôr sem os embrulhar um a um)
      final plain = type == 'CustomScrollView' || isSliver || arg('slivers') != null;
      final props = <String, Object?>{
        // (a margem que o ListView do widget escreve, se não vier na chamada: ver o índice)
        'Padding': padding(arg('padding')) ?? card ?? cardWidgets['$type#padH'] ?? (scroll && !plain ? 16 : 0),
        // (a margem da chamada com lados diferentes, `fromLTRB(16, 8, 16, 24)`: por lado, não o
        // maior nos quatro; os Estudos de uma app real tinham +16 em cima e os cartões mais estreitos)
        ..._paddingProps(arg('padding')),
        if (arg('padding') == null && card == null && cardWidgets['$type#padH'] != null) ...{
          if (cardWidgets['$type#padT'] case final t? when t != cardWidgets['$type#padH']) 'PaddingTop': _whole(t),
          if (cardWidgets['$type#padB'] case final b? when b != cardWidgets['$type#padH']) 'PaddingBottom': _whole(b),
        },
        if (card != null) ...{
          'BorderRadius': 12,
          ..._cardBorder(null),
          'Elevation': 1,
          'Color': 'clSurfaceContainerLow',
          if ((cardWidgets['$type#margin'] ?? 0) != 0) 'Margin': _whole(cardWidgets['$type#margin']!),
        },
        'AlignItems': 'faStretch',
        // (o Gap de omissão só depois dos filhos: com espaçadores escritos que ficam como filhos,
        // o _children põe Gap 0, e o espaço é o deles; antes somava-se o 12 a cada um)
        // Numa coluna que não estica (crossAxisAlignment.start) conta o Width: sem ele ficava
        // com os 75 de omissão e o conteúdo não cabia. (Numa linha não: 360 transbordava.)
        if (!scroll && !row) 'Width': 360,
        // O widget da app centra o conteúdo com uma largura máxima (uma lista de leitura): o
        // contentor também, com o MaxContentWidth. A margem interior conta dentro dela, como
        // quando o widget a soma à margem dos lados. (`maxWidth:` na chamada ganha à de omissão.)
        'MaxContentWidth': ?(maxWidths.containsKey(type) ? _number(arg('maxWidth')) ?? maxWidths[type] : null),
      };
      // (se no widget a margem fica de fora da largura máxima, soma-se: o conteúdo fica com K)
      final maxW = props['MaxContentWidth'], padW = props['Padding'];
      if (maxW is num && padW is num && maxWidths.containsKey('$type#outer')) {
        props['MaxContentWidth'] = maxW + 2 * padW;
      }
      // Uma página que centra os slivers com o `maxWidth` dela e a margem por fora (ver o índice,
      // "#centers"): o conteúdo tem o maxWidth, mais a margem de cada lado. O maxWidth pode ser
      // uma constante (`maxWidth: _kNoticesWidth`), de outro ficheiro também.
      if (props['MaxContentWidth'] == null && cardWidgets['$type#centers'] == 1 && padW is num) {
        final mwArg = arg('maxWidth');
        final mw =
            _number(mwArg) ??
            (mwArg is SimpleIdentifier ? cardWidgets['${mwArg.name}#num'] : null) ??
            (mwArg == null ? cardWidgets['$type#maxW'] : null);
        if (mw != null) props['MaxContentWidth'] = _whole(mw + 2 * padW);
      }
      if (!plain) {
        todos.add(
          'O widget `$type` virou um ${scroll ? 'TScrollBox' : 'TFlowPanel'}: confirma o espaçamento e o que ele fazia além de pôr os filhos em coluna.',
        );
      }
      final kids = _children(kidsArg, false, props);
      // (a CupertinoListSection põe as linhas seguidas, sem espaço: com os 12, cada linha descia)
      final cupertinoSection = type == 'CupertinoListSection';
      props['Gap'] ??= plain || cupertinoSection ? 0 : (cardWidgets['$type#gap'] ?? 12);
      // O título grande: uma SliverAppBar.large/.medium à cabeça dos slivers, ou um widget da app
      // que a põe lá (a página com slivers da app, com `title:`). Fica marcado no que rola; se
      // isso for a página, passa a LargeTitle do formulário (ver o convert).
      final titleArg = arg('title') ?? arg('label') ?? arg('header');
      (String, Expression)? large;
      if (scroll && kids.isNotEmpty && kids.first['type'] == '_LargeTitle') {
        large = kids.removeAt(0)['_large']! as (String, Expression);
      } else if (scroll && _titleText(titleArg) != null) {
        final kind = cardWidgets.containsKey('$type#large')
            ? 'ltLarge'
            : (cardWidgets.containsKey('$type#medium') ? 'ltMedium' : null);
        if (kind != null) large = (kind, titleArg!);
      }
      // Os botões que a página põe na barra do título grande (`actions:`): vão com ele para a barra
      // do formulário (ver o convert); o botão de partilhar do Detalhe do aviso de uma app real não saía.
      final actionsArg = large == null ? null : arg('actions');
      final barButtons = actionsArg is ListLiteral && actionsArg.elements.isNotEmpty ? _barButtons(actionsArg) : null;
      // O título da secção/página da app (title: 'Pessoas' ou title: Text(…)) como primeiro filho.
      final title = large != null ? null : _cupertinoHeader(type, e, _titleLabel(titleArg));
      // O espaço que o widget escreve antes dos filhos (a seguir ao título), num contentor sem Gap.
      final beforeKids = props['Gap'] == 0 ? cardWidgets['$type#beforeKids'] : null;
      final m = <String, Object?>{
        'type': scroll ? 'TScrollBox' : 'TFlowPanel',
        'name': unique(scroll ? 'Scroll' : 'Column'),
        'props': props,
        'children': [
          ?title,
          if (title != null) ?_subtitleLabel(arg('subtitle')),
          if (beforeKids != null && beforeKids > 0 && kids.isNotEmpty)
            {
              'type': 'TPanel',
              'name': unique('Spacer'),
              'props': <String, Object?>{
                'Caption': '',
                'BevelOuter': 'bvNone',
                'Width': 8,
                'Height': _whole(beforeKids),
              },
            },
          ...kids,
        ],
        '_large': ?large,
        if (barButtons != null && barButtons.isNotEmpty) '_actions': barButtons,
      };
      // AdminListView(onRefresh: reload, children: …): puxar para atualizar → OnRefresh.
      if (scroll) _onRefresh(m, refresh);
      // Um cartão da app com margem só em baixo (Card(margin: EdgeInsets.only(bottom: 12))): o
      // espaço até ao de baixo num painel à volta (a Margin do cartão seria nos quatro lados).
      final below = card == null ? null : cardWidgets['$type#marginBottom'];
      if (below != null && below > 0) {
        return {
          'type': 'TFlowPanel',
          'name': unique('Margem'),
          'props': <String, Object?>{
            'Padding': 0,
            'PaddingBottom': _whole(below),
            'Gap': 0,
            'AlignItems': 'faStretch',
            if (!row) 'Width': 360,
          },
          'children': [m],
        };
      }
      return m;
    }
    return host(e);
  }

  /// Liga o onRefresh de um contentor da app ao OnRefresh do TScrollBox [m].
  void _onRefresh(Map<String, Object?> m, Expression? refresh) {
    final h = handler(refresh, m['name']! as String, 'OnRefresh');
    if (h != null) m['events'] = {...(m['events'] as Map? ?? const {}), 'OnRefresh': h};
  }

  /// O padding de um Padding(...) (para juntar ao contentor).
  Expression? _paddingOf(Expression e) {
    final c = _call(e);
    return c != null && c.$1 == 'Padding' ? _named(c.$3, 'padding') : null;
  }

  Expression _unwrapPadding(Expression e) {
    final c = _call(e);
    return c != null && c.$1 == 'Padding' ? (_named(c.$3, 'child') ?? e) : e;
  }

  /// Os filhos de uma lista children: [...]: espaçadores iguais viram Gap,
  /// `if (cond) X` vira X com visible no _updateTexts().
  List<Map<String, Object?>> _children(Expression? list, bool row, Map<String, Object?> parentProps) {
    if (list is! ListLiteral) {
      if (list != null) {
        // children: itens.map((x) => Tile(x)).toList() → uma Lista com um cartão por item.
        final lista = _listOf(list, row, wrap: parentProps['Wrap'] == true, spacing: _spacing);
        if (lista != null) return [lista];
        todos.add('Os filhos não eram uma lista fixa (${_Fonte._notaSegura(text(list))}): ficaram num TWidgetHost.');
      }
      // (o host desenha-os como o pai: num Wrap ou numa Row, não numa coluna)
      return list == null
          ? []
          : [host(list, listaDe: !row ? null : (parentProps['Wrap'] == true ? 'Wrap' : 'Row'))];
    }
    // Espaçadores (SizedBox só com height numa coluna / width numa linha).
    double? spacer(CollectionElement el) {
      if (el is! Expression) return null;
      // (um espaçador numa constante de topo, ver [spacerConsts])
      if (el is SimpleIdentifier && !localWidgets.containsKey(el.name)) {
        return cardWidgets['${el.name}#sized${row ? 'W' : 'H'}'];
      }
      final c = _call(el);
      if (c == null || c.$1 != 'SizedBox' || _named(c.$3, 'child') != null) return null;
      return _number(_named(c.$3, row ? 'width' : 'height'));
    }

    final els = _flat(list.elements);
    final gaps = {for (final el in els) ?spacer(el)};
    // Só é o Gap do painel se os espaçadores estiverem entre filhos (A, 8, B, 8, C). Um espaçador
    // na ponta (o `SizedBox(width: 28)` no fim de uma linha de cabeçalhos, a reservar o lugar de
    // um botão) é só um filho: como Gap, o espaço ia para entre todos e a linha deixava de caber.
    final isSpacer = [for (final el in els) spacer(el) != null];
    // E só se houver um espaçador entre cada par de filhos (A, 8, B, 8, C): com um só entre os
    // dois primeiros, como Gap afastava também os outros, que no original estão encostados (o
    // +12 das alturas de linha na medida de fidelidade).
    final between =
        isSpacer.isNotEmpty &&
        !isSpacer.first &&
        !isSpacer.last &&
        [for (var i = 0; i < els.length; i++) isSpacer[i] == i.isOdd].every((ok) => ok);
    // Um grupo `if (c) ...[SizedBox(height: 6), X]` traz o seu espaço à cabeça: aí os espaços
    // são de cada filho (12, 6, 10 no cartão dos Avisos de uma app real) e não um Gap único, que se
    // somava ao do grupo.
    bool spacedGroup(CollectionElement el) {
      final then = el is IfElement ? el.thenElement : el;
      final list = then is SpreadElement ? then.expression : null;
      return list is ListLiteral && list.elements.isNotEmpty && spacer(list.elements.first) != null;
    }

    final dropSpacers = gaps.length == 1 && between && !els.any(spacedGroup);
    if (dropSpacers) parentProps['Gap'] = gaps.single;
    // Com espaçadores escritos que ficam como filhos (um no fim, alturas diferentes), o espaço
    // é o deles: o Gap de omissão do contentor (8) somava-se a cada um.
    if (!dropSpacers && gaps.isNotEmpty) parentProps['Gap'] ??= 0;
    // As linhas de lista encostam umas às outras, como no Flutter (a altura delas já leva o
    // espaço): com o Gap de omissão ficavam 8 px afastadas.
    const tiles = {'ListTile', 'CheckboxListTile', 'SwitchListTile', 'RadioListTile'};
    if (!row && els.any((el) => el is Expression && tiles.contains(_call(el)?.$1))) parentProps['Gap'] ??= 0;
    final out = <Map<String, Object?>>[];
    for (final el in els) {
      if (dropSpacers && spacer(el) != null) continue;
      if (el is Expression) {
        if (row && parentProps['Direction'] == 'fdRow' && parentProps['Wrap'] != true && !inCard) {
          final alternatives = _railWithLiveAlignment(el.unParenthesized);
          if (alternatives != null) {
            out.addAll(alternatives);
            continue;
          }
        }
        final child = conv(el, row: row);
        if (row && parentProps['Direction'] == 'fdRow' && parentProps['Wrap'] != true && child['type'] == 'TNavigationRail') {
          // A NavigationRail ocupa a altura que a Row lhe oferece. Um SizedBox com altura
          // continua a determiná-la; só com largura, continua a acompanhar a altura da linha.
          final box = _call(el.unParenthesized);
          final inner = box != null && box.$1 == 'SizedBox' && box.$2 == null && _named(box.$3, 'height') == null
              ? _named(box.$3, 'child')
              : null;
          if (box?.$1 == 'NavigationRail' || (inner != null && _call(inner.unParenthesized)?.$1 == 'NavigationRail')) {
            (child['props']! as Map<String, Object?>)['AlignSelf'] = 'asStretch';
          }
        }
        out.add(child);
      } else if (el is IfElement && el.caseClause == null && el.elseElement == null && _mappable(el.thenElement)) {
        // if (c) X  /  if (c) ...[A, B]: o componente (ou um grupo) com Visible = c.
        final before = updates.length;
        final cond = text(el.expression);
        _guardTrue.add(cond);
        final m = _elementMap(el.thenElement, row, gap: parentProps['Gap'], cross: parentProps['AlignItems']);
        _guardTrue.removeLast();
        // O que o widget calcula (por ex. _error!) só pode correr com a condição verdadeira.
        final inner = [
          for (final u in updates.sublist(before)) _promote(u, [cond], const []),
        ];
        updates.removeRange(before, updates.length);
        // (a condição vai para o _updateTexts pela barreira do texto-fonte; recusada, o componente
        // fica como no desenho, sem o que ele calcula)
        final shownIf = lowerFirst(m['name']! as String);
        if (fonte(el.expression, _Grau.escopo, onde: '$shownIf.visible') case final cod?) {
          updates.add('$shownIf.visible = $cod;');
          if (inner.isNotEmpty) updates.add('if ($cod) {\n  ${_block(inner)}\n}');
        }
        out.add(m);
      } else if (el is IfElement && el.caseClause == null && _mappable(el.thenElement) && _mappable(el.elseElement!)) {
        // if (c) A else B (também com ...[ ]): dois componentes, cada um à vista no seu caso.
        out.add(
          _branchPanel(
            [
              (text(el.expression), () => _elementMap(el.thenElement, row)),
              (null, () => _elementMap(el.elseElement!, row)),
            ],
            row: row,
            hint: _condHint(el.expression),
            recusado: fonte(el.expression, _Grau.escopo, onde: 'condição de um ramo') == null,
          ),
        );
      } else if (el is SpreadElement &&
          el.expression is SimpleIdentifier &&
          branchVars.containsKey((el.expression as SimpleIdentifier).name)) {
        // ...body, com body escolhido por ifs (List<Widget> body; if (…) body = [...]).
        out.add(conv(el.expression, row: row));
      } else if (_listOf(el, row, wrap: parentProps['Wrap'] == true, spacing: _spacing) case final lista?) {
        // for (final s in itens) Cartao(s) / ...itens.map(...) → painel enchido em código.
        out.add(lista);
      } else {
        out.add(
          _hostElement(
            el,
            row,
            wrap: parentProps['Wrap'] == true,
            gap: parentProps['Gap'],
            cross: parentProps['AlignItems'] ?? 'faStretch',
          ),
        );
      }
    }
    // Numa linha (ou Wrap) um widget sem Expanded fica com a largura dele, como no Row do
    // Flutter: os hosts também (uma pílula não ocupa os 360 px do Width).
    if (row) {
      for (final m in out) {
        final p = m['props'] as Map<String, Object?>?;
        if (m['type'] == 'TWidgetHost' && p != null && p['Align'] != 'alClient' && !_fixedWidth.contains(m)) {
          p['ContentWidth'] = true;
        }
        // Uma coluna também (m4-importador-1-3-18): com os 360 do Width, as três colunas do
        // material_ui FormFloatingActionButtonExample3 (FAB.large e o rótulo) faziam 1080 numa linha
        // de 360, e o convertido transbordava. Os painéis de dentro com os 360 (o cartão do rótulo)
        // ficam com a largura do conteúdo, como no Flutter.
        if (_contentWidthColumn(m)) {
          for (final k in (m['children'] as List?)?.cast<Map<String, Object?>>() ?? const <Map<String, Object?>>[]) {
            _contentWidthColumn(k, inner: true);
          }
        }
      }
    } else if (const {'faCenter', 'faStart', 'faEnd'}.contains(parentProps['AlignItems'])) {
      // Numa coluna que não estica os filhos é igual: o widget de um host fica com a largura
      // dele, até à da coluna (e não preso aos 360 do Width).
      // (um filho que enche a largura faz a coluna esticar, aqui e no Flutter: ver abaixo)
      final widened = out.any(_fillsWidth);
      for (final m in out) {
        final p = m['props'] as Map<String, Object?>?;
        if (m['type'] == 'TWidgetHost' && p != null && p['Align'] != 'alClient' && !_fixedWidth.contains(m)) {
          p['ContentWidth'] = true;
        }
        // Um texto com MaxLines parte as linhas na largura da coluna, como no Flutter (com a do
        // conteúdo partia nos 300 do Width e ficava com uma linha a mais: a prévia dos Avisos).
        // O Expanded já atribuiu alClient para reservar a altura restante da coluna.
        if (m['type'] == 'TLabel' && p != null && p['MaxLines'] != null) {
          p.putIfAbsent('Align', () => 'alTop');
        }
        // Um filho que no Flutter pede a largura toda (uma imagem com `width: double.infinity`)
        // enche a coluna; preso aos 360 do Width, a imagem tema dos Estudos de uma app real ficava com
        // 360 de largura (e de altura) em vez da do conteúdo.
        if (p != null && p['Align'] == null && _fillsWidth(m)) p['Align'] = 'alTop';
        // Numa coluna que alinha à esquerda e que já enche a largura (por um irmão como o de
        // cima), um texto alinhado à esquerda vai até à largura dela, como no Flutter: numa linha
        // fica igual, e com mais texto parte onde o Flutter parte (a descrição da série dos
        // Estudos partia-se nos 360 a 1280 px). Sem esse irmão não: um filho alTop faz a coluna
        // esticar, e uma coluna de textos curtos num sítio que encolhe ao conteúdo deixava de
        // encolher.
        if (widened && parentProps['AlignItems'] == 'faStart' && p != null && p['Align'] == null && _leftText(m)) {
          p['Align'] = 'alTop';
        }
      }
    }
    return out;
  }

  /// Os botões das `actions` de uma barra (da AppBar, ou de uma página da app com o título
  /// grande), pela ordem, com InTitleBar: cada IconButton (e o botão de um menu, que também vira
  /// TIconButton) e cada botão com texto (TButton, com as medidas do Flutter). O que não for um
  /// botão fica de fora, com a nota.
  List<Map<String, Object?>> _barButtons(ListLiteral actions) {
    final out = <Map<String, Object?>>[];
    final left = <String>[];
    for (final original in actions.elements) {
      // (dentro de um Padding ou de um Tooltip: o botão; o Tooltip dá a dica)
      var el = original;
      String? tip;
      for (var i = 0; i < 3 && el is Expression; i++) {
        final w = _call(el);
        if (w == null || w.$2 != null || !const {'Padding', 'Tooltip'}.contains(w.$1)) break;
        if (w.$1 == 'Tooltip') tip = _string(_named(w.$3, 'message'));
        final inner = _named(w.$3, 'child');
        if (inner == null) break;
        el = inner;
      }
      final kind = el is Expression ? _call(el)?.$1 : null;
      final m =
          (kind == 'IconButton' && !buttonBadgeNeedsHost(_named(_call(el as Expression)!.$3, 'icon'))) ||
              const {'TextButton', 'ElevatedButton', 'FilledButton', 'OutlinedButton'}.contains(kind) ||
              (kind == 'PopupMenuButton' && _named(_call(el as Expression)!.$3, 'child') == null)
          ? conv(el as Expression)
          : null;
      if (m != null && (m['type'] == 'TIconButton' || m['type'] == 'TButton')) {
        final mp = m['props']! as Map;
        mp['InTitleBar'] = true;
        if (m['type'] == 'TButton') mp['FlutterMetrics'] = true;
        if (tip != null) mp['Hint'] ??= tip;
        out.add(m);
      } else {
        left.add(text(original).split('\n').first);
      }
    }
    if (left.isNotEmpty) {
      todos.add(
        'Ações da AppBar que não são botões ficaram de fora (só um TIconButton ou um TButton vai para a barra de '
        'título, com InTitleBar): ${left.map((x) => '`$x`').join(', ')}.',
      );
    }
    return out;
  }

  /// O `text:` com que começa o controller [field] do State, quando não é um texto fixo
  /// (`TextEditingController(text: widget.x)`), ou null.
  Expression? _controllerText(String field) {
    final init = stateFieldInits[field];
    final c = init == null ? null : _call(init);
    if (c == null || c.$1 != 'TextEditingController' || c.$2 != null) return null;
    final t = _named(c.$3, 'text');
    return t == null || t is NullLiteral || _string(t) != null ? null : t;
  }

  /// [c] é um widget sem estado deste ficheiro cujo `build` devolve um `IconButton` (ou um
  /// `Icon`): esse botão, e os argumentos com nome da chamada (parâmetro → texto do argumento).
  ((String, String?, ArgumentList), Map<String, String>)? _openedLocalButton((String, String?, ArgumentList) c) {
    final cls = local[c.$1];
    if (cls == null || c.$2 != null || cls.extendsClause?.superclass.name.lexeme != 'StatelessWidget') return null;
    final build = _localBuild(c.$1);
    final root = build == null ? null : _returned(build.body);
    final inner = root == null ? null : _call(root);
    if (inner == null || inner.$1 != 'IconButton') return null;
    // (só com o onPressed escrito ali, como uma função: uma referência a um parâmetro, `onPressed:
    // onClear`, ficava uma closure que não faz nada; e só com argumentos com nome)
    if (_named(inner.$3, 'onPressed') is! FunctionExpression) return null;
    if (c.$3.arguments.any((x) => x is! NamedArgument)) return null;
    return (
      inner,
      {
        for (final x in c.$3.arguments)
          if (x is NamedArgument)
            x.name.lexeme: RegExp(r'^[\w.]+$').hasMatch(text(x.argumentExpression))
                ? text(x.argumentExpression)
                : '(${text(x.argumentExpression)})',
      },
    );
  }

  /// Os TNavItem de um `for (final t in lista) NavigationDestination(…)` quando a lista é uma
  /// constante de registos (campo estático de uma classe do ficheiro, ou de topo) com o rótulo e os
  /// ícones fixos; null se não for assim (e a barra vai para um host).
  List<Map<String, Object?>>? _navItemsFromFor(ForElement f) {
    final parts = f.forLoopParts;
    if (parts is! ForEachPartsWithDeclaration || parts.iterable is! SimpleIdentifier) return null;
    final loop = parts.loopVariable.name.lexeme;
    final listName = (parts.iterable as SimpleIdentifier).name;
    Expression? init;
    for (final cls in local.values) {
      for (final fd in cls.body.members.whereType<FieldDeclaration>()) {
        for (final v in fd.fields.variables) {
          if (v.name.lexeme == listName) init = v.initializer;
        }
      }
    }
    if (init is! ListLiteral) return null;
    final body = f.body is Expression ? _call(f.body as Expression) : null;
    if (body == null || body.$1 != 'NavigationDestination' || body.$2 != null) return null;
    final out = <Map<String, Object?>>[];
    for (final r in init.elements) {
      if (r is! RecordLiteral) return null;
      final fields = {
        for (final x in r.fields)
          if (x is RecordLiteralNamedField) x.name.lexeme: x.fieldExpression,
      };
      // `t.label` → o campo do registo; `Icon(t.icon)` → o nome do ícone desse campo.
      Expression? field(Expression? e) =>
          e is PrefixedIdentifier && e.prefix.name == loop ? fields[e.identifier.name] : null;
      String? icon(Expression? e) {
        final ic = e == null ? null : _call(e);
        final v = ic == null || ic.$1 != 'Icon' ? null : field(_positional(ic.$3, 0));
        return v is PrefixedIdentifier && v.prefix.name == 'Icons' ? v.identifier.name : null;
      }

      final label = _string(field(_named(body.$3, 'label')));
      final ic = icon(_named(body.$3, 'icon'));
      final selArg = _named(body.$3, 'selectedIcon');
      final sel = selArg == null ? null : icon(selArg);
      if (label == null || ic == null || (selArg != null && sel == null)) return null;
      converted++;
      out.add({
        'type': 'TNavItem',
        'name': named('NavItem', label),
        'props': <String, Object?>{'Caption': label, 'Icon': ic, 'SelectedIcon': ?sel},
      });
    }
    return out.isEmpty ? null : out;
  }

  /// O `minHeight` (um número maior do que 0) de `BoxConstraints(minHeight: N, …)`, ou null.
  num? _minHeightOf(Expression? constraints) {
    final c = constraints == null ? null : _call(constraints);
    if (c == null || c.$1 != 'BoxConstraints' || c.$2 != null) return null;
    final v = _number(_named(c.$3, 'minHeight'));
    return v != null && v > 0 && v.isFinite ? _whole(v.toDouble()) : null;
  }

  /// Os painéis que seguram a moldura de um widget com estado numa coluna (ver [_fillsWidth]).
  final _frameHolders = Set<Map<String, Object?>>.identity();

  /// Um componente que no Flutter pede a largura toda da coluna onde está: uma imagem com
  /// `width: double.infinity` (TImage com AutoSize), um componente que já enche a largura
  /// (Align = alTop, menos os textos), um Wrap, a moldura de um widget com estado, ou uma coluna
  /// com um filho assim (no Flutter a coluna fica com a largura do filho mais largo).
  bool _fillsWidth(Map<String, Object?> m) {
    final p = m['props'] as Map<String, Object?>?;
    if (p == null) return false;
    if (m['type'] == 'TImage') return p['AutoSize'] == true;
    // Um host com um widget que rola para o lado (CarouselView, PageView, uma lista horizontal):
    // no Flutter enche a largura que lhe dão; com a do conteúdo, o carrossel do material_3_demo
    // mostrava menos itens a 1280 px ("Item 2" em falta).
    if (m['type'] == 'TWidgetHost' && p['Align'] == null) {
      final h = '${lowerFirst(m['name']! as String)}.builder = ';
      final code = createLines.firstWhere((l) => l.startsWith(h), orElse: () => '');
      return RegExp(r'\bCarouselView(\.\w+)?\(|\bPageView(\.\w+)?\(|scrollDirection:\s*Axis\.horizontal')
          .hasMatch(code);
    }
    if (m['type'] != 'TLabel' && p['Align'] == 'alTop') return true;
    // Um Wrap pede a largura toda que lhe dão, para mudar de linha nela: a coluna à volta enche a
    // do cartão, como no Flutter (com a coluna de 360, os chips do material_3_demo/FormChips
    // mudavam de linha antes, +58).
    if (m['type'] == 'TFlowPanel' && p['Wrap'] == true) return true;
    // A moldura de um widget com estado numa coluna: a largura é a do que lá está, que no
    // desenho não se sabe; presa aos 360 apertava o conteúdo (o SegmentedButton de 4 segmentos do
    // material_3_demo/FormSegmentedButtons partia o "Month" em duas linhas, 56 de altura).
    if (_frameHolders.contains(m)) return true;
    if (m['type'] != 'TFlowPanel' || p['Direction'] == 'fdRow' || p['ContentWidth'] == true) return false;
    final kids = (m['children'] as List?)?.cast<Map<String, Object?>>() ?? const [];
    return kids.any(_fillsWidth);
  }

  /// Um texto alinhado à esquerda que muda de linha, sem cor de fundo (a toda a largura, a cor ia
  /// mais longe) nem clique (o toque ia mais longe), ou um painel sem caixa pintada só com textos
  /// assim (o `Padding` à volta de um `Text`).
  bool _leftText(Map<String, Object?> m) {
    final p = m['props'] as Map<String, Object?>?;
    if (p == null || p['Color'] != null) return false;
    if ((m['events'] as Map?)?.isNotEmpty ?? false) return false;
    if (m['type'] == 'TLabel') return p['WordWrap'] == true && p['Alignment'] == null;
    if (m['type'] != 'TFlowPanel' || p['Direction'] == 'fdRow' || p['ContentWidth'] == true) return false;
    if (p['Elevation'] != null || p['BorderRadius'] != null) return false;
    final kids = (m['children'] as List?)?.cast<Map<String, Object?>>() ?? const [];
    return kids.isNotEmpty && kids.every(_leftText);
  }

  /// `...[A, B].expand((w) => [w, const SizedBox(height: 24)])`: a lista é fixa, só o que vai
  /// a seguir a cada filho é que vem de uma função. Fica A, espaço, B, espaço (os mesmos nós).
  ///
  /// `...extras`, com `final extras = [A, B]` no build e só espalhada: fica A, B (ver
  /// [buildLocalLists]).
  List<CollectionElement> _flat(List<CollectionElement> els) {
    final out = <CollectionElement>[];
    for (final el in els) {
      final local = el is SpreadElement && !el.isNullAware && el.expression is SimpleIdentifier
          ? buildLocalLists[(el.expression as SimpleIdentifier).name]
          : null;
      if (local != null && local.elements.every(_mappable)) {
        out.addAll(_flat(local.elements));
        continue;
      }
      var x = el is SpreadElement && !el.isNullAware ? el.expression : null;
      if (x is MethodInvocation && x.methodName.name == 'toList' && x.target != null) x = x.target;
      final fn = x is MethodInvocation && x.methodName.name == 'expand' && x.target is ListLiteral
          ? x.argumentList.arguments.singleOrNull
          : null;
      final ps = fn is FunctionExpression ? fn.parameters?.parameters : null;
      final p = ps != null && ps.length == 1 ? ps.single.name?.lexeme : null;
      final body = fn is FunctionExpression && fn.body is ExpressionFunctionBody
          ? (fn.body as ExpressionFunctionBody).expression
          : null;
      if (p == null || body is! ListLiteral) {
        out.add(el);
        continue;
      }
      // Cada elemento do que a função devolve é o próprio filho ou uma coisa que não o lê.
      final word = RegExp('\\b${RegExp.escape(p)}\\b');
      bool isChild(CollectionElement b) => b is SimpleIdentifier && b.name == p;
      if (!body.elements.every((b) => isChild(b) || (b is Expression && !word.hasMatch(text(b))))) {
        out.add(el);
        continue;
      }
      for (final child in ((x as MethodInvocation).target! as ListLiteral).elements) {
        for (final b in body.elements) {
          out.add(isChild(b) ? child : b);
        }
      }
    }
    return out;
  }

  /// As listas literais declaradas no topo do build com `final` ou `const` (`final extras = [A,
  /// B];`) que o build só usa espalhadas (`...extras`, nunca `...?extras`, `extras.add`,
  /// `extras[0]` nem passadas a outra coisa). Com dúvida fica de fora: o spread vai para um host.
  Map<String, ListLiteral> _spreadOnlyLists(Block body) {
    final source = text(body);
    final out = <String, ListLiteral>{};
    for (final st in body.statements.whereType<VariableDeclarationStatement>()) {
      if (!st.variables.isFinal && !st.variables.isConst) continue;
      for (final v in st.variables.variables) {
        final init = v.initializer;
        if (init is! ListLiteral) continue;
        final name = RegExp.escape(v.name.lexeme);
        final uses = RegExp('(?<![\\w\$])$name(?![\\w\$])').allMatches(source).length;
        final spreads = RegExp('(?<![\\w\$.?])\\.\\.\\.$name(?![\\w\$])').allMatches(source).length;
        // (a declaração e os spreads, e mais nada)
        if (spreads > 0 && uses == spreads + 1) out[v.name.lexeme] = init;
      }
    }
    return out;
  }

  /// Um elemento de lista que não se sabe converter (for/spread/if-else): fica num
  /// TWidgetHost com uma coluna/linha à volta.
  ///
  /// [cross]: o `AlignItems` do contentor de onde os filhos vêm (uma lista que rola estica). A
  /// coluna à volta alinha-os da mesma maneira; sem isso ficavam centrados, que é o que a
  /// `Column` do Flutter faz por omissão, mesmo quando o original os esticava ou encostava.
  Map<String, Object?> _hostElement(CollectionElement el, bool row, {bool wrap = false, Object? gap, Object? cross}) {
    hosted++;
    hostedWidgets += _widgetsIn(text(el));
    final name = unique('Host');
    // (a barreira de INTEGRIDADE, m4-importador-1-2-33: sem os filhos)
    final recusado = !integro(el, onde: name);
    // Dentro de um Wrap, os filhos gerados continuam a mudar de linha (num Row transbordavam).
    final g = gap is num ? gap.toDouble() : 8.0;
    final align = switch (cross) {
      'faStretch' => 'stretch',
      'faStart' => 'start',
      'faEnd' => 'end',
      _ => null,
    };
    final columnAlign = align == null ? '' : 'crossAxisAlignment: CrossAxisAlignment.$align, ';
    final filhos = recusado ? '' : _promoteHere(text(el));
    var code = wrap
        ? 'Wrap(spacing: $g, runSpacing: $g, children: [$filhos])'
        : '${row ? 'Row(' : 'Column($columnAlign'}children: [$filhos])';
    code = _aroundHost(code);
    createLines.add('${lowerFirst(name)}.builder = (context) => ${_onMaterial(code)};');
    if (!recusado) todos.add('$name: os filhos eram gerados em código (${_Fonte._notaSegura(text(el))}).');
    // (também é um host opaco: entra no relatório dos hosts por raiz, MEDIUM 1 da revisão da 1-1-36)
    hostRoots.add(
      HostRoot(
        host: name,
        widget: wrap ? 'Wrap' : (row ? 'Row' : 'Column'),
        cause: 'os filhos eram gerados em código',
        offset: el.offset,
      ),
    );
    return {
      'type': 'TWidgetHost',
      'name': name,
      'props': {'AutoSize': true, 'Width': 360, 'Height': 120},
    };
  }

  /// A chave de um cartão: os argumentos que são dados (não as funções nem a key), para o
  /// cartão só se refazer quando eles mudam. `[series]`; sem dados, `const []` (feito uma vez).
  /// A chave do _put de um cartão: os argumentos; mas se o cartão lê um objeto que o ecrã
  /// fornece (o _nowPlaying), null: refaz-se sempre que o formulário se atualiza (que é quando
  /// esse objeto muda), senão mostrava o valor de quando foi criado.
  /// null: um argumento ou uma leitura do contexto não passou a barreira do texto-fonte (refaz-se sempre).
  String? _cardKey(String fname, ArgumentList a) {
    final code = [...cardCode, ...localItems].where((c) => c.contains(' $fname(')).join('\n');
    // Lê um objeto fornecido pelo ecrã (o _nowPlaying): a versão dele entra na chave. Refaz-se
    // quando ele muda, e não a cada atualização do formulário (que reiniciava um vídeo a tocar).
    final versions = [
      for (final p in selfProvided.values)
        if (code.contains(p.$2)) '${p.$2}Version',
    ];
    final k = _argsKey(a);
    // O que o cartão (ou um que ele chama) vai buscar ao contexto — a tradução, a língua —
    // também: com os mesmos argumentos, noutra língua o cartão é outro.
    final lidos = _contextReads(_reach(fname).$1, null);
    final items = _argVals(a);
    if (k == null || lidos == null || items == null) return null;
    final reads = [
      for (final t in lidos)
        buildLocals.where((n) => _sameCode(buildLocalInits[n], t)).firstOrNull ?? t,
    ]..sort();
    final more = [
      for (final r in {...reads, ...versions})
        if (!items.contains(r)) r,
    ];
    if (more.isEmpty) return k;
    return '[${[...items, ...more].join(', ')}]';
  }

  /// Os campos do State (o estado: `_roles`, `_busy`…) e as variáveis do build (recalculadas a
  /// cada atualização: o idioma, a data de hoje…), para a chave das listas.
  Set<String> stateFields = {};

  /// O valor com que começa cada campo do State (`late final _url = TextEditingController(…)`).
  Map<String, Expression> stateFieldInits = {};
  Set<String> buildLocals = {};

  /// O valor de cada variável do build() (para as chaves das listas: os dados de origem).
  Map<String, String> buildLocalInits = {};

  /// As listas literais do build() que só se espalham (`final extras = [A, B]; … ...extras`): o
  /// `...extras` é, no Flutter, A e B na lista onde está (o caso 4.6 do parecer de 08/12).
  final buildLocalLists = <String, ListLiteral>{};

  /// Listas do build() enchidas num `for (final c in origem) { … lista.add(…); }`: a origem e o
  /// código do for (para as chaves das listas).
  Map<String, (String, String)> buildLocalForSources = {};

  /// Variáveis do build() (também as de dentro de ifs) calculadas por uma chamada
  /// (`groups = groupNotices(vm.posts, today)`): o que entra na chave das listas que as leem,
  /// os argumentos (as coleções elemento a elemento). O objeto em si é novo a cada vez.
  Map<String, List<String>> buildDerived = {};

  /// As variáveis do build() cujo valor (ou a origem) não passou a barreira do texto-fonte, e os
  /// cartões cujo que lêem do contexto não passou: a chave das listas e dos cartões que dependem
  /// delas fica null (refazem-se sempre), sem copiar esse texto para o _updateTexts.
  Set<String> chaveRecusada = {};

  /// O que cada cartão ou item lê do contexto no build() dele (`AppL10n.of(context)`,
  /// `context.uiLang`, `context.churchToday()`), pelo nome da função. Entra na chave das listas
  /// e dos cartões que o usam: só com os dados na chave, um cartão não mudava de língua.
  Map<String, Set<String>> cardReads = {};

  /// O código de cada cartão e de cada item, pelo nome da função (também os feitos por outro
  /// conversor: um item pode chamar um cartão que já existia).
  Map<String, String> cardBodies = {};

  /// O código de [fname] (um item ou um cartão) e o das funções que ele chama, e as que essas
  /// chamam: (as funções a que se chega, o código onde se podem ler variáveis do build()). Um
  /// cartão feito de uma classe não vê as variáveis do build() do ecrã (só os parâmetros dele e o
  /// contexto): o código dele não entra no segundo, senão um parâmetro `today` contava como a
  /// variável `today` do ecrã.
  (Set<String>, String) _reach(String fname) {
    final blocks = [...cardCode, ...localItems];
    final seen = <String>{};
    final code = <String>{};
    void visit(String f, bool direct) {
      if (!seen.add(f)) return;
      final own = {...blocks.where((c) => c.contains(' $f(')), ?cardBodies[f]};
      for (final c in own) {
        if (direct || !cards.containsValue(f)) code.add(c);
        for (final m in RegExp(r'(?<![\w.])(\w+)\(').allMatches(c)) {
          if (cardBodies.containsKey(m[1])) visit(m[1]!, false);
        }
      }
    }

    visit(fname, true);
    return (seen, code.join('\n'));
  }

  /// O que as funções [fns] (e os argumentos [args] com que o item é chamado) leem do contexto.
  /// null: alguma leitura não passou a barreira do texto-fonte (a chave fica null).
  Set<String>? _contextReads(Set<String> fns, AstNode? args) {
    final finder = _AmbientFinder((n) => fonte(n, _Grau.escopo, onde: 'chave', avisa: false));
    args?.accept(finder);
    if (finder.recusou || fns.any(chaveRecusada.contains)) return null;
    return {for (final f in fns) ...?cardReads[f], ...finder.found};
  }

  static bool _sameCode(String? a, String b) =>
      a != null && a.replaceAll(RegExp(r'\s+'), '') == b.replaceAll(RegExp(r'\s+'), '');

  /// A chave de uma lista cujos itens são feitos por [fname] (chamado com [args], se o item é
  /// um cartão). Tem SEMPRE as duas coisas: a coleção de origem do iterável, elemento a
  /// elemento, e tudo o que o item lê além dela — as variáveis do build (`today`, `l10n`) e o
  /// que ele, ou um cartão que ele chama, vai buscar ao contexto (a tradução, a língua). Só com
  /// a coleção, a lista não mudava de língua; só com as variáveis, um elemento novo não
  /// aparecia. Se lê o estado (`_roles`, `_busy`), null: refaz-se em cada atualização, para as
  /// caixas acompanharem.
  String? _listKey(String fname, String v, String iter, {AstNode? args}) {
    final code = [...cardCode, ...localItems].where((c) => c.contains(' $fname(')).join('\n');
    // (também `$x` dentro de um texto)
    bool has(String code, String n) => RegExp('(?<![\\w.])${RegExp.escape(n)}(?![\\w])').hasMatch(code);
    if (stateFields.any((n) => has(code, n)) || selfProvided.values.any((p) => code.contains(p.$2))) return null;
    final (fns, reach) = _reach(fname);
    final lidos = _contextReads(fns, args);
    if (lidos == null || chaveRecusada.contains(iter) || chaveRecusada.contains(iter.split('.').first)) return null;
    final read = '$reach\n${args == null ? '' : text(args)}';
    // (a coleção iterada já entra pelos itens: `groups` em groups.current era um objeto novo
    // a cada _prepareBuild e a chave mudava sempre)
    bool free(String n) => n != v && n != iter && !iter.startsWith('$n.');
    final extra = [
      for (final n in buildLocals)
        if (free(n) && has(read, n)) n,
    ];
    // O que vem do contexto: pela variável do build() que já o guarda (l10n), se houver.
    final ambient = <String>[];
    for (final t in lidos) {
      final n = buildLocals.where((n) => _sameCode(buildLocalInits[n], t)).firstOrNull;
      if (n == null) {
        ambient.add(t);
      } else if (free(n) && !extra.contains(n)) {
        extra.add(n);
      }
    }
    extra.sort();
    ambient.sort();
    // O iterável é uma variável do build() feita a partir de outra coleção
    // (`[for (final c in cfg.contacts) (c, resolver(c))]`, `x.map(…)`): os itens são objetos novos
    // em cada _prepareBuild (sem ==) e a chave mudava sempre. A chave passa a ser a coleção de
    // origem e as outras variáveis do build() que o valor lê.
    // A coleção é parte de um objeto calculado por uma chamada (groups.current, com
    // groups = groupNotices(vm.posts, today)): a chave são os argumentos dessa chamada.
    final root = iter.split('.').first;
    final der = buildDerived[root] ?? buildDerived[iter];
    if (der != null) {
      final more = [
        for (final n in [...extra, ...ambient])
          if (n != root && !der.contains(n)) n,
      ];
      return '[${[...der, ...more].join(', ')}]';
    }
    final forSrc = buildLocalForSources[iter];
    final init = forSrc?.$2 ?? buildLocalInits[iter];
    if (init != null) {
      final src =
          forSrc?.$1 ??
          RegExp(r'\bfor\s*\(\s*(?:final|var)\s+(?:[\w<>?,\s]+\s+)?\w+\s+in\s+([\w.!?()]+)\s*\)')
              .firstMatch(init)?[1] ??
          RegExp(r'^\s*([\w.!?]+?)\s*\.\s*(?:map|where|expand)\s*\(').firstMatch(init)?[1];
      if (src != null && src != iter) {
        bool reads(String n) => RegExp('(?<![\\w.\$])${RegExp.escape(n)}(?![\\w])').hasMatch(init);
        final more = {
          ...extra,
          for (final n in buildLocals)
            if (n != iter && n != v && reads(n) && !src.startsWith('$n.') && src != n) n,
        }.toList()..sort();
        return '[for (final k in $src) k${[...more, ...ambient].map((e) => ', $e').join()}]';
      }
    }
    return '[for (final $v in $iter) $v${[...extra, ...ambient].map((e) => ', $e').join()}]';
  }

  /// Se algum argumento de dados de [a] pode mudar por dentro sem mudar de referência (uma lista, um
  /// objeto): aí, com a mesma chave, o filho refresca-se a cada atualização do pai (o build depois do
  /// didUpdateWidget, no Flutter). Não contam os literais, os `const`, os valores de tipo num, String
  /// ou bool, nem os de uma classe (`Cor.azul`, um enum). Sem tipo conhecido, conta.
  /// (m4-importador-1-1-49)
  bool _mutableArgs(ArgumentList a) {
    const values = {'int', 'double', 'num', 'String', 'bool'};
    for (final x in a.arguments) {
      if (x is NamedArgument && x.name.lexeme == 'key') continue;
      final v = x is NamedArgument ? x.argumentExpression : x;
      if (v is FunctionExpression) continue;
      // (uma lista ou um mapa escritos sem const mudam por dentro: `[jogador]`; LOW da Segurança)
      if (v is TypedLiteral ? v.isConst : v is Literal) continue;
      if (v is InstanceCreationExpression && v.isConst) continue;
      if (v is PrefixedIdentifier && RegExp(r'^[A-Z]').hasMatch(v.prefix.name)) continue;
      final t = v is SimpleIdentifier ? declaredTypes[v.name] : null;
      if (t != null && values.contains(t.replaceAll('?', '').trim())) continue;
      return true;
    }
    return false;
  }

  String? _argsKey(ArgumentList a) {
    final vals = _argVals(a);
    if (vals == null) return null;
    return vals.isEmpty ? 'const []' : '[${vals.join(', ')}]';
  }

  /// Os argumentos que são dados (não as funções nem a key), pela barreira do texto-fonte; null se
  /// algum foi recusado.
  List<String>? _argVals(ArgumentList a) {
    final out = <String>[];
    for (final x in a.arguments) {
      if (x is NamedArgument && x.name.lexeme == 'key') continue;
      final v = x.argumentExpression;
      if (v is FunctionExpression) continue;
      final cod = fonte(v, _Grau.escopo, onde: 'chave', avisa: false);
      if (cod == null) return null;
      out.add(cod);
    }
    return out;
  }

  /// O texto de um título (`'Histórico'`, `Text(l10n.x)` ou `l10n.x`), ou null se não é um texto.
  Expression? _titleText(Expression? e) {
    if (e == null || e is NullLiteral) return null;
    final c = _call(e);
    return c != null && c.$1 == 'Text' ? _positional(c.$3, 0) : (c == null ? e : null);
  }

  /// O título grande ([kind]: ltLarge ou ltMedium) quando não pode ser o do formulário (a lista
  /// não é a página, é uma moldura, já há uma AppBar): um TLabel com a letra desse título, por
  /// cima do que vem a seguir. Não encolhe ao deslizar.
  Map<String, Object?>? _largeTitleLabel((String, Expression) large) {
    final m = _titleLabel(large.$2);
    if (m == null) return null;
    // (a letra da SliverAppBar do Material 3: headlineMedium na large, 28 × 1,29 de linha;
    // headlineSmall na medium, 24 × 1,33)
    (m['props']! as Map<String, Object?>)
      ..['Font.Bold'] = false
      ..['Font.Size'] = large.$1 == 'ltLarge' ? 28 : 24
      ..['Font.LineHeight'] = large.$1 == 'ltLarge' ? 36.12 : 32;
    todos.add(
      'O título grande (SliverAppBar.${large.$1 == 'ltLarge' ? 'large' : 'medium'}) ficou um texto parado '
      'por cima da lista: só o formulário tem o título que encolhe (LargeTitle), e esta lista não é a página.',
    );
    // O espaço que a barra do Material 3 deixa por baixo do título (expandedTitlePadding: 28 na
    // large, 20 na medium): sem ele o que vinha a seguir ficava colado (os Avisos de uma app real: −34).
    return {
      'type': 'TFlowPanel',
      'name': unique('TituloGrande'),
      'props': <String, Object?>{
        'Padding': 0,
        'PaddingBottom': large.$1 == 'ltLarge' ? 28 : 20,
        'Gap': 0,
        'AlignItems': 'faStretch',
        'Width': 360,
      },
      'children': [m],
    };
  }

  /// Troca os marcadores de título grande que ficaram em [n] (a lista não era a página) pelo
  /// texto parado, e tira as chaves internas.
  void _settleLargeTitles(Map<String, Object?> n) {
    final kids = (n['children'] as List?)?.cast<Map<String, Object?>>();
    final own = n.remove('_large');
    // Os botões da barra de uma página que não é a do formulário (uma lista dentro de outra): no
    // Flutter ficam na barra dessa página, que aqui é um texto parado. Saem, com a nota.
    final acts = n.remove('_actions');
    if (acts is List && acts.isNotEmpty) {
      todos.add(
        'Os botões da barra de uma página com título grande que não é a do formulário ficaram de fora: '
        '${acts.map((b) => '`${(b as Map)['name']}`').join(', ')}.',
      );
    }
    if (kids == null) return;
    for (var i = kids.length - 1; i >= 0; i--) {
      final k = kids[i];
      if (k['type'] == '_LargeTitle') {
        final label = _largeTitleLabel(k['_large']! as (String, Expression));
        if (label == null) {
          kids.removeAt(i);
        } else {
          kids[i] = label;
        }
      } else {
        _settleLargeTitles(k);
      }
    }
    if (own is (String, Expression)) {
      final label = _largeTitleLabel(own);
      if (label != null) {
        // A margem de cima do que rola (o SliverPadding da página) fica, no Flutter, entre a barra
        // e o conteúdo: por baixo do título, não por cima dele (os Avisos: −8).
        final top = (n['props'] as Map<String, Object?>?)?['PaddingTop'];
        if (top is num && top > 0) {
          final lp = label['props']! as Map<String, Object?>;
          lp['PaddingBottom'] = (lp['PaddingBottom'] as num) + top;
        }
        kids.insert(0, label);
      }
    }
  }

  /// Um TLabel em negrito com o título de uma secção da app (`title: 'Histórico'`,
  /// `title: Text(l10n.x)` ou `title: l10n.x`), ou null se não houver título.
  /// O subtítulo de uma secção da app (`subtitle: 'Conta: $email'`): um TLabel simples, logo a
  /// seguir ao título (como o build da secção o põe). Null se não for um texto.
  /// Com `cond ? null : 'texto'` (o build só o mostra quando não é null): o texto do outro ramo
  /// e o Visible com a condição.
  Map<String, Object?>? _subtitleLabel(Expression? e) {
    var x = e;
    Expression? visibleIf; // a condição do Visible (pela barreira do texto-fonte, ao emitir)
    var negated = false;
    if (x is ConditionalExpression) {
      if (x.thenExpression is NullLiteral) {
        visibleIf = x.condition;
        negated = true;
        x = x.elseExpression;
      } else if (x.elseExpression is NullLiteral) {
        visibleIf = x.condition;
        x = x.thenExpression;
      }
    }
    final capExpr = _titleText(x);
    if (capExpr == null) return null;
    converted++;
    final name = named('LabelSubtitulo', _string(capExpr));
    final props = <String, Object?>{'WordWrap': true, 'Width': 300};
    final cap = caption(capExpr, name);
    if (cap != null) props['Caption'] = cap;
    if (visibleIf != null) {
      // (recusada, o texto fica sempre à vista, como no desenho)
      if (fonte(visibleIf, _Grau.escopo, onde: '${lowerFirst(name)}.visible') case final cod?) {
        updates.add('${lowerFirst(name)}.visible = ${negated ? '!($cod)' : cod};');
      }
    }
    return {'type': 'TLabel', 'name': name, 'props': props};
  }

  /// O cabeçalho de uma `CupertinoListSection` ([title], o TLabel do `header:`) com as medidas do
  /// Flutter: na de omissão, 22 por cima (o topMargin), 20 dos lados, 6 por baixo e letra de 13;
  /// na `.insetGrouped`, 16 por cima e letra de 20 em negrito. Sem isto o cabeçalho ficava encostado
  /// à linha de cima, à esquerda, e as linhas da secção subiam 13 a 20 (a secção das tarefas do
  /// date_planner). Para outro [type], [title] como está.
  Map<String, Object?>? _cupertinoHeader(String type, Expression e, Map<String, Object?>? title) {
    if (title == null || type != 'CupertinoListSection') return title;
    final inset = _call(e)?.$2 == 'insetGrouped';
    final lp = title['props']! as Map<String, Object?>;
    lp
      ..remove('Font.Bold')
      ..['Font.Size'] = inset ? 20 : 13;
    if (inset) lp['Font.Weight'] = 700;
    return {
      'type': 'TFlowPanel',
      'name': unique('Cabecalho'),
      'props': <String, Object?>{
        'Padding': 20,
        'PaddingTop': inset ? 16 : 22,
        'PaddingBottom': 6,
        'AlignItems': 'faStart',
        'Width': 360,
      },
      'children': [title],
    };
  }

  Map<String, Object?>? _titleLabel(Expression? e) {
    final capExpr = _titleText(e);
    if (capExpr == null) return null;
    converted++;
    final name = named('LabelTitulo', _string(capExpr));
    final props = <String, Object?>{'WordWrap': true, 'Width': 300, 'Font.Bold': true, 'Font.Size': 16};
    final cap = caption(capExpr, name);
    if (cap != null) props['Caption'] = cap;
    return {'type': 'TLabel', 'name': name, 'props': props};
  }

  /// A linha do título de uma secção da app ([type], uma classe deste ficheiro) quando o build
  /// dela põe o título (`Text(widget.<titleParam>)`) numa `Row` com ícones ao lado, soltos ou
  /// dentro de um `Tooltip` e de um `Padding` (o ComponentDecoration do material_3_demo): um
  /// TFlowPanel em linha com o TLabel e um TIcon por ícone, com a dica do Tooltip no Hint e o
  /// alinhamento da Row. [call]: os argumentos com que o ecrã chama a secção (o título e a
  /// mensagem da dica vêm de lá). Null se a linha tiver outra coisa, ou não houver ícones.
  /// Dois Text literais escolhidos pelo estado, como nos exemplos oficiais dos indicadores.
  (String, String)? _tituloAlternadoDoSwitch(Expression? titulo) {
    final e = titulo?.unParenthesized;
    if (e is! ConditionalExpression || e.condition is! SimpleIdentifier) return null;
    String? literal(Expression ramo) {
      final t = _call(ramo.unParenthesized);
      if (t == null || t.$1 != 'Text' || t.$2 != null || t.$3.arguments.length != 1) return null;
      return _string(_positional(t.$3, 0));
    }

    final sim = literal(e.thenExpression), nao = literal(e.elseExpression);
    if (sim == null || nao == null) return null;
    final cond = fonte(e.condition, _Grau.escopo, onde: 'SwitchListTile.caption');
    return cond == null ? null : (sim, '($cond) ? ${dartQuote(sim)} : ${dartQuote(nao)}');
  }

  /// Se um `ListTile`, `CheckboxListTile` ou `SwitchListTile` cabe num TListTile: os textos são
  /// `Text` simples, os lados são um `Icon(Icons.x)` (ou, à direita do ListTile, um `Text`), e não
  /// há nada que o TListTile não mostre (`tileColor`, `selected`, `contentPadding`, `tristate`…).
  /// Se não cabe, fica a regra de antes (a linha de TFlowPanel, que não larga nenhum widget).
  bool _tileFits(String type, ArgumentList a, {bool tituloAlternado = false}) {
    final plain = type == 'ListTile';
    final allowed = {
      'key', 'title', 'subtitle', 'isThreeLine', 'dense', 'enabled', 'contentPadding', //
      if (plain) ...{'leading', 'trailing', 'onTap'} else ...{'value', 'onChanged', 'secondary', 'controlAffinity'},
      // (a caixa de três estados: o TListTile não tem o indefinido, mostra-o por marcar, com nota)
      if (type == 'CheckboxListTile') 'tristate',
      if (type == 'SwitchListTile' && color(_named(a, 'tileColor'), quiet: true) != null) 'tileColor',
      if (type == 'RadioListTile') 'groupValue',
    };
    if (a.arguments.any((x) => x is! NamedArgument || !allowed.contains(x.name.lexeme))) return false;
    bool isText(Expression? x) {
      final c = x == null ? null : _call(x);
      // (a `key:` de um Text não muda o que se vê)
      return x == null ||
          (c != null &&
              c.$1 == 'Text' &&
              c.$2 == null &&
              _positional(c.$3, 0) != null &&
              c.$3.arguments.every((p) => p is! NamedArgument || p.name.lexeme == 'key'));
    }

    bool isIcon(Expression? x) {
      final c = x == null ? null : _call(x);
      return x == null || (c != null && c.$1 == 'Icon' && _iconName(x) != null);
    }

    final side = _named(a, plain ? 'trailing' : 'secondary');
    final affinity = _named(a, 'controlAffinity');
    final leading = _named(a, 'leading');
    return (tituloAlternado || isText(_named(a, 'title'))) &&
        isText(_named(a, 'subtitle')) &&
        (isIcon(leading) || _avatar(leading) != null) &&
        (isIcon(side) || (plain && (isText(side) || _trailingButton(side) != null))) &&
        (affinity == null || _enumValue(affinity) != null) &&
        (_named(a, 'contentPadding') == null || _tilePadding(_named(a, 'contentPadding')) != null) &&
        (plain || _named(a, 'value') != null);
  }

  /// O avatar de um ListTile em propriedades do TListTile: `CircleAvatar(backgroundColor: C,
  /// child: Text('T'), backgroundImage: NetworkImage('http…') | AssetImage('x'))` →
  /// `AvatarColor`, `AvatarText`, `AvatarImage` (só os que há). Null se for outra coisa, ou se
  /// algum valor não for escrito no sítio.
  Map<String, Object?>? _avatar(Expression? x) {
    final c = x == null ? null : _call(x);
    if (c == null || c.$1 != 'CircleAvatar' || c.$2 != null || c.$3.arguments.isEmpty) return null;
    final props = <String, Object?>{};
    for (final p in c.$3.arguments) {
      if (p is! NamedArgument) return null;
      final v = p.argumentExpression;
      switch (p.name.lexeme) {
        case 'key':
          break;
        case 'backgroundColor':
          // (sem nota: se a cor não cabe, a linha fica como antes, com o CircleAvatar)
          final col = color(v, quiet: true);
          if (col != null) {
            props['AvatarColor'] = col;
          } else if (RegExp(r'^Colors\.|[cC]olor').hasMatch(text(v))) {
            // Uma cor que vem do código (`Colors.primaries[i % …]`): vai para o _updateTexts.
            props['_avatarColorCode'] = v; // (a Expression: o texto passa pela barreira ao emitir)
          } else {
            return null;
          }
        case 'child':
          final t = _call(v);
          // Um ícone dentro do avatar (`CircleAvatar(child: Icon(Icons.x))`): AvatarIcon, desde o
          // a4363fa (as linhas do uma app real, FormMore ficavam painéis).
          if (t != null && t.$1 == 'Icon' && t.$2 == null && _iconName(v) != null) {
            props['AvatarIcon'] = _iconName(v);
            break;
          }
          // O ícone de uma variável (`Icon(icon)` num `for (final (icon, title, …) in items)`, o
          // uma app real, FormMore): vai para o _updateTexts, como a cor que vem do código. Só um
          // nome com o tipo IconData (ou, sem tipo conhecido, que se chame `icon` ou acabe em
          // `Icon`, como `leadingIcon`; não um `iconName` ou um `iconColor`, que não são IconData e
          // não compilavam no avatarIcon).
          final ic = t != null && t.$1 == 'Icon' && t.$2 == null ? _positional(t.$3, 0) : null;
          final it = ic == null ? null : _inferType(ic);
          if (ic is SimpleIdentifier &&
              (it == 'IconData' ||
                  it == 'IconData?' ||
                  (it == null && (ic.name == 'icon' || RegExp(r'^[a-z]\w*Icon$').hasMatch(ic.name))))) {
            props['_avatarIconCode'] = ic; // (idem)
            break;
          }
          final s = t != null && t.$1 == 'Text' && t.$2 == null && t.$3.arguments.length == 1
              ? _string(_positional(t.$3, 0))
              : null;
          if (s == null) return null;
          props['AvatarText'] = s;
        case 'backgroundImage':
          final i = _call(v);
          final s = i != null && (i.$1 == 'NetworkImage' || i.$1 == 'AssetImage') && i.$2 == null
              ? _string(_positional(i.$3, 0))
              : null;
          if (s == null) return null;
          props['AvatarImage'] = s;
        default:
          return null;
      }
    }
    return props.isEmpty ? null : props;
  }

  /// A margem dos lados de um `contentPadding` de uma linha de lista: `EdgeInsets.zero` → 0,
  /// `symmetric(horizontal: n)` → n; null se tiver margem em cima ou em baixo (o TListTile só tem
  /// a dos lados).
  num? _tilePadding(Expression? e) {
    if (e == null) return null;
    if (_zeroInsets(e)) return 0;
    final s = _verticalPadding(e);
    return s == null || s.$2 != 0 ? null : _whole(s.$1);
  }

  /// Um `IconButton(icon: Icon(Icons.x) | c ? Icon(Icons.a) : Icon(Icons.b), onPressed: …)` à
  /// direita de um ListTile: (o ícone, ou o código que o escolhe; o onPressed), ou null.
  (String?, String?, Expression?)? _trailingButton(Expression? x) {
    final c = x == null ? null : _call(x);
    if (c == null || c.$1 != 'IconButton' || c.$2 != null) return null;
    if (c.$3.arguments.any(
      (p) => p is! NamedArgument || !const {'key', 'icon', 'onPressed', 'tooltip'}.contains(p.name.lexeme),
    )) {
      return null;
    }
    final icon = _named(c.$3, 'icon');
    final onPressed = _named(c.$3, 'onPressed');
    final name = icon == null ? null : _iconName(icon);
    if (name != null) return (name, null, onPressed);
    if (icon is ConditionalExpression) {
      final a = _iconName(icon.thenExpression), b = _iconName(icon.elseExpression);
      // (a condição pela barreira do texto-fonte; o nome dos ícones vem da tabela. Recusada, sem ícone)
      if (a != null && b != null) {
        final cond = fonte(icon.condition, _Grau.escopo, onde: 'trailingIcon');
        return (null, cond == null ? null : '$cond ? Icons.$a : Icons.$b', onPressed);
      }
    }
    return null;
  }

  /// Se um `Chip`/`ActionChip`/`FilterChip` cabe num TChip: o label é um `Text('…')` simples, o
  /// avatar (se houver) um `Icon(Icons.x)`, e não há nada que o TChip não mostre (num Chip, o
  /// onDeleted, a cor ou a forma ficam no TWidgetHost).
  bool _chipFits(String type, ArgumentList a) {
    final allowed = {
      'key', 'label', 'avatar', 'tooltip', //
      if (type == 'ActionChip')
        'onPressed'
      else if (type == 'FilterChip' || type == 'ChoiceChip')
        ...{'selected', 'onSelected'}
      else if (type == 'InputChip')
        ...{'onPressed', 'onDeleted'},
    };
    if (a.arguments.any((x) => x is! NamedArgument || !allowed.contains(x.name.lexeme))) return false;
    final labelArg = _named(a, 'label');
    final label = labelArg == null ? null : _call(labelArg);
    if (label == null || label.$1 != 'Text' || label.$3.arguments.length != 1) return false;
    if (_string(_positional(label.$3, 0)) == null) return false;
    final avatar = _named(a, 'avatar');
    if (avatar != null && (_call(avatar)?.$1 != 'Icon' || _iconName(avatar) == null)) return false;
    return (type != 'FilterChip' && type != 'ChoiceChip') || _named(a, 'selected') != null;
  }

  /// O TChip de um chip que [_chipFits]: Chip → ckLabel (só mostra), ActionChip → ckAction
  /// (onPressed no OnClick), FilterChip → ckFilter (o `selected` no Checked, o `onSelected` no
  /// OnClick com o Checked já mudado). Sem a função (ou `null`), fica desligado, como no Flutter.
  Map<String, Object?> _chip(String type, ArgumentList a) {
    final caption = _string(_positional(_call(_named(a, 'label')!)!.$3, 0))!;
    final name = named('Chip', caption);
    final n = lowerFirst(name);
    // (o ChoiceChip é como o filtro: o `selected` no Checked e o `onSelected` no OnClick)
    final filter = type == 'FilterChip' || type == 'ChoiceChip';
    // (com as medidas do chip do Flutter: 32 à vista e 48 com a área de toque; com os 25 do TChip
    // as linhas seguintes subiam, o material_3_demo/FormChips)
    final props = <String, Object?>{
      'Caption': caption,
      'Kind': switch (type) {
        'Chip' => 'ckLabel',
        'FilterChip' => 'ckFilter',
        'ChoiceChip' => 'ckChoice',
        'InputChip' => 'ckInput',
        _ => 'ckAction',
      },
      'FlutterMetrics': true,
    };
    if (type == 'Chip') {
      final avatar = _named(a, 'avatar');
      if (avatar != null) {
        props['Icon'] = _iconName(avatar);
        converted++;
      }
      final tip = _string(_named(a, 'tooltip'));
      if (tip != null) props['Hint'] = tip;
      return {'type': 'TChip', 'name': name, 'props': props};
    }
    final avatar = _named(a, 'avatar');
    if (avatar != null) {
      props['Icon'] = _iconName(avatar);
      converted++;
    }
    final tip = _string(_named(a, 'tooltip'));
    if (tip != null) props['Hint'] = tip;
    if (filter) {
      final sel = _named(a, 'selected')!;
      final b = _bool(sel);
      if (b != null) {
        if (b) props['Checked'] = true;
      } else {
        if (fonte(sel, _Grau.escopo, onde: '$n.checked') case final cod?) updates.add('$n.checked = $cod;');
      }
    }
    final fn = _named(a, filter ? 'onSelected' : 'onPressed');
    // (o InputChip sem onPressed continua ligado: o «x» de apagar funciona na mesma)
    if ((fn == null || fn is NullLiteral) && type != 'InputChip') props['Enabled'] = false;
    final h = handler(fn, name, 'OnClick', replaceParamWith: filter ? '$n.checked' : null);
    final del = type == 'InputChip' ? handler(_named(a, 'onDeleted'), name, 'OnDelete') : null;
    return {
      'type': 'TChip',
      'name': name,
      'props': props,
      if (h != null || del != null) 'events': {'OnClick': ?h, 'OnDelete': ?del},
    };
  }

  /// O grupo de um RadioListTile: (o nome da variável do `groupValue`, o `onChanged`), do próprio
  /// rádio ou do RadioGroup à volta; null se o groupValue não for uma variável.
  (String, Expression?)? _radioGroupOf(ArgumentList a) {
    final gv = _named(a, 'groupValue') ?? radioGroup?.$1;
    final name = gv == null ? null : RegExp(r'^(?:widget\.)?(\w+)$').firstMatch(text(gv))?[1];
    return name == null ? null : (name, _named(a, 'onChanged') ?? radioGroup?.$2);
  }

  /// O TListTile de uma linha que [_tileFits].
  Map<String, Object?> _listTile(String type, ArgumentList a, {(String, String)? tituloAlternado}) {
    Expression? arg(String n) => _named(a, n);
    Expression? textOf(String n) => arg(n) == null ? null : _positional(_call(arg(n)!)!.$3, 0);
    // Os widgets que a linha leva (os textos e os ícones) ficam nas propriedades dela: contam como
    // convertidos, como na linha de TFlowPanel de antes.
    converted += ['title', 'subtitle', 'leading', 'secondary', 'trailing'].where((n) => arg(n) != null).length;
    final titleExpr = tituloAlternado == null ? textOf('title') : null;
    final name = named('Tile', _string(titleExpr), from: titleExpr ?? arg('subtitle') ?? arg('leading'));
    final n = lowerFirst(name);
    final props = <String, Object?>{};
    final cap = tituloAlternado?.$1 ?? caption(titleExpr, name);
    if (cap != null) props['Caption'] = cap;
    if (tituloAlternado != null) updates.add('$n.caption = ${tituloAlternado.$2};');
    if (color(arg('tileColor'), quiet: true) case final cor?) props['Color'] = cor;
    // Os textos que vêm do código ficam no _updateTexts, como o Caption.
    void text_(String prop, String field, Expression? e) {
      if (e == null) return;
      final s = _string(e);
      if (s != null) {
        props[prop] = s;
      } else {
        if (fonte(e, _Grau.escopo, onde: '$n.$field') case final cod?) updates.add('$n.$field = $cod;');
      }
    }

    void flag(String prop, String field, Expression? e) {
      if (e == null) return;
      final b = _bool(e);
      if (b != null) {
        if (b != (prop == 'Enabled')) props[prop] = b;
      } else {
        if (fonte(e, _Grau.escopo, onde: '$n.$field') case final cod?) updates.add('$n.$field = $cod;');
      }
    }

    text_('Subtitle', 'subtitle', textOf('subtitle'));
    final avatar = type == 'ListTile' ? _avatar(arg('leading')) : null;
    final iconCall = avatar != null ? null : arg(type == 'ListTile' ? 'leading' : 'secondary');
    if (iconCall != null) props['Icon'] = _iconName(iconCall);
    if (avatar != null) {
      final code = avatar['_avatarColorCode'];
      final iconCode = avatar['_avatarIconCode'];
      props.addAll({...avatar}
        ..remove('_avatarColorCode')
        ..remove('_avatarIconCode'));
      if (code is Expression) {
        if (fonte(code, _Grau.escopo, onde: '$n.avatarColor') case final cod?) updates.add('$n.avatarColor = $cod;');
      }
      if (iconCode is Expression) {
        if (fonte(iconCode, _Grau.escopo, onde: '$n.avatarIcon') case final cod?) updates.add('$n.avatarIcon = $cod;');
      }
    }
    final trailing = type == 'ListTile' ? arg('trailing') : null;
    String? trailingClick;
    if (trailing != null) {
      final button = _trailingButton(trailing);
      if (_call(trailing)!.$1 == 'Icon') {
        props['TrailingIcon'] = _iconName(trailing);
      } else if (button != null) {
        // O botão à direita: o TrailingIcon com o OnTrailingClick (o toque no botão não é o da
        // linha). Um ícone que depende do estado fica no _updateTexts.
        final (icon, code, onPressed) = button;
        if (icon != null) props['TrailingIcon'] = icon;
        if (code != null) updates.add('$n.trailingIcon = $code;');
        final tip = _string(_named(_call(trailing)!.$3, 'tooltip'));
        if (tip != null) props['Hint'] = tip;
        trailingClick = handler(onPressed, name, 'OnTrailingClick');
      } else {
        text_('TrailingText', 'trailingText', textOf('trailing'));
      }
    }
    for (final ic in [?iconCall, ?trailing]) {
      final c = _call(ic)!;
      if (c.$1 == 'Icon' && c.$3.arguments.length > 1) {
        todos.add('$name: o ícone ${_Fonte._notaSegura(text(ic))} perdeu a cor ou o tamanho: o TListTile usa os do ListTile.');
      }
    }
    if (_bool(arg('tristate')) ?? arg('tristate') != null) {
      todos.add('$name: a caixa de três estados (tristate) mostra o estado indefinido (null) por marcar.');
    }
    final cp = _tilePadding(arg('contentPadding'));
    if (cp != null) props['ContentPadding'] = cp;
    flag('ThreeLine', 'threeLine', arg('isThreeLine'));
    flag('Dense', 'dense', arg('dense'));
    flag('Enabled', 'enabled', arg('enabled'));
    String? h;
    if (type == 'ListTile') {
      h = handler(arg('onTap'), name, 'OnClick');
    } else if (type == 'RadioListTile') {
      // Marcado quando o valor do grupo é o deste; o toque marca-o (o runtime desmarca os outros
      // do mesmo GroupName) e corre o onChanged com o valor dele.
      final (group, onChanged) = _radioGroupOf(a)!;
      final value = text(arg('value')!);
      props['Control'] = 'tcRadio';
      props['GroupName'] = group;
      final side = switch (_enumValue(arg('controlAffinity'))) {
        'leading' => 'csLeading',
        'trailing' => 'csTrailing',
        _ => null,
      };
      if (side != null) props['ControlSide'] = side;
      if (fonte(_named(a, 'groupValue') ?? radioGroup!.$1!, _Grau.escopo, onde: '$n.checked') case final cod?) updates.add('$n.checked = $cod == $value;');
      if (onChanged is NullLiteral) props['Enabled'] = false;
      h = handler(onChanged, name, 'OnChange', replaceParamWith: value);
    } else {
      props['Control'] = type == 'SwitchListTile' ? 'tcSwitch' : 'tcCheckBox';
      final side = switch (_enumValue(arg('controlAffinity'))) {
        'leading' => 'csLeading',
        'trailing' => 'csTrailing',
        _ => null,
      };
      if (side != null) props['ControlSide'] = side;
      final v = arg('value')!;
      final literal = _bool(v);
      if (literal != null) {
        if (literal) props['Checked'] = true;
      } else {
        // Um `bool?` (caixa de três estados): o estado indefinido mostra-se por marcar.
        final nullable = _inferType(v)?.endsWith('?') ?? false;
        if (fonte(v, _Grau.escopo, onde: '$n.checked') case final cod?) updates.add('$n.checked = $cod${nullable ? ' ?? false' : ''};');
      }
      final onChanged = arg('onChanged');
      if (onChanged is NullLiteral) props['Enabled'] = false;
      // Com um value literal, o Flutter propõe sempre o valor oposto ao pai.
      // O runtime já alternou Checked quando entra no evento; repõe o valor
      // antes do callback, inclusive quando este devolve um Future.
      final fixed = type == 'SwitchListTile' ? literal : null;
      h = handler(onChanged, name, 'OnChange', replaceParamWith: fixed == null ? '$n.checked' : (!fixed).toString());
      if (fixed != null && h != null) {
        handlers[h] = handlers[h]!.replaceFirst('{', '{\n    $n.checked = $fixed;');
      }
    }
    return {
      'type': 'TListTile',
      'name': name,
      'props': props,
      if (h != null || trailingClick != null)
        'events': {type == 'ListTile' ? 'OnClick' : 'OnChange': ?h, 'OnTrailingClick': ?trailingClick},
    };
  }

  Map<String, Object?>? _sectionTitleRow(String type, String titleParam, ArgumentList call) {
    final build = _localBuild(type);
    if (build == null) return null;
    // `widget.x` (no State) ou `x` (num StatelessWidget): o parâmetro x da secção.
    String? param(Expression? e) {
      final m = e == null ? null : RegExp(r'^(?:widget\.)?(\w+)$').firstMatch(text(e));
      return m?[1];
    }

    final finder = _WidgetFinder('Row');
    build.body.accept(finder);
    for (final rowArgs in [for (final r in finder.calls) _call(r)!.$3]) {
      final kids = _named(rowArgs, 'children');
      if (kids is! ListLiteral) continue;
      Expression? titleStyle;
      var titleAt = -1;
      final icons = <(int, String, double, double, Expression?)>[];
      var ok = true;
      for (final (i, el) in kids.elements.indexed) {
        final c = el is Expression ? _call(el) : null;
        if (c == null) {
          ok = false;
          break;
        }
        if (c.$1 == 'Text' && param(_positional(c.$3, 0)) == titleParam) {
          titleAt = i;
          titleStyle = _named(c.$3, 'style');
          continue;
        }
        // Tooltip(message:, child: Padding(padding:, child: Icon(Icons.x, size:))), por qualquer
        // ordem e cada um opcional.
        Expression? message;
        var pad = 0.0;
        Expression cur = el as Expression;
        String? icon;
        double size = 24;
        while (icon == null) {
          final w = _call(cur);
          final child = w == null ? null : _named(w.$3, 'child');
          if (w?.$1 == 'Icon') {
            icon = _iconName(cur);
            size = _number(_named(w!.$3, 'size')) ?? 24;
            if (icon == null) break;
          } else if (w?.$1 == 'Tooltip' && message == null && child != null) {
            message = _named(w!.$3, 'message');
            cur = child;
          } else if (w?.$1 == 'Padding' && child != null) {
            final pc = _typedCall(_named(w!.$3, 'padding') ?? cur, 'EdgeInsets');
            final n = pc == null || pc.$1 != 'EdgeInsets'
                ? null
                : switch (pc.$2) {
                    'symmetric' when _named(pc.$3, 'vertical') == null => _number(_named(pc.$3, 'horizontal')),
                    _ => null,
                  };
            if (n == null) break;
            pad += n;
            cur = child;
          } else {
            break;
          }
        }
        if (icon == null) {
          ok = false;
          break;
        }
        icons.add((i, icon, size, pad, message));
      }
      if (!ok || titleAt < 0 || icons.isEmpty) continue;

      final label = _titleLabel(_named(call, titleParam));
      if (label == null) return null;
      final lp = label['props']! as Map<String, Object?>;
      if (titleStyle != null) {
        // A letra do Text da secção (titleMedium: 16, sem negrito), não a de omissão dos títulos.
        lp
          ..remove('Font.Bold')
          ..remove('Font.Size');
        textStyle(titleStyle, lp);
      }
      lp['AutoSize'] = true;
      final children = <Map<String, Object?>>[];
      for (var i = 0; i < kids.elements.length; i++) {
        if (i == titleAt) {
          children.add(label);
          continue;
        }
        final (_, icon, size, pad, message) = icons.firstWhere((x) => x.$1 == i);
        converted++;
        final name = named('Icon', null);
        final props = <String, Object?>{'Icon': icon, 'IconSize': size, 'Width': size + 2 * pad, 'Height': size};
        // A dica: escrita no Tooltip, ou um parâmetro da secção que o ecrã dá com um texto.
        final p = message is StringLiteral ? null : param(message);
        final value = _string(message) ?? (p == null ? null : _string(_named(call, p)));
        if (value != null && value.isNotEmpty) {
          props['Hint'] = value;
        } else if (p != null && _named(call, p) != null) {
          todos.add('$name: a dica do ícone (${_Fonte._notaSegura(text(_named(call, p)!))}) não é um texto escrito: põe-na no Hint.');
        }
        children.add({'type': 'TIcon', 'name': name, 'props': props});
      }
      return {
        'type': 'TFlowPanel',
        'name': unique('LinhaTitulo', bare: true),
        'props': {
          'Direction': 'fdRow',
          'Padding': 0,
          'Gap': 0,
          'AlignItems': 'faCenter',
          'Justify': switch (_enumValue(_named(rowArgs, 'mainAxisAlignment'))) {
            'center' => 'fjCenter',
            'end' => 'fjEnd',
            'spaceBetween' => 'fjSpaceBetween',
            'spaceAround' => 'fjSpaceAround',
            'spaceEvenly' => 'fjSpaceEvenly',
            _ => 'fjStart',
          },
          'Width': 360,
          // A altura da Row do Flutter é a do filho mais alto: a linha do texto no estilo do tema
          // (24 no titleMedium), que o TLabel não tem (fica com a da letra, ~19). Sem isto, o que
          // vem a seguir subia 5 px.
          if (_lineHeightOf(titleStyle) case final lh?) ...{
            'Height': [lh, for (final i in icons) i.$3].reduce((a, b) => a > b ? a : b),
            'AutoSize': false,
          },
        },
        'children': children,
      };
    }
    return null;
  }

  /// O código do ícone de um `icon:` que depende do estado: `Icon(c ? Icons.a : Icons.b)` ou
  /// `Icon(variável)` → o argumento; `c ? Icon(Icons.a) : Icon(Icons.b)` → `c ? Icons.a : Icons.b`.
  /// Null se não for nenhum destes.
  /// (o nome dos ícones vem da tabela do importador; a condição e a variável do `Icon(x)` passam pela
  /// barreira do texto-fonte. O 2.º valor: a forma serve, mas o texto foi recusado)
  (String?, bool) _iconCode(Expression? e, {required String onde}) {
    if (e == null) return (null, false);
    if (e is ConditionalExpression) {
      final a = _iconName(e.thenExpression), b = _iconName(e.elseExpression);
      if (a == null || b == null) return (null, false);
      final cond = fonte(e.condition, _Grau.escopo, onde: onde);
      return (cond == null ? null : '$cond ? Icons.$a : Icons.$b', cond == null);
    }
    final c = _call(e);
    if (c == null || c.$1 != 'Icon') return (null, false);
    final arg0 = _positional(c.$3, 0);
    if (arg0 == null) return (null, false);
    final cod = fonte(arg0, _Grau.escopo, onde: onde);
    return (cod, cod == null);
  }

  /// A margem do `Padding` à cabeça do build de uma secção da app ([type], deste ficheiro), por
  /// baixo de embrulhos que não desenham (RepaintBoundary, Semantics, FocusTraversalGroup); 0 sem
  /// ele. (Um número só: o maior lado, como nos outros Padding.)
  num _sectionPadding(String type) {
    final build = _localBuild(type);
    var root = build == null ? null : _returned(build.body);
    for (var i = 0; i < 4 && root != null; i++) {
      final c = _call(root);
      if (c == null) break;
      if (c.$1 == 'Padding') return _whole(padding(_named(c.$3, 'padding')) ?? 0);
      if (!const {'RepaintBoundary', 'Semantics', 'FocusTraversalGroup', 'KeyedSubtree'}.contains(c.$1)) break;
      root = _named(c.$3, 'child');
    }
    return 0;
  }

  /// (horizontal, vertical) de um `EdgeInsets.symmetric(…)`, `.only(…)` ou `.fromLTRB(…)` com
  /// números (o maior de cada par de lados), ou null.
  /// [top]: na vertical conta a margem de cima (numa área que rola é a que põe o conteúdo no
  /// sítio; a de baixo só se vê no fim da lista), não a maior das duas.
  (double, double)? _verticalPadding(Expression? e, {bool top = false}) {
    final c = _typedCall(e, 'EdgeInsets');
    if (c == null || c.$1 != 'EdgeInsets') return null;
    double side(String n) => _numC(_named(c.$3, n)) ?? 0;
    double most(double a, double b) => a > b ? a : b;
    double vertical(double t, double b) => top ? t : most(t, b);
    if (c.$2 == 'fromLTRB') {
      final n = [for (final x in c.$3.arguments) _numC(x.argumentExpression)];
      if (n.length != 4 || n.contains(null)) return null;
      return (most(n[0]!, n[2]!), vertical(n[1]!, n[3]!));
    }
    return switch (c.$2) {
      'symmetric' => (side('horizontal'), side('vertical')),
      'only' => (most(side('left'), side('right')), vertical(side('top'), side('bottom'))),
      _ => null,
    };
  }

  /// Margens diferentes na horizontal e na vertical (`symmetric(horizontal: 14, vertical: 12)`):
  /// o Padding fica com a horizontal e o PaddingVertical com a vertical (antes, o lado maior
  /// nos quatro). Igual nos dois sentidos, fica como estava.
  void _sidePadding(Map<String, Object?> props, Expression? e, {bool top = false}) =>
      _paddingProps(e, top: top).forEach((k, v) => props[k] = v);

  /// As margens de um `EdgeInsets` em propriedades: `Padding` com a horizontal e o
  /// `PaddingVertical` com a vertical (se for outra); com cima e baixo diferentes e os dois lados
  /// iguais (`only(left: 16, right: 16, top: 4, bottom: 20)`, `fromLTRB(16, 8, 16, 24)`), o
  /// `PaddingTop` e o `PaddingBottom` dos que não são o do `Padding` (-1 no runtime = o dele).
  /// Vazio se não for um EdgeInsets com números.
  Map<String, Object?> _paddingProps(Expression? e, {bool top = false}) {
    final s = _verticalPadding(e, top: top);
    if (s == null) return const {};
    final sides = _edgeSides(e!);
    if (sides case (final l, final t, final r, final b) when l == r && t != b) {
      return {'Padding': _whole(l), if (t != l) 'PaddingTop': _whole(t), if (b != l) 'PaddingBottom': _whole(b)};
    }
    return {'Padding': _whole(s.$1), if (s.$1 != s.$2) 'PaddingVertical': _whole(s.$2)};
  }

  /// (esquerda, cima, direita, baixo) de um `EdgeInsets.only(…)` ou `.fromLTRB(…)` com números,
  /// ou null.
  (double, double, double, double)? _edgeSides(Expression e) {
    final c = _typedCall(e, 'EdgeInsets');
    if (c == null || c.$1 != 'EdgeInsets') return null;
    if (c.$2 == 'fromLTRB') {
      final n = [for (final x in c.$3.arguments) _numC(x.argumentExpression)];
      if (n.length != 4 || n.contains(null)) return null;
      return (n[0]!, n[1]!, n[2]!, n[3]!);
    }
    if (c.$2 != 'only') return null;
    double side(String n) => _numC(_named(c.$3, n)) ?? 0;
    return (side('left'), side('top'), side('right'), side('bottom'));
  }

  /// A altura de linha de um estilo do tema (`Theme.of(context).textTheme.titleMedium`), ou null.
  num? _lineHeightOf(Expression? style) {
    final name = style == null ? null : _themeStyleName(style);
    return name == null ? null : _textLineHeights[name];
  }

  /// O nome do estilo do tema de [e] (`titleLarge`), com ou sem `copyWith(…)` à volta: escrito
  /// (`Theme.of(context).textTheme.titleLarge`, também com espaços e mudanças de linha antes do
  /// ponto) ou por uma variável do build com o textTheme (`final t =
  /// Theme.of(context).textTheme;` e depois `t.labelMedium`, os KPI de uma app real); null se não for.
  String? _themeStyleName(Expression e) {
    var x = e;
    while (x is MethodInvocation && x.methodName.name == 'copyWith' && x.target != null) {
      x = x.target!;
    }
    final m = RegExp(r'textTheme\s*\.\s*(\w+)').firstMatch(text(x));
    if (m != null) return m[1];
    if (x is PrefixedIdentifier) {
      final alias = localStyles[x.prefix.name];
      if (alias != null && RegExp(r'textTheme\s*$').hasMatch(alias.toSource())) return x.identifier.name;
    }
    return null;
  }

  /// A margem de fora de um Card ([margin]: o argumento `margin`): 4 sem ele (a do Flutter), 0
  /// com EdgeInsets.zero, o maior lado de outro EdgeInsets; null se não for um número.
  /// (cima, baixo) de uma margem de Card só na vertical (`EdgeInsets.only(bottom: 10)`,
  /// `only(top: 4, bottom: 8)`, `symmetric(vertical: 6)`); null se tiver lados ou não for assim.
  (num, num)? _cardVertical(Expression? margin) {
    final c = _typedCall(margin, 'EdgeInsets');
    if (c == null || c.$1 != 'EdgeInsets') return null;
    num side(String n) => _numC(_named(c.$3, n)) ?? 0;
    if (c.$3.arguments.any((p) => p is! NamedArgument || _numC(p.argumentExpression) == null)) return null;
    final (t, b, l, r) = switch (c.$2) {
      'only' => (side('top'), side('bottom'), side('left'), side('right')),
      'symmetric' => (side('vertical'), side('vertical'), side('horizontal'), side('horizontal')),
      _ => (0, 0, 1, 1),
    };
    return l == 0 && r == 0 && (t != 0 || b != 0) ? (_whole(t), _whole(b)) : null;
  }

  /// [m] num painel com a margem de cima e de baixo ([v]) por fora (PaddingTop/PaddingBottom).
  Map<String, Object?> _verticalMargin(Map<String, Object?> m, (num, num) v, {bool row = false}) => {
    'type': 'TFlowPanel',
    'name': unique('Margem'),
    'props': <String, Object?>{
      'Padding': 0,
      if (v.$1 != 0) 'PaddingTop': v.$1,
      if (v.$2 != 0) 'PaddingBottom': v.$2,
      'Gap': 0,
      'AlignItems': 'faStretch',
      if (!row) 'Width': 360,
    },
    'children': [m],
  };

  /// [m] numa linha com o espaço de cada lado ([sides]: esquerda, cima, direita, baixo) num espaçador,
  /// sem margem do outro (o maior nos dois lados punha 12 à esquerda também), e a de cima e de baixo
  /// no painel. Do widget Padding e da margem de um Container numa linha.
  Map<String, Object?> _ladosNaLinha(
    Map<String, Object?> m,
    (double, double, double, double) sides, {
    String nome = 'Box',
    num alturaEspacador = 8,
  }) {
    final (l, t, r, b) = sides;
    Map<String, Object?> gap(num w) => {
      'type': 'TPanel',
      'name': unique('Spacer'),
      'props': <String, Object?>{'Caption': '', 'BevelOuter': 'bvNone', 'Width': _whole(w), 'Height': alturaEspacador},
    };
    return {
      'type': 'TFlowPanel',
      'name': unique(nome),
      'props': <String, Object?>{
        'Direction': 'fdRow',
        'AutoSize': true,
        'Padding': 0,
        'Gap': 0,
        if (t != 0) 'PaddingTop': _whole(t),
        if (b != 0) 'PaddingBottom': _whole(b),
      },
      'children': [if (l > 0) gap(l), m, if (r > 0) gap(r)],
    };
  }

  /// [m] com a margem de um Container ([margin], o argumento `margin`) por fora, num painel à volta,
  /// como o widget Padding (m4-importador-1-2-30). Sem margem, com EdgeInsets.zero ou com uma que não
  /// é um número, [m] como está. Numa linha, com a esquerda e a direita diferentes, um espaçador de
  /// cada lado ([_ladosNaLinha]); noutra margem numa linha, uma linha que encolhe ao conteúdo; numa
  /// coluna, um painel com a largura da caixa ([w]) e das margens, ou 360 sem largura dada.
  Map<String, Object?> _margemDoContainer(Map<String, Object?> m, Expression? margin, {required bool row, num? w}) {
    if (margin == null || _zeroInsets(margin)) return m;
    final p = padding(margin);
    if (p == null) return m;
    final sides = _edgeSides(margin);
    if (row && sides != null && sides.$1 != sides.$3) return _ladosNaLinha(m, sides, nome: 'Margem');
    final props = <String, Object?>{'Padding': _whole(p), 'Gap': 0};
    _sidePadding(props, margin);
    if (row) {
      props
        ..['Direction'] = 'fdRow'
        ..['AutoSize'] = true;
    } else {
      final lados = sides == null ? 2 * (props['Padding']! as num) : sides.$1 + sides.$3;
      props
        ..['AlignItems'] = 'faStretch'
        ..['Width'] = w == null ? 360 : _whole(w + lados);
    }
    return {
      'type': 'TFlowPanel',
      'name': unique('Margem'),
      'props': props,
      'children': [m],
    };
  }

  num? _cardMargin(Expression? margin) {
    if (margin == null) return 4;
    if (_zeroInsets(margin)) return 0;
    final v = padding(margin);
    return v == null ? null : _whole(v);
  }

  /// [v] como inteiro quando o é (4, não 4.0).
  static num _whole(num v) => v == v.truncateToDouble() ? v.toInt() : v;

  /// Se [e] usa um membro de [cls]: um campo (também static), um getter ou um método que não seja o
  /// build, pelo nome solto ou por `this.`. Um nome de argumento (`blur:`) ou um membro de outro objeto
  /// (`a.blur`, `Classe.k`) não conta.
  static bool _usesOwnMembers(ClassDeclaration cls, Expression e) {
    final names = <String>{
      for (final m in cls.body.members)
        if (m is FieldDeclaration)
          for (final v in m.fields.variables) v.name.lexeme
        else if (m is MethodDeclaration && m.name.lexeme != 'build')
          m.name.lexeme,
    };
    if (names.isEmpty) return false;
    final finder = _OwnMemberUse(names);
    e.accept(finder);
    return finder.found;
  }

  /// O build de um widget deste ficheiro ([type]): o dele, ou o do State se tiver estado.
  MethodDeclaration? _localBuild(String type) {
    final cls = local[type];
    if (cls == null) return null;
    var buildCls = cls;
    if (cls.extendsClause?.superclass.name.lexeme == 'StatefulWidget') {
      final st = local.values.where((c) {
        final s = c.extendsClause?.superclass;
        final arg = s?.typeArguments?.arguments.firstOrNull;
        return s?.name.lexeme == 'State' && arg is NamedType && arg.name.lexeme == type;
      }).firstOrNull;
      if (st == null) return null;
      buildCls = st;
    }
    return buildCls.body.members.whereType<MethodDeclaration>().where((m) => m.name.lexeme == 'build').firstOrNull;
  }

  /// O cartão onde um widget deste ficheiro ([type], atravessado) põe o filho que recebe
  /// ([childParam]): as propriedades de um TFlowPanel que o desenha (cantos, elevação, cor,
  /// contorno, margem de dentro e o filho ao centro), ou null se o build não puser o filho num
  /// `Card`. Sem isto, o cartão perdia-se com o widget (o ComponentDecoration do material_3_demo).
  Map<String, Object?>? _sectionCard(String type, String childParam) {
    final build = _localBuild(type);
    if (build == null) return null;
    // `widget.child` ou `child`, mas não o nome do argumento (`child:`).
    final uses = RegExp('(?<![\\w.\$])(?:widget\\.)?${RegExp.escape(childParam)}(?![\\w\$]|\\s*:)');
    final finder = _WidgetFinder('Card');
    build.body.accept(finder);
    final card = finder.calls.where((c) => uses.hasMatch(text(c))).lastOrNull;
    if (card == null) return null;
    final a = _call(card)!.$3;
    final shape = _named(a, 'shape');
    final radius = shape == null
        ? null
        : RegExp(r'(?<!\w)(?:Radius|BorderRadius)?\.circular\((\d+(?:\.\d+)?)\)').firstMatch(text(shape))?[1];
    final sideArgs = shape == null ? null : _call(shape)?.$3;
    final side = sideArgs == null ? null : _named(sideArgs, 'side');
    final sideColor = side == null ? null : color(_named(_call(side)?.$3 ?? a, 'color'));
    final elevation = _number(_named(a, 'elevation')) ?? 1;
    // Por dentro do cartão: um Padding (a margem) e um Center (o filho ao centro).
    var inner = _named(a, 'child');
    Object? pad = 0;
    Expression? padArg;
    var center = false;
    while (inner != null && uses.hasMatch(text(inner))) {
      final c = _call(inner);
      if (c == null) break;
      if (c.$1 == 'Padding') {
        padArg = _named(c.$3, 'padding');
        pad = padding(padArg) ?? pad;
      } else if (c.$1 == 'Center') {
        center = true;
      } else {
        break;
      }
      inner = _named(c.$3, 'child');
    }
    final r = radius == null ? 12 : num.parse(radius);
    return {
      'Padding': pad,
      // (com a horizontal e a vertical diferentes, `symmetric(horizontal: 5, vertical: 20)`: as
      // duas; com os 20 dos quatro lados, os três cartões do Cards do material_3_demo não cabiam
      // numa linha a 400 px)
      ..._paddingProps(padArg),
      'AlignItems': center ? 'faCenter' : 'faStretch',
      'BorderRadius': r == r.truncate() ? r.toInt() : r,
      if (elevation != 0) 'Elevation': elevation,
      'Color': color(_named(a, 'color')) ?? 'clSurfaceContainerLow',
      if (sideColor != null) ...{'BorderColor': sideColor, 'BorderWidth': 1},
      // (sem shape no Card do widget, a borda e o raio do cardTheme da app)
      if (shape == null) ..._cardBorder(null),
      if (_cardMargin(_named(a, 'margin')) case final m? when m != 0) 'Margin': m,
    };
  }

  /// A barra de baixo de um Scaffold quando é uma `BottomAppBar(child: X)`: um TFlowPanel com X,
  /// as medidas da do Material 3 (80 de altura, 16 dos lados e 12 em cima e em baixo, ou o
  /// `padding`) e a cor do contentor. O recorte para o botão flutuante (`shape`, `notchMargin`) não
  /// se desenha: a barra fica, com uma nota (m4-importador-1-2-21, grupo F: sem ela, o corpo centrado
  /// do ScaffoldExample3 do material_ui descia 40). Null se for outra coisa (uma NavigationBar…).
  Map<String, Object?>? _bottomAppBar(Expression? e) {
    final c = e == null ? null : _call(e);
    if (c == null || c.$1 != 'BottomAppBar' || c.$2 != null) return null;
    final child = _named(c.$3, 'child');
    if (child == null) return null;
    if (c.$3.arguments.any(
      (p) =>
          p is! NamedArgument ||
          !const {'key', 'child', 'padding', 'color', 'height', 'shape', 'notchMargin'}.contains(p.name.lexeme),
    )) {
      return null;
    }
    converted++;
    if (_named(c.$3, 'shape') != null) {
      todos.add('A BottomAppBar ficou sem o recorte para o botão flutuante (shape): o DartRAD não o desenha.');
    }
    final props = <String, Object?>{
      'Padding': 16,
      'PaddingVertical': 12,
      'AlignItems': 'faStretch',
      'Width': 360,
      'Height': _number(_named(c.$3, 'height')) ?? 80,
      'Color': color(_named(c.$3, 'color')) ?? 'clSurfaceContainer',
    };
    final pad = _named(c.$3, 'padding');
    if (pad != null) {
      props.remove('PaddingVertical');
      props['Padding'] = padding(pad) ?? 0;
      _sidePadding(props, pad);
    }
    return {
      'type': 'TFlowPanel',
      'name': unique('BarraBaixo', bare: true),
      'props': props,
      'children': [conv(child)],
    };
  }

  /// O texto literal de um `Text('x')` só com o texto (e a key), ou null.
  String? _plainTextLiteral(Expression? e) {
    final c = e == null ? null : _call(e);
    if (c == null || c.$1 != 'Text' || c.$2 != null) return null;
    if (c.$3.arguments.any((p) => p is NamedArgument && p.name.lexeme != 'key')) return null;
    return _string(_positional(c.$3, 0));
  }

  ({String icon, String? badge, bool dot})? _sideDestinationIcon(Expression? e, {required bool rail}) {
    if (e == null) return null;
    final badge = rail ? navBadge(e) : null;
    if (badge?.value != null) return null;
    final c = _call(e);
    final dotChild = rail && c != null && c.$1 == 'Badge' && c.$2 == null &&
        c.$3.arguments.every((p) => p is NamedArgument && const {'key', 'child'}.contains(p.name.lexeme))
        ? _named(c.$3, 'child')
        : null;
    final source = dotChild ?? badge?.icon ?? e;
    if (rail) {
      final icon = _call(source);
      if (icon == null || icon.$1 != 'Icon' || icon.$2 != null ||
          icon.$3.arguments.any((p) => p is NamedArgument && p.name.lexeme != 'key')) {
        return null;
      }
    }
    final name = _iconName(source);
    return name == null ? null : (icon: name, badge: badge?.text, dot: dotChild != null);
  }

  /// Um TNavItem partilha o Badge entre o ícone normal e o escolhido.
  List<_SideDestination>? _sideNavItems(Iterable<CollectionElement> els, String destType) {
    final items = <_SideDestination>[];
    for (final el in els) {
      final dc = el is Expression ? _call(el) : null;
      if (dc == null || dc.$1 != destType || dc.$2 != null) return null;
      if (dc.$3.arguments.any(
        (p) => p is! NamedArgument || !const {'key', 'icon', 'selectedIcon', 'label'}.contains(p.name.lexeme),
      )) {
        return null;
      }
      final label = _plainTextLiteral(_named(dc.$3, 'label'));
      final sel = _named(dc.$3, 'selectedIcon');
      final rail = destType == 'NavigationRailDestination';
      final normal = _sideDestinationIcon(_named(dc.$3, 'icon'), rail: rail);
      final selected = _sideDestinationIcon(sel, rail: rail);
      if (label == null || normal == null) return null;
      if (sel != null && sel is! NullLiteral &&
          (selected == null || selected.badge != normal.badge || selected.dot != normal.dot)) {
        return null;
      }
      items.add((label: label, icon: normal.icon, selectedIcon: selected?.icon, badge: normal.badge, badgeDot: normal.dot));
    }
    return items;
  }

  /// O título de uma gaveta como o do material_3_demo: `Padding(padding: EdgeInsets.all(16), child:
  /// Text('T'))`, o que o nbDrawer desenha com o Header. Null se for outra coisa.
  String? _drawerHeader(Expression e) {
    final c = _call(e);
    if (c == null || c.$1 != 'Padding' || c.$2 != null) return null;
    if (c.$3.arguments.any((p) => p is! NamedArgument || !const {'key', 'padding', 'child'}.contains(p.name.lexeme))) {
      return null;
    }
    final pad = _named(c.$3, 'padding');
    if (pad == null || text(pad).replaceAll(' ', '') != 'EdgeInsets.all(16)') return null;
    return _plainTextLiteral(_named(c.$3, 'child'));
  }

  bool _railField(Expression e, String type) =>
      e is SimpleIdentifier && declaredTypes[e.name] == type && recusaFonte(e, _Grau.escopo) == null;

  String? _railEnumLiteral(Expression? e, String enumType) {
    if (e is DotShorthandPropertyAccess) return e.propertyName.name;
    if (e is PrefixedIdentifier && e.prefix.name == enumType) return e.identifier.name;
    if (e is PropertyAccess) {
      final type = e.target;
      if (type is PrefixedIdentifier && type.identifier.name == enumType) return e.propertyName.name;
    }
    return null;
  }

  bool _railSimpleSlot(Expression? e) {
    if (e == null || e is NullLiteral) return true;
    if (e is ConditionalExpression && (e.elseExpression is! NullLiteral || !_railField(e.condition, 'bool'))) {
      return false;
    }
    final button = e is ConditionalExpression ? e.thenExpression : e;
    final c = _call(button);
    if (c == null || c.$2 != null) return false;
    final iconKey = switch (c.$1) {
      'FloatingActionButton' => 'child', 'IconButton' => 'icon', _ => null,
    };
    if (iconKey == null) return _animatedRailFab(button) != null;
    if (c.$3.arguments.any(
      (a) => a is! NamedArgument || !{'key', iconKey, 'onPressed', if (c.$1 == 'FloatingActionButton') 'elevation'}.contains(a.name.lexeme),
    )) {
      return false;
    }
    final elevation = _named(c.$3, 'elevation');
    if (elevation != null && elevation is! NullLiteral) {
      final n = _numC(elevation);
      if (n == null || !n.isFinite || (n < 0 && n != -1)) return false;
    }
    final icon = _sideDestinationIcon(_named(c.$3, iconKey), rail: true);
    return icon != null && !icon.dot && icon.badge == null;
  }

  /// `NavigationRail(selectedIndex:, onDestinationSelected:, labelType:, destinations: […])` ou
  /// `NavigationDrawer(selectedIndex:, onDestinationSelected:, children: [título?, destinos…])` com
  /// destinos escritos → TNavigationRail ou TNavigationBar com Style nbDrawer.
  Map<String, Object?>? _sideNavigation(String type, ArgumentList a, {List<(String, String, String?)>? drawerItems, bool liveAlignment = false}) {
    final p = drawerItems == null ? _sideNavParse(type, a, liveAlignment: liveAlignment) : (
      items: <_SideDestination>[
        for (final (label, icon, sel) in drawerItems) (label: label, icon: icon, selectedIcon: sel, badge: null, badgeDot: false),
      ],
      header: null,
      labelType: null,
      groupAlignment: null,
    );
    if (p == null) return null;
    final rail = type == 'NavigationRail';
    converted += 1 + p.items.length + (p.header == null ? 0 : 1);
    final name = unique(type, bare: true);
    final n = lowerFirst(name);
    final numericGroup = _number(_named(a, 'groupAlignment'));
    final mainAxis = _named(a, 'mainAxisAlignment');
    if (rail && (mainAxis == null || mainAxis is NullLiteral || liveAlignment) && numericGroup != null &&
        !const [-1.0, 0.0, 1.0].contains(numericGroup)) {
      todos.add('$name: groupAlignment $numericGroup ficou em ${p.groupAlignment}, o alinhamento disponível mais próximo.');
    }
    final props = <String, Object?>{
      if (!rail) 'Style': 'nbDrawer',
      'LabelType': ?p.labelType,
      'GroupAlignment': ?p.groupAlignment,
      if (rail && _bool(_named(a, 'extended')) == true) 'Extended': true,
      'Header': ?p.header,
      if (!rail) 'Width': 360,
      'Height': 400,
    };
    final index = _named(a, 'selectedIndex');
    final i = _number(index);
    if (i != null) {
      if (i != 0) props['ItemIndex'] = i.toInt();
    } else if (index != null) {
      if (fonte(index, _Grau.escopo, onde: '$n.itemIndex') case final cod?) updates.add('$n.itemIndex = $cod;');
    }
    final h = handler(_named(a, 'onDestinationSelected'), name, 'OnChange', replaceParamWith: '$n.itemIndex');
    final slots = <Map<String, Object?>>[];
    if (rail) {
      final extended = _named(a, 'extended');
      if (extended is SimpleIdentifier) {
        final code = fonte(extended, _Grau.escopo, onde: '$n.extended')!;
        updates.add('$n.extended = $code;');
      }
      for (final (arg, prop) in const [('leading', 'Leading'), ('trailing', 'Trailing')]) {
        final e = _named(a, arg);
        if (e == null || e is NullLiteral) continue;
        final button = e is ConditionalExpression ? e.thenExpression : e;
        final animated = _animatedRailFab(button);
        final Map<String, Object?> control;
        final Expression? pressed;
        if (animated == null) {
          control = conv(button);
          pressed = _named(_call(button)!.$3, 'onPressed');
        } else {
          converted++;
          pressed = animated.pressed;
          final fab = named('Btn', animated.caption);
          final click = handler(pressed, fab, 'OnClick');
          control = {
            'type': 'TButton', 'name': fab,
            'props': <String, Object?>{
              'Style': 'bsFab', 'Caption': animated.caption, 'Icon': animated.icon,
              'AutoSize': true, 'Width': 56, 'Height': 56,
            },
            if (click != null) 'events': {'OnClick': click},
          };
        }
        if (pressed == null || pressed is NullLiteral) {
          (control['props']! as Map<String, Object?>)['Enabled'] = false;
        }
        props[prop] = control['name'];
        slots.add(control);
        if (e is ConditionalExpression) {
          final ref = lowerFirst(control['name']! as String);
          final flag = fonte(e.condition, _Grau.escopo, onde: '$ref.visible')!;
          updates.add('$ref.visible = $flag;');
          updates.add('$n.$arg = $ref.visible ? $ref : null;');
        }
      }
      final labels = _named(a, 'labelType');
      if (labels is SimpleIdentifier) {
        final code = fonte(labels, _Grau.escopo, onde: '$n.labelType')!;
        updates.add('$n.labelType = switch ($code) { '
            'NavigationRailLabelType.none => TRailLabelType.rlNone, '
            'NavigationRailLabelType.selected => TRailLabelType.rlSelected, '
            'NavigationRailLabelType.all => TRailLabelType.rlAll };');
      }
    }
    return {
      'type': rail ? 'TNavigationRail' : 'TNavigationBar',
      'name': name,
      'props': props,
      if (h != null) 'events': {'OnChange': h},
      if (slots.isNotEmpty) '_railSlots': slots,
      'children': [
        for (final item in p.items)
          {
            'type': 'TNavItem',
            'name': named('NavItem', item.label),
            'props': <String, Object?>{
              'Caption': item.label, 'Icon': item.icon, 'SelectedIcon': ?item.selectedIcon, 'Badge': ?item.badge,
              if (item.badgeDot) 'BadgeDot': true,
            },
          },
      ],
    };
  }

  /// O que o [_sideNavigation] converte, sem efeitos (a guarda do caso): os destinos, o título da
  /// gaveta e os rótulos do rail; null se ficar no host.
  ({List<_SideDestination> items, String? header, String? labelType, String? groupAlignment})? _sideNavParse(
    String type, ArgumentList a, {bool liveAlignment = false}
  ) {
    final rail = type == 'NavigationRail';
    final allowed = {
      'key', 'selectedIndex', 'onDestinationSelected',
      if (rail) ...{'destinations', 'labelType', 'groupAlignment', 'mainAxisAlignment', 'extended', 'leading', 'trailing'} else 'children',
    };
    if (a.arguments.any((p) => p is! NamedArgument || !allowed.contains(p.name.lexeme))) return null;
    if (rail) {
      final extended = _named(a, 'extended');
      if (extended != null && _bool(extended) == null && !_railField(extended, 'bool')) return null;
      if (!_railSimpleSlot(_named(a, 'leading')) || !_railSimpleSlot(_named(a, 'trailing'))) return null;
    }
    final list = _named(a, rail ? 'destinations' : 'children');
    if (list is! ListLiteral || list.elements.isEmpty) return null;
    final els = list.elements.toList();
    String? header;
    if (!rail && els.first is Expression) {
      header = _drawerHeader(els.first as Expression);
      if (header != null) els.removeAt(0);
    }
    final lt = _named(a, 'labelType');
    final labelType = switch (_railEnumLiteral(lt, 'NavigationRailLabelType')) {
      'none' => 'rlNone', 'selected' => 'rlSelected', 'all' => 'rlAll', _ => null,
    };
    if (lt != null && lt is! NullLiteral && labelType == null && !_railField(lt, 'NavigationRailLabelType')) return null;
    final group = _named(a, 'groupAlignment');
    final axis = _named(a, 'mainAxisAlignment');
    String? groupAlignment;
    if (axis != null && axis is! NullLiteral && !(liveAlignment && _railAxisField(axis))) {
      groupAlignment = switch (_railEnumLiteral(axis, 'MainAxisAlignment')) {
        'start' => 'gaTop', 'center' => 'gaCenter', 'end' => 'gaBottom', _ => null,
      };
      if (groupAlignment == null) return null;
    } else if (group != null && group is! NullLiteral && !(liveAlignment && _railField(group, 'double'))) {
      final v = _number(group);
      if (v == null || !v.isFinite || v.abs() > 1) return null;
      groupAlignment = v < -0.5 ? 'gaTop' : v > 0.5 ? 'gaBottom' : 'gaCenter';
    }
    final items = _sideNavItems(els, rail ? 'NavigationRailDestination' : 'NavigationDrawerDestination');
    if (items == null || (rail && items.length < 2)) return null;
    return (items: items, header: header, labelType: labelType, groupAlignment: groupAlignment);
  }

  /// O texto de um `Text(x)` só com o texto (e a key): a expressão x, ou null.
  Expression? _cupertinoTileText(Expression? e) {
    final c = e == null ? null : _call(e);
    if (c == null || c.$1 != 'Text' || c.$2 != null) return null;
    if (c.$3.arguments.any((p) => p is NamedArgument && p.name.lexeme != 'key')) return null;
    return c.$3.arguments.whereType<Expression>().where((p) => p is! NamedArgument).length == 1
        ? _positional(c.$3, 0)
        : null;
  }

  /// O trailing do iOS que é o indicador de «abrir»: `CupertinoListTileChevron()` ou
  /// `Icon(CupertinoIcons.forward)` (e o chevron_forward e o right_chevron).
  bool _isChevron(Expression e) {
    final c = _call(e);
    if (c == null || c.$2 != null) return false;
    if (c.$1 == 'CupertinoListTileChevron') return c.$3.arguments.every((p) => p is NamedArgument && p.name.lexeme == 'key');
    if (c.$1 != 'Icon' || c.$3.arguments.length != 1) return false;
    final i = _positional(c.$3, 0);
    return i != null &&
        RegExp(r'^CupertinoIcons\.(forward|chevron_forward|right_chevron)$').hasMatch(text(i));
  }

  /// As linhas têm de caber todas antes de gerar nomes, eventos ou contagens.
  Map<String, Object?>? _cupertinoListSection(ArgumentList a, {required bool inset, required bool row}) {
    const known = {'key', 'header', 'footer', 'children'};
    if (a.arguments.any((p) => p is! NamedArgument || !known.contains(p.name.lexeme))) return null;
    final children = _named(a, 'children');
    if (children is! ListLiteral || children.elements.isEmpty) return null;
    final header = _named(a, 'header'), footer = _named(a, 'footer');
    final title = _string(_cupertinoTileText(header)), note = _string(_cupertinoTileText(footer));
    if ((header != null && (title == null || title.isEmpty)) || (footer != null && (note == null || note.isEmpty))) {
      return null;
    }
    final rows = <(ArgumentList, bool)>[];
    for (final el in children.elements) {
      final tile = el is Expression ? _call(el) : null;
      if (tile == null || tile.$1 != 'CupertinoListTile' || (tile.$2 != null && tile.$2 != 'notched') ||
          !_cupertinoTileFits(tile.$3, inSection: true)) {
        return null;
      }
      rows.add((tile.$3, tile.$2 == 'notched'));
    }
    converted += 1 + (title == null ? 0 : 1) + (note == null ? 0 : 1);
    return {
      'type': 'TListSection',
      'name': unique('Seccao'),
      'props': <String, Object?>{
        if (inset) 'InsetGrouped': true,
        'Header': ?title,
        'Footer': ?note,
        if (!row) 'Width': 360,
      },
      'children': [for (final (args, notched) in rows) _cupertinoTile(args, notched: notched)],
    };
  }

  /// A CupertinoFormSection como um TListSection com FormStyle (m4-importador-1-3-31): o cabeçalho e o
  /// rodapé de texto (Header, Footer) e cada linha escrita na lista `children:` (um CupertinoFormRow fica
  /// no host dele) como uma linha da secção. Antes era um painel genérico, com o cabeçalho num TLabel bold
  /// 16, as linhas afastadas 12 e sem divisores (cupertino_ui/cupertino_form_row.0). Só com estes
  /// argumentos, uma lista escrita e textos fixos; o resto fica como estava.
  Map<String, Object?>? _cupertinoFormSection(ArgumentList a, {required bool inset, required bool row}) {
    const known = {'key', 'header', 'footer', 'children'};
    if (a.arguments.any((p) => p is! NamedArgument || !known.contains(p.name.lexeme))) return null;
    final children = _named(a, 'children');
    if (children is! ListLiteral || children.elements.isEmpty || children.elements.any((e) => e is! Expression)) {
      return null;
    }
    final header = _named(a, 'header'), footer = _named(a, 'footer');
    final title = _string(_cupertinoTileText(header)), note = _string(_cupertinoTileText(footer));
    if ((header != null && (title == null || title.isEmpty)) || (footer != null && (note == null || note.isEmpty))) {
      return null;
    }
    converted += 1 + (title == null ? 0 : 1) + (note == null ? 0 : 1);
    return {
      'type': 'TListSection',
      'name': unique('Seccao'),
      'props': <String, Object?>{
        'FormStyle': true,
        if (inset) 'InsetGrouped': true,
        'Header': ?title,
        'Footer': ?note,
        if (!row) 'Width': 360,
      },
      'children': [for (final el in children.elements.cast<Expression>()) conv(el)],
    };
  }

  /// O Container sem filho que enche o quadrado à esquerda do lembrete.
  String? _cupertinoLeadingBox(Expression box) {
    final c = _call(box);
    if (c == null || c.$1 != 'Container' || c.$2 != null || c.$3.arguments.length != 3 ||
        !_infinite(_named(c.$3, 'width')) || !_infinite(_named(c.$3, 'height'))) {
      return null;
    }
    final paint = _named(c.$3, 'color');
    if (paint == null) return null;
    // O Container recebe a constante sem resolveFrom(context). O valor que pinta
    // é a cor efetiva inicial da biblioteca Cupertino, mesmo quando o tema muda.
    if (paint is PrefixedIdentifier && paint.prefix.name == 'CupertinoColors') {
      const fills = {'activeGreen': '#FF34C759', 'systemRed': '#FFFF3B30', 'activeOrange': '#FFFF9500'};
      if (fills[paint.identifier.name] case final fill?) return fill;
    }
    return color(paint, quiet: true);
  }

  /// Se o CupertinoListTile de argumentos [a] passa a um TListTile lsCupertino (DECISÃO B): o title
  /// e o subtitle são Text(x); o leading um Icon(Icons.x) só com o ícone; o trailing o indicador de
  /// «abrir» ([_isChevron]), um Icon(Icons.x) ou um Text(x); e o onTap. Sem efeitos (é a guarda).
  bool _cupertinoTileFits(ArgumentList a, {bool inSection = false}) {
    if (a.arguments.any(
      (p) => p is! NamedArgument ||
          !(const {'key', 'title', 'subtitle', 'leading', 'trailing', 'onTap'}.contains(p.name.lexeme) ||
              (inSection && p.name.lexeme == 'additionalInfo')),
    )) {
      return false;
    }
    bool materialIcon(Expression x) {
      final c = _call(x);
      return c != null && c.$1 == 'Icon' && c.$2 == null && c.$3.arguments.length == 1 && _iconName(x) != null;
    }

    final title = _named(a, 'title');
    final sub = _named(a, 'subtitle');
    final lead = _named(a, 'leading');
    final trail = _named(a, 'trailing');
    final info = _named(a, 'additionalInfo');
    return _cupertinoTileText(title) != null &&
        (sub == null || _cupertinoTileText(sub) != null) &&
        (info == null || _cupertinoTileText(info) != null) &&
        (lead == null || materialIcon(lead) || (inSection && _cupertinoLeadingBox(lead) != null)) &&
        (trail == null || _isChevron(trail) || materialIcon(trail) || _cupertinoTileText(trail) != null);
  }

  /// O CupertinoListTile (que passou no [_cupertinoTileFits]) como um TListTile lsCupertino: o
  /// Caption, o Subtitle, o Icon, o Chevron (ou o TrailingIcon, ou o TrailingText) e o OnClick. Os
  /// textos que vêm do código ficam no _updateTexts.
  Map<String, Object?> _cupertinoTile(ArgumentList a, {bool notched = false}) {
    final titleExpr = _cupertinoTileText(_named(a, 'title'))!;
    converted += ['title', 'subtitle', 'leading', 'trailing', 'additionalInfo'].where((n) => _named(a, n) != null).length + 1;
    final name = named('Tile', _string(titleExpr), from: titleExpr);
    final n = lowerFirst(name);
    final props = <String, Object?>{'Style': 'lsCupertino', 'Width': 360, if (notched) 'Notched': true};
    final cap = caption(titleExpr, name);
    if (cap != null) props['Caption'] = cap;
    void textProp(String prop, String field, Expression? e) {
      if (e == null) return;
      final s = _string(e);
      if (s != null) {
        props[prop] = s;
      } else {
        if (fonte(e, _Grau.escopo, onde: '$n.$field') case final cod?) updates.add('$n.$field = $cod;');
      }
    }

    textProp('Subtitle', 'subtitle', _cupertinoTileText(_named(a, 'subtitle')));
    textProp('AdditionalInfo', 'additionalInfo', _cupertinoTileText(_named(a, 'additionalInfo')));
    final lead = _named(a, 'leading');
    if (lead != null) {
      if (_cupertinoLeadingBox(lead) case final fill?) {
        props['LeadingColor'] = fill;
      } else {
        props['Icon'] = _iconName(lead);
      }
    }
    final trail = _named(a, 'trailing');
    if (trail != null) {
      if (_isChevron(trail)) {
        props['Chevron'] = true;
      } else if (_call(trail)!.$1 == 'Icon') {
        props['TrailingIcon'] = _iconName(trail);
      } else {
        textProp('TrailingText', 'trailingText', _cupertinoTileText(trail));
      }
    }
    final h = handler(_named(a, 'onTap'), name, 'OnClick');
    return {
      'type': 'TListTile',
      'name': name,
      'props': props,
      if (h != null) 'events': {'OnClick': h},
    };
  }

  /// A barra de baixo de um Scaffold: a BottomAppBar ([_bottomAppBar]) ou a NavigationBar
  /// ([_navigationBar]); null se for outra coisa.
  Map<String, Object?>? _bottomBar(Expression? e) => _bottomAppBar(e) ?? _navigationBar(e);

  /// `NavigationBar(selectedIndex: i, onDestinationSelected: f, destinations: [NavigationDestination
  /// (icon: Icon(a), selectedIcon: Icon(b), label: 'L')…])` → TNavigationBar com um TNavItem por
  /// destino. O selectedIndex que vem do código fica no _updateTexts; o onDestinationSelected é o
  /// OnChange, com o índice no `itemIndex`. Null se algum destino não for assim.
  Map<String, Object?>? _navigationBar(Expression? e) {
    final c = e == null ? null : _call(e);
    if (c == null || c.$1 != 'NavigationBar' || c.$2 != null) return null;
    if (c.$3.arguments.any(
      (p) =>
          p is! NamedArgument ||
          !const {'key', 'selectedIndex', 'onDestinationSelected', 'destinations'}.contains(p.name.lexeme),
    )) {
      return null;
    }
    final dests = _named(c.$3, 'destinations');
    if (dests is! ListLiteral || dests.elements.isEmpty) return null;
    final items = <Map<String, Object?>>[];
    // `for (final t in _tabs) NavigationDestination(icon: Icon(t.icon), label: t.label)` sobre uma
    // lista constante de registos da classe (o AppShell de um projeto real): um destino por registo.
    final only = dests.elements.length == 1 ? dests.elements.single : null;
    if (only is ForElement) {
      final expanded = _navItemsFromFor(only);
      if (expanded == null) return null;
      items.addAll(expanded);
    }
    for (final d in only is ForElement ? const <CollectionElement>[] : dests.elements) {
      final dc = d is Expression ? _call(d) : null;
      if (dc == null || dc.$1 != 'NavigationDestination' || dc.$2 != null) return null;
      if (dc.$3.arguments.any(
        (p) => p is! NamedArgument || !const {'key', 'icon', 'selectedIcon', 'label'}.contains(p.name.lexeme),
      )) {
        return null;
      }
      final label = _string(_named(dc.$3, 'label'));
      // (o Badge no ícone passa ao Badge do TNavItem: m4-importador-1-2-5, flutter_import_variantes.dart)
      final badge = navBadge(_named(dc.$3, 'icon'));
      final icon = _iconName(badge?.icon ?? _named(dc.$3, 'icon'));
      final sel = _named(dc.$3, 'selectedIcon');
      if (label == null || icon == null || (sel != null && _iconName(sel) == null)) return null;
      final itemName = named('NavItem', label);
      if (badge?.value case final v?) {
        if (badgeCode(v, onde: '${lowerFirst(itemName)}.badge') case final code?) updates.add('${lowerFirst(itemName)}.badge = $code;');
      }
      items.add({
        'type': 'TNavItem',
        'name': itemName,
        'props': <String, Object?>{
          'Caption': label,
          'Icon': icon,
          if (sel != null) 'SelectedIcon': _iconName(sel),
          'Badge': ?badge?.text,
        },
      });
    }
    converted += 1 + items.length;
    final name = unique('NavigationBar', bare: true);
    final n = lowerFirst(name);
    // (a NavigationBar do Flutter fica sempre em baixo; o TNavigationBar sobe para o cimo nos
    // ecrãs largos, por omissão: a 1280 px a barra e o conteúdo mudavam de sítio)
    // (e com o aspeto do Flutter nos ecrãs largos: WideStyle False, do lote m4m7 do Produto)
    final props = <String, Object?>{'Width': 360, 'Height': 80, 'MoveToTopWhenWide': false, 'WideStyle': false};
    final index = _named(c.$3, 'selectedIndex');
    final i = _number(index);
    if (i != null) {
      if (i != 0) props['ItemIndex'] = i.toInt();
    } else if (index != null) {
      if (fonte(index, _Grau.escopo, onde: '$n.itemIndex') case final cod?) updates.add('$n.itemIndex = $cod;');
    }
    final h = handler(_named(c.$3, 'onDestinationSelected'), name, 'OnChange', replaceParamWith: '$n.itemIndex');
    return {
      'type': 'TNavigationBar',
      'name': name,
      'props': props,
      if (h != null) 'events': {'OnChange': h},
      'children': items,
    };
  }

  /// A faixa de uma barra do Material 3 com o título [label] (o TLabel de [_titleLabel]): [height]
  /// de altura (56, o toolbarHeight), o título a 16 da margem e ao meio, na letra titleLarge (22,
  /// linha de 28), numa linha só com reticências. Para a SliverAppBar simples à cabeça de uma lista
  /// e para a AppBar de um Scaffold que não é a raiz. Só o rótulo, de 16 em negrito e encostado ao
  /// canto, o título ficava 13 acima e o que vinha por baixo subia 33 (o Board e os Avisos do
  /// padroes).
  Map<String, Object?> _appBarStrip(Map<String, Object?> label, {num height = 56}) {
    (label['props']! as Map<String, Object?>)
      ..remove('Font.Bold')
      ..['Font.Size'] = 22
      ..['Font.LineHeight'] = 28
      ..['WordWrap'] = false
      ..['MaxLines'] = 1;
    return {
      'type': 'TFlowPanel',
      'name': unique('BarraTitulo', bare: true),
      'props': <String, Object?>{
        'Padding': 16,
        'PaddingVertical': 0,
        'Justify': 'fjCenter',
        'AlignItems': 'faStart',
        'Width': 360,
        'Height': _whole(height),
        'AutoSize': false,
      },
      'children': [label],
    };
  }

  /// [m] com o título da secção por cima (num TFlowPanel em coluna), se houver título.
  /// [appBar]: o título era o de uma AppBar, que o mostra com 16 de margem (não encostado ao
  /// lado do ecrã): vai dentro de uma barra com essa margem.
  /// [barHeight]: o título é o de uma AppBar do Material (não o de uma moldura da app, que pode ter
  /// outra barra), com essa altura: vai numa faixa com as medidas dela (ver [_appBarStrip]); o
  /// "Música" do padroes, com 16 em negrito numa barra sem altura, ficava 3 abaixo e as abas 5
  /// acima.
  Map<String, Object?> _withTitle(
    Map<String, Object?> m,
    Expression? title, {
    bool appBar = false,
    num? barHeight,
  }) {
    final t = _titleLabel(title);
    if (t == null) return m;
    final top = !appBar
        ? t
        : barHeight != null
        ? _appBarStrip(t, height: barHeight)
        : {
            'type': 'TFlowPanel',
            'name': unique('BarraTitulo', bare: true),
            'props': <String, Object?>{'Padding': 16, 'Gap': 0, 'AlignItems': 'faStretch', 'Width': 360},
            'children': [t],
          };
    return {
      'type': 'TFlowPanel',
      'name': unique('Secao'),
      'props': {'Padding': 0, 'Gap': appBar ? 0 : 8, 'AlignItems': 'faStretch', 'Width': 360},
      'children': [top, m],
    };
  }

  /// A secção da app atravessada ([type], deste ficheiro) com o título como o build dela o
  /// escreve: se lá está `Text(widget.<titleParam>)` numa Column, o título leva a letra desse
  /// Text (sem o negrito 16 de omissão) e, se o filho vem logo a seguir sem espaçador, a
  /// secção fica sem espaço entre os dois (Gap 0). Era o +11 das linhas por baixo de uma secção.
  void _sectionTitleAsWritten(Map<String, Object?> section, String type, String titleParam) {
    final build = _localBuild(type);
    if (build == null) return;
    final finder = _WidgetFinder('Column');
    build.body.accept(finder);
    final word = RegExp('^(?:widget\\.)?${RegExp.escape(titleParam)}\$');
    for (final col in finder.calls) {
      final kids = _named(_call(col)!.$3, 'children');
      if (kids is! ListLiteral) continue;
      final els = kids.elements;
      final at = els.indexWhere((el) {
        final c = el is Expression ? _call(el) : null;
        final p = c != null && c.$1 == 'Text' ? _positional(c.$3, 0) : null;
        return p != null && word.hasMatch(text(p));
      });
      if (at < 0) continue;
      final label = (section['children']! as List).first as Map<String, Object?>;
      final lp = label['props']! as Map<String, Object?>;
      lp
        ..remove('Font.Bold')
        ..remove('Font.Size');
      textStyle(_named(_call(els[at] as Expression)!.$3, 'style'), lp);
      final next = at + 1 < els.length ? els[at + 1] : null;
      final spacer = next is Expression && _call(next)?.$1 == 'SizedBox' && _named(_call(next)!.$3, 'child') == null;
      if (next != null && !spacer) (section['props']! as Map<String, Object?>)['Gap'] = 0;
      return;
    }
  }

  /// O `maxWidth` de um `BoxConstraints(maxWidth: K)` com K numérico, ou null.
  double? _maxWidthOf(Expression? constraints) {
    final c = constraints == null ? null : _call(constraints);
    if (c == null || c.$1 != 'BoxConstraints' || c.$2 != null) return null;
    final w = _named(c.$3, 'maxWidth');
    return _number(w);
  }

  /// Um `for` que o _listOf sabe pôr como Lista (sem o converter): `for (final x in …)` ou
  /// `for (final (a, b) in …)` com um widget ou um grupo convertível no corpo.
  bool _listable(CollectionElement el) =>
      el is ForElement &&
      (el.forLoopParts is ForEachPartsWithDeclaration ||
          el.forLoopParts is ForEachPartsWithPattern ||
          _indexedFor(el) != null) &&
      (el.body is Expression || _mappable(el.body));

  /// Os segmentos de um `SegmentedButton(segments: […])`, por ordem: cada `ButtonSegment(value:,
  /// label: Text(…)[, icon: Icon(Icons.x)])`, solto ou dentro de um `for`/`if` da lista. Null se
  /// algum elemento não for isso (um segmento só com ícone, desligado, com tooltip, um ícone com
  /// cor, um spread…): o TSegmentedButton só mostra um texto e um ícone simples por opção.
  List<_SegmentCell>? _segmentCells(ListLiteral list) {
    final out = <_SegmentCell>[];
    bool walk(CollectionElement el, bool nested) {
      if (el is ForElement) return walk(el.body, true);
      if (el is IfElement) return walk(el.thenElement, true) && (el.elseElement == null || walk(el.elseElement!, true));
      if (el is! Expression) return false;
      final c = _call(el);
      if (c == null || c.$1 != 'ButtonSegment' || c.$2 != null) return false;
      final named = {for (final n in c.$3.arguments.whereType<NamedArgument>()) n.name.lexeme: n.argumentExpression};
      if (named.length != c.$3.arguments.length ||
          named.keys.any((k) => !const {'value', 'label', 'icon'}.contains(k))) {
        return false;
      }
      final value = named['value'], label = named['label'], icon = named['icon'];
      final t = label == null ? null : _call(label);
      if (value == null || t == null || t.$1 != 'Text' || t.$2 != null) return false;
      if (t.$3.arguments.length != 1 || t.$3.arguments.single is NamedArgument) return false;
      String? iconName;
      if (icon != null) {
        // Só `Icon(Icons.x)` (o tamanho não conta); numa lista calculada, nem isso.
        final i = _call(icon);
        final others = i?.$3.arguments.whereType<NamedArgument>().where((n) => n.name.lexeme != 'size') ?? const [];
        iconName = i != null && i.$1 == 'Icon' && others.isEmpty ? _iconName(icon) : null;
        if (iconName == null || nested) return false;
      }
      out.add(_SegmentCell(el, value, t.$3.arguments.single.argumentExpression, iconName, nested));
      return true;
    }

    for (final el in list.elements) {
      if (!walk(el, false)) return null;
    }
    return out.isEmpty ? null : out;
  }

  /// O que uma função devolve, se for só isso: `(_) => x` ou `(_) { return x; }`.
  Expression? _onlyReturn(Expression? f) {
    if (f is! FunctionExpression) return null;
    final b = f.body;
    if (b is ExpressionFunctionBody) return b.expression;
    if (b is BlockFunctionBody && b.block.statements.length == 1) {
      final st = b.block.statements.single;
      if (st is ReturnStatement) return st.expression;
    }
    return null;
  }

  /// A lista escrita no sítio que uma função devolve (`itemBuilder: (_) => [ … ]`).
  ListLiteral? _returnedList(Expression? f) {
    final r = _onlyReturn(f);
    return r is ListLiteral ? r : null;
  }

  /// O texto e o ícone de um item de menu: `Text(x)`, `Row(children: [Icon(Icons.y), SizedBox(…),
  /// Text(x)])` ou `ListTile(leading: Icon(Icons.y), title: Text(x))`; o ícone também pode vir à
  /// parte ([leading], o `leadingIcon` de um MenuItemButton). null se for outra coisa.
  (Expression, String?)? _menuLabel(Expression? child, {Expression? leading}) {
    final c = child == null ? null : _call(child);
    if (c == null || c.$2 != null) return null;
    String? icon;
    if (leading != null) {
      icon = _iconName(leading);
      if (icon == null) return null;
    }
    Expression? textOf(Expression? w) {
      final t = w == null ? null : _call(w);
      if (t == null || t.$1 != 'Text' || t.$2 != null) return null;
      return t.$3.arguments.length == 1 ? _positional(t.$3, 0) : null;
    }

    switch (c.$1) {
      case 'Text':
        final t = textOf(child);
        return t == null ? null : (t, icon);
      case 'Row' when leading == null:
        final kids = _named(c.$3, 'children');
        // (o tamanho e os alinhamentos da linha não mudam o que um item mostra: o ícone e o texto)
        if (kids is! ListLiteral ||
            c.$3.arguments.any(
              (x) =>
                  x is! NamedArgument ||
                  !const {'children', 'mainAxisSize', 'mainAxisAlignment', 'crossAxisAlignment', 'key'}.contains(
                    x.name.lexeme,
                  ),
            )) {
          return null;
        }
        Expression? cap;
        for (final el in kids.elements) {
          final k = el is Expression ? _call(el) : null;
          if (k == null) return null;
          if (k.$1 == 'Icon' && icon == null && cap == null) {
            icon = _iconName(el as Expression);
            if (icon == null) return null;
          } else if (k.$1 == 'SizedBox' && _named(k.$3, 'child') == null) {
            // (o espaço entre o ícone e o texto)
          } else if (k.$1 == 'Text' && cap == null) {
            cap = textOf(el as Expression);
            if (cap == null) return null;
          } else {
            return null;
          }
        }
        return cap == null ? null : (cap, icon);
      case 'ListTile' when leading == null:
        final named = {for (final n in c.$3.arguments.whereType<NamedArgument>()) n.name.lexeme: n.argumentExpression};
        if (named.length != c.$3.arguments.length || named.keys.any((k) => k != 'leading' && k != 'title')) return null;
        final t = textOf(named['title']);
        if (named['leading'] != null) {
          icon = _iconName(named['leading']);
          if (icon == null) return null;
        }
        return t == null ? null : (t, icon);
    }
    return null;
  }

  /// As medidas explícitas da linha Icon, SizedBox, Text de um PopupMenuItem.
  (Expression, String?)? _measuredMenuRow(Expression? child, Map<String, num> measures) {
    final row = child == null ? null : _call(child);
    if (row == null || row.$1 != 'Row' || row.$2 != null || row.$3.arguments.length != 1) return null;
    final kids = _named(row.$3, 'children');
    if (kids is! ListLiteral || kids.elements.length != 3) return null;
    final parts = kids.elements.whereType<Expression>().toList();
    if (parts.length != 3) return null;
    final icon = _call(parts[0]), gap = _call(parts[1]), label = _call(parts[2]);
    if (icon == null || icon.$1 != 'Icon' || icon.$2 != null || icon.$3.arguments.length != 2 ||
        gap == null || gap.$1 != 'SizedBox' || gap.$2 != null || gap.$3.arguments.length != 1 ||
        label == null || label.$1 != 'Text' || label.$2 != null) {
      return null;
    }
    final symbol = _iconName(parts[0]), caption = _positional(label.$3, 0);
    final size = _number(_named(icon.$3, 'size')), width = _number(_named(gap.$3, 'width'));
    if (symbol == null || caption == null || size == null || size <= 0 || width == null || width < 0) return null;
    final style = _named(label.$3, 'style');
    if (style != null) {
      final font = _call(style);
      if (label.$3.arguments.length != 2 || font == null || font.$1 != 'TextStyle' ||
          font.$2 != null || font.$3.arguments.length != 1) {
        return null;
      }
      final fontSize = _number(_named(font.$3, 'fontSize'));
      if (fontSize == null || fontSize <= 0) return null;
      measures['Font.Size'] = _whole(fontSize);
    } else if (label.$3.arguments.length != 1) {
      return null;
    }
    measures['IconSize'] = _whole(size);
    measures['IconGap'] = _whole(width);
    return (caption, symbol);
  }

  /// Os itens de um menu do Flutter (`PopupMenuItem`, `PopupMenuDivider`, `MenuItemButton`,
  /// `SubmenuButton`, e um `if (cond)` à volta de um deles), prontos a virar TMenuItem. null se
  /// algum não tiver equivalente (um item com outro widget, um `for`, um CheckedPopupMenuItem).
  List<_MenuSpec>? _menuSpecs(List<CollectionElement> els, {String? visibleIf}) {
    final out = <_MenuSpec>[];
    for (final el in els) {
      if (el is IfElement) {
        if (el.elseElement != null || el.caseClause != null) return null;
        // (a condição vai para o _updateTexts pela barreira do texto-fonte; recusada, fica '' em vez
        // dela: o item sem Visible em código, sempre à vista, como no desenho)
        final cond = fonte(el.expression, _Grau.escopo, onde: 'menu.visible');
        final inner = _menuSpecs(
          [el.thenElement],
          visibleIf: cond == null || visibleIf == '' ? '' : (visibleIf == null ? cond : '($visibleIf) && ($cond)'),
        );
        if (inner == null) return null;
        out.addAll(inner);
        continue;
      }
      final c = el is Expression ? _call(el) : null;
      if (c == null || c.$2 != null) return null;
      final named = {for (final n in c.$3.arguments.whereType<NamedArgument>()) n.name.lexeme: n.argumentExpression};
      if (named.length != c.$3.arguments.length) return null;
      bool only(Set<String> ok) => named.keys.every(ok.contains);
      switch (c.$1) {
        case 'PopupMenuDivider' || 'Divider':
          out.add(_MenuSpec(visibleIf: visibleIf));
        case 'PopupMenuItem' || 'CheckedPopupMenuItem'
            when only(const {'key', 'value', 'child', 'enabled', 'onTap', 'checked', 'height', 'padding'}):
          if (c.$1 == 'PopupMenuItem' && named.containsKey('checked')) return null;
          final measures = <String, num>{};
          final label = _measuredMenuRow(named['child'], measures) ?? _menuLabel(named['child']);
          if (label == null) return null;
          final height = _number(named['height']);
          if (height != null && height > 0) measures['ItemHeight'] = _whole(height);
          out.add(
            _MenuSpec(
              caption: label.$1,
              icon: label.$2,
              measures: measures,
              enabled: named['enabled'],
              press: named['onTap'],
              value: named['value'],
              checked: named['checked'],
              visibleIf: visibleIf,
            ),
          );
        case 'MenuItemButton' when only(const {'key', 'leadingIcon', 'child', 'onPressed'}):
          final label = _menuLabel(named['child'], leading: named['leadingIcon']);
          if (label == null) return null;
          final press = named['onPressed'];
          out.add(
            _MenuSpec(
              caption: label.$1,
              icon: label.$2,
              press: press,
              // (um MenuItemButton sem onPressed está desligado)
              disabled: press == null || press is NullLiteral,
              visibleIf: visibleIf,
            ),
          );
        case 'SubmenuButton' when only(const {'key', 'leadingIcon', 'child', 'menuChildren'}):
          final label = _menuLabel(named['child'], leading: named['leadingIcon']);
          final sub = named['menuChildren'];
          final items = sub is ListLiteral ? _menuSpecs(sub.elements) : null;
          if (label == null || items == null || items.isEmpty) return null;
          out.add(_MenuSpec(caption: label.$1, icon: label.$2, items: items, visibleIf: visibleIf));
        default:
          return null;
      }
    }
    return out;
  }

  /// Os itens que se escolhem (sem os separadores nem os que só abrem outros).
  List<_MenuSpec> _menuLeaves(List<_MenuSpec> specs) => [
    for (final s in specs)
      if (s.items.isNotEmpty) ..._menuLeaves(s.items) else if (s.caption != null) s,
  ];

  /// O toque de um botão de um MenuAnchor que só abre e fecha o menu ([ctrl] é o MenuController
  /// do builder): `() { if (c.isOpen) { c.close(); } else { c.open(); } }`, `() => c.open()`…
  bool _menuToggle(Expression? press, String ctrl) {
    if (press == null || !text(press).contains('$ctrl.open')) return false;
    final c = RegExp.escape(ctrl);
    final rest = text(press)
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll(RegExp('$c\\.(isOpen|open\\(\\)|close\\(\\)|open|close)'), '')
        .replaceAll(RegExp(r'if|else|=>|[(){};?:!]'), '');
    return rest.isEmpty;
  }

  /// Um TPopupMenu com um TMenuItem por item de [specs]. Com [onSelected] (o de um
  /// PopupMenuButton), o OnClick de cada item chama-o com o `value` dele.
  Map<String, Object?> _menuOf(List<_MenuSpec> specs, {Expression? onSelected}) {
    Map<String, Object?> item(_MenuSpec s) {
      if (s.caption == null) {
        final sep = unique('MenuSep');
        if (s.visibleIf case final v? when v.isNotEmpty) updates.add('${lowerFirst(sep)}.visible = $v;');
        return {
          'type': 'TMenuItem',
          'name': sep,
          'props': <String, Object?>{'Caption': '-'},
        };
      }
      final name = named('Menu', _string(s.caption), from: s.caption);
      final field = lowerFirst(name);
      final props = <String, Object?>{'Caption': caption(s.caption, name), ...s.measures};
      if (s.icon != null) props['Icon'] = s.icon;
      final en = s.enabled;
      if (s.disabled || (en is BooleanLiteral && !en.value)) {
        props['Enabled'] = false;
      } else if (en != null && en is! BooleanLiteral) {
        if (fonte(en, _Grau.escopo, onde: '$field.enabled') case final cod?) updates.add('$field.enabled = $cod;');
      }
      if (s.visibleIf case final v? when v.isNotEmpty) updates.add('$field.visible = $v;');
      final ck = s.checked;
      // (checked: null é não escolhido, como no Flutter: nada a pôr)
      if (ck is BooleanLiteral) {
        if (ck.value) props['Checked'] = true;
      } else if (ck != null && ck is! NullLiteral) {
        if (fonte(ck, _Grau.escopo, onde: '$field.checked') case final cod?) updates.add('$field.checked = $cod;');
      }
      String? h;
      if (s.items.isEmpty && !s.disabled) {
        if (s.press != null) {
          h = handler(s.press, name, 'OnClick');
        } else if (onSelected != null && s.value != null) {
          h = handler(onSelected, name, 'OnClick', replaceParamWith: text(s.value!));
          // `(v) => switch (v) { … }`: como instrução, um switch-expressão tem de ir entre parênteses.
          final b = onSelected is FunctionExpression ? onSelected.body : null;
          final code = h == null ? null : handlers[h];
          if (b is ExpressionFunctionBody && b.expression is SwitchExpression && code != null) {
            final i = code.indexOf('switch ('), j = code.lastIndexOf(';');
            if (i >= 0 && j > i) handlers[h!] = '${code.substring(0, i)}(${code.substring(i, j)})${code.substring(j)}';
          }
        }
      }
      return {
        'type': 'TMenuItem',
        'name': name,
        'props': props,
        if (h != null) 'events': {'OnClick': h},
        if (s.items.isNotEmpty) 'children': [for (final k in s.items) item(k)],
      };
    }

    if (specs.any((s) => s.items.isNotEmpty)) {
      todos.add(
        'Um menu tinha itens dentro de itens (SubmenuButton): no formulário abrem no mesmo sítio, não ao lado.',
      );
    }
    return {
      'type': 'TPopupMenu',
      'name': unique('PopupMenu'),
      'props': <String, Object?>{},
      'children': [for (final s in specs) item(s)],
    };
  }

  /// [code] numa linha só (uma lista que no original ocupava várias).
  static String _oneLine(String code) =>
      code.replaceAll(RegExp(r'\s*\n\s*'), ' ').replaceAll(RegExp(r'\[\s+'), '[').replaceAll(RegExp(r',?\s+\]'), ']');

  /// Se a TabBar de argumentos [a] passa a um TPageControl com TabsOnly: tem o `controller` do
  /// ecrã (um nome), as `tabs` são uma lista escrita de `Tab(text: …)`, `Tab(child: Text(…))`,
  /// com ou sem `icon: Icon(Icons.x)`, e mais nada além do `key` e do `isScrollable` literal. As
  /// cores, o indicador, o onTap e os Tab com altura ou outros filhos ficam no host.
  bool _tabBarFits(ArgumentList a) {
    if (a.arguments.any((x) => x is! NamedArgument)) return false;
    final args = {for (final x in a.arguments.cast<NamedArgument>()) x.name.lexeme: x.argumentExpression};
    if (!const {'key', 'controller', 'tabs', 'isScrollable'}.containsAll(args.keys)) return false;
    final scroll = args['isScrollable'];
    if (scroll != null && scroll is! BooleanLiteral) return false;
    final ctrl = args['controller'];
    if (ctrl is! SimpleIdentifier) return false;
    // (um controller anulável, `TabController? _x`: as linhas da ligação usavam-no sem `!` e não
    // compilavam, os 8 erros do invoiceninja no portão de a600a58)
    if (declaredTypes[ctrl.name]?.endsWith('?') ?? false) return false;
    final tabs = args['tabs'];
    if (tabs is! ListLiteral || tabs.elements.isEmpty) return false;
    return tabs.elements.every((el) {
      final c = el is Expression ? _call(el) : null;
      if (c == null || c.$1 != 'Tab' || c.$2 != null) return false;
      if (c.$3.arguments.any((x) => x is! NamedArgument)) return false;
      final ta = {for (final x in c.$3.arguments.cast<NamedArgument>()) x.name.lexeme: x.argumentExpression};
      if (!const {'key', 'text', 'child', 'icon'}.containsAll(ta.keys)) return false;
      if (ta.containsKey('text') == ta.containsKey('child')) return false;
      final child = ta['child'];
      if (child != null) {
        final cc = _call(child);
        if (cc == null || cc.$1 != 'Text' || cc.$3.arguments.length != 1 || _positional(cc.$3, 0) == null) {
          return false;
        }
      }
      return ta['icon'] == null || _iconName(ta['icon']) != null;
    });
  }

  /// A TabBar de argumentos [a] (que passou no [_tabBarFits]) como um TPageControl com TabsOnly: um
  /// TTabSheet por Tab (o Caption e o Icon), as alturas da TabBar do Material 3 (kTabHeight 46 ou
  /// kTextAndIconTabHeight 72, e os 2 do indicador) e as linhas do formCreate que o ligam ao
  /// controller nos dois sentidos: tocar numa aba anima o controller; o controller que muda (o
  /// código do original, ou um TabBarView num host) muda a aba.
  Map<String, Object?> _tabsOnly(ArgumentList a) {
    converted++;
    final ctrl = text(_named(a, 'controller')!);
    final scroll = _named(a, 'isScrollable');
    final tabs = (_named(a, 'tabs')! as ListLiteral).elements.cast<Expression>().map((t) => _call(t)!.$3).toList();
    final iconAndText = tabs.any((t) => _named(t, 'icon') != null);
    final pc = unique('Abas', bare: true);
    final n = lowerFirst(pc);
    final sheets = <Map<String, Object?>>[];
    for (var i = 0; i < tabs.length; i++) {
      final t = tabs[i];
      final child = _named(t, 'child');
      final capE = _named(t, 'text') ?? _positional(_call(child!)!.$3, 0)!;
      final sn = named('Aba', _string(capE), from: capE);
      sheets.add({
        'type': 'TTabSheet',
        'name': sn,
        'props': <String, Object?>{'Caption': caption(capE, sn) ?? '', 'Icon': ?_iconName(_named(t, 'icon'))},
      });
    }
    createLines
      ..add('$n.activePageIndex = $ctrl.index;')
      ..add('$n.onChange = (_) => $ctrl.animateTo($n.activePageIndex);')
      ..add('$ctrl.addListener(() => $n.activePageIndex = $ctrl.index);');
    final height = iconAndText ? 72 : 46;
    return {
      'type': 'TPageControl',
      'name': pc,
      'props': <String, Object?>{
        'TabsOnly': true,
        if (!(scroll is BooleanLiteral && scroll.value)) 'TabsFill': true,
        'TabBarHeight': height,
        // A Tab(icon:, text:) do Material 3 põe o ícone (24) por cima do texto; o TPageControl põe-o à
        // esquerda (tipLeft, a omissão). (m4-importador-1-1-48, padroes/FormRoutedTabs; o runtime é do
        // Produto 2)
        if (iconAndText) 'TabIconPosition': 'tipTop',
        'Width': 360,
        'Height': height + 2,
      },
      'children': sheets,
    };
  }

  String? _iconName(Expression? e) {
    if (e == null) return null;
    final c = _call(e);
    final target = c != null && c.$1 == 'Icon' ? _positional(c.$3, 0) : e;
    final m = target == null ? null : RegExp(r'^Icons\.(\w+)$').firstMatch(text(target));
    return m?[1];
  }

  /// Substitui setState(() { ... }) por { ... } _updateTexts(); e widget.x por x.
  /// O resto do código depois de uma seta `=> …` que passou a bloco `{ … }`. Se a seta era o
  /// corpo de uma função ou método (`Future<void> _reload() async => setState(…);`), o `;`
  /// que a terminava sai (`{ … };` não é um membro válido); num valor (`final f = () => …;`,
  /// `onTap: () => …,`) fica.
  /// O corpo de `setState(() => corpo,)` sem a vírgula final (a que o dart format põe quando
  /// parte a chamada em linhas): como instrução, `x = 1,;` não é Dart.
  static String _arrowBody(String body) => body.trim().replaceFirst(RegExp(r',$'), '').trimRight();

  static String _afterArrowBlock(String out, int arrow, int after) {
    final rest = out.substring(after);
    final semi = RegExp(r'^\s*;').firstMatch(rest);
    if (semi == null) return rest;
    // Os parâmetros antes da seta: `nome(...) [async]` é uma declaração; `= (...)` é um valor.
    final before = out.substring(0, arrow).replaceFirst(RegExp(r'\s*(async\s*)?$'), '');
    if (!before.endsWith(')')) return rest;
    var depth = 0, i = before.length - 1;
    for (; i >= 0; i--) {
      if (before[i] == ')') depth++;
      if (before[i] == '(') {
        depth--;
        if (depth == 0) break;
      }
    }
    final head = before.substring(0, i < 0 ? 0 : i).trimRight();
    final decl = RegExp(r'[A-Za-z_]\w*$').hasMatch(head) && !RegExp(r'\b(?:if|while|for|switch|catch)$').hasMatch(head);
    return decl ? rest.substring(semi.end) : rest;
  }

  /// Instruções do State que usam um membro privado de uma classe pública do ficheiro original
  /// (`controller._reader = …`): o formulário fica noutro ficheiro e não lhe chega. Texto da
  /// instrução → (membro, classe), das mais compridas para as mais curtas.
  final foreignPrivate = <String, (String, String)>{};

  /// O widget original construído outra vez com os mesmos argumentos (`HomeScreen(tabs: tabs)`),
  /// quando o `build` dele se chama a si próprio (`Builder(builder: build)`, para se embrulhar
  /// no que lhe falta à volta). O formulário não tem `build`: nesse sítio do código copiado
  /// fica o widget original. Null se o ecrã não faz isso ou se não se consegue construir daqui
  /// (classe privada, sem construtor sem nome).
  String? _selfWidget;

  /// `build` passado como função, ou `build(context)`; não a declaração, nem `x.build(…)`, nem
  /// um argumento `build:`.
  static final _selfBuild = RegExp(r'(?<![\w.$])build(\(\s*\w+\s*\))?(?![\w(]|\s*:)');

  void _findSelfBuild(ClassDeclaration cls, ClassDeclaration? widgetClass) {
    final build = cls.body.members.whereType<MethodDeclaration>().where((m) => m.name.lexeme == 'build').firstOrNull;
    if (build == null || !_selfBuild.hasMatch(text(build.body))) return;
    final w = widgetClass ?? cls;
    final name = w.namePart.typeName.lexeme;
    if (name.startsWith('_')) return;
    final ctors = w.body.members.whereType<ConstructorDeclaration>().toList();
    final ctor = ctors.where((c) => c.name == null).firstOrNull;
    if (ctor == null && ctors.isNotEmpty) return;
    final args = [
      for (final fp in ctor?.parameters.parameters ?? const <FormalParameter>[])
        if (fp.name?.lexeme case final n? when n != 'key') fp.isNamed ? '$n: $n' : n,
    ];
    _selfWidget = '$name(${args.join(', ')})';
  }

  String adaptCode(String code) {
    var out = code;
    final self = _selfWidget;
    if (self != null && _selfBuild.hasMatch(out)) {
      out = out.replaceAllMapped(_selfBuild, (m) => m[1] != null ? self : '(context) => $self');
      final note =
          'O ecrã chamava o próprio `build` (para se embrulhar no que lhe faltava à volta); o formulário não tem '
          '`build`, por isso nesse sítio mostra o widget original: `$self`.';
      if (!todos.contains(note)) todos.add(note);
    }
    for (final e in foreignPrivate.entries) {
      if (!out.contains(e.key)) continue;
      final commented = e.key.split('\n').map((l) => '// A REVER: ${l.trim()}').join('\n');
      out = out.replaceAll(e.key, commented);
      final (member, owner) = e.value;
      final note =
          'Ficou em comentário o código que usava `$member`, um membro privado de `$owner` (o formulário está noutro ficheiro e não lhe chega): torna-o público no original, ou dá a `$owner` um método que faça o mesmo.';
      if (!todos.contains(note)) todos.add(note);
    }
    // snap.data → _fbData, snap.hasError → _fbError != null… (FutureBuilder convertidos)
    for (final e in _subs.entries) {
      out = out.replaceAll(e.key, e.value);
    }
    // err is T ? err : … → err is T ? (err as T) : … (variáveis do builder que viraram campos)
    for (final e in _casts.entries) {
      out = out.replaceAllMapped(e.key, e.value);
    }
    // Dentro de expressões (setas), setState passa a um bloco:
    //   (args) => setState(() { ... })  →  (args) { ...; _updateTexts(); }
    while (true) {
      final m = RegExp(r'=>\s*setState\(\s*\(\)\s*\{').firstMatch(out);
      if (m == null) break;
      final open = out.indexOf('{', m.start);
      var depth = 0, j = open;
      for (; j < out.length; j++) {
        if (out[j] == '{') depth++;
        if (out[j] == '}') {
          depth--;
          if (depth == 0) break;
        }
      }
      final close = j < out.length ? out.indexOf(')', j) : -1;
      if (close < 0) break;
      final body = out.substring(open + 1, j).trim();
      final stmts = body.isEmpty ? '' : '$body${body.endsWith(';') ? '' : ';'} ';
      out = '${out.substring(0, m.start)}{ ${stmts}_updateTexts(); }${_afterArrowBlock(out, m.start, close + 1)}';
    }
    //   (args) => setState(() => x)  →  (args) { x; _updateTexts(); }
    // (o x pode ter parênteses: conta-se até ao ")" que fecha o setState)
    while (true) {
      final m = RegExp(r'=>\s*setState\(\s*\(\)\s*=>').firstMatch(out);
      if (m == null) break;
      var depth = 0, j = m.end;
      for (; j < out.length; j++) {
        final ch = out[j];
        if (ch == '(' || ch == '[' || ch == '{') depth++;
        if (ch == ')' || ch == ']' || ch == '}') {
          if (depth == 0) break;
          depth--;
        }
      }
      if (j >= out.length || out[j] != ')') break;
      final expr = _arrowBody(out.substring(m.end, j));
      out = '${out.substring(0, m.start)}{ $expr; _updateTexts(); }${_afterArrowBlock(out, m.start, j + 1)}';
    }
    // () => setState(_lista.clear)  →  () { _lista.clear(); _updateTexts(); }
    out = out.replaceAllMapped(RegExp(r'=>\s*setState\(([\w.]+)\)'), (m) => '{ ${m[1]}(); _updateTexts(); }');
    // setState(_lista.clear); (passar a função) → _lista.clear(); _updateTexts();
    out = out.replaceAllMapped(RegExp(r'\bsetState\(([\w.]+)\);'), (m) => '${m[1]}(); _updateTexts();');
    // vsync: this → o TickerProvider do formulário (animações, TabController).
    out = out.replaceAll(RegExp(r'vsync:\s*this\b'), 'vsync: vsync');
    // setState(() => x); → x; _updateTexts();
    // (depois de um if/else fica entre chavetas: `if (mounted) { x; _updateTexts(); }`)
    out = out.replaceAllMapped(
      RegExp(r'(\bif\s*\([^;{}\n]*\)\s*|\belse\s+)setState\(\s*\(\)\s*=>\s*([^;]+?)\);'),
      (m) => '${m[1]}{ ${_arrowBody(m[2]!)}; _updateTexts(); }',
    );
    out = out.replaceAllMapped(
      RegExp(r'setState\(\s*\(\)\s*=>\s*([^;]+?)\);'),
      (m) => '${_arrowBody(m[1]!)}; _updateTexts();',
    );
    while (true) {
      final i = out.indexOf(RegExp(r'setState\(\s*\(\)\s*(async\s*)?\{'));
      if (i < 0) break;
      final open = out.indexOf('{', i);
      var depth = 0, j = open;
      for (; j < out.length; j++) {
        if (out[j] == '{') depth++;
        if (out[j] == '}') {
          depth--;
          if (depth == 0) break;
        }
      }
      final end = out.indexOf(';', j);
      if (j >= out.length || end < 0) break;
      final lineStart = out.lastIndexOf('\n', i) + 1;
      final pad = out.substring(lineStart, i).replaceAll(RegExp(r'\S'), ' ');
      final body = _reindent(out.substring(open + 1, j), pad);
      // Depois de um if/else, entre chavetas (senão o _updateTexts correria sempre).
      final guarded = RegExp(r'(\bif\s*\(.*\)|\belse)\s*$').hasMatch(out.substring(lineStart, i));
      out = guarded
          ? '${out.substring(0, i)}{\n$pad  ${body.trim()}\n$pad  _updateTexts();\n$pad}${out.substring(end + 1)}'
          : '${out.substring(0, i)}$body\n${pad}_updateTexts();${out.substring(end + 1)}';
    }
    // ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(x))) → showSnackBar(x)
    out = out.replaceAllMapped(
      RegExp(
        r'ScaffoldMessenger\.of\(context\)\s*\.showSnackBar\(\s*(?:const\s+)?SnackBar\(\s*content:\s*(?:const\s+)?Text\(([^()]*(?:\([^()]*\)[^()]*)*)\)\s*,?\s*\)\s*,?\s*\)',
      ),
      (m) => 'showSnackBar(${m[1]!.trim().replaceFirst(RegExp(r',$'), '')})',
    );
    // Navigator.pop(context[, v]) e Navigator.of(context).pop([v]) → close([v]): fechar este formulário.
    out = out.replaceAllMapped(
      RegExp(r'Navigator\.pop\(\s*context\s*(?:,\s*([^;]+?))?\)'),
      (m) => 'close(${m[1] ?? ''})',
    );
    out = out.replaceAllMapped(RegExp(r'Navigator\.of\(context\)\.pop\(([^;]*?)\)'), (m) => 'close(${m[1]})');
    // Parâmetros com o nome de um campo do State: widget.x → xParam; e, quando o campo saiu
    // por ser só uma cópia do parâmetro, `x = widget.x;` deixa de fazer falta.
    for (final n in paramClashes) {
      out = out.replaceAll(RegExp('\\bwidget\\.$n\\b'), _paramField(n));
    }
    for (final n in mergedParams) {
      out = out.replaceAll(RegExp('^[ \\t]*(?:this\\.)?$n = widget\\.$n;[ \\t]*\\r?\\n?', multiLine: true), '');
    }
    // ${widget.x} → $x (as chavetas só fazem falta se vier uma letra a seguir).
    out = out.replaceAllMapped(RegExp(r'\$\{widget\.(\w+)\}(?![A-Za-z0-9_])'), (m) => '\$${m[1]}');
    // `var edition = widget.edition;` → `var edition = this.edition;` (sem o this, a variável
    // local referia-se a si mesma); nos outros sítios, widget.x → x.
    out = out.replaceAllMapped(
      RegExp(r'\b(var|final|[A-Z]\w*\??)\s+(\w+)\s*=\s*widget\.(\w+)\b'),
      (m) => m[2] == m[3] ? '${m[1]} ${m[2]} = this.${m[3]}' : m[0]!,
    );
    out = out.replaceAll(RegExp(r'\bwidget\.'), '');
    // O widget passado inteiro a outro (`_Barra(widget: widget)`, `abrir(widget)`): o formulário
    // não é esse widget, mas tem os parâmetros dele e refá-lo.
    if (widgetCtor case (final cls, final ps)) {
      final again =
          '$cls(${[for (final (named, n) in ps) named ? '$n: ${_paramField(n)}' : _paramField(n)].join(', ')})';
      out = out.replaceAllMapped(RegExp(r'(?<=[(,:]\s*)widget(?=\s*[,)])(?!\s*\)\s*(?:=>|\{|async))'), (_) => again);
    }
    // "final w = widget;": o widget é agora o próprio formulário.
    out = out.replaceAll(RegExp(r'=\s*widget\s*;'), '= this;');
    // Os controllers dos TextField passaram a ser os TEdit/TMemo (que têm o seu):
    //   _email.text → edit1.text, _email.clear() → edit1.clear(), _email.dispose() sai,
    //   outros membros e o controller passado como valor → edit1.controller.
    for (final e in controllers.entries) {
      final k = RegExp.escape(e.key);
      // (um `late TextEditingController _c;` atribuído no initState: a declaração sai, e a atribuição
      // também, com o texto inicial passado ao campo; ficava `late TextEditingController
      // edit1.controller;`, o material_ui_example no completo de 6b33da4d)
      // Só uma instrução no início da linha (não depois de uma vírgula: a 2.ª linha de uma declaração
      // múltipla), `k = TextEditingController([text: T])[..cascata];`, com o texto de parênteses
      // equilibrados. `final _email = TextEditingController();` é uma declaração e fica como estava
      // (o importador_fase2_test). Só se troca quando todas as atribuições do ficheiro têm esta
      // forma; senão a declaração e as atribuições ficam, e o código compila (o MEDIUM D da Segurança).
      final assign = RegExp(
        '(?<!,\\s*)^([ \\t]*)(?:this\\.)?$k\\s*=\\s*TextEditingController\\(\\s*'
        '(?:text:\\s*((?:[^;()]|\\([^;()]*\\))*?)\\s*,?\\s*)?\\)(\\.\\.[^;]*)?\\s*;',
        multiLine: true,
      );
      final anyAssign = RegExp('(?<![\\w.])(?:this\\.)?$k\\s*=(?!=)');
      final convertible =
          anyAssign.allMatches(src).isNotEmpty && anyAssign.allMatches(src).length == assign.allMatches(src).length;
      if (convertible) {
        out = out
            .replaceAll(
              RegExp(
                '^[ \\t]*(?:late\\s+)?(?:final\\s+)?TextEditingController\\??\\s+$k\\s*;[ \\t]*\\r?\\n?',
                multiLine: true,
              ),
              '',
            )
            .replaceAllMapped(assign, (m) {
              final ind = m[1]!, t = m[2], cascade = m[3];
              final lines = [
                if (t != null) '${e.value}.text = $t;',
                if (cascade != null) '${e.value}.controller$cascade;',
              ];
              return lines.isEmpty ? '' : '$ind${lines.join('\n$ind')}';
            });
      }
      out = out
          .replaceAll(RegExp('\\b$k\\.dispose\\(\\);[ \\t]*'), '')
          .replaceAll(RegExp('\\b$k\\.text\\b'), '${e.value}.text')
          .replaceAll(RegExp('\\b$k\\.clear\\(\\)'), '${e.value}.clear()')
          .replaceAll(RegExp('\\b$k\\.(?=\\w)'), '${e.value}.controller.')
          // (a declaração que fica, `late TextEditingController _c;`, não se renomeia)
          .replaceAll(
            RegExp('(?<![\\w.])(?<!TextEditingController\\??\\s+)$k(?![\\w.])(?!\\s*=[^=])'),
            '${e.value}.controller',
          );
    }
    // O validate() do Form passa a ser o _validate() da unidade (põe o errorText de cada campo).
    out = out.replaceAll(RegExp(r'\w+\.currentState[?!]\.validate\(\)(\s*\?\?\s*false|\s*==\s*true)?'), '_validate()');
    // Navegação do go_router / Navigator para outros ecrãs: copiada tal e qual; avisa.
    _noteNavigation(out);
    // Nomes que chocam com os do TForm (color, width, caption…): renomeados em todo o
    // código copiado, menos depois de "." (propriedades de outros objetos) e antes de
    // ":" (nomes de argumentos).
    for (final e in renames.entries) {
      out = out.replaceAll(RegExp('(?<![\\w.])${RegExp.escape(e.key)}(?![\\w])(?!\\s*:(?!:))'), e.value);
    }
    return out;
  }

  /// Se [c] é uma moldura da app (`<widget>#scaffold` no índice, ver [cardIndex]): um widget cujo
  /// build devolve `Scaffold(appBar: AppBar(title: Text(title), actions: actions), body: …body…)`,
  /// como o AdminScaffold de uma app real. Quem o usa lê-se como um Scaffold: o `title:` dá a barra de
  /// título, o `actions:` as ações, o `body:` o corpo.
  bool _isFrame((String, String?, ArgumentList)? c) =>
      c != null &&
      c.$2 == null &&
      cardWidgets['${c.$1}#scaffold'] == 1 &&
      _named(c.$3, 'title') != null &&
      _named(c.$3, 'body') != null;

  /// [m] é uma linha que enche a largura (uma Row, sem largura do conteúdo nem Wrap), sozinha ou
  /// num painel de um filho só à volta dela (o `Padding(Row(…))`): ver [rowCards].
  /// Os widgets que só embrulham um filho e, numa coluna, ficam com a largura dele ([_enchesLargura]).
  static const _embrulhaFilho = {'Card', 'Padding', 'ColoredBox', 'DecoratedBox', 'RepaintBoundary', 'Material', 'InkWell', 'Ink'};

  /// O widget [e] enche, no Flutter, a largura de uma coluna que não estica (m4-importador-1-3-28)?
  /// Uma Row enche (com o mainAxisSize de omissão, max); um Card, um Padding, uma ColoredBox… (e um
  /// Container sem medida) enchem se o filho encher; uma Column, se um dos filhos encher; uma classe
  /// sem estado do ficheiro, se o build dela encher, com os argumentos da chamada no lugar dos campos
  /// (o ColorGroup do material_ui é um Card com a Column da lista `children` que recebe, e cada
  /// ColorChip dessa lista é uma ColoredBox com uma Row). Sem isto, o cartão ficava com os 360 de
  /// omissão ao centro da coluna (352 px em vez dos 392/1272 do original, 358 defeitos em
  /// FormColorScheme, FormColorSchemeVariantColumn e FormColorScheme2). [campos]: os argumentos da
  /// classe em que [e] está escrito; [fundo]: a profundidade dos widgets (pára nos 8); [vistas]: as
  /// classes do caminho (pára numa que se chame a si mesma).
  bool _enchesLargura(Expression e, {Map<String, Expression> campos = const {}, int fundo = 0, Set<String>? vistas}) {
    if (fundo > 8) return false;
    final u = e.unParenthesized;
    if (u is SimpleIdentifier) {
      final v = campos[u.name];
      return v != null && _enchesLargura(v, fundo: fundo, vistas: vistas);
    }
    if (u is ListLiteral) {
      return u.elements.any((x) => x is Expression && _enchesLargura(x, campos: campos, fundo: fundo, vistas: vistas));
    }
    final c = _call(u);
    if (c == null) return false;
    final (tipo, ctor, a) = c;
    bool filho(String nome) {
      final f = _named(a, nome);
      return f != null && _enchesLargura(f, campos: campos, fundo: fundo + 1, vistas: vistas);
    }

    if (ctor != null) return false;
    if (tipo == 'Row') {
      final size = _named(a, 'mainAxisSize');
      return size == null || !text(size).endsWith('min');
    }
    if (tipo == 'Column') return filho('children');
    if (_embrulhaFilho.contains(tipo)) return filho('child');
    if (tipo == 'Container') {
      const medidas = {'width', 'constraints', 'alignment', 'margin'};
      if (a.arguments.any((x) => x is NamedArgument && medidas.contains(x.name.lexeme))) return false;
      return filho('child');
    }
    final cls = local[tipo];
    // (as classes do caminho até aqui: uma que se chame a si mesma pára; as irmãs, não)
    final caminho = vistas ?? const <String>{};
    if (cls == null || cls.extendsClause?.superclass.name.lexeme != 'StatelessWidget' || caminho.contains(tipo)) return false;
    final build = cls.body.members.whereType<MethodDeclaration>().where((m) => m.name.lexeme == 'build').firstOrNull;
    final r = build == null ? null : _returned(build.body);
    if (r == null) return false;
    // Os argumentos da chamada pelo nome do campo (`this.children`, `this.label`).
    final params = cls.body.members
        .whereType<ConstructorDeclaration>()
        .where((k) => k.name == null)
        .firstOrNull
        ?.parameters
        .parameters;
    final valores = <String, Expression>{};
    var pos = 0;
    for (final fp in params ?? const <FormalParameter>[]) {
      final nome = fp.name?.lexeme;
      if (nome == null) continue;
      final v = fp.isNamed ? _named(a, nome) : _positional(a, pos++);
      if (v != null) valores[nome] = v;
    }
    return _enchesLargura(r, campos: valores, fundo: fundo + 1, vistas: {...caminho, tipo});
  }

  static bool _rowRoot(Map<String, Object?> m) {
    final p = m['props'] as Map<String, Object?>?;
    if (m['type'] != 'TFlowPanel' || p == null || p['Align'] != null || p['ContentWidth'] == true) return false;
    if (p['Direction'] == 'fdRow') return p['Wrap'] != true;
    final kids = (m['children'] as List?)?.cast<Map<String, Object?>>();
    return kids != null && kids.length == 1 && (p['Width'] ?? 360) == 360 && _rowRoot(kids.single);
  }

  /// A borda e o raio de um cartão: os do `shape:` escrito no Card (`RoundedRectangleBorder` com
  /// `borderRadius` e `side`), ou, sem ele, os do `cardTheme` do tema da app ([cardThemeIndex]).
  /// Vazio quando não há nenhum (fica o raio de omissão de quem chama).
  Map<String, Object?> _cardBorder(Expression? shape) {
    final out = <String, Object?>{};
    if (shape != null) {
      final radius = RegExp(r'(?<!\w)(?:Radius|BorderRadius)?\.circular\((\d+(?:\.\d+)?)\)').firstMatch(text(shape));
      if (radius != null) out['BorderRadius'] = _whole(num.parse(radius[1]!));
      final sc = _call(shape);
      final side = sc == null ? null : _named(sc.$3, 'side');
      final sideCall = side == null ? null : _call(side);
      if (sideCall != null && sideCall.$1 == 'BorderSide') {
        final sideColor = _named(sideCall.$3, 'color');
        final c = color(sideColor, quiet: true);
        if (c != null) {
          out['BorderColor'] = c;
          out['BorderWidth'] = _whole(_number(_named(sideCall.$3, 'width')) ?? 1);
        } else if (sideColor != null) {
          // (uma cor que não se sabe no desenho, `focused ? primary : dividerColor`: o cartão fica
          // sem borda, e diz-se isso, não "ficou a do tema")
          todos.add('A borda do cartão (`BorderSide(color: ${text(sideColor)})`) não se converteu: o cartão ficou sem borda.');
        }
      }
      return out;
    }
    if (cardWidgets['theme#cardRadius'] case final r?) out['BorderRadius'] = _whole(r);
    if (cardWidgets['theme#cardBorderWidth'] case final w?) out['BorderWidth'] = _whole(w);
    for (final k in cardWidgets.keys) {
      if (k.startsWith('theme#cardBorderColor=')) out['BorderColor'] = k.substring('theme#cardBorderColor='.length);
    }
    return out;
  }

  /// As gavetas já feitas (por expressão), para não converter a mesma duas vezes.
  final _drawers = Map<Expression, Map<String, Object?>?>.identity();

  /// A classe do build e a do widget do ecrã que se está a converter (para seguir a gaveta).
  ClassDeclaration? _buildClass, _widgetClass;

  /// O valor inicial literal de um campo da classe do build (`bool _ligado = true;`), quando [v] é esse campo: o
  /// designer mostra-o no Checked, e o código mantém a ligação ao campo (m4-importador-1-3-39). null sem campo ou
  /// sem um true/false escrito (`late`, um valor que vem do widget).
  bool? _fieldInitialBool(Expression v) {
    final cls = _buildClass;
    if (v is! SimpleIdentifier || cls == null) return null;
    for (final f in cls.body.members.whereType<FieldDeclaration>()) {
      if (f.isStatic) continue;
      for (final d in f.fields.variables) {
        if (d.name.lexeme != v.name) continue;
        final i = d.initializer;
        return f.fields.isLate || i is! BooleanLiteral ? null : i.value;
      }
    }
    return null;
  }

  /// As classes do ecrã de onde vem um sub-conversor (o de um cartão: [_buildClass] fica nulo
  /// nele), para o [_EstiloDinamico._ownNames] saber que nomes são do próprio formulário.
  List<ClassDeclaration?> _ownerClasses = const [];

  /// As gavetas que outro ficheiro do pacote dá ao ecrã, por campo do widget (fatia 3 da
  /// m4-importador-1-1-21): a expressão no fim da fonte.
  Map<String, Expression> externalDrawers = const {};

  /// Os diálogos abertos pelo ecrã que passaram a formulário (lacuna 5): o texto da chamada
  /// `showDialog(…)` → `TFormDialogoN().showModal()` (ver [_inlineDialogs]).
  Map<String, String> dialogSubs = const {};

  /// A expressão que está por trás da gaveta [e] (m4-importador-1-1-13), seguida no ficheiro até
  /// três passos; [e] se não houver nada a seguir:
  ///  - um getter do ecrã, ou um campo final com valor (`drawer: _gaveta`): o que ele devolve;
  ///  - um parâmetro do widget (`drawer: widget.gaveta`, ou `gaveta` num StatelessWidget): o
  ///    argumento com esse nome onde o ficheiro cria o ecrã, se tiver um só valor (o platform_design
  ///    passa a gaveta pelo construtor); nenhum, ou valores diferentes, e a gaveta fica por saber;
  ///  - uma classe do ficheiro cujo build devolve um Drawer (`_AndroidDrawer()`): esse Drawer.
  Expression _drawerValue(Expression e) {
    var x = e;
    for (var step = 0; step < 3; step++) {
      final next = _drawerStep(x);
      if (next == null) break;
      x = next;
    }
    return x;
  }

  Expression? _drawerStep(Expression x) {
    final cls = _buildClass, widget = _widgetClass;
    if (_call(x) case (final name, null, _) when local[name] != null && local[name] != cls) {
      final build = local[name]!.body.members
          .whereType<MethodDeclaration>()
          .where((m) => m.name.lexeme == 'build')
          .firstOrNull;
      final r = build == null ? null : _returned(build.body);
      return r != null && const {'Drawer', 'NavigationDrawer'}.contains(_call(r)?.$1) ? r : null;
    }
    String? field;
    if (x is SimpleIdentifier && cls != null) {
      for (final m in cls.body.members) {
        if (m is MethodDeclaration && m.isGetter && m.name.lexeme == x.name) return _returned(m.body);
        if (m is! FieldDeclaration || m.isStatic) continue;
        for (final v in m.fields.variables) {
          if (v.name.lexeme != x.name) continue;
          if (v.initializer != null) return m.fields.isFinal ? v.initializer : null;
          if (identical(cls, widget)) field = x.name;
        }
      }
    } else if (x is PrefixedIdentifier && x.prefix.name == 'widget') {
      field = x.identifier.name;
    } else if (x is PropertyAccess && x.target is SimpleIdentifier && (x.target! as SimpleIdentifier).name == 'widget') {
      field = x.propertyName.name;
    }
    if (field == null || widget == null) return null;
    final finder = _WidgetFinder(widget.namePart.typeName.lexeme);
    for (final c in local.values) {
      c.accept(finder);
    }
    final values = <String, Expression>{};
    for (final call in finder.calls) {
      final v = _named(_call(call)!.$3, field);
      if (v != null) values[v.toSource()] = v;
    }
    if (values.isEmpty) return externalDrawers[field];
    return values.length == 1 ? values.values.single : null;
  }

  /// Os hosts com a largura escrita no original (`SizedBox(width: 100, child: …)`): ficam sem
  /// ContentWidth numa linha ou numa coluna que não estica (o cupertino_gallery/FormContextMenu).
  final _fixedWidth = Set<Map<String, Object?>>.identity();

  /// O conteúdo de `drawer:` ou `endDrawer:` do Scaffold num TDrawer, ou null se não for um destes:
  ///  - `Drawer(child: X)`: X convertido dentro da gaveta, com a largura (`width:`, 304 por
  ///    omissão) e a cor (`backgroundColor:`) dela;
  ///  - `NavigationDrawer(children: […])`: os destinos só vivem dentro do NavigationDrawer
  ///    (desfeitos rebentavam), por isso vai inteiro num host, numa gaveta de 360 (a largura dele).
  /// Uma gaveta por variável (`widget.gaveta`, um getter, uma classe da app) segue até um destes
  /// pelo [_drawerValue]; sem valor certo no ficheiro, fica a nota do drawer.
  Map<String, Object?>? _drawerOf(Expression? e) {
    if (e == null) return null;
    if (_drawers.containsKey(e)) return _drawers[e];
    final at = _drawerValue(e);
    final c = _call(at);
    Map<String, Object?>? out;
    if (c != null && c.$2 == null && c.$1 == 'Drawer') {
      converted++;
      final child = _named(c.$3, 'child');
      final width = _number(_named(c.$3, 'width'));
      final bg = color(_named(c.$3, 'backgroundColor'));
      out = {
        'type': 'TDrawer',
        'name': unique('Drawer'),
        'props': <String, Object?>{'Width': width == null ? 304 : _whole(width), 'Padding': 0, 'Gap': 0, 'Color': ?bg},
        'children': [if (child != null) conv(child)],
      };
    } else if (c != null && c.$2 == null && c.$1 == 'NavigationDrawer' && _hostable(at)) {
      converted++;
      final m = host(at);
      (m['props']! as Map)['Align'] = 'alClient';
      out = {
        'type': 'TDrawer',
        'name': unique('Drawer'),
        'props': <String, Object?>{'Width': 360, 'Padding': 0, 'Gap': 0},
        'children': [m],
      };
    }
    _drawers[e] = out;
    return out;
  }

  /// O ecrã é um Card que enche a página, só com uma Row (com o Padding e o InkWell à volta): no
  /// Flutter a Row recebe a altura toda do cartão, os filhos ficam ao centro (o alinhamento de
  /// omissão), e uma Column em Expanded enche essa altura (o título dela em cima). A Row passa a
  /// encher o cartão, ao centro, e essa coluna estica-se (AlignSelf = asStretch). Era a exceção do
  /// uma app real, FormInfoTile: o ícone e o valor ficavam em cima. (Só sem crossAxisAlignment na
  /// Row: com ele escrito, o alinhamento é o dele.)
  void _fillCardRow(Map<String, Object?> card) {
    final kids = (card['children'] as List?)?.cast<Map<String, Object?>>();
    if (card['type'] != 'TFlowPanel' || kids == null || kids.length != 1) return;
    final row = kids.single;
    final rp = row['props'] as Map<String, Object?>?;
    if (row['type'] != 'TFlowPanel' || rp == null || rp['Direction'] != 'fdRow') return;
    if (rp['Align'] != null || rp['Wrap'] == true || (rp['AlignItems'] ?? 'faStretch') != 'faStretch') return;
    rp
      ..['Align'] = 'alClient'
      ..['AlignItems'] = 'faCenter';
    for (final k in (row['children'] as List?)?.cast<Map<String, Object?>>() ?? const <Map<String, Object?>>[]) {
      final kp = k['props'] as Map<String, Object?>?;
      if (k['type'] == 'TFlowPanel' &&
          kp != null &&
          kp['Direction'] != 'fdRow' &&
          kp['Align'] == 'alClient' &&
          kp['ContentWidth'] != true) {
        kp['AlignSelf'] = 'asStretch';
      }
    }
  }

  /// A forma de um SliverGrid que cabe numa secção ssGrid: (colunas, altura do item, os filhos,
  /// o espaço), ou null. Só com as colunas e a altura de cada item escritas (`mainAxisExtent:`),
  /// os filhos numa lista escrita, e o mesmo espaço nos dois sentidos (a secção tem um Gap só).
  (int, num, List<Expression>, num)? _gridShape(ArgumentList a, String? ctor) {
    ArgumentList? grid;
    ListLiteral? list;
    if (ctor == 'count') {
      grid = a;
      final k = _named(a, 'children');
      list = k is ListLiteral ? k : null;
    } else {
      final gd = _named(a, 'gridDelegate');
      final gc = gd == null ? null : _call(gd);
      if (gc == null || gc.$1 != 'SliverGridDelegateWithFixedCrossAxisCount') return null;
      grid = gc.$3;
      final d = _named(a, 'delegate');
      final dc = d == null ? null : _call(d);
      if (dc == null || dc.$1 != 'SliverChildListDelegate') return null;
      final k = _positional(dc.$3, 0);
      list = k is ListLiteral ? k : null;
    }
    final cols = _number(_named(grid, 'crossAxisCount'));
    final extent = _number(_named(grid, 'mainAxisExtent'));
    if (list == null || cols == null || cols < 1 || extent == null || extent <= 0) return null;
    if (list.elements.any((x) => x is! Expression)) return null;
    final main = _number(_named(grid, 'mainAxisSpacing')) ?? 0;
    final cross = _number(_named(grid, 'crossAxisSpacing')) ?? 0;
    if (main != cross) return null;
    return (cols.toInt(), extent, list.elements.cast<Expression>(), main);
  }

  Expression? _flexibleSpaceTitle(ArgumentList? args) {
    final title = args == null ? null : _named(args, 'title')?.unParenthesized;
    if (title == null || title is NullLiteral) return null;
    final label = _call(title);
    if (label != null && label.$1 == 'Text' && label.$2 == null) return _positional(label.$3, 0);
    todos.add('O título do FlexibleSpaceBar ficou por converter. O Caption do cabeçalho requer texto.');
    return null;
  }

  /// Fundos que o cabeçalho consegue pintar sem perder filhos, efeitos ou opções da imagem.
  _HeaderBackground? _headerBackground(Expression bg, void Function() invalidPicture) {
    final box = _call(bg);
    if (box == null) return null;
    final (type, ctor, args) = box;
    bool only(ArgumentList a, Set<String> names) =>
        a.arguments.every((x) => x is NamedArgument && names.contains(x.name.lexeme));
    String? picture(Expression? path, {required bool asset}) {
      final value = _string(path);
      if (value == null) return null;
      if (!validPicturePath(value, network: !asset)) {
        invalidPicture();
        return null;
      }
      return value;
    }

    _HeaderBackground? image(String? path, Expression? fit) {
      if (path == null || (fit != null && _enumValue(fit) != 'cover')) return null;
      if (fit == null) todos.add('A imagem do FlexibleSpaceBar usa BoxFit.cover para cobrir o fundo.');
      return (color: null, liveColor: null, picture: path);
    }

    if (type == 'Image' && (ctor == 'asset' || ctor == 'network')) {
      if (_positional(args, 1) != null ||
          args.arguments.whereType<NamedArgument>().any((p) => p.name.lexeme != 'fit' && p.name.lexeme != 'key')) {
        return null;
      }
      return image(picture(_positional(args, 0), asset: ctor == 'asset'), _named(args, 'fit'));
    }
    if (ctor != null || !const {'ColoredBox', 'Container', 'DecoratedBox'}.contains(type) ||
        !only(args, {'key', 'child', 'color', 'decoration'})) {
      return null;
    }
    final child = _named(args, 'child')?.unParenthesized;
    if (child != null && child is! NullLiteral) {
      final empty = _call(child);
      if (empty == null || empty.$1 != 'SizedBox' || empty.$3.arguments.isNotEmpty) return null;
    }
    var paint = _named(args, 'color')?.unParenthesized;
    final decoration = _named(args, 'decoration')?.unParenthesized;
    if (decoration != null) {
      final dec = _call(decoration);
      if (paint != null || dec == null || dec.$1 != 'BoxDecoration' || dec.$2 != null) return null;
      if (only(dec.$3, {'image'})) {
        final expr = _named(dec.$3, 'image');
        final img = expr == null ? null : _call(expr.unParenthesized);
        if (img == null || img.$1 != 'DecorationImage' || img.$2 != null || !only(img.$3, {'image', 'fit'})) return null;
        final src = _named(img.$3, 'image');
        final provider = src == null ? null : _call(src.unParenthesized);
        if (provider == null || provider.$2 != null || provider.$3.arguments.length != 1 ||
            !const {'AssetImage', 'NetworkImage'}.contains(provider.$1)) {
          return null;
        }
        return image(picture(_positional(provider.$3, 0), asset: provider.$1 == 'AssetImage'), _named(img.$3, 'fit'));
      }
      if (!only(dec.$3, {'color'})) return null;
      paint = _named(dec.$3, 'color')?.unParenthesized;
    }
    if (paint == null) return null;
    // O nome local de um esquema não existe no método que atualiza o cabeçalho.
    if (_schemeAliasColor(paint) != null) return null;
    if (_liveColor(paint)) return (color: null, liveColor: paint, picture: null);
    // color() aproxima os tons numerados pela cor principal. Preservar o tom pedido.
    final palette = paint is IndexExpression ? paint.realTarget : (paint is PropertyAccess ? paint.realTarget : null);
    if (palette is PrefixedIdentifier && palette.prefix.name == 'Colors' &&
        (paint is IndexExpression || (paint is PropertyAccess && paint.propertyName.name.startsWith('shade')))) {
      return (color: null, liveColor: paint, picture: null);
    }
    final call = _call(paint);
    if (call?.$1 == 'Color' && call?.$2 != null) return null;
    final fixed = color(paint, quiet: true);
    return fixed == null ? null : (color: fixed, liveColor: null, picture: null);
  }

  /// Cabeçalho que rola com a lista, com o título, a altura, o comportamento e as ações.
  Map<String, Object?>? _scrollHeader(ArgumentList a, String? ctor, Expression? flexibleTitle,
      _HeaderBackground? background, Expression? collapse) {
    final pinned = _bool(_named(a, 'pinned'));
    final floating = _bool(_named(a, 'floating'));
    final snap = _bool(_named(a, 'snap'));
    final expanded = _number(_named(a, 'expandedHeight'));
    final flexible = flexibleTitle != null || background != null;
    if (!flexible && pinned != true && floating != true && expanded == null && !sliverBarHasActions(a)) {
      return null;
    }
    final actions = _named(a, 'actions');
    if (actions != null && actions is! ListLiteral) {
      if (!flexible) return null;
      if (actions is! NullLiteral) {
        todos.add('As ações do SliverAppBar ficaram por converter. A lista não está escrita na barra.');
      }
    }
    converted++;
    final name = unique('Cabecalho');
    final control = lowerFirst(name);
    final toolbarTitle = _named(a, 'title');
    final titleExpr = flexibleTitle ?? _titleText(toolbarTitle);
    if (flexibleTitle != null && toolbarTitle != null && toolbarTitle is! NullLiteral) {
      todos.add('O cabeçalho usa o título do FlexibleSpaceBar. O título separado da barra ficou por converter.');
    }
    final caption = titleExpr == null ? null : _string(titleExpr);
    if (caption == null && titleExpr != null) {
      final code = fonte(titleExpr, _Grau.escopo, onde: '$control.caption');
      if (code != null) updates.add('$control.caption = $code;');
    }
    if (background?.liveColor case final paint?) {
      final code = fonte(paint, _Grau.escopo, onde: '$control.flexibleColor');
      if (code != null) updates.add('$control.flexibleColor = $code;');
    }
    final mode = _enumValue(collapse);
    if (flexible && collapse != null && !const {'parallax', 'pin', 'none'}.contains(mode)) {
      todos.add('O collapseMode do FlexibleSpaceBar ficou por converter.');
    }
    return {
      'type': 'TScrollHeader',
      'name': name,
      'props': <String, Object?>{
        'Caption': caption ?? '',
        if (flexibleTitle != null) 'FlexibleTitle': true,
        'FlexibleColor': ?background?.color,
        'BackgroundPicture': ?background?.picture,
        if (flexible && mode == 'pin') 'CollapseMode': 'cmPin',
        if (flexible && mode == 'none') 'CollapseMode': 'cmNone',
        'Kind': switch (ctor) {
          'large' => 'shLarge',
          'medium' => 'shMedium',
          _ => 'shSmall',
        },
        if (pinned == true) 'Pinned': true,
        if (floating == true) 'Floating': true,
        if (snap == true) 'Snap': true,
        'ExpandedHeight': ?(expanded == null ? null : _whole(expanded)),
      },
      'children': [
        if (actions is ListLiteral)
          for (final x in actions.elements.whereType<Expression>()) conv(x, row: true),
      ],
    };
  }

  /// A escolha de um LayoutBuilder pela largura (m4-importador-1-1-19): (o operador, K, o ramo
  /// largo, o ramo estreito), de `(context, c) => c.maxWidth OP K ? A : B` ou de
  /// `{ if (c.maxWidth OP K) return A; return B; }`, com OP em >, >=, <, <= e K uma constante
  /// numérica. null quando é outra coisa, ou quando um ramo lê o `c` (a largura) ou o contexto do
  /// builder: aí fica no host.
  /// (o degrau 9) Depois da comparação numa variável, locais `final x = <widget>;` usados só nos dois
  /// ramos (os dois painel_ecra de um projeto real): vão no 5.º valor e convertem-se onde os ramos os usam; um
  /// que lê a largura ou o contexto do builder, ou a variável da comparação, deixa tudo no host.
  (String, num, Expression, Expression, Map<String, Expression>)? _layoutChoice(Expression? builder) {
    if (builder is! FunctionExpression) return null;
    final ps = builder.parameters?.parameters ?? const <FormalParameter>[];
    if (ps.length != 2) return null;
    final ctx = ps[0].name?.lexeme, cons = ps[1].name?.lexeme;
    if (cons == null) return null;
    final body = builder.body;
    Expression? cond, yes, no;
    // A comparação numa variável à cabeça do bloco (`final largo = c.maxWidth >= 700;`), lida só na
    // escolha (m4-importador-1-1-25, opção A): conta como escrita no sítio.
    var stmts = body is BlockFunctionBody ? body.block.statements : const <Statement>[];
    String? flag;
    Expression? flagInit;
    final locals = <String, Expression>{};
    if (stmts.length >= 2) {
      final s = stmts.first;
      final v = s is VariableDeclarationStatement && s.variables.variables.length == 1 ? s.variables.variables.single : null;
      if (v != null && s is VariableDeclarationStatement && s.variables.isFinal && v.initializer is BinaryExpression) {
        flag = v.name.lexeme;
        flagInit = v.initializer;
        stmts = stmts.sublist(1);
        // (o degrau 9) os widgets guardados em locais a seguir, antes da escolha
        while (stmts.length > 1) {
          final l = stmts.first;
          final lv = l is VariableDeclarationStatement && l.variables.isFinal && l.variables.variables.length == 1
              ? l.variables.variables.single
              : null;
          final init = lv?.initializer;
          if (lv == null || init == null || !_isWidgetCreation(init)) break;
          locals[lv.name.lexeme] = init;
          stmts = stmts.sublist(1);
        }
      }
    }
    if (stmts.length > 2) return null;
    if (body is ExpressionFunctionBody && body.expression is ConditionalExpression) {
      final t = body.expression as ConditionalExpression;
      (cond, yes, no) = (t.condition, t.thenExpression, t.elseExpression);
    } else if (flag != null &&
        stmts.length == 1 &&
        stmts.single is ReturnStatement &&
        (stmts.single as ReturnStatement).expression is ConditionalExpression) {
      final t = (stmts.single as ReturnStatement).expression! as ConditionalExpression;
      (cond, yes, no) = (t.condition, t.thenExpression, t.elseExpression);
    } else if (stmts.length == 2) {
      final s0 = stmts.first, s1 = stmts.last;
      if (s0 is IfStatement && s0.elseStatement == null && s1 is ReturnStatement) {
        final then = s0.thenStatement;
        final ret = then is ReturnStatement ? then : (then is Block && then.statements.length == 1 ? then.statements.single : null);
        if (ret is ReturnStatement) (cond, yes, no) = (s0.expression, ret.expression, s1.expression);
      }
    }
    var negated = false;
    if (flag != null) {
      // (a variável no lugar da comparação; com o ! à frente, o operador inverte-se e os ramos ficam
      // pela ordem do original; lida nos ramos, fica no host)
      final c0 = cond;
      if (c0 is SimpleIdentifier && c0.name == flag) {
        cond = flagInit;
      } else if (c0 is PrefixExpression &&
          c0.operator.lexeme == '!' &&
          c0.operand is SimpleIdentifier &&
          (c0.operand as SimpleIdentifier).name == flag) {
        cond = flagInit;
        negated = true;
      } else {
        return null;
      }
      // (também numa interpolação, `'$largo'`: sem o $ no lookbehind)
      final uses = RegExp('(?<![\\w.])${RegExp.escape(flag)}(?![\\w\$])');
      if (yes == null || no == null || uses.hasMatch(text(yes)) || uses.hasMatch(text(no))) return null;
    }
    if (cond is! BinaryExpression || yes == null || no == null) return null;
    final written = cond.operator.lexeme;
    if (!const {'>', '>=', '<', '<='}.contains(written)) return null;
    final op = negated ? const {'>=': '<', '>': '<=', '<': '>=', '<=': '>'}[written]! : written;
    if (cond.leftOperand.toSource() != '$cons.maxWidth') return null;
    final k = _numC(cond.rightOperand);
    if (k == null || k <= 0) return null;
    // (um ramo que lê a largura ou o contexto do builder não se sabe pôr em componentes)
    final reads = RegExp('(?<![\\w.\$])(${RegExp.escape(cons)}${ctx == null || ctx == 'context' || ctx == '_' ? '' : '|${RegExp.escape(ctx)}'})(?![\\w\$])');
    if (reads.hasMatch(text(yes)) || reads.hasMatch(text(no))) return null;
    // (os locais: nem a largura nem o contexto do builder, nem a variável da comparação)
    final flagUse = flag == null ? null : RegExp('(?<![\\w.])${RegExp.escape(flag)}(?![\\w\$])');
    for (final MapEntry(key: name, value: init) in locals.entries) {
      if (reads.hasMatch(text(init)) || (flagUse?.hasMatch(text(init)) ?? false)) return null;
      // (a revisão do degrau 9) nos ramos só como widget solto, nunca numa closure nem como alvo
      // (`curva.key`): senão a declaração sumia com o builder; usado pelo menos uma vez; nos dois ramos
      // só sem estado nem efeitos (convertia-se duas vezes); e sem colidir com um widget do build
      if (localWidgets.containsKey(name)) return null;
      final inYes = _LocalWidgetUses(name, yes)..run(), inNo = _LocalWidgetUses(name, no)..run();
      if (inYes.unclean || inNo.unclean || inYes.count + inNo.count == 0) return null;
      if (inYes.count > 0 &&
          inNo.count > 0 &&
          RegExp(r'\b(key|controller|focusNode|on[A-Z]\w*)\s*:').hasMatch(text(init))) {
        return null;
      }
    }
    // >= e > : o primeiro ramo é o largo; < e <= : o primeiro é o estreito.
    final wideFirst = op == '>=' || op == '>';
    return (op, k, wideFirst ? yes : no, wideFirst ? no : yes, locals);
  }

  /// Numa página do iOS (PageStyle = psCupertino) um Text sem estilo tem a letra do
  /// CupertinoTheme: 17, com o espaçamento de −0,41, e a cor `label` (preto). Os TLabel sem
  /// tamanho nem cor escritos passam a tê-la; com os 14 do Material, os textos do
  /// cupertino_gallery ficavam mais pequenos e subiam (m4-importador-1-1-14).
  /// A família também (o 'CupertinoSystemText' do tema), mesmo com o tamanho escrito: o Text junta o
  /// estilo dele ao de fora. Sem ela o runtime dava a do tema Material, com outra altura de linha: no
  /// cupertino_ui as letras ficavam com 20,4 px em vez de 17 (m4-importador-1-3-17).
  static const _cupertinoFamily = 'CupertinoSystemText';

  static void _cupertinoText(List<Map<String, Object?>> kids) {
    for (final k in kids) {
      final p = k['props'] as Map<String, Object?>?;
      // (com ParentFont a letra vem do widget de fora, que já é a do iOS: o 17 e o preto tapavam
      // a do botão, azul, e a da linha)
      if (k['type'] == 'TLabel' && p != null && p['ParentFont'] != true) {
        if (!p.containsKey('Font.Size')) {
          p['Font.Size'] = 17;
          p.putIfAbsent('Font.LetterSpacing', () => -0.41);
        }
        p.putIfAbsent('Font.Color', () => '#FF000000');
        p.putIfAbsent('Font.Name', () => _cupertinoFamily);
      }
      _cupertinoText((k['children'] as List?)?.cast<Map<String, Object?>>() ?? const []);
    }
  }

  /// Um widget do Cupertino que o importador não sabe pôr em componentes (o CupertinoButton, o
  /// CupertinoPicker, o CupertinoScrollbar…): vai inteiro para um host, com o aspeto dele. Atravessado
  /// ou desfeito, o botão ficava um texto sem caixa nem cor e o Picker uma coluna de textos (o
  /// cupertino_gallery, quando a página do iOS passou a componentes: m4-importador-1-1-14). As
  /// secções e a página do iOS têm conversão própria.
  bool _cupertinoHost(String type, Expression e) =>
      type.startsWith('Cupertino') &&
      !const {
        'CupertinoListSection',
        'CupertinoFormSection',
        'CupertinoPageScaffold',
        'CupertinoNavigationBar',
        'CupertinoSliverNavigationBar',
      }.contains(type) &&
      _hostable(e);

  /// Widgets do Cupertino com um tamanho fixo no Flutter (a caixa de layout), em píxeis: o
  /// CupertinoSwitch tem 59 × 39 (_kSwitchSize, a pista de 51 × 31 com a margem).
  static const _cupertinoFixedSize = <String, (int, int)>{'CupertinoSwitch': (59, 39)};

  /// O host de um widget do Cupertino ([_cupertinoHost]). Numa linha ([row]), um widget com tamanho fixo
  /// ([_cupertinoFixedSize]) fica com esse tamanho e sem ContentWidth: com ela, o host e o texto ao lado
  /// (AutoSize) eram os dois flexíveis no runtime e repartiam o espaço, e o texto partia linhas que no Flutter
  /// não parte («Paint surface» do cupertino_ui FormPopupSurfaceExample: m4-importador-1-3-34).
  Map<String, Object?> _cupertinoHostSized(String type, Expression e, bool row) {
    final m = host(e);
    final size = row ? _cupertinoFixedSize[type] : null;
    final p = m['props'] as Map<String, Object?>?;
    if (size == null || m['type'] != 'TWidgetHost' || p == null) return m;
    p
      ..['Width'] = size.$1
      ..['Height'] = size.$2
      ..remove('ContentWidth');
    _fixedWidth.add(m);
    return m;
  }

  /// Se o CupertinoSwitch de argumentos [a] passa a TSwitch swCupertino: só com `key`, `value` e um `onChanged`
  /// que é uma função (as cores, o `onChanged: null` e o resto ficam no host, com o tamanho da -34).
  bool _cupertinoSwitchFits(ArgumentList a) {
    const known = {'key', 'value', 'onChanged'};
    if (!a.arguments.every((x) => x is NamedArgument && known.contains(x.name.lexeme))) return false;
    return _named(a, 'value') != null && _named(a, 'onChanged') is FunctionExpression;
  }

  /// Se o CupertinoButton de argumentos [a] passa a TButton bsCupertino: só com `key`, `onPressed` e um
  /// `child` que é um `Text(x)` sem mais nada (o estilo, o padding, o tamanho mínimo e a cor ficavam de
  /// fora; um ícone do Cupertino o runtime não tem).
  bool _cupertinoButtonFits(ArgumentList a) {
    const known = {'key', 'onPressed', 'child'};
    if (!a.arguments.every((x) => x is NamedArgument && known.contains(x.name.lexeme))) return false;
    final child = _named(a, 'child');
    final c = child == null ? null : _call(child);
    if (c == null || c.$1 != 'Text' || c.$2 != null) return false;
    final textArgs = c.$3.arguments;
    return textArgs.length == 1 && textArgs.single is! NamedArgument;
  }

  /// O código do OnCloseQuery que faz o mesmo que um `PopScope` (ver [_popQuery]): só com
  /// `canPop: false`, e o callback sem nada ou só `if (!didPop) X;`, sem ler os parâmetros no X
  /// (o OnCloseQuery corre antes de fechar, o didPop é sempre false). Vazio sem callback; null
  /// quando o PopScope faz outra coisa (fica como estava, num host).
  String? _popScopeQuery(ArgumentList args) {
    const known = {'key', 'canPop', 'onPopInvokedWithResult', 'onPopInvoked', 'child'};
    final named = {for (final n in args.arguments.whereType<NamedArgument>()) n.name.lexeme: n.argumentExpression};
    if (named.length != args.arguments.length || !named.keys.every(known.contains)) return null;
    if (named['canPop']?.toSource() != 'false') return null;
    final cb = named['onPopInvokedWithResult'] ?? named['onPopInvoked'];
    if (cb == null) return '';
    if (cb is! FunctionExpression) return null;
    final names = [for (final p in cb.parameters?.parameters ?? const <FormalParameter>[]) ?p.name?.lexeme];
    if (names.isEmpty) return null;
    final didPop = names.first;
    final body = cb.body;
    // (o código que fica não pode ler o didPop nem o resultado: no OnCloseQuery não existem)
    // (e um maybePop ou um popUntil voltavam ao próprio OnCloseQuery: ficam no host; um pop dentro de
    // um diálogo aberto no corpo fecha o diálogo e não o formulário: no OnCloseQuery passava a
    // canClose = true, por isso fica no host)
    String? clean(String code) =>
        names.any((n) => n != '_' && n != '__' && RegExp('\\b${RegExp.escape(n)}\\b').hasMatch(code)) ||
            RegExp(r'\b(maybePop|popUntil)\b').hasMatch(code) ||
            (RegExp(r'\bshow\w*(Dialog|Sheet|Menu)\w*\s*[<(]').hasMatch(code) &&
                RegExp(r'\b(pop|close)\s*\(').hasMatch(code))
        ? null
        : code;
    // `=> X`: com o canPop false, corre só quando se tenta fechar.
    if (body is ExpressionFunctionBody) return clean('${text(body.expression)};');
    if (body is! BlockFunctionBody || body.block.statements.isEmpty) return null;
    final st = body.block.statements;
    final first = st.first;
    // `if (!didPop) X;` (o de sempre).
    if (st.length == 1 && first is IfStatement && first.elseStatement == null && first.expression.toSource() == '!$didPop') {
      return clean(text(first.thenStatement));
    }
    // `if (didPop) return;` à cabeça e o resto (o LoginFlow do finamp).
    final guard = first is IfStatement &&
        first.elseStatement == null &&
        first.expression.toSource() == didPop &&
        (first.thenStatement is ReturnStatement ||
            (first.thenStatement is Block &&
                (first.thenStatement as Block).statements.length == 1 &&
                (first.thenStatement as Block).statements.single is ReturnStatement));
    final rest = guard ? st.skip(1).toList() : st;
    if (rest.isEmpty) return '';
    // (sem o guarda, o corpo todo: com o canPop false o didPop é sempre false; quem o lê fica no host)
    return clean(rest.map(text).join('\n'));
  }

  /// [code] com cada `close(…)` (com os parênteses de dentro equilibrados: `close(f(1))`) trocado por
  /// `canClose = true`: dentro do OnCloseQuery, um pop é «fecha mesmo» (o close() voltava a perguntar).
  static String _closeToCanClose(String code) {
    final out = StringBuffer();
    var i = 0;
    final start = RegExp(r'(?<![\w.])close\(');
    while (true) {
      final m = start.firstMatch(code.substring(i));
      if (m == null) break;
      final open = i + m.end - 1;
      var depth = 0, j = open;
      for (; j < code.length; j++) {
        if (code[j] == '(') depth++;
        if (code[j] == ')' && --depth == 0) break;
      }
      if (j >= code.length) break; // (parênteses por fechar: fica como está)
      out
        ..write(code.substring(i, i + m.start))
        ..write('canClose = true');
      i = j + 1;
    }
    out.write(code.substring(i));
    return out.toString();
  }

  ImportedScreen convert(
    ClassDeclaration cls,
    Expression root,
    ClassDeclaration? widgetClass,
    List<String> imports,
    List<(Set<String>, String)> privateDecls,
  ) {
    if (topFormClass.isEmpty) topFormClass = formClassName(formName);
    _buildClass = cls;
    _widgetClass = widgetClass;
    _buildRootExpr = root.unParenthesized;
    _findSelfBuild(cls, widgetClass);
    stateFields = {
      for (final f in cls.body.members.whereType<FieldDeclaration>())
        if (!f.isStatic)
          for (final v in f.fields.variables) v.name.lexeme,
    };
    stateFieldInits = {
      for (final f in cls.body.members.whereType<FieldDeclaration>())
        if (!f.isStatic)
          for (final v in f.fields.variables)
            if (v.initializer != null) v.name.lexeme: v.initializer!,
    };
    for (final MapEntry(key: call, value: repl) in dialogSubs.entries) {
      _subs[RegExp(RegExp.escape(call))] = repl;
    }
    final dialogs = _confirmDialogs(cls);
    if (dialogs > 0) {
      todos.add(
        '$dialogs diálogo(s) "tem a certeza?" (showDialog com AlertDialog e dois botões) passaram a '
        '`confirmDlg(título, texto, confirm:, cancel:)` do DartRAD.',
      );
    }
    final form = <String, Object?>{
      'type': 'TForm',
      'name': formName,
      'props': <String, Object?>{
        'Width': 400,
        'Height': 800,
        'TitleBar': false,
        // O fundo de uma página do Flutter é a cor de superfície do tema; um TForm sem Color
        // fica com o cinzento clássico (clBtnFace). Um `backgroundColor:` no Scaffold ganha.
        if (!isFrame) 'Color': 'clSurface',
      },
      'events': <String, String>{'OnCreate': 'formCreate', 'OnLocaleChange': 'formLocaleChange'},
    };
    final props = form['props']! as Map<String, Object?>;
    final children = <Map<String, Object?>>[];

    // ---- Antes de converter: o que o build() escolhe com ifs.
    //  - `Widget body; if (a) body = X; else body = Y;` (ou `Widget body = Z; if (a) body = X;`)
    //    → body vira um painel de estados (um componente por ramo, com Visible).
    //  - `if (loading) return A; if (error) return B; return Scaffold(...)` → os returns
    //    antecipados entram como ramos no lugar do body do Scaffold.
    // Métodos do ecrã que devolvem um Widget (viram cartões quando aparecem na árvore).
    methods = {
      for (final m in cls.body.members.whereType<MethodDeclaration>())
        if (m.name.lexeme != 'build' && m.returnType != null && RegExp(r'^Widget\??$').hasMatch(text(m.returnType!)))
          m.name.lexeme: m,
    };
    // Os tipos que o original declara (para os itens das listas, os dados dos loaders e as
    // variáveis do build não ficarem dynamic).
    for (final c in [cls, ?widgetClass]) {
      for (final m in c.body.members) {
        if (m is FieldDeclaration && m.fields.type != null) {
          for (final v in m.fields.variables) {
            declaredTypes[v.name.lexeme] = text(m.fields.type!);
          }
        } else if (m is MethodDeclaration && m.returnType != null) {
          declaredTypes[m.isGetter ? m.name.lexeme : '${m.name.lexeme}()'] = text(m.returnType!);
        }
      }
    }
    final buildDecl = cls.body.members.whereType<MethodDeclaration>().where((m) => m.name.lexeme == 'build');
    final bd = buildDecl.firstOrNull?.body;
    if (bd is BlockFunctionBody) {
      // Widgets guardados em variáveis e funções locais que devolvem Widget (ver conv).
      localWidgets.addAll(_widgetVars(bd.block.statements));
      localStyles.addAll(_styleVars(bd.block.statements));
      buildLocals.addAll([
        for (final st in bd.block.statements.whereType<VariableDeclarationStatement>())
          for (final v in st.variables.variables) v.name.lexeme,
      ]);
      for (final st in bd.block.statements.whereType<VariableDeclarationStatement>()) {
        for (final v in st.variables.variables) {
          if (v.initializer != null) buildLocalInits[v.name.lexeme] = text(v.initializer!);
          if (v.initializer != null && fonte(v.initializer!, _Grau.escopo, onde: 'chave', avisa: false) == null) {
            chaveRecusada.add(v.name.lexeme);
          }
        }
      }
      buildLocalLists.addAll(_spreadOnlyLists(bd.block));
      // Objetos derivados por uma chamada, em qualquer bloco do build() (fora de closures).
      final derived = _DerivedFinder();
      bd.block.accept(derived);
      for (final v in derived.vars) {
        final init = v.initializer;
        ArgumentList? args;
        if (init is MethodInvocation) {
          // Um método de um objeto (`c.sectionsFor(lang)`): os dados estão no objeto, que é
          // sempre o mesmo, e não nos argumentos. A chave fica a ser os elementos do que ele
          // devolveu (com só os argumentos, uma secção nova não aparecia).
          final t = init.realTarget;
          if (t != null && !_isTypeName(t)) continue;
          args = init.argumentList;
        } else if (init is FunctionExpressionInvocation) {
          args = init.argumentList;
        } else if (init is InstanceCreationExpression) {
          args = init.argumentList;
        }
        if (args == null || args.arguments.isEmpty) continue;
        final parts = <String>[];
        var recusa = false;
        for (final a in args.arguments) {
          final x = a.argumentExpression;
          if (x is FunctionExpression) continue;
          final t = _inferType(x) ?? '';
          final xs = fonte(x, _Grau.escopo, onde: 'chave', avisa: false);
          if (xs == null) {
            recusa = true;
            break;
          }
          parts.add(
            RegExp(r'^(?:List|Iterable|Set)<').hasMatch(t)
                ? 'for (final k in $xs${t.endsWith('?') ? ' ?? const []' : ''}) k'
                : xs,
          );
        }
        if (recusa) {
          chaveRecusada.add(v.name.lexeme);
          continue;
        }
        buildDerived[v.name.lexeme] = parts;
      }
      for (final st in bd.block.statements.whereType<ForStatement>()) {
        final parts = st.forLoopParts;
        if (parts is! ForEachParts) continue;
        final body = text(st.body);
        for (final m in RegExp(r'(?<![\w.$])(\w+)\.add(?:All)?\(').allMatches(body)) {
          if (!buildLocals.contains(m[1])) continue;
          if (fonte(parts.iterable, _Grau.escopo, onde: 'chave', avisa: false) == null) {
            chaveRecusada.add(m[1]!);
          } else {
            buildLocalForSources[m[1]!] = (text(parts.iterable), text(st));
          }
        }
      }
      localFns.addAll(_widgetFns(bd.block.statements));
      for (final s in bd.block.statements.whereType<VariableDeclarationStatement>()) {
        for (final v in s.variables.variables) {
          final t = s.variables.type != null ? text(s.variables.type!) : _inferType(v.initializer);
          // Deduzido e anulável (final e = widget.edition;): no build o Dart promovia-o depois
          // de um `if (e == null) return`, mas num campo não promove: fica dynamic, a não ser que
          // o tipo venha do analisador (aí é T? e o _promote põe o `!` onde era promovido).
          if (t != null && (s.variables.type != null || !t.endsWith('?') || _resolvedNullable(v.initializer) != null)) {
            declaredTypes[v.name.lexeme] = t;
          }
        }
      }
    }
    // Campos e parâmetros declarados com "?" (para chamar funções que podem ser nulas).
    for (final c in [cls, ?widgetClass]) {
      for (final f in c.body.members.whereType<FieldDeclaration>()) {
        if (f.fields.type != null && text(f.fields.type!).endsWith('?')) {
          nullableNames.addAll([for (final v in f.fields.variables) v.name.lexeme]);
        }
      }
    }
    final consumed = <Statement>{};
    // Variáveis declaradas dentro de um else da cadeia (passam a campos onde a cadeia estava).
    final hoisted = <Statement, List<VariableDeclarationStatement>>{};
    // As condições dos `if (c) return …;` que vêm antes de cada instrução do build.
    final earlyBefore = <Statement, List<String>>{};
    final earlyConds = <String>[];
    // Uma condição de um return antecipado não passou a barreira do texto-fonte: o que só se atualiza
    // com elas (o título, os botões da barra) não vai para o _updateTexts.
    var earlyRefused = false;
    final early = <(Expression?, Expression)>[];
    final bb = cls.body.members.whereType<MethodDeclaration>().where((m) => m.name.lexeme == 'build').firstOrNull?.body;
    if (bb is BlockFunctionBody) {
      final stmts = bb.block.statements;
      final lastReturn = stmts.whereType<ReturnStatement>().lastOrNull;
      final widgetVars = <String, Expression?>{}; // Widget x [= padrão]
      final listDecls = <String, Statement>{}; // List<Widget> x (só conta com uma cadeia de ifs)
      for (final s in stmts) {
        if (identical(s, lastReturn)) break;
        if (earlyConds.isNotEmpty) earlyBefore[s] = [...earlyConds];
        // Widget body; (ou List<Widget> body; com slivers ou filhos em cada ramo)
        if (s is VariableDeclarationStatement &&
            RegExp(r'^(?:Widget|List<Widget>)\??$').hasMatch(s.variables.type == null ? '' : text(s.variables.type!)) &&
            s.variables.variables.length == 1) {
          final v = s.variables.variables.single;
          widgetVars[v.name.lexeme] = v.initializer;
          if (text(s.variables.type!).startsWith('List')) listDecls[v.name.lexeme] = s;
          consumed.add(s);
          continue;
        }
        if (s is IfStatement) {
          // Cadeia de ifs em que cada ramo só faz "x = widget;".
          String? target;
          final chain = <(Expression?, Expression)>[];
          final hoist = <VariableDeclarationStatement>[];
          Statement? cur = s;
          var ok = true;
          while (cur != null && ok) {
            Statement? branchAssign(Statement st) => st is Block && st.statements.length == 1
                ? st.statements.single
                : (st is ExpressionStatement ? st : null);
            // else { final groups = …; if (…) body = …; else body = …; }: as variáveis passam a
            // campos (calculam-se sempre, no _prepareBuild) e o if de dentro continua a cadeia.
            final els = cur;
            if (els is Block &&
                els.statements.isNotEmpty &&
                els.statements.last is IfStatement &&
                els.statements.take(els.statements.length - 1).every((x) => x is VariableDeclarationStatement)) {
              hoist.addAll(els.statements.take(els.statements.length - 1).cast<VariableDeclarationStatement>());
              cur = els.statements.last;
              continue;
            }
            if (cur is IfStatement) {
              final a = branchAssign(cur.thenStatement);
              final ex = a is ExpressionStatement ? a.expression : null;
              if (ex is AssignmentExpression && ex.leftHandSide is SimpleIdentifier) {
                final name = (ex.leftHandSide as SimpleIdentifier).name;
                target ??= name;
                ok = target == name && widgetVars.containsKey(name);
                chain.add((cur.expression, ex.rightHandSide));
              } else {
                ok = false;
              }
              cur = cur.elseStatement;
            } else {
              final a = branchAssign(cur);
              final ex = a is ExpressionStatement ? a.expression : null;
              if (ex is AssignmentExpression &&
                  ex.leftHandSide is SimpleIdentifier &&
                  (ex.leftHandSide as SimpleIdentifier).name == target) {
                chain.add((null, ex.rightHandSide));
              } else {
                ok = false;
              }
              cur = null;
            }
          }
          if (ok && target != null) {
            final dflt = widgetVars[target];
            if (chain.last.$1 != null && dflt != null) chain.add((null, dflt));
            branchVars[target] = chain;
            final self = RegExp('(?<![\\w.\$])${RegExp.escape(target)}(?![\\w])');
            if (dflt != null && chain.any((c) => c.$2 != dflt && self.hasMatch(text(c.$2)))) {
              selfWrapped[target] = dflt;
            }
            consumed.add(s);
            if (hoist.isNotEmpty) hoisted[s] = hoist;
            continue;
          }
          // if (c) return X;  (return antecipado)
          final t = s.thenStatement;
          final ret = t is ReturnStatement ? t : (t is Block && t.statements.length == 1 ? t.statements.single : null);
          if (s.elseStatement == null && ret is ReturnStatement && ret.expression != null) {
            final x = ret.expression!;
            // O ecrã que se embrulha a si mesmo no próprio DefaultTabController (ver
            // _selfWrapper): converte-se o resto do build, e os hosts levam o controlador à
            // volta. Só esse: um Theme, um Padding ou um Directionality também mudam os
            // componentes nativos, que não os recebem; ficam como estavam (o ramo num host). Com
            // páginas (TabBarView) também, porque os títulos das abas vêm do caso do
            // DefaultTabController. (Os cartões e as molduras, conversores à parte, não o recebem:
            // uma TabBar sem controller dentro de um cartão ficava sem ele.)
            final wrapCode = _call(x)?.$1 == 'DefaultTabController' ? _selfWrapper(x) : null;
            if (wrapCode != null && _hostWrap == null && !text(root).contains('TabBarView')) {
              _hostWrap = wrapCode;
              consumed.add(s);
              continue;
            }
            final xs = _call(x);
            // Se o antecipado também é um Scaffold (ou uma moldura da app), conta o body dele,
            // quando o build acaba num (a barra do formulário mostra o título). Se acaba noutra
            // coisa (uma página da app), fica inteiro: a AppBar dele dá o título (o "Avisos" do
            // detalhe de um aviso a carregar ou retirado perdia-se).
            final rc = _call(root);
            final rootScaffold = rc?.$1 == 'Scaffold' || _isFrame(rc);
            final early_ = xs != null && (xs.$1 == 'Scaffold' || _isFrame(xs));
            early.add((s.expression, early_ && rootScaffold ? (_named(xs.$3, 'body') ?? x) : x));
            earlyConds.add(text(s.expression));
            if (fonte(s.expression, _Grau.escopo, onde: 'return antecipado', avisa: false) == null) earlyRefused = true;
            consumed.add(s);
          }
        }
      }
      // Uma List<Widget> que nenhuma cadeia de ifs escolhe (children = [...]; depois mudada
      // por código): fica como estava, uma variável do build.
      for (final e in listDecls.entries) {
        if (!branchVars.containsKey(e.key)) {
          consumed.remove(e.value);
          widgetVars.remove(e.key);
        }
      }
      // Variáveis Widget sem ifs que as escolham: ficam com o valor por omissão, se houver.
      for (final e in widgetVars.entries) {
        if (!branchVars.containsKey(e.key) && e.value != null) branchVars[e.key] = [(null, e.value!)];
      }
    }
    // `PopScope(canPop: false, onPopInvokedWithResult: (didPop, r) { if (!didPop) X; }, child:
    // Scaffold(…))` (os ecrãs do compass_app): a página é o Scaffold, e o X vai para o OnCloseQuery
    // do formulário, que o Voltar do sistema chama antes de fechar (com canClose = false, fica).
    // Os embrulhos de estado à raiz do build (BlocProvider, MultiProvider, BlocListener…, uns dentro
    // dos outros): o código deles vai para o buildAround, por fora da página, e a página é o filho
    // (L2 das bibliotecas de estado; ver [_wrapAround]). Só à raiz: um embrulho mais abaixo (num ramo,
    // numa coluna, numa aba) mudava de alcance se subisse, e fica no host como antes.
    while (early.isEmpty && !isFrame) {
      final w = _call(root);
      if (w == null || !_stateWrappers.contains(w.$1) || (w.$2 != null && w.$2 != 'value')) break;
      final inner = _named(w.$3, 'child');
      // (o filho que é uma classe deste ficheiro, a Page que embrulha o seu XView, fica no host: o XView
      // tem o seu formulário, e convertido no lugar perdia os campos da lista de inicialização e o
      // WidgetsBindingObserver; o portão de 06bb6cb, io_flip e news)
      final ic = inner == null ? null : _call(inner);
      // (e o XView/XPage/XScreen de outro ficheiro: o mesmo padrão Page→View, o HomeView do news)
      if (ic != null &&
          (RegExp('\\bclass\\s+${RegExp.escape(ic.$1)}\\b').hasMatch(src) ||
              RegExp(r'^_?[A-Z]\w*(View|Page|Screen)$').hasMatch(ic.$1))) {
        break;
      }
      if (!_wrapAround(root, w.$1, inner)) break;
      _blocTypes.addAll(_providedBlocs(w.$1, root));
      root = inner!;
    }
    final pop = _call(root);
    if (pop != null && pop.$1 == 'PopScope' && pop.$2 == null && early.isEmpty && !isFrame) {
      final query = _popScopeQuery(pop.$3);
      final inner = _named(pop.$3, 'child');
      if (query != null && inner != null && _call(inner)?.$1 == 'Scaffold') {
        _popQuery = query;
        root = inner;
      }
    }
    // Um widget à volta do Scaffold, só com o `child:` (`UnsplashNotice(child: Scaffold(…))`, o
    // desktop_photo_search): a página é o Scaffold (a barra de título, o botão flutuante, o corpo).
    // Sem isto perdia-se tudo isso; o widget de fora sai, com a nota.
    final wrap = _call(root);
    final wrapped = wrap == null ? null : _named(wrap.$3, 'child');
    // (só sem returns antecipados, que já foram lidos com a raiz de fora; e não um widget de que o
    // Scaffold pode depender ou que muda o que ele faz: um Provider, um tema, um IgnorePointer…)
    if (wrap != null &&
        early.isEmpty &&
        !RegExp(
          r'Provider|Theme|Scope|Inherited|Notifier|Listener|Consumer|Builder|Pointer|Localizations|Directionality|MediaQuery',
        ).hasMatch(wrap.$1) &&
        wrap.$1 != 'Scaffold' &&
        !_isFrame(wrap) &&
        wrapped != null &&
        _call(wrapped)?.$1 == 'Scaffold' &&
        wrap.$3.arguments.every((x) => x is NamedArgument && const {'key', 'child'}.contains(x.name.lexeme))) {
      todos.add(
        'O `${wrap.$1}` à volta do Scaffold ficou de fora: a página é o Scaffold de dentro. Se ele fazia mais do '
        'que embrulhar (um aviso, um tema, um Provider), põe isso no formulário.',
      );
      root = wrapped;
    }
    final app = early.isEmpty && !isFrame && identical(root.unParenthesized, _buildRootExpr)
        ? _homeMaterial(root.unParenthesized) ?? _homeCupertino(root.unParenthesized) : null;
    if (app != null && app.motivo == null) {
      aroundCode.add(app.moldura);
      if (app.corpoOriginal == _CorpoDeScaffold.cupertino) props.remove('Color');
      converted++;
      root = app.home;
    }
    var body = root;
    final sc = _call(root);
    final paginaComSeletor = !isFrame && app == null && early.isEmpty && sc != null &&
            sc.$1 == 'CupertinoPageScaffold' && sc.$2 == null
        ? _paginaCupertinoComSeletor(root, sc.$3, props, children)
        : null;
    // Um widget que é um diálogo (o build devolve um AlertDialog ou um Dialog): um formulário em
    // modo de diálogo. Com DialogAutoHeight o showModal dá-lhe a altura do conteúdo e põe o
    // Caption como título; o conteúdo fica num painel alClient e os botões numa linha alBottom,
    // encostados ao fim. O que esse modo não cobre fica como estava (a raiz num host), com a razão.
    var isDialog = false;
    if (sc != null && sc.$2 == null && (sc.$1 == 'AlertDialog' || sc.$1 == 'Dialog') && early.isEmpty && !isFrame) {
      final named = {for (final n in sc.$3.arguments.whereType<NamedArgument>()) n.name.lexeme: n.argumentExpression};
      const cosmetic = {
        'key', 'contentPadding', 'actionsPadding', 'titlePadding', 'insetPadding', 'shape', 'backgroundColor', //
        'elevation', 'clipBehavior', 'surfaceTintColor', 'shadowColor', 'titleTextStyle', 'contentTextStyle',
        'buttonPadding', 'semanticLabel', 'alignment',
      };
      final own = sc.$1 == 'AlertDialog' ? const {'title', 'content', 'actions', 'actionsAlignment'} : const {'child'};
      final extra = named.keys.where((k) => !cosmetic.contains(k) && !own.contains(k)).toList();
      final title = named['title'];
      final tc = title == null ? null : _call(title);
      final actions = named['actions'];
      final content = named['content'] ?? named['child'];
      final String? why;
      if (named.length != sc.$3.arguments.length || extra.isNotEmpty) {
        why = 'o formulário em modo de diálogo não tem `${extra.firstOrNull ?? 'um argumento sem nome'}`';
      } else if (title != null && (tc == null || tc.$1 != 'Text' || tc.$2 != null)) {
        why = 'o título não é um texto';
      } else if (actions != null && actions is! ListLiteral) {
        why = 'os botões não estão escritos no sítio';
      } else if (content == null && actions == null) {
        why = 'não tem conteúdo nem botões';
      } else if (!_hostable(root)) {
        why = 'usa uma variável do build que virou componentes';
      } else {
        why = null;
      }
      if (why != null) {
        todos.add('Este ecrã é um diálogo (`${sc.$1}`) e ficou em código copiado: $why.');
      } else {
        isDialog = true;
        converted++;
        props['DialogAutoHeight'] = true;
        // Sem largura nenhuma no conteúdo (nem width: nem constraints: no widget de cima), o
        // AlertDialog do Flutter fica com a do conteúdo, entre 280 e 560: DialogContentWidth, do lote
        // m4m7 do Produto. Com uma largura (um SizedBox com double.maxFinite, uma constante, um
        // ConstrainedBox), fica como estava: com dúvida, não.
        if (sc.$1 == 'AlertDialog') {
          final top = content == null ? null : _call(content);
          final sized =
              top != null &&
              (const {'ConstrainedBox', 'LimitedBox', 'FractionallySizedBox', 'UnconstrainedBox'}.contains(top.$1) ||
                  _named(top.$3, 'width') != null ||
                  _named(top.$3, 'constraints') != null);
          if (!sized) props['DialogContentWidth'] = true;
        }
        if (tc != null) {
          converted++;
          final te = _positional(tc.$3, 0);
          final lit = _string(te);
          props['TitleBar'] = true;
          props['Caption'] = lit ?? '';
          if (lit == null && te != null) { if (fonte(te, _Grau.escopo, onde: 'caption') case final cod?) updates.add('caption = $cod;'); }
        }
        if (content != null) {
          var m = conv(content);
          var mp = m['props']! as Map<String, Object?>;
          // SizedBox(width: 460, child: …) à volta do conteúdo: é a largura do diálogo (mais as
          // margens de 24 de cada lado, num AlertDialog).
          final margin = sc.$1 == 'AlertDialog' ? 24 : 0;
          final cw = _call(content);
          final w = cw != null && cw.$1 == 'SizedBox' && cw.$2 == null ? _number(_named(cw.$3, 'width')) : null;
          if (w != null) props['Width'] = w + 2 * margin;
          final flows = (m['type'] == 'TFlowPanel' && mp['Direction'] != 'fdRow') || m['type'] == 'TScrollBox';
          if (!flows || (margin > 0 && (mp['Padding'] ?? 0) != 0)) {
            m = {
              'type': 'TFlowPanel',
              'name': unique('Conteudo'),
              'props': <String, Object?>{'Padding': 0, 'AlignItems': 'faStretch', 'Width': 360},
              'children': [m],
            };
            mp = m['props']! as Map<String, Object?>;
          }
          if (margin > 0) mp['Padding'] = margin;
          // (o contentPadding do AlertDialog do Material 3 com título: 16 em cima e 24 dos lados e
          // em baixo; a linha dos botões não tem margem em cima)
          if (margin > 0 && named['title'] != null) mp['PaddingTop'] = 16;
          mp['Align'] = 'alClient';
          children.add(m);
        }
        if (actions is ListLiteral && actions.elements.isNotEmpty) {
          converted++;
          final ap = <String, Object?>{
            'Direction': 'fdRow',
            'Align': 'alBottom',
            'Padding': 8,
            'AlignItems': 'faStretch',
            'Width': 360,
            // A altura dos botões (48 com a área de toque) e a margem: no showModal a linha mede
            // os botões, mas aberto como página (form.widget()) um painel alBottom usa o Height,
            // e o de omissão espremia-os em 9 px.
            'Height': 64,
            // (o actionsPadding do AlertDialog do Material 3: 24 dos lados e em baixo, 0 em cima;
            // com os 40 dos botões dá os mesmos 64)
            if (sc.$1 == 'AlertDialog') ...{'Padding': 24, 'PaddingTop': 0},
          };
          switch (_enumValue(named['actionsAlignment'])) {
            case 'start':
              break;
            case 'center':
              ap['Justify'] = 'fjCenter';
            case 'spaceBetween':
              ap['Justify'] = 'fjSpaceBetween';
            default:
              ap['Justify'] = 'fjEnd'; // o de um AlertDialog
          }
          final kids = _children(actions, true, ap);
          ap['Gap'] = 8;
          children.add({'type': 'TFlowPanel', 'name': unique('Botoes'), 'props': ap, 'children': kids});
        }
        todos.add(
          'Este ecrã era um diálogo (`${sc.$1}`): o formulário abre-se com `await $topFormClass().showModal()`, que '
          'devolve o que o `close(valor)` recebeu. Quem o abria com `showDialog(…, builder: (_) => …)` continua a '
          'abrir o widget original até trocares.',
        );
      }
    }
    final hostBadgeBar = sc != null && sc.$1 == 'Scaffold' && appBarBadgeNeedsHost(_named(sc.$3, 'appBar'));
    final paginaRodape = !isFrame && app == null && early.isEmpty && sc != null && sc.$1 == 'Scaffold' && sc.$2 == null
        ? _paginaComRodape(root, sc.$3, children)
        : null;
    if (isDialog || paginaRodape != null) {
      // O diálogo ou a página com rodapé já tem o corpo preparado.
    } else if (!hostBadgeBar && sc != null && (sc.$1 == 'Scaffold' || _isFrame(sc))) {
      converted++;
      // (uma moldura da app: o título, as ações e o corpo vêm dos argumentos dela)
      final frame = sc.$1 != 'Scaffold';
      final appBarArg = frame ? null : _named(sc.$3, 'appBar');
      // (a barra guardada numa variável do build, `final appBar = AppBar(…)`: conta o valor)
      final appBar = appBarArg is SimpleIdentifier ? (localWidgets[appBarArg.name] ?? appBarArg) : appBarArg;
      final ab = appBar == null ? null : _call(appBar);
      if (frame || (ab != null && ab.$1 == 'AppBar')) {
        props['TitleBar'] = true;
        // A AppBar do Flutter tem 56 de altura (ou o `toolbarHeight`); a de um formulário, 44
        // por omissão: sem isto o conteúdo começava 12 px acima do original.
        final barHeight = (ab == null ? null : _number(_named(ab.$3, 'toolbarHeight'))) ?? 56;
        props['TitleBarHeight'] = barHeight == barHeight.truncateToDouble() ? barHeight.toInt() : barHeight;
        final title = frame ? _named(sc.$3, 'title') : _named(ab!.$3, 'title');
        final t = title == null || frame ? null : _call(title);
        final s = frame ? _string(title) : (t != null && t.$1 == 'Text' ? _string(_positional(t.$3, 0)) : null);
        props['Caption'] = s ?? '';
        // (um título que é um widget e não um texto, `AppLogo.dark()`: o Caption é uma String; fica sem
        // título, com a nota; era o `caption = AppLogo.dark();` do HomeView do news)
        if (!frame && t != null && t.$1 != 'Text') {
          todos.add(
            'O título da AppBar é um widget (${_Fonte._notaSegura(text(title!))}), não um texto: a barra do '
            'formulário ficou sem título. Põe o texto no Caption, ou o widget num TWidgetHost no corpo.',
          );
        } else if (s == null && title != null) {
          // Com returns antecipados antes (`if (book == null) return …`), o título só se calcula
          // quando nenhum deles saiu: `book!.title` fora da guarda rebentava ao abrir.
          final guard = earlyConds.isEmpty ? '' : 'if (${earlyConds.map((c) => '!($c)').join(' && ')}) ';
          final titulo = t != null && t.$1 == 'Text' ? _positional(t.$3, 0)! : title;
          if (!earlyRefused) {
            if (fonte(titulo, _Grau.escopo, onde: 'caption') case final cod?) updates.add('${guard}caption = $cod;');
          }
        }
        // As actions: cada IconButton (e o botão de um menu, que também vira TIconButton) vai para
        // a barra de título com InTitleBar, pela ordem. O que não for um botão de ícone fica de
        // fora, com a nota.
        // O leading: um IconButton escrito, ou (sem leading) o botão da gaveta quando há drawer
        // (no Scaffold, ou na moldura da app: "<widget>#drawer"). Vai para a esquerda da barra
        // (TitleBarSide = tsLeading). O runtime não tem gaveta: o botão fica, com a nota.
        final leading = frame ? null : _named(ab!.$3, 'leading');
        final lc = leading == null ? null : _call(leading);
        final hasDrawer = frame ? cardWidgets['${sc.$1}#drawer'] == 1 : _named(sc.$3, 'drawer') != null;
        if (lc != null && lc.$1 == 'IconButton') {
          final m = conv(leading!);
          if (m['type'] == 'TIconButton') {
            (m['props']! as Map)
              ..['InTitleBar'] = true
              ..['TitleBarSide'] = 'tsLeading';
            children.add(m);
          }
        } else if ((leading == null || leadingOpensDrawer(leading)) && !frame && _drawerOf(_named(sc.$3, 'drawer')) != null) {
          // (o botão do menu num Builder, `Scaffold.of(context).openDrawer()`, é o mesmo: m4-importador-1-2-24)
          // A gaveta do Scaffold é um TDrawer: o runtime põe o botão do menu na barra e abre-a.
          // (m4-importador-1-1-13)
          children.add(_drawerOf(_named(sc.$3, 'drawer'))!);
        } else if (leading == null && hasDrawer) {
          converted++;
          children.add({
            'type': 'TIconButton',
            'name': unique('BtnMenu', bare: true),
            'props': <String, Object?>{
              'Icon': 'menu',
              'Hint': 'Abrir o menu de navegação',
              'InTitleBar': true,
              'TitleBarSide': 'tsLeading',
            },
          });
          todos.add(
            'O drawer (a gaveta do lado) não foi convertido: o botão do menu ficou na barra de título, sem o '
            'abrir. Liga o OnClick do BtnMenu a um formulário ou a um TPopupMenu com os destinos.',
          );
        }
        final actions = frame ? _named(sc.$3, 'actions') : _named(ab!.$3, 'actions');
        // A barra das abas por baixo do título (`bottom: TabBar(controller: _tabs, tabs: […])`)
        // sem páginas no ecrã (vêm por rota: o `onTap` ou o listener do controller muda a página):
        // fica num host no topo, com o controller e os eventos dela, e a altura da TabBar do
        // Material 3 (72 com ícone e texto, 48 com um só). Perdia-se, com os rótulos das abas (o
        // FormBooks do navigation_and_routing). (Com TabBarView, a regra do TPageControl.)
        final bottom = frame ? null : _named(ab!.$3, 'bottom');
        final bc = bottom == null ? null : _call(bottom);
        final pagesHere = text(_named(sc.$3, 'body') ?? bottom ?? root).contains('TabBarView');
        // (sem controller, só quando o ecrã se embrulha no próprio DefaultTabController: o host
        // leva-o à volta)
        if (bc != null &&
            bc.$1 == 'TabBar' &&
            bc.$2 == null &&
            (_named(bc.$3, 'controller') != null || _hostWrap != null) &&
            !pagesHere) {
          final tabs = _named(bc.$3, 'tabs');
          final both =
              tabs is ListLiteral &&
              tabs.elements.any((t) {
                final c = t is Expression ? _call(t) : null;
                return c != null && _named(c.$3, 'text') != null && _named(c.$3, 'icon') != null;
              });
          if (_tabBarFits(bc.$3)) {
            // (com o controller do ecrã e abas escritas: as abas do TPageControl, no topo)
            final tp = _tabsOnly(bc.$3);
            (tp['props']! as Map<String, Object?>)['Align'] = 'alTop';
            children.add(tp);
          } else {
            final hb = host(bottom!);
            (hb['props']! as Map<String, Object?>)
              ..['Align'] = 'alTop'
              ..['Height'] = both ? 72 : 48;
            children.add(hb);
          }
        } else if (bc != null && bc.$1 == 'PreferredSize' && bc.$2 == null) {
          // Um `bottom` que não é a TabBar: o PreferredSize com a altura escrita (`Size.fromHeight(50)`) e um filho (a
          // linha dos rádios do two_dimensional_scrollables/table_explorer e tree_explorer) fica por baixo da barra, com
          // essa altura. Perdia-se sem nota: «texto em falta» e o conteúdo 50 acima (m4-importador-1-3-40).
          final ps = _call(_named(bc.$3, 'preferredSize') ?? bottom!);
          final h = ps != null && ps.$1 == 'Size' && ps.$2 == 'fromHeight' ? _numC(_positional(ps.$3, 0)) : null;
          final pChild = _named(bc.$3, 'child');
          if (h != null && pChild != null) {
            final pm = conv(pChild);
            (pm['props']! as Map<String, Object?>)
              ..['Align'] = 'alTop'
              ..['Height'] = _whole(h)
              ..['AutoSize'] = false;
            children.add(pm);
          }
        }
        if (actions is ListLiteral) {
          children.addAll(_barButtons(actions));
        } else if (actions != null) {
          todos.add('As actions da AppBar não são uma lista escrita no sítio: não foram convertidas.');
        }
      } else if (appBar != null) {
        todos.add('A appBar não era uma AppBar simples: não foi convertida.');
      }
      final bg = color(_named(sc.$3, 'backgroundColor'));
      if (bg != null) props['Color'] = bg;
      final bottomArg = _named(sc.$3, 'bottomNavigationBar');
      var bottom = _bottomBar(bottomArg);
      // Uma NavigationBar que não se converte num TNavigationBar (os destinos vêm de um `for`
      // sobre uma lista da classe: o AppShell de um projeto real) vai para um host no fundo, com os
      // ícones e os rótulos (perdia-se inteira: 10 textos em falta na medida).
      if (bottom == null && bottomArg != null && _call(bottomArg)?.$1 == 'NavigationBar' && _hostable(bottomArg)) {
        bottom = host(bottomArg);
        (bottom['props']! as Map<String, Object?>)['Height'] = 80;
      }
      if (bottom != null) {
        (bottom['props']! as Map<String, Object?>)['Align'] = 'alBottom';
        children.add(bottom);
      }
      // A gaveta de um Scaffold sem barra de título: o TDrawer também (abre-se a deslizar ou em
      // código, drawer1.open()). (Com a barra já entrou, com o botão do menu.)
      final drawerExpr = _named(sc.$3, 'drawer');
      if (props['TitleBar'] != true && !children.any((k) => k['type'] == 'TDrawer')) {
        if (_drawerOf(drawerExpr) case final d?) children.add(d);
      }
      // O runtime põe a gaveta em endDrawer e trata do botão da AppBar pelo Side.
      final endDrawer = frame ? null : _named(sc.$3, 'endDrawer');
      if (endDrawer != null && endDrawer is! NullLiteral) {
        final drawer = _drawerOf(endDrawer);
        if (drawer != null) {
          (drawer['props']! as Map<String, Object?>)['Side'] = 'dsEnd';
          children.add(drawer);
        } else {
          todos.add('O endDrawer do Scaffold não foi convertido em TDrawer: não foi possível identificar a gaveta.');
        }
      }
      for (final extra in ['drawer', 'bottomNavigationBar', 'bottomSheet']) {
        // (a gaveta com barra de título já tem a nota do botão do menu; a que é um TDrawer não
        // precisa de nota)
        if (_named(sc.$3, extra) != null &&
            !(extra == 'bottomNavigationBar' && bottom != null) &&
            !(extra == 'drawer' && (props['TitleBar'] == true || _drawerOf(drawerExpr) != null))) {
          todos.add('O $extra do Scaffold não foi convertido (TNavigationBar/TFormHost).');
        }
      }
      final fab = _named(sc.$3, 'floatingActionButton');
      if (fab != null) {
        final m = conv(fab);
        var centredFab = false;
        // Sem addAll: as props de um host vêm num Map<String, Object>, que não aceita um Map<String, Object?>.
        final fabProps = m['props']! as Map;
        if (m['type'] == 'TFlowPanel') {
          // `cond ? null : FloatingActionButton(…)` vira um painel de estados (um ramo vazio e
          // o botão). Posto à mão no formulário, o painel fica com a altura de omissão (25) e o
          // botão, quando aparece, transborda; e com os 360 de largura saía pela direita. Leva
          // o tamanho de um botão flutuante, no canto, com o botão encostado à direita.
          fabProps['Width'] = 240;
          fabProps['Height'] = 56;
          fabProps['AlignItems'] = 'faEnd';
          fabProps['Left'] = 144;
          fabProps['Top'] = bottom != null ? 648 : 728;
        } else if (m['type'] == 'TWidgetHost') {
          // Um botão flutuante num host (`floatingActionButton: fab`, uma variável com uma
          // condição): o .extended tem texto e é mais largo do que os 120 de omissão; em Left 320
          // saía pela direita (o "Novo atendimento" do AppShell de um projeto real, x 423). Leva o
          // tamanho de um botão flutuante com texto, no canto, com o botão encostado à direita.
          fabProps
            ..['Width'] = 240
            ..['Height'] = 56
            ..['Left'] = 144
            ..['Top'] = bottom != null ? 648 : 728;
          final h = '${lowerFirst(m['name']! as String)}.builder = (context) => ';
          final i = createLines.indexWhere((l) => l.startsWith(h));
          if (i >= 0 && createLines[i].endsWith(';')) {
            final code = createLines[i].substring(h.length, createLines[i].length - 1);
            createLines[i] = '${h}Align(alignment: Alignment.bottomRight, child: $code);';
          }
        } else if (m['type'] == 'TButton' && '${fabProps['Style']}'.startsWith('bsFab')) {
          // O botão flutuante do runtime desenha-se com o tamanho dele no canto de baixo à
          // direita da caixa: a caixa fica a 16 das margens do formulário (400 × 800), por cima
          // da barra de navegação de baixo (80), onde o Flutter o põe. Um .extended alarga-se
          // para a esquerda, com o texto.
          final w = fabProps['Width']! as num, h = fabProps['Height']! as num;
          fabProps['Left'] = 400 - 16 - w;
          fabProps['Top'] = 800 - 16 - h - (bottom != null ? 80 : 0);
          // O floatingActionButtonLocation (m4-importador-1-3-18): ao centro (center*), sem âncora na
          // horizontal (o runtime mantém-no ao centro quando a janela muda); pousado na barra de baixo
          // (*Docked, com bottomNavigationBar: o centro do botão no topo da barra de 80). O
          // FormScaffoldExample3 do material_ui (centerDocked) ia para o canto: x +156, y −44.
          final onde = _enumValue(_named(sc.$3, 'floatingActionButtonLocation'));
          if (onde == 'centerFloat' || onde == 'centerDocked') {
            fabProps['Left'] = (400 - w) / 2 == ((400 - w) / 2).roundToDouble() ? (400 - w) ~/ 2 : (400 - w) / 2;
            centredFab = true;
          }
          if (bottom != null && (onde == 'centerDocked' || onde == 'endDocked')) {
            final t = 800 - 80 - h / 2;
            fabProps['Top'] = t == t.roundToDouble() ? t.round() : t;
          }
        } else {
          fabProps['Left'] = 320;
          fabProps['Top'] = 700;
        }
        fabProps['Anchors'] = centredFab ? ['akBottom'] : ['akRight', 'akBottom'];
        children.add(m);
      }
      body = _named(sc.$3, 'body') ?? root;
      if (identical(body, root)) {
        todos.add('O Scaffold não tinha body.');
        body = root;
      }
    } else if (sc != null && sc.$2 == null && sc.$1 == 'CupertinoPageScaffold' && _named(sc.$3, 'child') != null &&
        paginaComSeletor == null) {
      // A página do iOS (m4-importador-1-1-14): o formulário com PageStyle = psCupertino, a
      // CupertinoNavigationBar do runtime (o título ao meio, o "voltar" sozinho) e o `child:` como
      // corpo. Antes ficava inteira num host (os 286 nós do cupertino_gallery).
      converted++;
      props['PageStyle'] = 'psCupertino';
      final fundo = _named(sc.$3, 'backgroundColor');
      if (fundo == null || fundo.unParenthesized is NullLiteral) {
        if (app?.corpoOriginal != _CorpoDeScaffold.cupertino && _fundoDoTemaCupertino(root)) props.remove('Color');
      } else if (color(fundo) case final bg?) {
        props['Color'] = bg;
      }
      final nb = _named(sc.$3, 'navigationBar');
      final nc = nb == null ? null : _call(nb);
      if (nc != null && nc.$1 == 'CupertinoNavigationBar') {
        converted++;
        props['TitleBar'] = true;
        final firstUpdate = updates.length;
        final middle = _named(nc.$3, 'middle');
        final mc = middle == null ? null : _call(middle);
        final isText = mc != null && mc.$1 == 'Text' && mc.$2 == null && _positional(mc.$3, 0) != null;
        final s = isText ? _string(_positional(mc.$3, 0)) : null;
        props['Caption'] = s ?? '';
        if (s == null && isText) {
          if (fonte(_positional(mc.$3, 0)!, _Grau.escopo, onde: 'caption') case final cod?) updates.add('caption = $cod;');
        } else if (s == null && middle != null) {
          todos.add('O título da barra do iOS não era um Text (${_Fonte._notaSegura(text(middle))}): ficou sem título.');
        }
        for (final side in ['leading', 'trailing']) {
          final x = _named(nc.$3, side);
          if (x == null) continue;
          final buttons = _iosBarButtons(x);
          if (buttons != null) {
            // (o leading vai para o lado esquerdo da barra: o TitleBarSide do TButton e do
            // TIconButton, do lote 6 do Produto; o trailing fica nas ações, a omissão)
            if (side == 'leading') buttons.forEach(_leadingSide);
            children.addAll(buttons);
          } else {
            todos.add('O $side da barra do iOS (${_Fonte._notaSegura(text(x))}) ficou de fora: põe-no na barra (InTitleBar).');
          }
        }
        // Com returns antecipados antes (`if (item == null) return …`), o título e os botões só se
        // atualizam quando nenhum deles saiu, como no Scaffold: `item!.name` fora rebentava ao abrir.
        if (earlyRefused) {
          updates.removeRange(firstUpdate, updates.length);
        } else if (earlyConds.isNotEmpty) {
          final guard = 'if (${earlyConds.map((c) => '!($c)').join(' && ')}) ';
          for (var i = firstUpdate; i < updates.length; i++) {
            updates[i] = '$guard${updates[i]}';
          }
        }
      } else if (nb != null) {
        todos.add('A barra da página do iOS (${_Fonte._notaSegura(text(nb))}) não se converteu: o formulário ficou sem barra.');
      }
      body = _named(sc.$3, 'child')!;
    }
    if (!isDialog && (paginaRodape != null || hostBadgeBar || !identical(body, root) || sc == null || sc.$1 != 'Scaffold')) {
      _pageBar = props['TitleBar'] == true;
      var m = paginaRodape ?? (app != null
          ? _corpoDaApp(app, body)
          : early.isEmpty ? paginaComSeletor ?? conv(body) : _branches([...early, (null, body)], hint: 'Pagina'));
      if (!isFrame && app == null && early.isEmpty && props['PageStyle'] == 'psCupertino') {
        m = _fundosDaSeccaoCupertino(root, body, m);
      }
      final mp = m['props']! as Map<String, Object?>;
      // A página é uma lista com um título grande (SliverAppBar.large): é o LargeTitle do
      // formulário, que encolhe ao deslizar. Com uma AppBar já lá, numa moldura ou com ramos
      // de estado, fica um texto parado (ver [_settleLargeTitles]).
      var large = m['_large'];
      var owner = m;
      // Com returns antecipados a página é um painel de estados: se o ramo que rola é o que traz o
      // título grande, ele vai para o formulário na mesma (os Avisos e o Detalhe de uma app real ficavam
      // sem a barra de 64 e com o título num texto parado).
      if (large == null && early.isNotEmpty && m['type'] == 'TFlowPanel') {
        for (final k in (m['children'] as List?)?.cast<Map<String, Object?>>() ?? const <Map<String, Object?>>[]) {
          if (k['_large'] is (String, Expression) && k['type'] == 'TScrollBox') {
            large = k['_large'];
            owner = k;
            break;
          }
        }
      }
      if (large is (String, Expression) && !isFrame && owner['type'] == 'TScrollBox' && props['TitleBar'] != true) {
        owner.remove('_large');
        final capExpr = _titleText(large.$2)!;
        props['TitleBar'] = true;
        props['LargeTitle'] = large.$1;
        props['Caption'] = _string(capExpr) ?? '';
        if (_string(capExpr) == null) { if (fonte(capExpr, _Grau.escopo, onde: 'caption') case final cod?) updates.add('caption = $cod;'); }
        // (os botões da barra da página: na barra do formulário, ao lado do título)
        final acts = owner.remove('_actions');
        if (acts is List<Map<String, Object?>>) children.addAll(acts);
      } else if (large is (String, Expression) && isFrame && !hostBar && owner['type'] == 'TScrollBox') {
        // Numa moldura, o ramo que rola com o título grande liga a barra do formulário onde ela está
        // (o título grande, que encolhe, e os botões dela) enquanto está à vista; os outros ramos
        // trazem a barra pequena deles (um texto) e desligam-na. Era um texto parado no topo e os
        // botões perdiam-se (o Detalhe do aviso de uma app real: −80 no título, sem o botão de partilhar).
        // Só se o formulário não tem barra própria ([hostBar]): uma barra dele não se desliga.
        owner.remove('_large');
        final capExpr = _titleText(large.$2)!;
        final shown = '${lowerFirst(owner['name']! as String)}.visible';
        updates
          ..add('$_formRef.titleBar = $shown;')
          ..add('$_formRef.largeTitle = $shown ? TLargeTitle.${large.$1} : TLargeTitle.ltNone;')
          ..addAll([
            if (fonte(capExpr, _Grau.escopo, onde: 'caption') case final cod?) 'if ($shown) $_formRef.caption = $cod;',
          ]);
        final acts = owner.remove('_actions');
        if (acts is List<Map<String, Object?>>) {
          for (final b in acts) {
            // (na moldura, como os do formulário: o runtime põe-nos na barra dele, só os visíveis)
            updates.add('${lowerFirst(b['name']! as String)}.visible = $shown;');
            children.add(b);
          }
        }
      }
      // Um botão como corpo inteiro da página (`Scaffold(body: TextButton(…))`): o body do
      // Scaffold tem restrições soltas, e o botão fica com o tamanho dele, em cima à esquerda.
      // alClient, enchia a página com o texto ao meio (o padroes/FormPick). Vai numa coluna que
      // enche, com o botão do tamanho do conteúdo (a disposição do formulário não lê o AutoSize).
      // (só se o body é o próprio botão: numa caixa com tamanho, o tamanho é o dela)
      // (também um SegmentedButton sozinho, o ecrã inteiro do material_3_demo/FormSingleChoice: com
      // a página toda, os segmentos iam para o meio, 476 abaixo; com FlutterMetrics tem o tamanho
      // dele, sem AutoSize)
      final bodyType = _call(body)?.$1;
      final loneMetrics = (m['type'] == 'TSegmentedButton' && bodyType == 'SegmentedButton') ||
          (m['type'] == 'TChip' && const {'Chip', 'ActionChip', 'FilterChip'}.contains(bodyType));
      // (e um ListTile que ficou na linha de TFlowPanel: com alClient enchia a página com o conteúdo
      // ao meio, 464 abaixo do original num projeto real FormLinkTile; vai em cima, com a altura dele)
      final materialTile = m['type'] == 'TListTile' && mp['Style'] != 'lsCupertino';
      final loneTile = (m['type'] == 'TFlowPanel' && bodyType == 'ListTile') ||
          (materialTile && const {'ListTile', 'RadioListTile', 'SwitchListTile', 'CheckboxListTile', 'RadioGroup', 'SizedBox'}
              .contains(bodyType));
      final loneButton =
          !isFrame &&
          early.isEmpty &&
          (loneMetrics ||
              loneTile ||
              m['type'] == 'TButton' &&
                  const {'TextButton', 'ElevatedButton', 'FilledButton', 'OutlinedButton'}.contains(bodyType));
      if (loneButton) {
        if (!loneMetrics && !loneTile) mp['AutoSize'] = true;
        final stretchTile = loneTile && (!materialTile || !mp.containsKey('Width'));
        children.insert(0, {
          'type': 'TFlowPanel',
          'name': unique('Pagina'),
          // (o ListTile tem a largura toda, como no Flutter; o botão fica com a dele)
          'props': {'Align': 'alClient', 'AlignItems': stretchTile ? 'faStretch' : 'faStart', 'Padding': 0, 'Gap': 0, 'AutoSize': false},
          'children': [m],
        });
      } else if (!isFrame) {
        mp['Align'] = 'alClient';
        if (identical(body, root) && _call(root)?.$1 == 'Card') _fillCardRow(m);
        // Painel de estados que É a página: cada ramo que é um contentor (lista, página,
        // host) ocupa o espaço todo (alClient, sem AutoSize), um de cada vez; numa coluna
        // com AutoSize, uma lista ou um CustomScrollView ficariam com altura infinita.
        _fillStates(m);
        if (mp.containsKey('AutoSize') && m['type'] != 'TWidgetHost') mp['AutoSize'] = false;
        if (m['type'] == 'TWidgetHost') mp['AutoSize'] = false;
      } else {
        // Numa moldura: enche quando a puserem num sítio que enche (uma aba), e fica do
        // tamanho do conteúdo numa lista (o runtime decide pela altura que o pai lhe dá).
        mp['Align'] = 'alClient';
        _fillSoft(m);
      }
      if (!loneButton) children.insert(0, m);
    }
    // Os menus dos botões com DropDownMenu são componentes do formulário (não visuais): saem
    // do botão onde a regra os deixou e vão para o fim, uns ao lado dos outros no desenho.
    final menus = <Map<String, Object?>>[];
    final railSlots = <Map<String, Object?>>[];
    void takeFormComponents(Map<String, Object?> n) {
      final slots = n.remove('_railSlots');
      if (slots is List<Map<String, Object?>>) railSlots.addAll(slots);
      final menu = n.remove('_menu');
      if (menu is Map<String, Object?>) {
        (menu['props']! as Map<String, Object?>).addAll({'Left': 8 + 40 * menus.length, 'Top': 8});
        menus.add(menu);
      }
      for (final k in (n['children'] as List?)?.cast<Map<String, Object?>>() ?? const <Map<String, Object?>>[]) {
        takeFormComponents(k);
      }
    }

    for (final c in children) {
      takeFormComponents(c);
    }
    children.addAll(menus);
    children.addAll(railSlots);
    _settleLargeTitles({'children': children});
    if (props['PageStyle'] == 'psCupertino') _cupertinoText(children);
    form['children'] = children;

    // ---- A unidade: campos e métodos do State, formCreate, formClose, eventos.
    final members = <String>[];
    // Membros privados vindos do State (campos, métodos, funções locais do build): só ficam
    // se o resto do formulário os usar (um _body que virou _bodyCard, um _email que virou
    // TEdit… saem). Texto do membro → nomes que declara.
    final removable = <String, Set<String>>{};
    void addMember(String code, Set<String> names) {
      members.add(code);
      if (names.isNotEmpty && names.every((n) => n.startsWith('_'))) removable[code] = names;
    }

    // O código do build() antes do return (final l10n = AppL10n.of(context); if …;
    // funções locais) passa para _prepareBuild(), pela mesma ordem; as variáveis
    // locais passam a campos, para os textos, os eventos e os hosts as verem.
    final prepare = <String>[];
    final buildMethod = cls.body.members
        .whereType<MethodDeclaration>()
        .where((m) => m.name.lexeme == 'build')
        .firstOrNull;
    final buildBody = buildMethod?.body;
    // Nomes que passam a campos do formulário: os que chocam com o TForm mudam de nome.
    final fieldNames = <String>{
      for (final f in cls.body.members.whereType<FieldDeclaration>())
        for (final v in f.fields.variables) v.name.lexeme,
    };
    final paramNames = <String>{
      if (widgetClass != null && widgetClass != cls)
        for (final f in widgetClass.body.members.whereType<FieldDeclaration>())
          for (final v in f.fields.variables) v.name.lexeme,
    };
    if (widgetClass != null && widgetClass != cls) {
      final ctor = widgetClass.body.members
          .whereType<ConstructorDeclaration>()
          .where((c) => c.name == null)
          .firstOrNull;
      final ps = ctor?.parameters.parameters ?? const <FormalParameter>[];
      if (ps.every((fp) => fp is FieldFormalParameter || fp is SuperFormalParameter)) {
        widgetCtor = (
          widgetClass.namePart.typeName.lexeme,
          [for (final fp in ps.whereType<FieldFormalParameter>()) (fp.isNamed, fp.name.lexeme)],
        );
      }
    }
    // Membros privados das classes públicas do ficheiro (ficam no original, que o formulário
    // só importa); os das classes privadas vêm copiados para a unidade e não contam.
    String memberName(ClassMember m) => switch (m) {
      MethodDeclaration() => m.name.lexeme,
      FieldDeclaration() => m.fields.variables.first.name.lexeme,
      _ => '',
    };
    final own = <String>{
      for (final c in local.values)
        if (c == cls || c == widgetClass || c.namePart.typeName.lexeme.startsWith('_'))
          for (final m in c.body.members)
            if (m is FieldDeclaration) ...m.fields.variables.map((v) => v.name.lexeme) else memberName(m),
    };
    final foreign = <String, String>{
      for (final c in local.values)
        if (c != cls && c != widgetClass && !c.namePart.typeName.lexeme.startsWith('_'))
          for (final m in c.body.members)
            for (final n in m is FieldDeclaration ? m.fields.variables.map((v) => v.name.lexeme) : [memberName(m)])
              if (n.startsWith('_') && !own.contains(n)) n: c.namePart.typeName.lexeme,
    };
    if (foreign.isNotEmpty) {
      final finder = _ForeignPrivateFinder(foreign);
      cls.accept(finder);
      final hits = finder.found.entries.toList()..sort((a, b) => b.key.length.compareTo(a.key.length));
      for (final h in hits) {
        foreignPrivate[text(h.key)] = (h.value, foreign[h.value]!);
      }
    }
    final buildNames = <String>{
      if (buildBody is BlockFunctionBody)
        for (final s in buildBody.block.statements.whereType<VariableDeclarationStatement>())
          for (final v in s.variables.variables) v.name.lexeme,
    };
    for (final n in {...fieldNames, ...paramNames, ...buildNames}) {
      if (formMembers.contains(n) && n != 'context' && n != 'mounted' && n != 'key') renames[n] = '${n}Value';
    }
    // Um parâmetro do widget e um campo do State com o mesmo nome. (Uma variável do build com o
    // nome do parâmetro, `final event = widget.event;`, já é o próprio campo: não se mexe.)
    if (widgetClass != null && widgetClass != cls) {
      final paramTypes = <String, String>{
        for (final f in widgetClass.body.members.whereType<FieldDeclaration>())
          for (final v in f.fields.variables) v.name.lexeme: f.fields.type == null ? 'dynamic' : text(f.fields.type!),
      };
      for (final f in cls.body.members.whereType<FieldDeclaration>()) {
        for (final v in f.fields.variables) {
          final n = v.name.lexeme;
          if (!paramTypes.containsKey(n)) continue;
          final same =
              f.fields.variables.length == 1 &&
              v.initializer == null &&
              !f.isStatic &&
              f.fields.type != null &&
              text(f.fields.type!) == paramTypes[n];
          (same ? mergedParams : paramClashes).add(n);
        }
      }
      if (paramClashes.isNotEmpty) {
        todos.add(
          'Parâmetros do widget com o nome de um campo do ecrã mudaram de nome: '
          '${paramClashes.map((n) => '`$n` → `${_paramField(n)}`').join(', ')}.',
        );
      }
    }
    if (renames.isNotEmpty) {
      todos.add(
        'Nomes que já existem no TForm foram renomeados: ${renames.entries.map((e) => '`${e.key}` → `${e.value}`').join(', ')}.',
      );
    }
    if (buildBody is BlockFunctionBody) {
      final stmts = buildBody.block.statements;
      final lastReturn = stmts.whereType<ReturnStatement>().lastOrNull;
      // O que vem depois de um `if (c) return …;` só corria com c falsa: no _prepareBuild fica
      // dentro de `if (!(c)) { … }` (senão `NoticeBody.fromJson(post.body)` corria com o post
      // ainda null, no ramo "não encontrado"). Marcas no prepare, juntadas em blocos no fim.
      const open = '\u0000ABRE:', close = '\u0000FECHA';
      String? openGuard;
      void closeGuard() {
        if (openGuard != null) prepare.add(close);
        openGuard = null;
      }

      for (final s in stmts) {
        if (identical(s, lastReturn)) break;
        final gx = earlyBefore[s]?.map((c) => '!($c)').join(' && ');
        if (gx != openGuard) {
          closeGuard();
          if (gx != null) {
            prepare.add('$open$gx');
            openGuard = gx;
          }
        }
        void buildVar(VariableDeclarationStatement s) {
          final declared = s.variables.type == null ? null : text(s.variables.type!);
          for (final v in s.variables.variables) {
            // Um widget numa variável que virou componentes onde era usado: não fica no código.
            if (inlinedWidgets.contains(v.name.lexeme)) continue;
            // Sem tipo escrito: o que se deduz do valor (String, ThemeData, Studies…), ou dynamic
            // (as de dentro de um else da cadeia de ifs deduzem-se aqui; anuláveis não).
            final inferred = declaredTypes[v.name.lexeme] ?? _inferType(v.initializer);
            final type =
                declared ??
                (inferred == null || inferred.endsWith('?') ? _resolvedNullable(v.initializer) : inferred) ??
                'dynamic';
            final nullable = type == 'dynamic' || type.endsWith('?');
            final n = v.name.lexeme;
            // Se o State já tem um campo com este nome, usa-se esse (não se declara outro).
            if (!fieldNames.contains(n) && !paramNames.contains(n)) {
              members.add('${nullable ? '' : 'late '}$type ${_rn(n)}; // era uma variável do build()');
            }
            final init = v.initializer;
            if (init != null) prepare.add(_promote('$n = ${text(init)};', const [], earlyBefore[s] ?? const []));
          }
        }

        if (consumed.contains(s)) {
          // Já virou painel de estados; as variáveis de dentro de um else dele ficam como campos.
          for (final h in hoisted[s] ?? const <VariableDeclarationStatement>[]) {
            buildVar(h);
          }
          continue;
        }
        if (s is VariableDeclarationStatement) {
          buildVar(s);
        } else if (s is PatternVariableDeclarationStatement) {
          // final (icon, key) = switch (status) {…};  → campos icon e key e, no _prepareBuild,
          // a atribuição com padrão `(icon, key) = …;` (os textos e os hosts veem-nos).
          final vars = <DeclaredVariablePattern>[];
          s.declaration.pattern.accept(_PatternVars(vars));
          // (`final Config(:continent, :guests) = config;` não diz os tipos: sabe-os o analisador)
          String typeOf(DeclaredVariablePattern v) {
            if (v.type != null) return text(v.type!);
            final rt = resolved.at(v.offset, v.end);
            if (rt == null) return 'dynamic';
            resolvedImports.addAll(resolved.imports[rt] ?? const {});
            return rt;
          }

          final names = {for (final v in vars) v.name.lexeme: typeOf(v)};
          final clash = names.keys.any((n) => fieldNames.contains(n) || paramNames.contains(n));
          if (vars.isEmpty || clash) {
            prepare.add(text(s));
          } else {
            for (final e in names.entries) {
              final nullable = e.value == 'dynamic' || e.value.endsWith('?');
              members.add('${nullable ? '' : 'late '}${e.value} ${_rn(e.key)}; // era uma variável do build()');
            }
            // Uma atribuição com padrão só aceita variáveis locais: o padrão declara locais com
            // outro nome (newIcon, newKey) e copiam-se para os campos.
            // final (icon, key) = …  →  final (newIcon, newKey) = …; icon = newIcon; key = newKey;
            // final (:name) = …  →  final (name: newName) = …
            final decl = s.declaration;
            var code = text(decl);
            final base = decl.offset;
            for (final v in vars.reversed) {
              final n = v.name.lexeme, fresh = 'new${upperFirst(n)}';
              final at = v.name.offset - base;
              // :name (atalho de campo) → name: newName
              var j = v.offset - base - 1;
              while (j >= 0 && code[j] == ' ') {
                j--;
              }
              var k = j - 1;
              while (k >= 0 && code[k] == ' ') {
                k--;
              }
              final shorthand = j >= 0 && code[j] == ':' && (k < 0 || !RegExp(r'\w').hasMatch(code[k]));
              code = code.replaceRange(at, at + n.length, fresh);
              if (shorthand) code = code.replaceRange(j, j + 1, '$n: ');
            }
            prepare.add(
              '$code;\n${[for (final v in vars) '${v.name.lexeme} = new${upperFirst(v.name.lexeme)};'].join('\n')}',
            );
          }
        } else if (s is FunctionDeclarationStatement) {
          addMember(adaptCode(text(s.functionDeclaration)), {s.functionDeclaration.name.lexeme});
        } else if (_returnsEarly(s)) {
          todos.add('O build() tinha um return antecipado que não foi convertido: ${_Fonte._notaSegura(text(s))}.');
        } else {
          // Depois de `if (x == null) return …;` o Dart promovia o x; num campo, `x!`.
          prepare.add(_promote(text(s), const [], earlyBefore[s] ?? const []));
        }
      }
      closeGuard();
      // As marcas → `if (!(c)) { … }` (blocos vazios saem).
      final merged = <String>[];
      List<String>? inside;
      String? cond;
      for (final l in prepare) {
        if (l.startsWith(open)) {
          cond = l.substring(open.length);
          inside = [];
        } else if (l == close) {
          if (inside != null && inside.isNotEmpty) merged.add('if ($cond) {\n  ${_block(inside)}\n}');
          inside = null;
        } else {
          (inside ?? merged).add(l);
        }
      }
      prepare
        ..clear()
        ..addAll(merged);
    }
    var initBody = '', disposeBody = '', depsBody = '';
    for (final m in cls.body.members) {
      if (m is FieldDeclaration) {
        final f = m.fields;
        if (!m.isStatic && f.isFinal && !f.isLate && f.variables.every((v) => v.initializer == null)) {
          // Parâmetro do widget (final x;): no formulário não há construtor que lhe dê valor.
          final type = f.type == null ? 'dynamic' : text(f.type!);
          final defaults = isFrame ? const <String, String>{} : _ctorDefaults(cls);
          for (final v in f.variables) {
            members.add(_paramDecl(type, _rn(v.name.lexeme), defaults[v.name.lexeme], isFrame));
          }
          continue;
        }
        // O campo que só repetia um parâmetro do widget: fica o parâmetro.
        if (f.variables.every((v) => mergedParams.contains(v.name.lexeme))) continue;
        addMember(adaptCode(_unwatch(text(m))), {for (final v in f.variables) v.name.lexeme});
      } else if (m is MethodDeclaration) {
        final n = m.name.lexeme;
        final b = m.body;
        String inner() => b is BlockFunctionBody ? text(b.block).substring(1, text(b.block).length - 1).trim() : '';
        if (n == 'build') continue;
        if (n == 'initState') {
          initBody = inner().replaceAll(RegExp(r'super\.initState\(\);\s*'), '');
        } else if (n == 'dispose') {
          disposeBody = inner().replaceAll(RegExp(r'super\.dispose\(\);\s*'), '');
        } else if (n == 'didChangeDependencies' && inner().isNotEmpty) {
          // O OnCreate do formulário corre no primeiro didChangeDependencies da página (já com
          // Theme.of(context), Directionality.of(context)…): o corpo vai para lá, a seguir ao do
          // initState. Em comentário, os campos `late` que ele enchia ficavam por encher.
          depsBody = inner().replaceAll(RegExp(r'super\.didChangeDependencies\(\);\s*'), '');
          todos.add(
            'O didChangeDependencies() passou para o formCreate: corre uma vez, ao abrir (não volta a correr '
            'quando muda o tema, a língua ou outra coisa de que ele dependia).',
          );
        } else if (n == 'didChangeDependencies' || n == 'didUpdateWidget') {
          todos.add('O $n() não tem equivalente direto: revê-o (está como comentário).');
          members.add('// ${text(m).replaceAll('\n', '\n  // ')}');
        } else {
          addMember(adaptCode(_unwatch(text(m))).replaceAll(RegExp(r'^@override\s*'), ''), {n});
        }
      }
    }
    // Os parâmetros do StatefulWidget (widget.x) passam a campos do formulário.
    final params = <String>[];
    if (widgetClass != null && widgetClass != cls) {
      for (final f in widgetClass.body.members.whereType<FieldDeclaration>()) {
        // (as constantes `static` da classe não são parâmetros: o State lê-as pela classe
        // original, `NewsTab.title`; viravam campos `late` sem tipo que ninguém usava)
        if (f.isStatic) continue;
        final type = f.fields.type == null ? 'dynamic' : text(f.fields.type!);
        final defaults = isFrame ? const <String, String>{} : _ctorDefaults(widgetClass);
        for (final v in f.fields.variables) {
          if (v.name.lexeme == 'key') continue;
          params.add('  ${_paramDecl(type, _paramField(v.name.lexeme), defaults[v.name.lexeme], isFrame)}');
        }
      }
      if (params.isNotEmpty) {
        todos.add('Os parâmetros do widget passaram a campos `late` do formulário: dá-lhes valor antes de o mostrar.');
      }
      // Getters e métodos do widget que o State usava por `widget.x` (`Key get dividerKey`):
      // vêm com os parâmetros, senão `widget.dividerKey` → `dividerKey` não existia.
      final stateNames = {for (final m in cls.body.members.whereType<MethodDeclaration>()) m.name.lexeme};
      final stateCode = text(cls);
      for (final m in widgetClass.body.members.whereType<MethodDeclaration>()) {
        final n = m.name.lexeme;
        if (m.isStatic || n == 'createState' || n == 'build' || stateNames.contains(n)) continue;
        if (!RegExp('\\bwidget\\.${RegExp.escape(n)}\\b').hasMatch(stateCode)) continue;
        final code = text(m).replaceFirst(RegExp(r'^(?:@\w+(?:\([^)]*\))?\s+)+'), '');
        params.add('  ${adaptCode(code)} // era do widget');
      }
    }
    // context.watch<T>() fora do build → campos ouvidos (ver _unwatch). Os builders dos
    // TWidgetHost ficam como estão: lá o watch continua a ser dentro de um build.
    for (var i = 0; i < prepare.length; i++) {
      prepare[i] = _unwatch(prepare[i]);
    }
    for (var i = 0; i < updates.length; i++) {
      updates[i] = _unwatch(updates[i]);
    }
    for (final k in handlers.keys.toList()) {
      handlers[k] = _unwatch(handlers[k]!);
    }
    if (depsBody.isNotEmpty) initBody = initBody.isEmpty ? depsBody : '$initBody\n$depsBody';
    initBody = _unwatch(initBody);
    disposeBody = _unwatch(disposeBody);
    for (final l in loaders) {
      members.add(adaptCode(_unwatch(l)));
    }
    members.addAll(extraMembers);
    if (_buildAroundMember() case final around?) members.add(adaptCode(around));
    if (listened.isNotEmpty) {
      members.add('''/// Passa a ouvir [now] no lugar de [old], se não for o mesmo objeto (o que um ListenableBuilder
  /// faz quando lhe dão outro listenable). Devolve o que fica a ser ouvido.
  Listenable _listenTo(Listenable? old, Listenable now, VoidCallback changed) {
    if (!identical(old, now)) {
      old?.removeListener(changed);
      now.addListener(changed);
    }
    return now;
  }''');
    }
    // Cartões e listas feitos em código.
    members.addAll(cardStatics);
    members.addAll(cardCode);
    if (cardCode.isNotEmpty || updates.any((u) => u.contains('_put('))) {
      members.add('''/// Troca o conteúdo de [panel] pelos componentes de [children] (cartões e listas em código),
  /// mas só quando [key] (os dados de que dependem) muda: o _updateTexts corre muitas vezes e
  /// refazer os cartões a cada vez recarregava as miniaturas. key null = refaz sempre.
  /// Com [refresh] (um argumento que pode mudar por dentro, com a mesma referência) e a mesma
  /// chave, os filhos não se refazem: refrescam os textos (como o build depois do didUpdateWidget),
  /// e o que se escreveu num campo deles fica.
  /// Com [novos] (uma moldura) e a chave mudada, a moldura que lá está copia os valores da nova (feita
  /// por [children]) em vez de ser refeita, como o State no Flutter: o estado dela fica, e a nova
  /// larga-se (m4-importador-1-2-7). O [novos] diz false quando as duas não são da mesma classe (vê-o
  /// pelo `is`: o nome do tipo muda com --obfuscate), e então refaz-se como antes.
  void _put(TFlowContainer panel, Object? key, List<TControl> Function() children, {bool refresh = false, bool Function(TControl, TControl)? novos}) {
    final old = _putKeys[panel];
    if (key != null && old != null && _sameKey(old.first, key)) {
      if (refresh) {
        for (final c in panel.controls) {
          _refreshers[c]?.call();
        }
      }
      return;
    }
    List<TControl>? feitos;
    if (novos != null && key != null && old != null && panel.controls.length == 1) {
      feitos = children();
      final nova = feitos.length == 1 ? feitos.single : null;
      if (nova != null && novos(panel.controls.single, nova)) {
        _putKeys[panel] = [key];
        if (nova is TFrame) nova.release();
        return;
      }
    }
    _putKeys[panel] = [key];
    for (final c in [...panel.controls]) {
      if (c is TFrame) c.release();
      panel.remove(c);
    }
    for (final c in feitos ?? children()) {
      // Uma moldura, ou a lista que rola de um cartão, num painel que enche (uma aba, a página)
      // ou de altura dada também enche (a lista com a altura de omissão escondia as linhas).
      if ((c is TFrame || c is TScrollBox) && (panel.align == TAlign.alClient || !panel.autoSize)) {
        c.align = TAlign.alClient;
      }
      panel.add(c);
    }
  }

  static final _putKeys = Expando<List<Object?>>();

  /// O que refresca os textos de um cartão ou de uma moldura posta pelo _put (m4-importador-1-1-49).
  static final _refreshers = Expando<void Function()>();

  /// Duas chaves são iguais se tiverem os mesmos elementos (os mesmos objetos, ou iguais).
  static bool _sameKey(Object? a, Object? b) {
    if (a is List && b is List) {
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (!identical(a[i], b[i]) && a[i] != b[i]) return false;
      }
      return true;
    }
    return identical(a, b) || a == b;
  }''');
    }
    for (final e in watched.entries) {
      members.add(
        _isStreamable(e.key)
            ? 'late final ${e.key} ${e.value}; // era context.watch<${e.key}>(): o formulário ouve o stream dele (listenStream)'
            : 'late final ${e.key} ${e.value}; // era context.watch<${e.key}>(): o formulário ouve-o (addListener)',
      );
    }
    // Extensões do context (context.contentLang…): se usarem watch/dependOn, dão erro fora
    // do build (o _prepareBuild e os eventos correm fora dele).
    final allCode = [...prepare, ...updates, ...handlers.values].join('\n');
    final ext = {
      for (final m in RegExp(r'\bcontext\.([a-z]\w*)\b').allMatches(allCode))
        if (!_contextMembers.contains(m[1])) m[1]!,
    }.toList()..sort();
    if (ext.isNotEmpty) {
      todos.add(
        'Extensões do context usadas fora do build: ${ext.map((e) => '`context.$e`').join(', ')}. Se '
        'alguma usar `watch`/`dependOnInheritedWidgetOfExactType`, dá erro no _updateTexts e nos eventos: troca-a '
        'pela versão com `read`, ou guarda o valor num campo atualizado por um listener.',
      );
    }
    // O validate() do Form → _validate(): cada validator põe a mensagem no errorText do seu campo.
    final callsValidate = RegExp(r'\w+\.currentState[?!]\.validate\(\)').hasMatch(text(cls));
    if (validators.isNotEmpty || callsValidate) {
      final v = StringBuffer()
        ..writeln('/// Era o validate() do Form: cada validator põe a mensagem no errorText do seu campo')
        ..writeln('  /// (vazio = certo). Devolve true se estiver tudo certo.')
        ..writeln('  bool _validate() {')
        ..writeln('    var ok = true;');
      for (final e in validators.entries) {
        final f = lowerFirst(e.key);
        v
          ..writeln('    final ${f}Erro = (${adaptCode(e.value)})($f.text);')
          ..writeln("    $f.errorText = ${f}Erro ?? '';")
          ..writeln('    if (${f}Erro != null) ok = false;');
      }
      v
        ..writeln('    return ok;')
        ..write('  }');
      members.add(v.toString());
      if (validators.isNotEmpty) {
        todos.add(
          'Os validators dos campos (${validators.keys.join(', ')}) foram juntos em `_validate()`, que '
          'substitui o `validate()` do Form; confirma que é chamado antes de gravar.',
        );
      }
    }
    final cls2 = formClassName(formName);
    final b = StringBuffer()
      ..writeln(
        '// Unidade do formulário $formName: convertido de ${cls.namePart.typeName.lexeme} pelo DartRAD IDE.',
      )
      ..writeln('$_originMark${cls.namePart.typeName.lexeme}')
      ..writeln('// O desenho está em ${unitName(formName)}.rform e o código gerado em ${unitName(formName)}.g.dart.')
      ..writeln('// Vê o relatório da importação para o que falta rever.')
      ..writeln(
        // (unused_shown_name: um `import … show A, B` do original cujo A passou aos componentes, que
        // estão no .g.dart; o news FormUserProfile2 no completo de 6b33da4d)
        '// ignore_for_file: unused_import, unused_element, unused_field, annotate_overrides, '
        'unused_local_variable, unused_element_parameter, unused_shown_name',
      )
      ..writeln();
    final from = sourceImport;
    for (final i in imports) {
      final rel = RegExp(r'''import\s+['"]([^'"]+)['"]''').firstMatch(i)?[1] ?? '';
      if (rel.startsWith('package:') || rel.startsWith('dart:')) {
        b.writeln(i);
      } else if (from != null) {
        // Import relativo do original: o mesmo ficheiro, visto de lib/forms/ (ou, se o
        // original é de um pacote, package:pacote/… resolvido a partir dele).
        final moved = p.posix.normalize(p.posix.join(p.posix.dirname(from), rel));
        // (o literal inteiro pelo dartQuote: um `'` ou um `$` na pasta do ecrã partia-o; LOW 1 da revisão
        // do filtro dos URIs)
        b.writeln(i.replaceFirst(RegExp('([\'"])${RegExp.escape(rel)}\\1'), dartQuote(moved)));
      }
    }
    // (com o dartQuote: o caminho do próprio ecrã pode ter `'` ou `$`; LOW 1 da revisão do filtro dos URIs)
    if (from != null) b.writeln('import ${dartQuote(from)}; // o ficheiro original (classes auxiliares)');
    // Os tipos que as reescritas das extensões do context trouxeram (SettingsController…).
    // (um ficheiro já importado por caminho relativo é o mesmo: ../src/x.dart = package:p/src/x.dart;
    // importado das duas maneiras dava o aviso "Duplicate import")
    bool has(String imp) {
      final now = b.toString();
      if (now.contains("'$imp'")) return true;
      final inLib = imp.startsWith('package:') ? imp.substring(imp.indexOf('/') + 1) : null;
      return inLib != null && (now.contains("/$inLib'") || now.contains("'$inLib'"));
    }

    for (final t in extTypes.toList()..sort()) {
      final imp = typeImports[t];
      if (imp != null && !has(imp)) b.writeln("import '$imp'; // $t (da extensão do context)");
    }
    // E os que a dedução de tipos escreveu (late PublicConfig cfg; _item1(ContentBlock b)…): tipos
    // do pacote que o código gerado nomeia e o original nunca nomeava (logo, não importava).
    final generated = [...params, ...members, ...prepare, ...updates, ...handlers.values, ...createLines].join('\n');
    final inferred = {
      // (um nome com o prefixo de um import do importador, `radt1.Jogador`, já tem o import dele: com o do
      // índice de texto voltava a chegar solto à unidade, e ambíguo; m4-importador-1-1-37)
      for (final m in RegExp(r'(?<!radt\d{1,3}\.)\b[A-Z]\w*\b').allMatches(generated))
        if (typeImports.containsKey(m[0]) && !extTypes.contains(m[0]) && !RegExp('\\b${m[0]}\\b').hasMatch(src)) m[0]!,
    };
    for (final t in inferred.toList()..sort()) {
      final imp = typeImports[t]!;
      if (!has(imp)) b.writeln("import '$imp'; // $t (tipo deduzido)");
    }
    // Os dos tipos resolvidos (pelo analisador do Dart) que o código gerado escreve.
    for (final imp in resolvedImports.toList()..sort()) {
      // Com prefixo (`uri as radt1`): o tipo choca na unidade e escreve-se `radt1.Nome` (m4-importador-1-1-37);
      // o prefixo vem do analisador (radt + um número), e o mesmo ficheiro pode estar também sem prefixo.
      final pre = RegExp(r'^(.+) as (radt\d+)$').firstMatch(imp);
      if (pre != null) {
        final line = "import '${pre[1]}' as ${pre[2]};";
        if (!b.toString().contains(line)) b.writeln('$line // (tipo resolvido, com prefixo)');
        continue;
      }
      if (!has(imp)) b.writeln("import '$imp'; // (tipo resolvido)");
    }
    // Os das molduras (TFrame) feitas dos widgets privados com estado.
    for (final l in frameImports) {
      // (pela linha inteira até ao `;`: o começo de um `import 'x' as radt1;` não é o `import 'x';` solto
      // de uma moldura; LOW 3 da revisão da 1-1-37)
      if (!b.toString().contains('${l.split(';').first};')) b.writeln(l);
    }
    b
      ..writeln("import '$runtimeImport';")
      ..writeln("import '${unitName(formName)}.g.dart';")
      ..writeln()
      ..writeln('class $cls2 extends ${cls2}Base {');
    for (final p in params) {
      b.writeln(p);
    }
    for (final m in members) {
      b
        ..writeln('  $m')
        ..writeln();
    }
    b.writeln('  void formCreate(TComponent sender) {');
    for (final e in watched.entries) {
      final ouvs = _ouvintes[e.key] ?? const <(String?, String)>[];
      if (ouvs.isNotEmpty && _isStreamable(e.key)) {
        // (fatia B da m4-importador-1-4-4, BlocConsumer: o listener só nas mudanças, nunca no estado inicial; o
        // «anterior» do listenWhen começa no estado da subscrição; o listener ANTES da reconstrução, como no Flutter;
        // o cancelamento ao fechar e os erros são do listenStream)
        b.writeln('    ${e.value} = context.read<${e.key}>();');
        for (var k = 0; k < ouvs.length; k++) {
          b.writeln('    var anterior$k = ${e.value}.state; // o «anterior» do listenWhen começa aqui');
        }
        b.writeln('    listenStream(${e.value}.stream, (atual) {');
        for (var k = 0; k < ouvs.length; k++) {
          final (quando, ouv) = ouvs[k];
          b.writeln('      final ouvinte$k = $ouv; // o listener do BlocConsumer');
          if (quando != null) {
            b
              ..writeln('      final quando$k = $quando; // o listenWhen do BlocConsumer')
              ..writeln('      if (quando$k(anterior$k, atual)) ouvinte$k(context, atual);');
          } else {
            b.writeln('      ouvinte$k(context, atual);');
          }
          b.writeln('      anterior$k = atual;');
        }
        b
          ..writeln('      _updateTexts(); // e depois os textos refazem-se')
          ..writeln('    });');
        continue;
      }
      b
        ..writeln('    ${e.value} = context.read<${e.key}>();')
        ..writeln(
          _isStreamable(e.key)
              // (um Bloc ou Cubit não é Listenable: o TForm.listenStream larga a subscrição ao fechar)
              ? '    listenStream(${e.value}.stream, (_) => _updateTexts()); // quando muda, os textos refazem-se'
              // (numa moldura pelo listenTo: o release() larga-o quando o _put a tira, MEDIUM C da Segurança)
              : isFrame
              ? '    listenTo(${e.value}, _updateTexts); // quando muda, os textos refazem-se'
              : '    ${e.value}.addListener(_updateTexts); // quando muda, os textos refazem-se',
        );
    }
    for (final l in startLines) {
      b.writeln('    ${adaptCode(l)}');
    }
    b.writeln(initBody.isEmpty ? '' : '    ${_reindent(adaptCode(initBody), '    ')}');
    for (final l in createLines) {
      b.writeln('    ${adaptCode(l)}');
    }
    for (final l in initialLines) {
      b.writeln('    ${adaptCode(l)}');
    }
    for (final l in loaderCalls) {
      b.writeln('    $l // carrega os dados (era um FutureBuilder)');
    }
    b
      ..writeln('    _updateTexts();')
      ..writeln('  }')
      ..writeln()
      ..writeln('  /// A língua da interface mudou: os textos (l10n…) refazem-se.')
      ..writeln('  void formLocaleChange(TComponent sender) => _updateTexts();')
      ..writeln();
    // (sem OnClose vazio: os dispose() dos controllers que passaram a TEdit já saíram)
    final closeCode = adaptCode(disposeBody).trim();
    final heard = [
      for (final e in watched.entries)
        if (!_isStreamable(e.key)) e.value,
    ];
    if (closeCode.isNotEmpty || heard.isNotEmpty || listened.isNotEmpty || _storeModel != null) {
      form['events'] = {...(form['events']! as Map<String, String>), 'OnClose': 'formClose'};
      b.writeln('  void formClose(TComponent sender) {');
      if (_storeModel != null) b.writeln('    _cancelStore = null; // O formulário cancela a subscrição ao fechar.');
      for (final f in heard) {
        b.writeln('    $f.removeListener(_updateTexts);');
      }
      for (final f in listened) {
        b.writeln('    $f?.removeListener(${f}Changed);');
      }
      if (closeCode.isNotEmpty) b.writeln('    ${_reindent(closeCode, '    ')}');
      b
        ..writeln('  }')
        ..writeln();
    }
    final popQuery = _popQuery;
    if (popQuery != null) {
      form['events'] = {...(form['events']! as Map<String, String>), 'OnCloseQuery': 'formCloseQuery'};
      b
        ..writeln('  /// Era o PopScope(canPop: false) à volta da página: o Voltar não fecha, faz isto.')
        // (com um await, async: o runtime espera pelo Future antes de ler o canClose)
        ..writeln(
          RegExp(r'\bawait\b').hasMatch(popQuery)
              ? '  Future<void> formCloseQuery(TComponent sender) async {'
              : '  void formCloseQuery(TComponent sender) {',
        )
        ..writeln('    canClose = false;');
      // (um pop no código, que o adaptCode passa a close(), é «fecha mesmo»: o close() voltava a chamar
      // este OnCloseQuery, sem fim; o canClose = true fecha quando ele acaba)
      final qc = _closeToCanClose(adaptCode(popQuery));
      if (popQuery.isNotEmpty) b.writeln('    ${_reindent(qc, '    ')}');
      b
        ..writeln('  }')
        ..writeln();
    }
    if (isFrame) {
      b
        ..writeln('  /// O formulário que a mostra mudou um argumento por dentro (a mesma lista, o mesmo objeto):')
        ..writeln('  /// os textos refazem-se sem recriar a moldura, e o estado dela fica (m4-importador-1-1-49).')
        ..writeln('  void parentChanged() => _updateTexts();')
        ..writeln();
    }
    b
      ..writeln('  /// Textos e estados que dependem dos dados (antes calculados no build):')
      ..writeln('  /// corre ao abrir e onde havia setState.')
      ..writeln('  void _updateTexts() {');
    if (prepare.isNotEmpty) b.writeln('    _prepareBuild();');
    for (final u in updates) {
      b.writeln('    ${adaptCode(u).replaceAll('\n', '\n    ')}');
    }
    // Os TWidgetHost desenham com o estado do formulário (campos que um setState mudava,
    // variáveis do build, serviços ouvidos, _fbData…): mudar esses dados não os redesenha, por
    // isso pede-se, como o setState do original redesenhava o build() inteiro.
    final hosts = {for (final l in createLines) ?RegExp(r'^(\w+)\.builder =').firstMatch(l)?[1]};
    for (final h in hosts) {
      b.writeln('    $h.refresh();');
    }
    b.writeln('  }');
    if (prepare.isNotEmpty) {
      b
        ..writeln()
        ..writeln('  /// O que o build() calculava antes de desenhar (corre no início do _updateTexts).')
        ..writeln('  void _prepareBuild() {');
      for (final s in prepare) {
        b.writeln('    ${_reindent(adaptCode(s), '    ')}');
      }
      b.writeln('  }');
    }
    for (final h in handlers.entries) {
      b
        ..writeln()
        ..writeln('  void ${h.key}(TComponent sender) ${adaptCode(h.value)}');
    }
    b.writeln('}');
    // ---- Código morto: só fica o que o formulário usa, direta ou indiretamente (fecho pelos
    // identificadores _x): membros privados do State e declarações privadas do original.
    // As molduras (TFrame) vêm a seguir ao formulário (o fecho do código morto conta com elas).
    if (!isFrame && frameClasses.isNotEmpty) b.writeln('\n${frameClasses.join('\n')}');
    var unitCode = b.toString();
    var rootCode = unitCode;
    for (final m in removable.keys) {
      rootCode = rootCode.replaceFirst('  $m\n\n', '');
    }
    final seen = _privateIds(rootCode);
    final aliveMembers = <String>{};
    final alivePrivates = <int>{
      for (var i = 0; i < privateDecls.length; i++)
        if (privateDecls[i].$1.isEmpty) i, // extensões: ficam sempre
    };
    for (final i in alivePrivates) {
      seen.addAll(_privateIds(privateDecls[i].$2));
    }
    for (var changed = true; changed;) {
      changed = false;
      for (final e in removable.entries) {
        if (!aliveMembers.contains(e.key) && e.value.any(seen.contains)) {
          aliveMembers.add(e.key);
          seen.addAll(_privateIds(e.key));
          changed = true;
        }
      }
      for (var i = 0; i < privateDecls.length; i++) {
        if (!alivePrivates.contains(i) && privateDecls[i].$1.any(seen.contains)) {
          alivePrivates.add(i);
          seen.addAll(_privateIds(privateDecls[i].$2));
          changed = true;
        }
      }
    }
    final deadMembers = [
      for (final e in removable.entries)
        if (!aliveMembers.contains(e.key)) ...e.value,
    ];
    for (final m in removable.keys) {
      if (!aliveMembers.contains(m)) unitCode = unitCode.replaceFirst('  $m\n\n', '');
    }
    final privates = [
      for (var i = 0; i < privateDecls.length; i++)
        if (alivePrivates.contains(i)) privateDecls[i].$2,
    ].join('\n\n');
    final deadPrivates = [
      for (var i = 0; i < privateDecls.length; i++)
        if (!alivePrivates.contains(i)) ...privateDecls[i].$1,
    ];
    if (deadMembers.isNotEmpty || deadPrivates.isNotEmpty) {
      todos.add(
        'Ficou de fora o código do original que o formulário já não usa (virou componentes, cartões ou não era '
        'chamado): ${[...deadMembers, ...deadPrivates].map((n) => '`$n`').join(', ')}. Continua no ficheiro '
        'original, se precisares dele.',
      );
    }
    // A navegação também pode estar nas classes privadas copiadas (cartões, portões…).
    _noteNavigation(privates);
    if (privates.trim().isNotEmpty) {
      unitCode =
          '$unitCode\n// ---- Copiado do ficheiro original: as declarações privadas que o formulário usa (não se\n'
          '// veem através do import).\n$privates\n';
    }
    // Uma classe do ficheiro original com o nome de uma do Flutter (`Actions`): no original a
    // declaração local ganhava; aqui chegam as duas por import e o nome ficava ambíguo. O
    // import que traz a outra leva `hide`.
    for (final e in resolved.shadowed.entries) {
      if (!RegExp('(?<![\\w.])${RegExp.escape(e.key)}\\b').hasMatch(unitCode)) continue;
      unitCode = unitCode.replaceAllMapped(RegExp(r"^import '([^']+)'( hide [\w, ]+)?;", multiLine: true), (m) {
        if (!e.value.contains(m[1])) return m[0]!;
        return "import '${m[1]}' hide ${[...?m[2]?.substring(6).split(', '), e.key].join(', ')};";
      });
    }
    // Serviços do Provider: só se listam os que a app (o projeto e o pacote de origem) ainda
    // não fornece; os já fornecidos ficam numa linha, para se saber que foram vistos.
    // Indiretos: classes e extensões do context do pacote de origem usadas por este ecrã
    // (AppLogo() pede PublicApi; context.contentLang pede SettingsController).
    // Conta só o código que ficou (o morto dava falsos positivos).
    final everything = unitCode;
    for (final e in indirect.entries) {
      final key = e.key.startsWith('context.') ? RegExp.escape(e.key) : '${RegExp.escape(e.key)}\\s*[(.<]';
      if (RegExp('(?<![\\w.])$key').hasMatch(everything)) services.addAll(e.value);
    }
    // Leituras em qualquer sítio (também dentro de create:/builder: e das classes privadas):
    // c.read<UserDataRepository>(), ctx.watch<T>()…
    for (final m in RegExp(r'\b\w+\.(?:read|watch|select)<([A-Z]\w*)\??>').allMatches(everything)) {
      services.add(m[1]!);
    }
    // O que o próprio ecrã fornece (ChangeNotifierProvider(create: (_) => PostDetailViewModel(…)))
    // também conta como fornecido.
    final ownProviders = providersIn('${text(cls)}\n$privates');
    final missing = services.where((s) => !provided.contains(s) && !ownProviders.contains(s)).toList()..sort();
    final have = services.where((s) => provided.contains(s) || ownProviders.contains(s)).toList()..sort();
    for (final s in missing) {
      todos.add(
        'O ecrã usa o serviço `$s` (Provider) e não encontrei quem o forneça: a app DartRAD tem de o dar, por ex. '
        'no `Application.builder` com o MultiProvider da app (ou troca por um acesso direto ao serviço).',
      );
    }
    if (have.isNotEmpty) {
      todos.add('Serviços do Provider já fornecidos pela app (nada a fazer): ${have.map((s) => '`$s`').join(', ')}.');
    }
    // Contentores genéricos (Row1, Column2, Card1…) com o nome do que têm dentro (RowAviso,
    // CardOffline): assim um contentor novo antes deles não os renumera.
    final renamed = _nameContainers(form);
    for (final e in renamed.entries) {
      unitCode = unitCode
          .replaceAll(RegExp('\\b${lowerFirst(e.key)}(?=[A-Z]|\\b)'), lowerFirst(e.value))
          // (e nos comentários, onde o nome vem com maiúscula: "0 = Row1, 1 = …")
          .replaceAll(RegExp('\\b${e.key}\\b'), e.value);
    }
    unitCode = promoteFieldConditions(unitCode, {...buildLocals, ...stateFields});
    // (e o contrário: os `!` do original em campos do widget que no cartão passaram a parâmetros)
    unitCode = dropPromotedBangs(unitCode);
    // (as navegações do go_router da app passam ao mapa de rotas do DartRAD: m7-importador-100-7)
    unitCode = goRouterToRadRoutes(unitCode, todos);
    avisoDaUnidade(unitCode);
    return ImportedScreen(
      className: widgetClass == null ? cls.namePart.typeName.lexeme : widgetClass.namePart.typeName.lexeme,
      form: CompModel.fromJson(form),
      code: unitCode,
      converted: converted,
      hosted: hosted,
      hostedWidgets: hostedWidgets,
      todos: todos,
      storeModel: _storeModel,
      appTheme: appTheme,
      hostRoots: [for (final h in hostRoots) renamed.containsKey(h.host) ? h.renamed(renamed[h.host]!) : h],
    );
  }
}

/// Importa ecrãs Flutter ([files], ficheiros .dart) para o projeto DartRAD
/// [proj]: acrescenta um formulário por ecrã, grava o projeto e escreve o
/// relatório (importacao_AAAAMMDD_HHMM.md na pasta do projeto). Os ficheiros que
/// estão fora de lib/ são copiados para lib/importado/ (as classes auxiliares e
/// os TWidgetHost precisam deles). Devolve o relatório.
/// O aviso de um ficheiro [base] de um pacote [pkg] de que o projeto não depende (linha do relatório).
String foreignPackageWarning(String base, String pkg) =>
    '- Aviso: `$base` é do pacote `$pkg`, de que este projeto não depende: '
    'foi copiado para lib/importado/ e os imports relativos dele podem não resolver. Acrescenta '
    '`$pkg` às dependencies do pubspec.yaml (por ex. com path:) e importa outra vez para o usar '
    'como package:$pkg/….';

/// O aviso de um projeto de origem [dir] sem `.dart_tool/package_config.json` (linha do relatório).
String noPackageConfigWarning(String dir) =>
    '- Aviso: o projeto de origem (`$dir`) não tem `.dart_tool/package_config.json`, por isso os '
    'tipos não foram resolvidos e ficam deduzidos (mais `dynamic`). Corre `flutter pub get` nessa pasta '
    'e importa outra vez.';

/// O mapa de rotas da app importada (m7-importador-100-7): as rotas do go_router cujos ecrãs foram
/// importados vão para o [routesFile] do projeto, que a gravação liga ao main. Escreve-se pela escrita
/// do projeto (atómica, recusa sair da pasta) e só depois de passar a validação do Produto. Um
/// [routesFile] que já existe não se pisa: o mapa novo fica em `reimportacao/`, para comparar. Devolve
/// as linhas do relatório (vazio quando não há rotas nem avisos) e o [routesFile] que criou (null se não
/// criou nenhum), para se apagar se a gravação do projeto falhar. Uma falha a escrever não perde a
/// importação: vai para o relatório.
/// [kept]: classe → formulário que já existia e não foi mudado (sem "substituir").
Future<({List<String> lines, File? created})> _writeRouteMap(
  RadProject proj,
  List<List<FoundRoute>> found,
  Map<String, String> forms, {
  required List<String> warnings,
  required Map<String, String> kept,
}) async {
  final routes = routeMapFor(found, forms, warnings);
  for (final e in kept.entries) {
    if (routes.any((r) => r.form == e.value)) {
      warnings.add('As rotas para `${e.key}` abrem o formulário `${e.value}` que já existia (o ecrã novo ficou em '
          '`reimportacao/`).');
    }
  }
  final errors = routes.isEmpty ? const <String>[] : validateRouteMap(routes, proj.forms.toSet());
  final lines = [for (final w in [...warnings, ...errors]) '- Aviso: $w'];
  if (routes.isEmpty) return (lines: lines, created: null);
  if (errors.isNotEmpty) {
    return (lines: ['- O mapa de rotas NÃO foi gravado: não passou a validação.', ...lines], created: null);
  }
  final text = encodeRouteMap(routes);
  final target = File(p.join(proj.dir, routesFile));
  final kind = FileSystemEntity.typeSync(target.path, followLinks: false);
  final head = <String>[];
  File? created;
  try {
    if (kind == FileSystemEntityType.notFound) {
      await target.writeProjectTextAsync(proj.dir, text);
      created = target;
      head.add('- `$routesFile`: ${routes.length} rota(s) do go_router (Projeto ▸ Mapa de rotas…).');
    } else if (kind == FileSystemEntityType.file && _sameText(target, text)) {
      head.add('- `$routesFile`: as mesmas ${routes.length} rota(s) que já lá estavam.');
    } else {
      final side = File(p.join(proj.dir, 'reimportacao', routesFile));
      await side.parent.create(recursive: true);
      await side.writeProjectTextAsync(proj.dir, text);
      head.add('- `$routesFile` já existia e NÃO foi mudado: o mapa novo (${routes.length} rota(s)) ficou em '
          '`reimportacao/$routesFile`, para comparar.');
    }
  } on FileSystemException catch (e) {
    return (lines: ['- O mapa de rotas NÃO foi gravado: ${e.message}', ...lines], created: null);
  }
  if (proj.adopted) {
    head.add('- Modo adotado: o `lib/main.dart` não é tocado, por isso o mapa de rotas não fica ligado ao main '
        '(não se gera o `$routesUnitFile`).');
  }
  return (lines: [...head, ...lines], created: created);
}

bool _sameText(File f, String text) {
  try {
    return f.readAsStringSync() == text;
  } on FileSystemException {
    return false;
  }
}

/// [code] com as referências aos formulários renomeados ([renames]: o nome novo → o que ficou, o de uma
/// importação anterior) trocadas: o `TFormNovo()` e o import `'form_novo.dart'` (o home de uma App que
/// aponta para um ecrã já importado com outro nome; o HIGH da Segurança).
String renameFormRefs(String code, Map<String, String> renames) {
  // (num só varrimento: um nome já trocado nunca volta a ser trocado, {A→B, B→C} não manda A para C)
  final swaps = <String, String>{
    for (final MapEntry(key: novo, value: velho) in renames.entries)
      if (novo != velho) ...{
        '${formClassName(novo)}()': '${formClassName(velho)}()',
        "'${unitName(novo)}.dart'": "'${unitName(velho)}.dart'",
      },
  };
  if (swaps.isEmpty) return code;
  final keys = swaps.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
  final pattern = RegExp('(?<![\\w\$])(?:${keys.map(RegExp.escape).join('|')})');
  return code.replaceAllMapped(pattern, (m) => swaps[m[0]]!);
}

/// Passa para o tema do projeto [proj] o tema que as classes App importadas pedem ([themes], os
/// [ImportedScreen.appTheme] não vazios; condição 2 da DECISÃO A de 10/12): só se todas pedirem o mesmo
/// e o projeto ainda não tiver tema. Devolve a nota para o relatório, ou null sem temas pedidos.
String? applyAppTheme(RadProject proj, List<Map<String, String>> themes) {
  if (themes.isEmpty) return null;
  String key(Map<String, String> t) => (t.entries.toList()..sort((a, b) => a.key.compareTo(b.key))).join(';');
  final distinct = {for (final t in themes) key(t): t};
  String show(Map<String, String> t) => t.entries.map((e) => '${e.key} ${e.value}').join(', ');
  if (distinct.length > 1) {
    return '- [ ] As classes App importadas pediam temas diferentes (${distinct.values.map(show).join(' / ')}): '
        'nada passou para o tema do projeto; escolhe-o em Projeto ▸ Tema.';
  }
  final t = distinct.values.single;
  if (proj.seedColor.isNotEmpty || proj.themeMode != 'system') {
    return '- [ ] O projeto já tem tema: fica o dele (a app pedia ${show(t)}).';
  }
  if (t['seedColor'] case final s?) proj.seedColor = s;
  if (t['themeMode'] case final m?) proj.themeMode = m;
  return '- O tema da app (${show(t)}) passou para o tema do projeto (Projeto ▸ Tema).';
}

Future<String> importScreensIntoProject(
  ProjectIO io,
  RadProject proj,
  List<FormSource> forms,
  List<String> files, {
  bool replaceExisting = false,
  String lang = 'pt',
}) async {
  final lib = p.join(proj.dir, 'lib');
  final report = StringBuffer();
  final reimported = <String>[];
  // Um projeto abaixo do Dart 3 não compila o runtime de lib/rad/: o SDK sobe, com nota a rever.
  if (raiseProjectSdkFloor(proj.dir) case final String note) report.writeln(note);
  final pubspecFile = File(p.join(proj.dir, 'pubspec.yaml'));
  final pubspec = pubspecFile.existsSync() ? pubspecFile.readAsStringSync() : '';
  // O mapa de rotas do go_router (m7-importador-100-7): as rotas de cada ficheiro e o formulário de
  // cada classe de ecrã importada.
  final foundRoutes = <List<FoundRoute>>[];
  final routeWarnings = <String>[];
  final screenForms = <String, String>{};
  final keptForms = <String, String>{};
  final stores = <ImportedScreen>[];
  // Os temas que as classes App importadas pedem (ver [applyAppTheme]).
  final appThemes = <Map<String, String>>[];
  // Os formulários que ficaram com o nome de uma importação anterior: o nome novo → o que ficou.
  final formRenames = <String, String>{};
  // Uma coleção de análise por pacote para todos os ficheiros (DECISÃO do Líder, 10/12: antes era uma
  // por ficheiro, e um projeto grande voltava a analisar o pacote inteiro em cada um). Sem limite de
  // tempo: no IDE o utilizador vê a importação e espera por ela.
  final types = TypeResolver(sdkPath: dartSdkOf(io.tool.flutterCmd));
  // Os nomes de topo do runtime: cada formulário importa-o com hide dos que também vê do projeto (o
  // formatDate de um projeto real), ver [unitClashes].
  final runtimeNames = topLevelNames(io.runtimeSource);
  final namesCache = <String, Set<String>>{};
  String hidden(String code) =>
      hideRuntimeNames(code, unitClashes(code, proj.dir, runtimeNames, cache: namesCache));
  try {
    for (final file in files) {
      final source = await File(file).readAsString();
      foundRoutes.add(routesInSource(source, warnings: routeWarnings));
      String sourceImport;
      final pkg = _packageOf(file);
      if (p.isWithin(lib, file)) {
        sourceImport = p.relative(file, from: p.join(lib, 'forms')).replaceAll(r'\', '/');
      } else if (pkg != null && RegExp('^\\s+${RegExp.escape(pkg.$1)}:', multiLine: true).hasMatch(pubspec)) {
        // O ficheiro é de um pacote de que o projeto já depende (por ex. a app original
        // por path:): importa-se como package:, sem copiar, e os imports relativos dele
        // resolvem-se dentro desse pacote.
        sourceImport = 'package:${pkg.$1}/${pkg.$2}';
      } else {
        final dest = File(p.join(lib, 'importado', p.basename(file)));
        await dest.parent.create(recursive: true);
        await File(file).copy(dest.path);
        sourceImport = '../importado/${p.basename(file)}';
      }
      if (sourceImport.startsWith('../importado/') && pkg != null) {
        report.writeln(foreignPackageWarning(p.basename(file), pkg.$1));
      }
      // Os tipos reais (precisa do pub get do projeto de origem e do SDK do Dart do Flutter).
      final noConfig = missingPackageConfig(file);
      if (noConfig != null) report.writeln(noPackageConfigWarning(noConfig));
      // (os ficheiros de outro pacote: a coleção do anterior larga-se, para a memória dele não ficar
      // presa até ao fim; com os ficheiros agrupados por pacote, cada um analisa-se uma vez)
      await types.releaseOthers(file);
      final resolved = await types.resolve(file);
      final known = sourceIndexes(file, proj.dir);
      final r = importFlutterSource(
        source,
        resolved: resolved,
        sourceImport: sourceImport,
        taken: proj.forms.toSet(),
        // Fornecido = pelo projeto DartRAD de destino (não pela app original: essa árvore de
        // providers não existe no destino).
        provided: providedServices(proj.dir),
        indirect: known.indirect,
        extensions: known.extensions,
        typeImports: known.typeImports,
        memberTypes: known.memberTypes,
        maxWidths: known.maxWidths,
        cards: known.cards,
        chartCurrencies: chartCurrencyImports(file, source),
      );
      for (final s in r.screens) {
        // Já importado antes (a unidade diz "convertido de <a mesma classe>")? Não se cria um
        // FormX3: ou se atualiza o existente (replaceExisting) ou se deixa a versão nova ao lado,
        // para comparar, sem tocar no código que o programador já escreveu.
        final origin = originOf(s.code);
        final old = origin == null ? null : forms.where((f) => originOf(f.code) == origin).firstOrNull;
        // (o já importado fica com o nome que tinha, com ou sem "substituir"; a origem é a classe, por
        // isso uma classe com o mesmo nome noutro ficheiro é este mesmo ecrã e abre este formulário)
        final formName = old?.root.name ?? s.form.name;
        screenForms[s.className] = formName;
        if (old != null && !replaceExisting) keptForms[s.className] = formName;
        // (o tema só conta quando o formulário da App se grava: novo, ou a substituir o que havia)
        if (s.appTheme.isNotEmpty && (old == null || replaceExisting)) appThemes.add(s.appTheme);
        // (o ecrã já importado fica com o nome antigo: o home de uma App que o mostra passa a esse)
        if (old != null && old.root.name != s.form.name) formRenames[s.form.name] = old.root.name;
        if (old == null) {
          proj.forms.add(s.form.name);
          forms.add((root: s.form, code: hidden(s.code)));
          continue;
        }
        final oldName = old.root.name, newName = s.form.name;
        s.form.name = oldName;
        var code = hidden(s.code)
            // TFormX3 e também TFormX3Base (a classe-base do .g.dart).
            .replaceAll(RegExp('\\b${formClassName(newName)}(?=Base\\b|\\b)'), formClassName(oldName))
            .replaceAll(unitName(newName), unitName(oldName))
            .replaceAll('formulário $newName:', 'formulário $oldName:');
        // Os componentes que já existiam ficam com o nome que tinham (o código à mão usa-o), mesmo
        // que a importação nova lhes desse outro (um contentor que passou a ter outro 1.º filho).
        for (final e in _keepOldNames(old.root, s.form).entries) {
          code = code
              .replaceAll(RegExp('\\b${lowerFirst(e.key)}(?=[A-Z]|\\b)'), lowerFirst(e.value))
              .replaceAll(RegExp('\\b${e.key}\\b'), e.value);
        }
        final diff = _formDiff(old.root, s.form, old.code, code);
        // A unidade vira nome de ficheiro em importacao_anterior/ e reimportacao/.
        if (!isSafeFormName(oldName)) throw RadError('Nome de formulário inválido: "{0}".', [oldName]);
        final unit = unitName(oldName);
        if (replaceExisting) {
          // Cópia do que lá estava (o código escrito à mão pode precisar de ser reposto).
          final bak = Directory(p.join(proj.dir, 'importacao_anterior'));
          await bak.create(recursive: true);
          await File(p.join(bak.path, '$unit.dart.txt')).writeAsString(old.code);
          await File(p.join(bak.path, '$unit.rform')).writeAsString(encodeForm(old.root));
          forms[forms.indexOf(old)] = (root: s.form, code: code);
          reimported.add(
            '- `$oldName` ATUALIZADO (já vinha de `$origin`): $diff A versão anterior ficou em '
            '`importacao_anterior/$unit.dart.txt` e `.rform`.',
          );
        } else {
          final dir = Directory(p.join(proj.dir, 'reimportacao'));
          await dir.create(recursive: true);
          await File(p.join(dir.path, '$unit.dart.txt')).writeAsString(code);
          await File(p.join(dir.path, '$unit.rform')).writeAsString(encodeForm(s.form));
          reimported.add(
            '- `$oldName` já existia (vem de `$origin`) e NÃO foi mudado: $diff A versão nova ficou em '
            '`reimportacao/$unit.dart.txt` e `.rform` para comparar; para a aplicar, importa outra vez com '
            '"substituir os que já existem".',
          );
        }
      }
      stores.addAll(r.screens.where((s) => s.storeModel != null));
      report.writeln(r._report(file, individual: false));
    }
  } finally {
    await types.dispose();
  }
  _storeSummary(report, stores);
  if (reimported.isNotEmpty) {
    report
      ..writeln('## Ecrãs que já tinham sido importados')
      ..writeln()
      ..writeAll(reimported, '\n')
      ..writeln()
      ..writeln();
  }
  if (applyAppTheme(proj, appThemes) case final String note) report.writeln(note);
  // O home das Apps desta importação que mostra um ecrã já importado com outro nome (o HIGH da
  // Segurança): o TFormX() e o import passam ao nome que ficou.
  if (formRenames.isNotEmpty) {
    for (var i = 0; i < forms.length; i++) {
      final renamed = renameFormRefs(forms[i].code, formRenames);
      if (renamed != forms[i].code) forms[i] = (root: forms[i].root, code: renamed);
    }
  }
  // Se o formulário principal está vazio (o Form1 de um projeto acabado de adotar),
  // o primeiro ecrã importado passa a ser o que o DartRAD abre.
  final main = forms.where((f) => f.root.name == proj.mainForm).firstOrNull;
  if (main != null && main.root.children.isEmpty) {
    final imported = forms.where((f) => f.root.name != proj.mainForm && f.root.children.isNotEmpty).lastOrNull;
    if (imported != null) proj.mainForm = imported.root.name;
  }
  final routeMap = await _writeRouteMap(
    proj,
    foundRoutes,
    screenForms,
    warnings: routeWarnings,
    kept: keptForms,
  );
  // Os avisos da gravação (o rotas.json que já lá estava pode não passar a validação: o main fica sem
  // rotas) vão também para o relatório.
  final saveWarnings = <String>[];
  try {
    await io.saveProject(proj, forms, log: (line, isError) {
      if (isError) saveWarnings.add('- Aviso: $line');
    });
  } catch (_) {
    // (um rotas.json que esta importação criou não fica sem o projeto que o liga)
    final created = routeMap.created;
    if (created != null && created.existsSync()) created.deleteSync();
    rethrow;
  }
  final routeLines = [...routeMap.lines, ...saveWarnings];
  if (routeLines.isNotEmpty) {
    report
      ..writeln('## Mapa de rotas (go_router)')
      ..writeln()
      ..writeAll(routeLines, '\n')
      ..writeln()
      ..writeln();
  }
  report
    ..writeln('## O que foi gravado no projeto')
    ..writeln()
    ..writeln('- `lib/forms/`: os formulários novos (.rform, .g.dart e a unidade de cada um).')
    ..writeln('- `lib/rad/`: o runtime do DartRAD (refeito sempre que o projeto é gravado).')
    ..writeln('- `${p.basename(proj.file)}`: a lista de formulários.')
    ..writeln(
      proj.adopted
          ? '- Modo adotado: o `lib/main.dart`, o runner do Windows e as fontes do pubspec NÃO foram tocados.'
          : '- `lib/main.dart` (gerado pelo DartRAD a partir do projeto).',
    );
  final now = DateTime.now();
  String two(int n) => n.toString().padLeft(2, '0');
  final name = 'importacao_${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}.md';
  final text = lang == 'en' ? translateImportReport(report.toString()) : report.toString();
  await File(p.join(proj.dir, name)).writeAsString(text);
  return text;
}

/// Tira os `!` que sobram em parâmetros e variáveis locais que o Dart já promove. No original
/// faziam falta: a variável era um campo do widget (`final String? sub`), que o Dart não
/// promove. No cartão gerado o campo passa a parâmetro da função, o Dart promove-o sozinho e o
/// `!` copiado do original dá o aviso unnecessary_non_null_assertion.
///
/// Só mexe em nomes que são parâmetros ou locais da função onde estão e a que ninguém atribui
/// nada (assim a promoção também vale dentro de closures), e só onde a promoção é certa:
/// debaixo de `if (x != null)`, no else de `if (x == null)`, nos ramos de um ternário, à
/// direita de `x != null &&` e de `x == null ||`, depois de `if (x == null) return;` e depois
/// de um `x!` que já correu de certeza. Os campos ficam como estão.
String dropPromotedBangs(String code) {
  if (!code.contains('!')) return code;
  final parsed = parseString(content: code, throwIfDiagnostics: false);
  if (parsed.errors.isNotEmpty) return code;
  final v = _PromotedBangs();
  parsed.unit.accept(v);
  var out = code;
  for (final o in v.drops.toList()..sort((a, b) => b.compareTo(a))) {
    out = out.replaceRange(o, o + 1, '');
  }
  return out;
}

class _PromotedBangs extends RecursiveAstVisitor<void> {
  final drops = <int>{};

  @override
  void visitPostfixExpression(PostfixExpression node) {
    super.visitPostfixExpression(node);
    final op = node.operand;
    if (node.operator.lexeme != '!' || op is! SimpleIdentifier) return;
    final owner = _owner(op);
    if (owner == null || _assigns(owner, op.name)) return;
    if (_promoted(node, op.name, owner)) drops.add(node.operator.offset);
  }

  /// A função onde [id] é um parâmetro ou uma variável local, ou null (um campo, uma variável
  /// de um ciclo ou de um catch, um nome de fora).
  AstNode? _owner(SimpleIdentifier id) {
    final n = id.name;
    bool has(FormalParameterList? ps) => ps?.parameters.any((p) => p.name?.lexeme == n) ?? false;
    AstNode? fn;
    var found = false;
    for (AstNode? a = id.parent; a != null; a = a.parent) {
      if (a is Block && !found) {
        for (final st in a.statements) {
          if (st.offset >= id.offset) break;
          if (st is VariableDeclarationStatement && st.variables.variables.any((v) => v.name.lexeme == n)) found = true;
        }
      } else if (a is ForStatement || a is ForElement || a is CatchClause || a is SwitchPatternCase) {
        // (a variável de um ciclo, de um catch ou de um padrão com o mesmo nome: não se sabe)
        if (!found && RegExp('\\b${RegExp.escape(n)}\\b').hasMatch(_header(a))) return null;
      } else if (a is FunctionExpression) {
        if (found) return a;
        if (has(a.parameters)) return a;
      } else if (a is MethodDeclaration) {
        return found || has(a.parameters) ? a : null;
      } else if (a is FunctionDeclaration) {
        fn = a;
      } else if (a is ClassDeclaration || a is CompilationUnit) {
        return found ? fn : null;
      }
    }
    return null;
  }

  /// O cabeçalho de um ciclo, de um catch ou de um case (onde se declaram variáveis).
  String _header(AstNode a) => switch (a) {
    ForStatement() => a.forLoopParts.toSource(),
    ForElement() => a.forLoopParts.toSource(),
    CatchClause() => '${a.exceptionParameter?.name.lexeme} ${a.stackTraceParameter?.name.lexeme}',
    SwitchPatternCase() => a.guardedPattern.toSource(),
    _ => '',
  };

  bool _assigns(AstNode owner, String name) {
    final f = _AssignFinder(name);
    owner.accept(f);
    return f.found;
  }

  /// `x != null` (ou `x == null`, com [op] '==') numa das partes de [cond] ligadas por [join].
  bool _tests(Expression cond, String name, String op, String join) {
    final u = cond.unParenthesized;
    if (u is BinaryExpression && u.operator.lexeme == join) {
      return _tests(u.leftOperand, name, op, join) || _tests(u.rightOperand, name, op, join);
    }
    if (u is! BinaryExpression || u.operator.lexeme != op) return false;
    final l = u.leftOperand.unParenthesized, r = u.rightOperand.unParenthesized;
    return (l is SimpleIdentifier && l.name == name && r is NullLiteral) ||
        (r is SimpleIdentifier && r.name == name && l is NullLiteral);
  }

  /// A instrução sai sempre (return, throw, continue, break; ou um bloco que acaba assim).
  bool _exits(Statement s) => switch (s) {
    ReturnStatement() || ContinueStatement() || BreakStatement() => true,
    ExpressionStatement() => s.expression is ThrowExpression,
    Block() => s.statements.isNotEmpty && _exits(s.statements.last),
    _ => false,
  };

  bool _promoted(AstNode node, String name, AstNode owner) {
    AstNode child = node;
    for (AstNode? a = node.parent; a != null && !identical(child, owner); child = a, a = a.parent) {
      switch (a) {
        case IfStatement() when a.caseClause == null:
          if (identical(child, a.thenStatement) && _tests(a.expression, name, '!=', '&&')) return true;
          if (identical(child, a.elseStatement) && _tests(a.expression, name, '==', '||')) return true;
        case IfElement() when a.caseClause == null:
          if (identical(child, a.thenElement) && _tests(a.expression, name, '!=', '&&')) return true;
          if (identical(child, a.elseElement) && _tests(a.expression, name, '==', '||')) return true;
        case ConditionalExpression():
          if (identical(child, a.thenExpression) && _tests(a.condition, name, '!=', '&&')) return true;
          if (identical(child, a.elseExpression) && _tests(a.condition, name, '==', '||')) return true;
        case BinaryExpression() when identical(child, a.rightOperand):
          if (a.operator.lexeme == '&&' && _tests(a.leftOperand, name, '!=', '&&')) return true;
          if (a.operator.lexeme == '||' && _tests(a.leftOperand, name, '==', '||')) return true;
        case Block():
          for (final st in a.statements) {
            if (identical(st, child)) break;
            if (st is IfStatement &&
                st.caseClause == null &&
                st.elseStatement == null &&
                _tests(st.expression, name, '==', '||') &&
                _exits(st.thenStatement)) {
              return true;
            }
            final sure = _SureBang(name);
            st.accept(sure);
            if (sure.found) return true;
          }
        default:
      }
    }
    return false;
  }
}

/// Alguém atribui um valor ao nome (`x = …`, `x ??= …`, `x++`)?
class _AssignFinder extends RecursiveAstVisitor<void> {
  _AssignFinder(this.name);
  final String name;
  bool found = false;

  bool _is(Expression e) => e is SimpleIdentifier && e.name == name;

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    if (_is(node.leftHandSide)) found = true;
    super.visitAssignmentExpression(node);
  }

  @override
  void visitPostfixExpression(PostfixExpression node) {
    if (node.operator.lexeme != '!' && _is(node.operand)) found = true;
    super.visitPostfixExpression(node);
  }

  @override
  void visitPrefixExpression(PrefixExpression node) {
    if ((node.operator.lexeme == '++' || node.operator.lexeme == '--') && _is(node.operand)) found = true;
    super.visitPrefixExpression(node);
  }
}

/// Um `x!` que corre de certeza quando a instrução corre (não está num ramo, num ciclo, numa
/// closure nem à direita de `&&`, `||` ou `??`): daí para a frente o Dart tem o x por não nulo.
class _SureBang extends GeneralizingAstVisitor<void> {
  _SureBang(this.name);
  final String name;
  bool found = false;

  @override
  void visitNode(AstNode node) {
    if (found) return;
    switch (node) {
      case FunctionExpression() ||
          ConditionalExpression() ||
          IfStatement() ||
          IfElement() ||
          ForStatement() ||
          ForElement() ||
          WhileStatement() ||
          DoStatement() ||
          SwitchStatement() ||
          SwitchExpression() ||
          TryStatement():
        return;
      case BinaryExpression() when const {'&&', '||', '??'}.contains(node.operator.lexeme):
        node.leftOperand.accept(this);
        return;
      case AssignmentExpression() when node.operator.lexeme == '??=':
        return;
      case PropertyAccess() when node.isNullAware:
      case MethodInvocation() when node.isNullAware:
        // (a?.b(x!): os argumentos só correm se a não for null)
        (node is PropertyAccess ? node.target : (node as MethodInvocation).target)?.accept(this);
        return;
      case PostfixExpression() when node.operator.lexeme == '!':
        final op = node.operand;
        if (op is SimpleIdentifier && op.name == name) {
          found = true;
          return;
        }
      default:
    }
    super.visitNode(node);
  }
}

/// No build() eram locais e o Dart promovia-os dentro da própria condição
/// (`hits != null && hits.isEmpty`, `e == null ? 1 : e.access`, `if (x != null) x.y`); no
/// formulário são campos e já não promovem. Aqui, no código gerado, esses usos de [fields]
/// passam a `x!`: o lado direito de `&&` (com `x != null` à esquerda) e de `||` (com
/// `x == null`), os ramos de um ternário e de um if. Os locais ficam (o Dart promove-os).
String promoteFieldConditions(String code, Set<String> fields) {
  // Mais os campos declarados na classe do formulário (a que estende a ...Base): as variáveis
  // dos FutureBuilder, os dados dos loaders…
  final parsed = parseString(content: code, throwIfDiagnostics: false).unit;
  for (final c in parsed.declarations.whereType<ClassDeclaration>()) {
    final sup = c.extendsClause?.superclass.toSource() ?? '';
    if (!sup.endsWith('Base') && sup != 'TFrame') continue;
    for (final m in c.body.members.whereType<FieldDeclaration>()) {
      if (m.isStatic) continue;
      for (final v in m.fields.variables) {
        fields.add(v.name.lexeme);
      }
    }
  }
  if (fields.isEmpty) return code;
  Set<String> tested(Expression c, RegExp re, String join) {
    // Só as partes ligadas por && (para !=) ou || (para ==) contam.
    final parts = <Expression>[];
    void split(Expression e) {
      final u = e.unParenthesized;
      if (u is BinaryExpression && u.operator.lexeme == join) {
        split(u.leftOperand);
        split(u.rightOperand);
      } else {
        parts.add(u);
      }
    }

    split(c);
    return {
      for (final p in parts)
        if (re.firstMatch(p.toSource()) case final m?
            when m.group(0)!.length >= p.toSource().replaceAll(' ', '').length - 1)
          if (fields.contains(m[1])) m[1]!,
    };
  }

  String bang(String t, Set<String> names) {
    if (names.isEmpty) return t;
    final re = RegExp(
      '(?<![\\w.\$])(${names.map(RegExp.escape).join('|')})(?![\\w!]|\\s*(?:[!=]=|=(?!=)|\\?\\?|\\?\\.|\\+\\+|--|:(?!:)))',
    );
    return bangIdentifiers(t, names) ?? t.replaceAllMapped(re, (m) => '${m[1]}!');
  }

  var out = code;
  for (var round = 0; round < 200; round++) {
    final unit = parseString(content: out, throwIfDiagnostics: false).unit;
    final f = _CondFinder(fields, tested, bang, out);
    unit.accept(f);
    final edit = f.edit;
    if (edit == null) break;
    out = out.replaceRange(edit.$1, edit.$2, edit.$3);
  }
  return out;
}

/// Encontra a primeira condição cujo ramo ainda tem um campo testado sem `!`.
/// As instruções que usam, noutro objeto, um dos membros privados de [members] (nome → classe).
class _ForeignPrivateFinder extends RecursiveAstVisitor<void> {
  _ForeignPrivateFinder(this.members);
  final Map<String, String> members;
  final found = <Statement, String>{};

  void _hit(AstNode node, String name) {
    AstNode? s = node.thisOrAncestorOfType<Statement>();
    // `if (c) x._m = y;`: sai o if inteiro (a condição sem o corpo não fazia sentido).
    while (s != null && s.parent is IfStatement) {
      s = s.parent;
    }
    if (s is Statement && s is! Block) found[s] = name;
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    final n = node.propertyName.name;
    if (node.target is! ThisExpression && members.containsKey(n)) _hit(node, n);
    super.visitPropertyAccess(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    final n = node.identifier.name;
    if (members.containsKey(n)) _hit(node, n);
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final n = node.methodName.name;
    if (node.target != null && node.target is! ThisExpression && members.containsKey(n)) _hit(node, n);
    super.visitMethodInvocation(node);
  }
}

class _CondFinder extends RecursiveAstVisitor<void> {
  _CondFinder(this.fields, this.tested, this.bang, this.src);
  final Set<String> fields;
  final Set<String> Function(Expression, RegExp, String) tested;
  final String Function(String, Set<String>) bang;
  final String src;
  (int, int, String)? edit;

  static final _notNull = RegExp(r'(?<![\w.$])([A-Za-z_]\w*)\s*!=\s*null');
  static final _isNull = RegExp(r'(?<![\w.$])([A-Za-z_]\w*)\s*==\s*null');

  bool _try(AstNode? target, Set<String> names) {
    if (edit != null || target == null || names.isEmpty) return edit != null;
    final t = src.substring(target.offset, target.end);
    final nt = bang(t, names);
    if (nt != t) edit = (target.offset, target.end, nt);
    return edit != null;
  }

  @override
  void visitBinaryExpression(BinaryExpression node) {
    if (edit != null) return;
    final op = node.operator.lexeme;
    if (op == '&&' && _try(node.rightOperand, tested(node.leftOperand, _notNull, '&&'))) return;
    if (op == '||' && _try(node.rightOperand, tested(node.leftOperand, _isNull, '||'))) return;
    super.visitBinaryExpression(node);
  }

  @override
  void visitConditionalExpression(ConditionalExpression node) {
    if (edit != null) return;
    if (_try(node.thenExpression, tested(node.condition, _notNull, '&&'))) return;
    if (_try(node.elseExpression, tested(node.condition, _isNull, '||'))) return;
    super.visitConditionalExpression(node);
  }

  @override
  void visitIfStatement(IfStatement node) {
    if (edit != null) return;
    if (_try(node.thenStatement, tested(node.expression, _notNull, '&&'))) return;
    if (_try(node.elseStatement, tested(node.expression, _isNull, '||'))) return;
    super.visitIfStatement(node);
  }

  // O `if` de uma lista (`[a, if (pv != null) pv.last]`, `children: [if (x != null) Text(x)]`):
  // no build() o pv era local e promovia-se; num campo não (o curto do degrau 9, o painel_ecra
  // de um projeto real com o LayoutBuilder convertido).
  @override
  void visitIfElement(IfElement node) {
    if (edit != null) return;
    if (node.caseClause == null) {
      Set<String> unshadowed(Set<String> names) => names.where((n) => !_localAround(node, n)).toSet();
      if (_try(node.thenElement, unshadowed(tested(node.expression, _notNull, '&&')))) return;
      if (_try(node.elseElement, unshadowed(tested(node.expression, _isNull, '||')))) return;
    }
    super.visitIfElement(node);
  }

  /// [name] é, à volta de [node], um parâmetro de uma closure ou a variável de um `for` (de uma
  /// lista ou de uma instrução): aí o Dart promove-o sozinho e um `!` era um aviso.
  static bool _localAround(AstNode node, String name) {
    for (AstNode? a = node.parent; a != null && a is! ClassMember; a = a.parent) {
      final parts = switch (a) {
        ForElement() => a.forLoopParts,
        ForStatement() => a.forLoopParts,
        _ => null,
      };
      if (parts is ForEachPartsWithDeclaration && parts.loopVariable.name.lexeme == name) return true;
      if (parts is ForPartsWithDeclarations && parts.variables.variables.any((v) => v.name.lexeme == name)) return true;
      if (a is FunctionExpression && (a.parameters?.parameters.any((p) => p.name?.lexeme == name) ?? false)) return true;
    }
    return false;
  }

  // Um local ou parâmetro com o mesmo nome tapa o campo: aí o Dart promove, não se mexe.
  @override
  void visitFunctionDeclaration(FunctionDeclaration node) =>
      _scoped(node.functionExpression.parameters, node, () => super.visitFunctionDeclaration(node));

  @override
  void visitMethodDeclaration(MethodDeclaration node) =>
      _scoped(node.parameters, node, () => super.visitMethodDeclaration(node));

  void _scoped(FormalParameterList? params, AstNode body, void Function() go) {
    final shadow = <String>{
      for (final p in params?.parameters ?? const <FormalParameter>[])
        if (p.name != null) p.name!.lexeme,
      ...body.toSource().split(RegExp(r'[;{}]')).expand((st) {
        final m = RegExp(r'^\s*(?:final|var|late)\s+(?:[\w<>?,. ]+\s+)?([A-Za-z_]\w*)\s*=').firstMatch(st);
        return m == null ? const <String>[] : [m[1]!];
      }),
    }.intersection(fields);
    if (shadow.isEmpty) return go();
    final saved = {...fields};
    fields.removeAll(shadow);
    go();
    fields
      ..clear()
      ..addAll(saved);
  }
}

/// Põe `!` depois das LEITURAS de [names] em [code] (instruções, um bloco ou uma expressão),
/// com o analisador: não mexe em textos ('/books/book/…'), declarações, parâmetros de
/// closures com o mesmo nome, nomes de propriedades e argumentos, atribuições, comparações com
/// null, `??` e `?.`. Devolve null se o código não se deixar ler (fica a versão por regex).
///
/// Os nomes de [onlyInClosures] só levam `!` dentro de uma closure do código (são variáveis
/// locais que o Dart promove fora delas).
String? bangIdentifiers(String code, Set<String> names, {Set<String> onlyInClosures = const {}}) {
  if (names.isEmpty) return code;
  const wraps = [
    ('void _f() async {\n', '\n}'),
    ('void _f() async {\n', ';\n}'),
    ('final _e = ', ';'),
    ('void _f() async {\n', '\n}\n}'),
  ];
  for (final (pre, post) in wraps) {
    final r = parseString(content: '$pre$code$post', throwIfDiagnostics: false);
    if (r.errors.isNotEmpty) continue;
    final v = _BangFinder(names, onlyInClosures);
    r.unit.accept(v);
    final at = [
      for (final e in v.ends)
        if (e - pre.length >= 0 && e - pre.length <= code.length) e - pre.length,
    ]..sort();
    var out = code;
    for (final o in at.reversed) {
      out = out.replaceRange(o, o, '!');
    }
    return out;
  }
  return null;
}

class _BangFinder extends RecursiveAstVisitor<void> {
  _BangFinder(this.names, this.onlyInClosures);
  final Set<String> names;
  final Set<String> onlyInClosures;
  final ends = <int>[];

  /// Dentro de uma closure do código (a função `_f` que o embrulha para o ler não conta).
  bool _inClosure(AstNode node) {
    for (AstNode? a = node.parent; a != null; a = a.parent) {
      if (a is FunctionExpression && a.parent?.parent is! CompilationUnit) return true;
    }
    return false;
  }

  bool _shadowed(SimpleIdentifier node) {
    final n = node.name;
    for (AstNode? a = node.parent; a != null; a = a.parent) {
      if (a is FunctionExpression && (a.parameters?.parameters.any((p) => p.name?.lexeme == n) ?? false)) return true;
      if (a is ForStatement || a is ForElement) {
        final parts = a is ForStatement ? a.forLoopParts : (a as ForElement).forLoopParts;
        if (parts is ForEachPartsWithDeclaration && parts.loopVariable.name.lexeme == n) return true;
      }
      if (a is Block) {
        for (final st in a.statements) {
          if (st is VariableDeclarationStatement && st.variables.variables.any((v) => v.name.lexeme == n)) return true;
        }
      }
    }
    return false;
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (!names.contains(node.name) || node.inDeclarationContext()) return;
    final p = node.parent;
    if (p is PropertyAccess && identical(p.propertyName, node)) return;
    if (p is PrefixedIdentifier && identical(p.identifier, node)) return;
    if (p is MethodInvocation && identical(p.methodName, node)) return;
    if (p is Label) return;
    if (p is AssignmentExpression && identical(p.leftHandSide, node)) return;
    if (p is PostfixExpression) return; // x!, x++, x--
    if (p is PrefixExpression && (p.operator.lexeme == '++' || p.operator.lexeme == '--')) return;
    if (p is BinaryExpression) {
      final op = p.operator.lexeme;
      final other = identical(p.leftOperand, node) ? p.rightOperand : p.leftOperand;
      if ((op == '==' || op == '!=') && other is NullLiteral) return;
      if (op == '??' && identical(p.leftOperand, node)) return;
    }
    if (p is PropertyAccess && identical(p.target, node) && p.isNullAware) return;
    if (p is MethodInvocation && identical(p.target, node) && p.isNullAware) return;
    if (p is IndexExpression && identical(p.target, node) && p.isNullAware) return;
    if (p is IsExpression) return;
    // '$x' num texto: um anulável compila (escreve "null"); e `$x!` seria um ! no texto.
    if (p is InterpolationExpression && p.rightBracket == null) return;
    if (_shadowed(node)) return;
    if (onlyInClosures.contains(node.name) && !_inClosure(node)) return;
    ends.add(node.end);
  }
}

/// Um nome de tipo (`Foo`, `lib.Foo`): o alvo de um método estático ou de um construtor com nome.
bool _isTypeName(Expression e) => switch (e) {
  SimpleIdentifier() => RegExp(r'^_?[A-Z]').hasMatch(e.name),
  PrefixedIdentifier() => RegExp(r'^_?[A-Z]').hasMatch(e.identifier.name),
  _ => false,
};

/// O que um build() vai buscar ao contexto para mostrar: `AppL10n.of(context)`,
/// `Localizations.localeOf(context)`, `context.uiLang`, `context.churchToday()`. Não entra
/// em closures (o que um evento faz — `context.pop()` — não é uma leitura) nem conta o que
/// não são dados de mostrar (o Navigator, o tema, o tamanho do ecrã: com o MediaQuery na
/// chave, abrir o teclado refazia a lista e tirava o foco à caixa de texto).
/// Conta os usos da variável [name] num pedaço de código: o nome sozinho, não o rótulo de um
/// argumento (`child: …`) nem um membro de outro objeto (`x.child`, `x.child()`).
class _NameUses extends RecursiveAstVisitor<void> {
  _NameUses(this.name);

  final String name;
  int count = 0;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name != name) return;
    final p = node.parent;
    if (p is Label) return;
    if (p is PrefixedIdentifier && identical(p.identifier, node)) return;
    if (p is PropertyAccess && identical(p.propertyName, node)) return;
    if (p is MethodInvocation && identical(p.methodName, node) && p.target != null) return;
    count++;
  }
}

class _AmbientFinder extends RecursiveAstVisitor<void> {
  _AmbientFinder(this.text);

  /// O texto de um nó pela barreira do texto-fonte ([_Fonte.fonte]); null: recusado.
  final String? Function(Expression) text;
  final found = <String>{};

  /// Alguma leitura foi recusada pela barreira: a chave que a usava fica null.
  bool recusou = false;

  void _add(Expression node) {
    final t = text(node);
    if (t == null) {
      recusou = true;
    } else {
      found.add(t);
    }
  }

  static const _notData = {
    'Navigator',
    'Scaffold',
    'ScaffoldMessenger',
    'MediaQuery',
    'FocusScope',
    'Focus',
    'Form',
    'Overlay',
    'Directionality',
    'DefaultTextStyle',
    'View',
    'ModalRoute',
    'DefaultTabController',
    'PrimaryScrollController',
    'Scrollable',
    'Actions',
    'Shortcuts',
    'GoRouter',
    'GoRouterState',
    'Provider',
  };

  static bool _context(Expression? e) => e is SimpleIdentifier && e.name == 'context';

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final t = node.realTarget, args = node.argumentList.arguments, name = node.methodName.name;
    if (_context(t) && args.isEmpty && node.typeArguments == null && !_Converter._contextMembers.contains(name)) {
      _add(node);
      return;
    }
    if (t != null &&
        _isTypeName(t) &&
        args.length == 1 &&
        args.single is! NamedArgument &&
        _context(args.single.argumentExpression)) {
      final type = t is PrefixedIdentifier ? t.identifier.name : (t as SimpleIdentifier).name;
      if (!_notData.contains(type) && !type.endsWith('Theme')) _add(node);
      return;
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (_context(node.prefix) && !_Converter._contextMembers.contains(node.identifier.name)) {
      _add(node);
    }
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (_context(node.realTarget) && !_Converter._contextMembers.contains(node.propertyName.name)) {
      _add(node);
      return;
    }
    super.visitPropertyAccess(node);
  }
}

/// Um segmento de um SegmentedButton: o `ButtonSegment(…)` ([node]) e o que o TSegmentedButton
/// leva dele. [nested]: está dentro de um `for` ou de um `if` da lista (vale por vários ou nenhum).
class _SegmentCell {
  _SegmentCell(this.node, this.value, this.label, this.icon, this.nested);

  final Expression node, value, label;
  final String? icon;
  final bool nested;
}

/// Um item de um menu do Flutter, lido para virar um TMenuItem: o texto (null = separador), o
/// ícone, o que corre ao escolhê-lo ([press]) ou o `value` que o `onSelected` do menu recebe, a
/// condição do `if` à volta ([visibleIf]) e os itens que tem dentro (um SubmenuButton).
class _MenuSpec {
  _MenuSpec({
    this.caption,
    this.icon,
    this.measures = const {},
    this.enabled,
    this.press,
    this.value,
    this.visibleIf,
    this.checked,
    this.disabled = false,
    this.items = const [],
  });

  final Expression? caption, enabled, press, value, checked;
  final String? icon, visibleIf;
  final Map<String, num> measures;
  final bool disabled;
  final List<_MenuSpec> items;
}

/// Vê se um ramo de um widget que passa o estilo só tem o que o ParentFont representa (ver
/// `_Converter._styledBranch`): põe `false` em [ok] ao primeiro sinal de dúvida.
class _StyledBranchCheck extends RecursiveAstVisitor<void> {
  _StyledBranchCheck(this._c, this.ok);
  final _Converter _c;
  final List<bool> ok;

  void _no() => ok[0] = false;

  @override
  void visitIfElement(IfElement node) => _no();
  @override
  void visitForElement(ForElement node) => _no();
  @override
  void visitSpreadElement(SpreadElement node) => _no();
  @override
  void visitConditionalExpression(ConditionalExpression node) => _no();
  @override
  void visitFunctionExpression(FunctionExpression node) => _no();

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (_widget(node)) super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (_widget(node)) super.visitMethodInvocation(node);
  }

  /// Se [e] não é um widget, ou é um dos que o ramo pode ter, com a letra que o ParentFont
  /// representa (e então continua-se a ver dentro).
  bool _widget(Expression e) {
    if (!_Converter._isWidgetCreation(e)) return true;
    final w = _call(e);
    if (w == null || w.$2 != null || !_Converter._styledWidgets.contains(w.$1)) {
      _no();
      return false;
    }
    final style = w.$1 == 'Text' ? _named(w.$3, 'style') : null;
    if ((style != null && !_c._parentFontStyle(style)) || (w.$1 == 'Icon' && !_c._parentFontIcon(w.$3))) {
      _no();
      return false;
    }
    return true;
  }
}

/// As variáveis declaradas no build(), em qualquer bloco, mas não dentro de closures.
class _DerivedFinder extends RecursiveAstVisitor<void> {
  final vars = <VariableDeclaration>[];

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    vars.add(node);
    super.visitVariableDeclaration(node);
  }
}
