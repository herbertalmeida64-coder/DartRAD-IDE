// Tipos reais do ficheiro de origem, para o importador de ecrãs Flutter.
//
// O conversor lê o código só pela forma (parseString); aqui o mesmo ficheiro é analisado com o
// contexto do pacote dele (o .dart_tool/package_config.json do `pub get`), como faz o
// `flutter analyze`: cada expressão fica com o tipo que o Dart lhe dá. O conversor usa-o antes
// das suas deduções (que ficam para quando não há pub get nem SDK).
//
// Também se guarda, para cada tipo, de onde vêm as classes que ele nomeia, para a unidade gerada
// as importar (um `List<LeaderSection>` precisa do import de LeaderSection).
import 'dart:async';
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/session.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart'
    show
        DirectiveUriWithRelativeUriString,
        Element,
        ExtensionElement,
        GetterElement,
        InterfaceElement,
        LibraryElement,
        PrefixElement,
        VariableElement;
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
// (a coleção com uma cache partilhada só existe na implementação; ver [shareAnalysisCache])
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/analysis_context_collection.dart' show AnalysisContextCollectionImpl;
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/byte_store.dart' show ByteStore, MemoryCachingByteStore, NullByteStore;
import 'package:path/path.dart' as p;

import 'flutter_types_nomes.dart';

/// Os tipos de um ficheiro, por posição: `'início:fim'` de cada expressão → o tipo como se
/// escreve no código. [imports]: tipo → os `import` de que precisa.
class ResolvedTypes {
  const ResolvedTypes(
    this.types,
    this.imports, [
    this.shadowed = const {},
    this.constants = const {},
    this.widgets = const {},
    this.screens = const {},
    this.widgetness = const {},
    this.externalDrawers = const {},
    this.slots = const {},
    this.externalWidgets = const {},
    this.streamables = const {},
    this.rx = const {},
    this.externalTypes = const {},
    this.hidden = const {},
  ]);

  final Map<String, String> types;
  final Map<String, Set<String>> imports;

  /// Nomes declarados no ficheiro que um import dele também traz (uma classe `Actions` do
  /// projeto e a do Flutter): nome → os URI desses imports, como estão escritos e resolvidos.
  /// No ficheiro a declaração local ganha; noutro que importe os dois, o nome fica ambíguo.
  final Map<String, Set<String>> shadowed;

  /// Os números das constantes que o ficheiro lê, de onde quer que venham (m4-importador-1-1-21):
  /// `'início:fim'` do identificador (`cardWidth`, `m.cardWidth`, `Medidas.raio`) → o valor que o
  /// Dart lhe calcula (VariableElement.computeConstantValue). Sem o pub get fica vazio, e o
  /// conversor lê só os literais e as constantes do próprio ficheiro, como antes.
  final Map<String, double> constants;

  /// Os widgets que o texto sozinho não diz qual são (m4-importador-1-1-21): `'início:fim'` da
  /// criação → o nome do widget do Flutter (`Card`, `Image.asset`), pela biblioteca que o declara:
  /// os que vêm por um import com prefixo (`m.Card(…)`). Uma subclasse da app não entra.
  final Map<String, String> widgets;

  /// As classes do ficheiro que são ecrãs por uma base da app (m4-importador-1-1-21): têm build e
  /// o supertipo chega a um widget do Flutter sem ser diretamente (`class Perfil extends BaseEcra`,
  /// `ConsumerWidget`, `GetView`). Nome → `StatelessWidget`, ou `State:<widget>` para um State, ou
  /// `fora:<porquê>` quando, com dúvida, fica como estava: o build recebe mais do que o context (o
  /// `build(context, ref)` do ConsumerWidget) ou lê membros que uma base intermédia lhe dá (o `ref`
  /// do ConsumerState), que o formulário não tem (a regressão da E2: 123 erros em dois projetos
  /// reais).
  final Map<String, String> screens;

  /// Se cada chamada com maiúscula (`Matrix4.rotationZ(…)`, `Card(…)`) é um widget, pelo tipo
  /// estático (subtipo do Widget do Flutter): `'início:fim'` → sim ou não (m4-importador-1-1-21).
  /// Sem o pub get fica vazio, e o importador adivinha pelo nome, como antes.
  final Map<String, bool> widgetness;

  /// As gavetas que o ecrã recebe pelo construtor e que outro ficheiro do pacote lhe dá
  /// (m4-importador-1-1-21, fatia 3: `SongsTab(androidDrawer: _AndroidDrawer())` no main.dart do
  /// platform_design): campo do widget → (o código do Drawer, os imports de que ele precisa). Só
  /// com um valor, e só um Drawer escrito ou o build de uma classe sem parâmetros desse ficheiro.
  final Map<String, (String, List<String>)> externalDrawers;

  /// O lugar de cada argumento pelo tipo DECLARADO do parâmetro (m4-importador-1-1-21, ponto 5.3 do
  /// parecer de 08/12): `'início:fim'` da expressão do argumento → `widget` (Widget), `widget?`
  /// (Widget?), `widgets` (List ou Iterable de Widget), `builder` (uma função que devolve um
  /// Widget), `preferredSize` (um PreferredSizeWidget: o appBar, com o contrato da altura) ou
  /// `nenhum` (outra coisa: um Matrix4, um texto). Sem o pub get fica vazio.
  final Map<String, String> slots;

  /// Os widgets da app que o ecrã cria e que estão declarados noutro ficheiro do próprio pacote
  /// (lacuna 4 dos corpora): nome da classe → (a declaração dela, os imports de que ela precisa). Só
  /// StatelessWidget públicos do lib/ do pacote (nunca de dependências), sem nomes privados do
  /// ficheiro deles, até [maxExternalWidgetDepth] níveis e sem repetir uma classe (os ciclos). O
  /// conversor trata-os como os do próprio ficheiro: no lugar, cartão em código, ou host.
  final Map<String, (String, List<String>)> externalWidgets;

  /// Os tipos lidos por `watch<T>()` que são um Bloc ou um Cubit (StateStreamable do pacote bloc),
  /// pelo nome da classe (L1 das bibliotecas de estado). Um Bloc não é Listenable: o formulário
  /// ouve o `stream` dele com o TForm.listenStream, não com o addListener (os 8 erros do
  /// photobooth). Sem o pub get fica vazio, e o watch fica no addListener, como antes.
  final Set<String> streamables;

  /// As expressões que são um observável do GetX (subtipo do RxInterface do pacote get), por
  /// posição `'início:fim'` (L3: o Obx ouve o `.stream` delas). Sem o pub get fica vazio, e o Obx
  /// fica no host.
  final Set<String> rx;

  /// Os tipos das expressões de cada widget de [externalWidgets], com as posições contadas a partir
  /// do início da declaração dele (`'início:fim'`): o conversor desloca-as para onde o código de fora
  /// fica no fim da fonte ([withExternalAt]). Sem eles, as variáveis do build de um widget de fora que
  /// passa a moldura ficavam dynamic (o LeaderboardView do io_flip, no completo de 6b33da4d).
  final Map<String, Map<String, String>> externalTypes;

  /// Os nomes que o ficheiro escreve e a unidade gerada não vê: por resolver, ou privados de topo
  /// de outro ficheiro da biblioteca (m4-importador-1-2-31, regra 5 da barreira do texto-fonte).
  final Set<String> hidden;

  /// Uma cópia com os tipos do widget de fora [name] postos a partir da posição [base] da fonte.
  ResolvedTypes withExternalAt(String name, int base) {
    final rel = externalTypes[name];
    if (rel == null || rel.isEmpty) return this;
    final moved = <String, String>{...types};
    for (final e in rel.entries) {
      final (o, f) = switch (e.key.split(':')) {
        [final a, final b] => (int.parse(a), int.parse(b)),
        _ => throw FormatException('posição inválida: ${e.key}'),
      };
      moved['${o + base}:${f + base}'] = e.value;
    }
    return ResolvedTypes(
      moved,
      imports,
      shadowed,
      constants,
      widgets,
      screens,
      widgetness,
      externalDrawers,
      slots,
      externalWidgets,
      streamables,
      rx,
      externalTypes,
      hidden,
    );
  }

  /// O número da constante em [offset]..[end], ou null.
  double? constantAt(int offset, int end) => constants['$offset:$end'];

  static const empty = ResolvedTypes({}, {});

  bool get isEmpty => types.isEmpty;

  /// O tipo da expressão que ocupa [offset]..[end] no ficheiro, ou null.
  String? at(int offset, int end) => types['$offset:$end'];
}

/// Analisa [file] com o contexto do pacote dele e devolve os tipos das expressões. [sdkPath]: o
/// SDK do Dart (no IDE, `<flutter>/bin/cache/dart-sdk`); null = o do Dart que está a correr.
/// Sem pub get, sem SDK, ou com qualquer erro: [ResolvedTypes.empty] (o importador continua com
/// as deduções dele). Para vários ficheiros, um [TypeResolver]: este cria e larga uma coleção só
/// para [file].
Future<ResolvedTypes> resolveTypes(String file, {String? sdkPath}) async {
  final resolver = TypeResolver(sdkPath: sdkPath);
  try {
    return await resolver.resolve(file);
  } finally {
    await resolver.dispose();
  }
}

/// O limite de tempo por ficheiro do banco (DECISÃO do Líder, 10/12). Com a coleção partilhada, o
/// primeiro ficheiro de um pacote grande analisa quase o pacote todo e os outros aproveitam-no; o
/// limite é para esse primeiro caber nele.
const defaultResolveLimit = Duration(seconds: 90);

/// [work], ou [ResolvedTypes.empty] se passar de [limit] (e então chama [onLate]). Sem limite
/// (null), espera por [work]. O trabalho que passou do tempo não se cancela: acaba por si e o
/// resultado deita-se fora. O corte só acontece quando a análise cede a vez ao ciclo de eventos:
/// o agendador do analyzer cede entre pedidos (de 2 em 2 ms de trabalho), não a meio da análise
/// de um grupo de bibliotecas, que corre de seguida; uma análise assim acaba antes de o corte
/// chegar.
Future<ResolvedTypes> withTimeLimit(Future<ResolvedTypes> work, Duration? limit, void Function() onLate) {
  if (limit == null) return work;
  return work.timeout(
    limit,
    onTimeout: () {
      onLate();
      return ResolvedTypes.empty;
    },
  );
}

/// A nota do ficheiro [rel] que passou do limite [limit] e se importou sem os tipos.
String typesTimeoutNote(String rel, Duration limit) =>
    'tipos: $rel passou o limite de ${limit.inSeconds} s e foi importado sem os tipos resolvidos';

/// Os tipos de vários ficheiros com uma AnalysisContextCollection por pacote, reutilizada (DECISÃO
/// do Líder, 10/12). Antes cada ficheiro criava a sua e voltava a analisar o pacote: o invoiceninja,
/// 526 ficheiros num pacote de 980, não acabava no corpora-cab6f41. Quem o cria chama [dispose] no
/// fim. Os ficheiros do pacote não devem mudar entre duas chamadas (a coleção não os volta a ler).
class TypeResolver {
  TypeResolver({this.sdkPath, this.limit});

  /// O SDK do Dart (no IDE, `<flutter>/bin/cache/dart-sdk`); null = o do Dart que está a correr.
  final String? sdkPath;

  /// O tempo máximo por ficheiro (o banco: [defaultResolveLimit]); null = sem limite (o IDE).
  final Duration? limit;

  /// As coleções, pela chave do pacote ([_keyOf]).
  final _collections = <String, AnalysisContextCollection>{};

  /// Os cortes seguidos de cada pacote, pela chave.
  final _cuts = <String, int>{};

  /// As chaves dos pacotes desligados pelo disjuntor.
  final _disabled = <String>{};

  /// Os ficheiros que passaram de [limit] e ficaram sem tipos.
  final timedOut = <String>[];

  /// As raízes dos pacotes que o disjuntor desligou ([maxCutsPerPackage] cortes seguidos).
  final disabledPackages = <String>[];

  /// Quantas coleções há (uma por pacote).
  int get collections => _collections.length;

  /// Os tipos de [file]: [ResolvedTypes.empty] sem pub get, sem SDK, com qualquer erro, ou se
  /// passar de [limit] (e aí o ficheiro vai para [timedOut]). Num corte, a coleção do pacote
  /// larga-se: a análise que passou do tempo continua a correr nela, e o ficheiro seguinte ficava à
  /// espera atrás dela (a revisão, HIGH 1). O corte não pára a análise (ver [withTimeLimit]): cada
  /// coleção nova voltava a analisar o pacote e podia passar outra vez do limite, N × 90 s (o MEDIUM
  /// da Segurança). Por isso o disjuntor: depois de [maxCutsPerPackage] cortes seguidos, o resto do
  /// pacote segue sem tipos e não se abre mais coleção para ele.
  Future<ResolvedTypes> resolve(String file) async {
    final root = _rootOf(file);
    final key = _keyOf(root);
    if (_disabled.contains(key)) return ResolvedTypes.empty;
    var cut = false;
    final r = await withTimeLimit(analyse(file), limit, () {
      cut = true;
      timedOut.add(file);
      final coll = _collections.remove(key);
      if (coll != null) unawaited(coll.dispose().catchError((Object _) {}));
    });
    if (!cut) {
      _cuts.remove(key);
      return r;
    }
    final n = (_cuts[key] ?? 0) + 1;
    _cuts[key] = n;
    if (n >= maxCutsPerPackage && _disabled.add(key)) disabledPackages.add(root);
    return r;
  }

  /// Larga as coleções dos pacotes que não são o de [file] (o IDE, quando os ficheiros de um pacote
  /// acabam e vêm os de outro: a memória do primeiro não fica presa até ao fim da importação).
  Future<void> releaseOthers(String file) async {
    final key = _keyOf(_rootOf(file));
    final others = [
      for (final k in _collections.keys)
        if (k != key) k,
    ];
    for (final k in others) {
      await _disposeQuietly(_collections.remove(k)!);
    }
  }

  /// A raiz do pacote de [file] (a pasta do pubspec.yaml; sem ele, a pasta do ficheiro).
  static String _rootOf(String file) {
    final path = p.normalize(p.absolute(file));
    return _packageRoot(path) ?? p.dirname(path);
  }

  /// A chave de um pacote no mapa: no Windows, sem diferença de maiúsculas (`C:\App` e `c:\app` são
  /// a mesma pasta e teriam duas coleções).
  static String _keyOf(String root) => Platform.isWindows ? root.toLowerCase() : root;

  /// A análise de [file] sem limite, com a coleção do pacote dele (os testes substituem-na).
  // (a coleção não volta a ler um ficheiro que mude a meio; se um dia for preciso, um
  // `contextFor(path).changeFile(path)` e `await applyPendingFileChanges()` antes do
  // getResolvedUnit: a Segurança, LOW 3, para depois)
  Future<ResolvedTypes> analyse(String file) async {
    try {
      final path = p.normalize(p.absolute(file));
      final root = _rootOf(path);
      final coll = _collections[_keyOf(root)] ??= newAnalysisCollection([root], sdkPath: sdkPath ?? _defaultSdk());
      return await _typesOf(coll, path, root);
    } catch (_) {
      return ResolvedTypes.empty;
    }
  }

  /// Larga as coleções (uma que falhe ao largar não impede as outras).
  Future<void> dispose() async {
    final all = [..._collections.values];
    _collections.clear();
    for (final c in all) {
      await _disposeQuietly(c);
    }
  }

  static Future<void> _disposeQuietly(AnalysisContextCollection c) async {
    try {
      await c.dispose();
    } catch (_) {
      // (largar é o fim: um erro aqui não muda os tipos já devolvidos)
    }
  }
}

/// A cache dos resultados do analisador partilhada pelas coleções seguintes (null = cada coleção tem a
/// sua, como sempre). Só os testes a ligam ([shareAnalysisCache]).
ByteStore? _sharedAnalysisStore;

/// Liga, para o resto do processo, uma cache em memória (no máximo [maxBytes]) dos resultados do
/// analisador, partilhada por todas as coleções que se criarem depois: o SDK e o Flutter analisam-se uma
/// vez e não em cada pacote. É para os testes (cada caso cria um pacote e uma coleção, e o Flutter levava
/// ~10 s em cada um: os timeouts do lote 31). As chaves são assinaturas do conteúdo, como na cache do
/// servidor de análise, por isso pacotes diferentes partilham-na sem se misturarem. O IDE e o portão
/// não a ligam: ficam como estavam.
void shareAnalysisCache({int maxBytes = 512 << 20}) =>
    _sharedAnalysisStore ??= MemoryCachingByteStore(NullByteStore(), maxBytes);

/// Uma coleção do analisador para [includedPaths], com a cache partilhada se estiver ligada
/// ([shareAnalysisCache]). Os testes que analisam o código gerado usam-na também.
AnalysisContextCollection newAnalysisCollection(List<String> includedPaths, {String? sdkPath}) {
  final store = _sharedAnalysisStore;
  return store == null
      ? AnalysisContextCollection(includedPaths: includedPaths, sdkPath: sdkPath)
      : AnalysisContextCollectionImpl(includedPaths: includedPaths, sdkPath: sdkPath, byteStore: store);
}

/// Os cortes seguidos que desligam os tipos de um pacote (DECISÃO do Líder, 10/12).
const maxCutsPerPackage = 2;

/// A nota de um pacote desligado pelo disjuntor do [TypeResolver]; [rel] é a raiz do pacote relativa
/// ao projeto (`.` é o próprio projeto).
String typesDisabledNote(String rel) =>
    'tipos: desligados no pacote ${rel == '.' ? 'da raiz do projeto' : rel} após $maxCutsPerPackage cortes';

/// Os tipos de [path] com [coll], a coleção do pacote em [root].
Future<ResolvedTypes> _typesOf(AnalysisContextCollection coll, String path, String root) async {
  final result = await coll.contextFor(path).currentSession.getResolvedUnit(path);
  if (result is! ResolvedUnitResult) return ResolvedTypes.empty;
  // O próprio ficheiro, como file: e como package:<nome>/<caminho em lib/> (com o pub get, as
  // classes dele vêm com o URI do pacote).
  final self = <Uri>{Uri.file(path)};
  final name = RegExp(r'^name:\s*(\w+)', multiLine: true).firstMatch(
    File(p.join(root, 'pubspec.yaml')).existsSync() ? File(p.join(root, 'pubspec.yaml')).readAsStringSync() : '',
  )?[1];
  final lib = p.join(root, 'lib');
  if (name != null && p.isWithin(lib, path)) {
    self.add(Uri.parse('package:$name/${p.relative(path, from: lib).replaceAll(r'\', '/')}'));
  }
  final c = _Collector(self);
  result.unit.accept(c);
  // Os nomes do ficheiro que os imports sem prefixo também trazem.
  final shadowed = <String, Set<String>>{};
  final declared = <String>{
    for (final d in result.unit.declarations)
      if (d is ClassDeclaration) d.namePart.typeName.lexeme,
  };
  for (final imp in result.libraryFragment.libraryImports) {
    if (imp.prefix != null) continue;
    final uri = imp.uri;
    final uris = <String>{
      if (uri is DirectiveUriWithRelativeUriString) uri.relativeUriString,
      if (imp.importedLibrary case final l?) l.uri.toString(),
    };
    for (final n in declared) {
      if (!n.startsWith('_') && imp.namespace.get2(n) != null) (shadowed[n] ??= {}).addAll(uris);
    }
  }
  // (os imports da gaveta noutro ficheiro deixam de fora o próprio ecrã e as bibliotecas que ele já
  // importa sem prefixo, pelo URI resolvido: o mesmo ficheiro escrito de outra maneira, `widgets.dart`
  // no ecrã e `package:app/widgets.dart` no outro, dava o "Duplicate import" do form_songs_tab do
  // platform_design, no completo de 82805e9)
  final known = <Uri>{
    ...self,
    for (final imp in result.libraryFragment.libraryImports)
      if (imp.prefix == null)
        if (imp.importedLibrary case final l?) l.uri,
  };
  final drawerParts = <String, (ResolvedUnitResult, AstNode)>{};
  final drawers = await _externalDrawers(coll.contextFor(path).currentSession, root, result, known, drawerParts);
  final externalTypes = <String, Map<String, String>>{};
  final appWidgets = await _externalWidgets(
    coll.contextFor(path).currentSession,
    root,
    name,
    result,
    known,
    self,
    externalTypes,
    c,
    drawerParts.values,
  );
  return ResolvedTypes(
    c.types,
    c.imports,
    shadowed,
    c.constants,
    c.widgets,
    _screens(result.unit),
    c.widgetness,
    drawers,
    c.slots,
    appWidgets,
    c.streamables,
    c.rx,
    externalTypes,
    nomesEscondidos(result.unit, path),
  );
}

/// As listas que rolam (precisam de uma altura limitada de quem as tem por cima).
final _scrollers = RegExp(
  r'\b(GridView|ListView|CustomScrollView|PageView|SingleChildScrollView|TabBarView|NestedScrollView|'
  r'ReorderableListView)\b',
);

/// Se [cls] tem uma lista que rola dentro de uma caixa que lhe limita a altura (ConstrainedBox,
/// LimitedBox, ou SizedBox com altura): a forma D.
bool _boundedScroller(ClassDeclaration cls) {
  final finder = _BoundedScroller();
  cls.accept(finder);
  return finder.found;
}

/// Os nomes dos widgets criados numa árvore (`ListView`, `GridView`…, sem o construtor com nome).
class _CreationNames extends RecursiveAstVisitor<void> {
  final names = <String>{};

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    names.add(node.constructorName.type.name.lexeme);
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final t = node.target;
    if (t == null) names.add(node.methodName.name);
    if (t is SimpleIdentifier) names.add(t.name); // (ListView.builder: o tipo é o alvo)
    super.visitMethodInvocation(node);
  }
}

class _BoundedScroller extends RecursiveAstVisitor<void> {
  var found = false;

  void _check(String name, ArgumentList args, AstNode node) {
    final bounds = name == 'ConstrainedBox' ||
        name == 'LimitedBox' ||
        (name == 'SizedBox' && args.arguments.whereType<NamedArgument>().any((a) => a.name.lexeme == 'height'));
    if (!bounds) return;
    // (pelos nomes das criações lá dentro, não pelo texto: um Text('ListView') não é uma lista)
    final inside = _CreationNames();
    args.accept(inside);
    if (inside.names.any((n) => _scrollers.hasMatch(n))) found = true;
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _check(node.constructorName.type.name.lexeme, node.argumentList, node);
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.target == null) _check(node.methodName.name, node.argumentList, node);
    super.visitMethodInvocation(node);
  }
}

/// Se o build de [cls] devolve uma pílula: um Container (ou DecoratedBox) sem largura cujo filho é um
/// Text.
bool _pill(ClassDeclaration cls) {
  final build = cls.body.members.whereType<MethodDeclaration>().where((m) => m.name.lexeme == 'build').firstOrNull;
  final body = build?.body;
  final root = switch (body) {
    ExpressionFunctionBody(:final expression) => expression,
    BlockFunctionBody(:final block) => block.statements.whereType<ReturnStatement>().lastOrNull?.expression,
    _ => null,
  };
  (String, ArgumentList)? call(Expression? e) => switch (e) {
    InstanceCreationExpression(:final constructorName, :final argumentList) =>
      (constructorName.type.name.lexeme, argumentList),
    MethodInvocation(target: null, :final methodName, :final argumentList) => (methodName.name, argumentList),
    _ => null,
  };
  final c = call(root);
  if (c == null || (c.$1 != 'Container' && c.$1 != 'DecoratedBox')) return false;
  final named = {for (final a in c.$2.arguments.whereType<NamedArgument>()) a.name.lexeme: a.argumentExpression};
  return !named.containsKey('width') && call(named['child'])?.$1 == 'Text';
}

/// Se o build de [cls] dá a um widget uma medida (width, height…) que vem de um campo da classe.
bool _sizeFromField(ClassDeclaration cls) {
  final fields = {
    for (final f in cls.body.members.whereType<FieldDeclaration>())
      for (final v in f.fields.variables) v.name.lexeme,
  };
  if (fields.isEmpty) return false;
  final types = {
    for (final f in cls.body.members.whereType<FieldDeclaration>())
      for (final v in f.fields.variables) v.name.lexeme: f.fields.type?.toSource() ?? '',
  };
  final finder = _SizeFromField(fields, types);
  cls.accept(finder);
  return finder.found;
}

class _SizeFromField extends RecursiveAstVisitor<void> {
  _SizeFromField(this.fields, this.numericFields);
  final Set<String> fields;

  /// O tipo declarado de cada campo (o `double` de `final double largura`).
  final Map<String, String> numericFields;
  var found = false;

  static const _sizes = {
    'width', 'height', 'size', 'dimension', 'minWidth', 'maxWidth', 'minHeight', 'maxHeight', 'extent', 'itemExtent',
  };

  @override
  void visitNamedArgument(NamedArgument node) {
    if (_sizes.contains(node.name.lexeme) && !_textWidth(node)) {
      final ids = <String>[];
      node.argumentExpression.accept(_Ids(ids));
      if (ids.any(fields.contains)) found = true;
    }
    super.visitNamedArgument(node);
  }

  /// `SizedBox(width: campo, child: Text(…))` sem altura: o conversor dá a largura ao texto, no cartão
  /// (o CelNum de um projeto real, o degrau 8). O mesmo que o conversor aceita (o `_liveNumber` dele): o nome
  /// solto de um campo de tipo double, int ou num não nulo, e um `Text(…)` sem construtor com nome; o
  /// resto (uma conta, um `double?`, o Text.rich) fica como hoje.
  bool _textWidth(NamedArgument node) {
    if (node.name.lexeme != 'width') return false;
    final w = node.argumentExpression.unParenthesized;
    if (w is! SimpleIdentifier || !const {'double', 'int', 'num'}.contains(numericFields[w.name])) return false;
    final call = node.parent?.parent;
    final (name, args) = switch (call) {
      InstanceCreationExpression(:final constructorName, :final argumentList) =>
        (constructorName.type.name.lexeme, argumentList),
      MethodInvocation(target: null, :final methodName, :final argumentList) => (methodName.name, argumentList),
      _ => ('', null),
    };
    if (name != 'SizedBox' || args == null) return false;
    final named = {for (final a in args.arguments.whereType<NamedArgument>()) a.name.lexeme: a.argumentExpression};
    final child = named['child'];
    final childName = switch (child) {
      InstanceCreationExpression(:final constructorName) when constructorName.name == null =>
        constructorName.type.name.lexeme,
      MethodInvocation(target: null, :final methodName) => methodName.name,
      _ => '',
    };
    return !named.containsKey('height') && childName == 'Text';
  }
}

class _Ids extends RecursiveAstVisitor<void> {
  _Ids(this.out);
  final List<String> out;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    out.add(node.name);
    super.visitSimpleIdentifier(node);
  }
}

/// Se o nome de [e] se pode escrever com o código de [unit]: o ficheiro não conhece o nome, ou o
/// nome chega lá a esse mesmo elemento e a nenhum outro (dois com o mesmo nome são ambíguos).
bool Function(Element e) _visibleIn(ResolvedUnitResult unit) => (e) {
  final name = e.name;
  final uri = e.library?.uri;
  if (name == null || uri == null) return false;
  // (o import implícito do dart:core está na lista: um pacote com um `Duration` seu dá dois pares)
  final seen = <(Uri?, String?)>{};
  for (final imp in unit.libraryFragment.libraryImports) {
    if (imp.prefix != null) continue;
    final x = imp.namespace.get2(name);
    if (x != null) seen.add((x.library?.uri, x.name));
  }
  // Da própria biblioteca: nenhum import pode trazer outro com o mesmo nome (na unidade, os dois
  // chegam por import e ficam ambíguos).
  if (uri == unit.libraryElement.uri) return seen.every((x) => x == (uri, name));
  // Um nome que o ficheiro não conhece não choca com nada ali (o modelo de um bloc que ele nunca
  // importa: o HIGH 1 da Segurança); um que conhece tem de ser este, e só este.
  return seen.isEmpty || (seen.length == 1 && seen.single == (uri, name));
};

/// Um elemento pelo nome e pela biblioteca que o declara (o getter e a variável de topo são o mesmo).
typedef _Id = (Uri?, String);

_Id _idOf(Element e) => (e.library?.uri, e.name ?? '');

/// Um namespace que entra na unidade gerada: o de um import ou o exportNamespace de uma biblioteca.
/// [prefixed]: o de um import com prefixo, que não traz nomes à unidade (só as extensões).
class _Space {
  _Space(this.get, this.all, {this.prefixed = false});

  final Element? Function(String name) get;
  final Iterable<Element> Function() all;
  final bool prefixed;

  /// As extensões deste namespace, calculadas uma vez.
  late final List<ExtensionElement> extensions = [...all().whereType<ExtensionElement>()];
}

/// Os namespaces que o código de [unit] leva para a unidade: os imports escritos no ficheiro, o
/// dart:core implícito, que todas as unidades têm, e a própria biblioteca quando o ficheiro não é uma
/// parte. Os de outros fragmentos não: o conversor só copia os imports do ficheiro, e um `part of` não
/// os tem (HIGH da 4.ª revisão da B1). [allFragments]: os de toda a biblioteca, os que o código vê
/// (para as extensões, ver [_ownExtensions]).
List<_Space> _spacesOf(ResolvedUnitResult unit, {bool allFragments = false}) {
  // (os que o conversor copia são as diretivas `import` escritas no ficheiro, pelo elemento de cada uma;
  // num `part of` não há nenhuma, e o import do próprio ficheiro, uma parte, não traz a biblioteca: o
  // _bottom_text_content da wonderous perdia o `import 'dart:ui'` do TextAlign, completo de 73491a31)
  final part = unit.unit.directives.any((d) => d is PartOfDirective);
  final imports = allFragments
      ? [for (final fragment in unit.libraryElement.fragments) ...fragment.libraryImports]
      : [
          for (final d in unit.unit.directives.whereType<ImportDirective>()) ?d.libraryImport,
          for (final fragment in unit.libraryElement.fragments)
            for (final imp in fragment.libraryImports)
              if (imp.isSynthetic) imp,
        ];
  return [
    for (final imp in imports)
      _Space(imp.namespace.get2, () => imp.namespace.definedNames2.values, prefixed: imp.prefix != null),
    if (allFragments || !part) _libSpace(unit.libraryElement),
  ];
}

/// O exportNamespace de [lib] (um por biblioteca: o [_UnitNames] não junta o mesmo duas vezes).
_Space _libSpace(LibraryElement lib) => _spaceOfLib[lib] ??= _Space(
  lib.exportNamespace.get2,
  () => [...lib.exportNamespace.definedNames2.values, ...lib.extensions],
);

final _spaceOfLib = Expando<_Space>('libSpace');

/// Os nomes de topo que um pedaço de código escreve (sem prefixo e sem os privados, que se copiam) e
/// os membros de extensões que chama.
class _UsedNames extends RecursiveAstVisitor<void> {
  final names = <String, Set<_Id>>{};
  final extMembers = <(String, ExtensionElement)>{};

  void _add(Element? e) {
    if (e == null) return;
    final name = e.name;
    if (name == null || name.isEmpty || name.startsWith('_')) return;
    final owner = e.enclosingElement;
    if (owner is LibraryElement) (names[name] ??= {}).add(_idOf(e));
    if (owner is ExtensionElement) extMembers.add((name.replaceAll('=', ''), owner));
  }

  // (as diretivas não escrevem nomes: o `hide Card, Element` do clash_scene do io_flip contava o Card e
  // o Element do Flutter como usados, e os tipos do game_domain ficavam dynamic; completo de 257ecc6f)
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
  void visitNamedType(NamedType node) {
    if (node.importPrefix == null) _add(node.element);
    super.visitNamedType(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final parent = node.parent;
    final prefixed = switch (parent) {
      PrefixedIdentifier(:final prefix, :final identifier) => identifier == node && prefix.element is PrefixElement,
      MethodInvocation(:final target, :final methodName) =>
        methodName == node && target is SimpleIdentifier && target.element is PrefixElement,
      _ => false,
    };
    if (!prefixed && !node.inDeclarationContext()) _add(node.element);
    super.visitSimpleIdentifier(node);
  }
}

/// O namespace da unidade gerada (m4-importador-1-1-35, B1): os namespaces que lá entram e os nomes
/// que o código lá escreve. Um pedaço novo (um widget de fora, um tipo deduzido) só entra se, com
/// ele, nenhum nome escrito chegar a dois elementos (o modelo `Jogador` e o widget `Jogador`: o
/// ambiguous_import). Os conflitos que já havia antes (um nome do ecrã que um import dele também
/// traz) não contam: só os que o pedaço novo cria.
class _UnitNames {
  _UnitNames(this._spaces, _UsedNames used, Set<ExtensionElement> ownExt) {
    _base.addAll(_spaces);
    for (final e in used.names.entries) {
      (_used[e.key] ??= {}).addAll(e.value);
    }
    for (final (m, x) in used.extMembers) {
      _extUsed.add((m, x, ownExt));
    }
  }

  final List<_Space> _spaces;

  /// Os que vão de certeza para a unidade: o ecrã, as gavetas e os widgets de fora aceites. Os dos
  /// tipos não: o import de um tipo só sai se o conversor o escrever (HIGH da 2.ª revisão da B1).
  final _base = <_Space>{};
  final _used = <String, Set<_Id>>{};
  final _extUsed = <(String, ExtensionElement, Set<ExtensionElement>)>[];

  /// A que elementos o nome [name] chega em [spaces] (sem os imports com prefixo). Como no Dart, um
  /// de uma biblioteca `dart:` perde para um que não o é, sem ambiguidade (o ContentType do dart:io e
  /// o do finamp: o completo de 257ecc6f).
  static Set<_Id> _reach(String name, Iterable<_Space> spaces) {
    final all = {
      for (final s in spaces)
        if (!s.prefixed)
          if (s.get(name) case final e?) _idOf(e),
    };
    final mine = all.where((id) => id.$1?.scheme != 'dart').toSet();
    return mine.isEmpty ? all : mine;
  }

  /// Se uma extensão de [spaces] que o código não via ([ownExt]) tem um membro [member]: as duas
  /// ficavam a servir a mesma chamada. É a regra do ALTO 1 do parecer da B1: extensões a mais na
  /// unidade, sem membros com esse nome, não contam.
  static bool _extClash(String member, ExtensionElement used, Set<ExtensionElement> ownExt, Iterable<_Space> spaces) {
    for (final s in spaces) {
      for (final x in s.extensions) {
        if (x == used || ownExt.contains(x)) continue;
        if ([...x.methods, ...x.getters, ...x.setters].any((m) => m.name?.replaceAll('=', '') == member)) return true;
      }
    }
    return false;
  }

  /// O prefixo do import de [lib] na unidade (`radt1`, `radt2`…), o mesmo para a mesma biblioteca.
  /// (um nome que o código já escreve, `radt1` numa variável, fica de fora: tapava o prefixo; LOW 1 da
  /// revisão da 1-1-37)
  String prefixFor(Uri lib) {
    final had = _prefixes[lib];
    if (had != null) return had;
    var n = _prefixes.length + 1;
    while (_used.containsKey('radt$n') || _prefixes.containsValue('radt$n')) {
      n++;
    }
    return _prefixes[lib] = 'radt$n';
  }

  final _prefixes = <Uri, String>{};

  /// Se o nome de [id] já chega na unidade a esse elemento, e só a ele, pelo que lá vai de certeza.
  bool reachesOnly(_Id id) {
    final r = _reach(id.$2, _base);
    return r.length == 1 && r.single == id;
  }

  /// Se o pedaço que escreve [names] (e chama os membros de extensões de [code]) e traz [spaces]
  /// cabe na unidade (ver a classe). [ownExt]: as extensões que o código do pedaço já via.
  bool fits(Map<String, Set<_Id>> names, List<_Space> spaces, {_UsedNames? code, Set<ExtensionElement>? ownExt}) {
    final all = [..._spaces, ...spaces];
    for (final e in names.entries) {
      final want = {...e.value, ...?_used[e.key]};
      if (want.length > 1) return false;
      if (!_reach(e.key, all).every(want.contains)) return false;
    }
    if (spaces.isNotEmpty) {
      for (final e in _used.entries) {
        if (names.containsKey(e.key)) continue;
        if (!spaces.any((s) => !s.prefixed && s.get(e.key) != null)) continue;
        // (a que chegava antes; um nome que a unidade nem define, o TextStyle de um ecrã num `part of`,
        // que não tem imports, não muda de sentido: o completo de 73491a31, wonderous)
        final before = _reach(e.key, _spaces);
        if (before.isEmpty) continue;
        // (com todos: a regra do dart: vale para o conjunto, não só para os novos)
        final after = _reach(e.key, all);
        if (!after.every((id) => e.value.contains(id) || before.contains(id))) return false;
      }
    }
    if (code != null) {
      for (final (m, x) in code.extMembers) {
        if (_extClash(m, x, ownExt ?? const {}, all)) return false;
      }
    }
    if (spaces.isNotEmpty) {
      for (final (m, x, own) in _extUsed) {
        if (_extClash(m, x, own, spaces)) return false;
      }
    }
    return true;
  }

  /// Dá [spaces] (já juntos com [add]) como certos na unidade: os imports deles saem.
  void addBase(List<_Space> spaces) => _base.addAll(spaces);

  /// Junta o pedaço que [fits] aceitou. [base]: os imports dele vão de certeza para a unidade (uma
  /// gaveta, um widget de fora), e não só se o conversor escrever o tipo.
  void add(
    Map<String, Set<_Id>> names,
    List<_Space> spaces, {
    _UsedNames? code,
    Set<ExtensionElement>? ownExt,
    bool base = false,
  }) {
    for (final s in spaces) {
      if (!_spaces.contains(s)) _spaces.add(s);
    }
    if (base) _base.addAll(spaces);
    for (final e in names.entries) {
      (_used[e.key] ??= {}).addAll(e.value);
    }
    if (code != null) {
      for (final (m, x) in code.extMembers) {
        _extUsed.add((m, x, ownExt ?? const {}));
      }
    }
  }
}

/// Se a unidade já vê [uri] por inteiro: está no [known] e o ecrã não a importa com show/hide (um
/// `show A` não traz o B que outro código use). Um ficheiro do próprio ecrã conta sempre.
bool _seenWhole(ResolvedUnitResult result, Set<Uri> known, Uri uri) =>
    known.contains(uri) &&
    (uri.scheme == 'file' ||
        result.libraryFragment.libraryImports.every((i) => i.importedLibrary?.uri != uri || i.combinators.isEmpty));

/// As extensões que o código de [unit] vê: as dos imports da biblioteca dele, de todos os fragmentos
/// (num `part of` são os da biblioteca: o _info_column da wonderous, no completo de 257ecc6f), também com
/// prefixo, e as dela.
Set<ExtensionElement> _ownExtensions(ResolvedUnitResult unit) => {
  for (final s in _spacesOf(unit, allFragments: true)) ...s.extensions,
};

/// Valida os tipos que [c] recolheu contra o namespace da unidade [names], pela ordem em que os
/// recolheu: um tipo cujo nome chega na unidade a outro elemento, ou cujo import tornava ambíguo um
/// nome já escrito, fica dynamic e o import dele não entra (m4-importador-1-1-35).
///
/// Uma biblioteca cujos nomes no tipo a unidade já vê pelos mesmos elementos não se importa nem
/// conta: o `Color` do dart:ui chega pelo material, e o exportNamespace do dart:ui (com o TextStyle)
/// fazia-o dynamic (MEDIUM 2 da revisão da B1).
void _validateTypes(_Collector c, _UnitNames names) {
  c.imports.clear();
  for (final (key, display, libs, named, spaces, type) in c.recorded) {
    final ids = {for (final v in named.values) ...v};
    final kept = <_Space>[];
    final needed = {...libs};
    for (final MapEntry(key: uri, value: space) in spaces.entries) {
      final mine = ids.where((id) => id.$1 == uri);
      if (mine.isNotEmpty && mine.every(names.reachesOnly)) {
        needed.remove(uri.toString());
      } else {
        kept.add(space);
      }
    }
    if (!names.fits(named, kept)) {
      // Com as bibliotecas que o tipo importaria com um prefixo (`radt1.LeaderboardPlayer`): um import
      // com prefixo não traz nomes soltos à unidade, só as extensões. O io_flip FormLeaderboard (o
      // modelo e o widget com o mesmo nome) ficava dynamic (m4-importador-1-1-37).
      final pre = _withPrefixes(type, named, spaces, needed, names);
      if (pre == null) {
        c.types[key] = 'dynamic';
        continue;
      }
      c.types[key] = pre.$1;
      if (pre.$2.isNotEmpty) (c.imports[pre.$1] ??= {}).addAll(pre.$2);
      continue;
    }
    names.add(named, kept);
    if (needed.isNotEmpty) (c.imports[display] ??= {}).addAll(needed);
  }
}

/// O tipo [t] com as bibliotecas de [spaces] que a unidade importaria ([needed]) com um prefixo: o texto
/// do tipo e os imports (`uri as radtN`), ou null se assim também não couber ou não se souber escrever.
(String, Set<String>)? _withPrefixes(
  DartType t,
  Map<String, Set<_Id>> named,
  Map<Uri, _Space> spaces,
  Set<String> needed,
  _UnitNames names,
) {
  final prefixed = {
    for (final e in spaces.entries)
      if (needed.contains(e.key.toString())) e.key: names.prefixFor(e.key),
  };
  // (pelo texto do URI, a mesma forma do [needed]: o Uri.parse de volta podia não dar um Uri igual; LOW 2)
  final byText = {for (final e in prefixed.entries) e.key.toString(): e.value};
  if (prefixed.isEmpty) return null;
  final shown = _prefixedDisplay(t, prefixed);
  if (shown == null) return null;
  // (os nomes que ficam sem prefixo têm de caber como sempre; as bibliotecas com prefixo só contam pelas
  // extensões)
  final rest = {
    for (final e in named.entries)
      if (!e.value.any((id) => prefixed.containsKey(id.$1))) e.key: e.value,
  };
  final extOnly = [
    for (final u in prefixed.keys) _Space(spaces[u]!.get, spaces[u]!.all, prefixed: true),
  ];
  if (!names.fits(rest, extOnly)) return null;
  names.add(rest, extOnly);
  return (
    shown,
    {
      for (final l in needed)
        if (byText[l] case final p?) '$l as $p' else l,
    },
  );
}

/// O texto de [t] com o prefixo das classes das bibliotecas de [prefixes] (`List<radt1.Jogador>?`), ou
/// null se tiver uma parte que não se sabe escrever assim (uma função, um registo, um alias com prefixo).
String? _prefixedDisplay(DartType t, Map<Uri, String> prefixes) {
  bool touches(DartType x) {
    if (x is InterfaceType) {
      return prefixes.containsKey(x.element.library.uri) || x.typeArguments.any(touches);
    }
    if (x.alias case final a?) return prefixes.containsKey(a.element.library.uri) || a.typeArguments.any(touches);
    if (x is FunctionType) return touches(x.returnType) || x.formalParameters.any((p) => touches(p.type));
    if (x is RecordType) {
      return x.positionalFields.any((f) => touches(f.type)) || x.namedFields.any((f) => touches(f.type));
    }
    return false;
  }

  if (!touches(t)) return t.getDisplayString();
  if (t.alias != null || t is! InterfaceType) return null;
  final name = t.element.name;
  if (name == null) return null;
  final p = prefixes[t.element.library.uri];
  final args = <String>[];
  for (final a in t.typeArguments) {
    final s = _prefixedDisplay(a, prefixes);
    if (s == null) return null;
    args.add(s);
  }
  final q = t.nullabilitySuffix == NullabilitySuffix.question ? '?' : '';
  return '${p == null ? '' : '$p.'}$name${args.isEmpty ? '' : '<${args.join(', ')}>'}$q';
}

/// Se [uri] pode ir para uma linha `import '…';` da unidade gerada: só `dart:` e `package:` com letras,
/// números, `_`, `.`, `/` e `-`. Um ficheiro com `'`, `$` ou um espaço no nome partia o literal (LOW
/// antigo da Segurança); o que não passa não se importa, e o que precisava dele fica como estava.
bool safeImportUri(String uri) => _safeImportUri.hasMatch(uri);

// (com a codificação %XX de um URI: um ficheiro com acentos, `a%C3%A7ao.dart`, continua a passar; um `%24` não
// é interpolação dentro do literal; LOW 2 da revisão)
final _safeImportUri = RegExp(r'^(dart|package):(?:[A-Za-z0-9_./-]|%[0-9A-Fa-f]{2})+$');

/// Quantos níveis de widgets da app noutros ficheiros se seguem (um widget de fora que usa outro…).
const maxExternalWidgetDepth = 3;

/// Os widgets da app declarados noutro ficheiro do pacote [pkg] (em [root]/lib) que o ecrã de
/// [result] cria (ver [ResolvedTypes.externalWidgets]); os imports deles sem os de [known].
Future<Map<String, (String, List<String>)>> _externalWidgets(
  AnalysisSession session,
  String root,
  String? pkg,
  ResolvedUnitResult result,
  Set<Uri> known,
  Set<Uri> self,
  Map<String, Map<String, String>> typesOut,
  _Collector screen,
  Iterable<(ResolvedUnitResult, AstNode)> drawers,
) async {
  // (o namespace da unidade, m4-importador-1-1-35: os imports do ecrã e a biblioteca dele, com os
  // nomes que o código do ecrã escreve; cada widget de fora e cada tipo entra só se couber)
  final used = _UsedNames();
  result.unit.accept(used);
  final names = _UnitNames([..._spacesOf(result)], used, _ownExtensions(result));
  // (as gavetas dadas noutro ficheiro já estão na unidade, com os imports delas: entram primeiro,
  // sem escolha; MEDIUM 1 da revisão da B1)
  for (final (other, node) in drawers) {
    final code = _UsedNames();
    node.accept(code);
    final spaces = [
      for (final imp in other.libraryFragment.libraryImports)
        if (imp.prefix == null)
          if (imp.importedLibrary case final l? when !_seenWhole(result, known, l.uri) && l.uri.scheme != 'dart')
            _libSpace(l),
    ];
    names.add(code.names, spaces, code: code, ownExt: _ownExtensions(other), base: true);
  }
  if (pkg == null) {
    _validateTypes(screen, names);
    return const {};
  }
  final out = <String, (String, List<String>)>{};
  final collectors = <String, (_Collector, int)>{};
  final widgetSpaces = <String, List<_Space>>{};
  final origin = <String, Uri>{};
  // (o que a unidade já vê por inteiro: o ecrã e os imports dele sem prefixo nem show/hide; um com
  // `show A` não traz o B que o widget de fora use)
  final full = <Uri>{
    ...known.where((u) => u.scheme == 'file' || result.libraryFragment.libraryImports.every((i) => i.importedLibrary?.uri != u || i.combinators.isEmpty)),
  };
  // (as classes do próprio ecrã e as já vistas não se repetem: é a guarda dos ciclos)
  final seen = <String>{
    for (final d in result.unit.declarations.whereType<ClassDeclaration>()) d.namePart.typeName.lexeme,
  };
  Future<void> visit(AstNode node, int depth) async {
    if (depth > maxExternalWidgetDepth) return;
    final finder = _AppCreations();
    node.accept(finder);
    for (final el in finder.found) {
      final name = el.name;
      if (name == null || name.startsWith('_')) continue;
      final uri = el.library.uri;
      // (o mesmo nome de outra biblioteca: com dúvida, nenhum dos dois; a revisão, MEDIUM 6)
      if (origin[name] case final o? when o != uri) {
        out.remove(name);
        continue;
      }
      if (seen.contains(name)) continue;
      if (uri.scheme != 'package' || uri.pathSegments.isEmpty || uri.pathSegments.first != pkg) continue;
      final sup = el.supertype?.element;
      if (sup == null || sup.name != 'StatelessWidget' || !_isFlutterLib(sup)) continue;
      seen.add(name);
      origin[name] = uri;
      final file = p.joinAll([root, 'lib', ...uri.pathSegments.skip(1)]);
      final other = await session.getResolvedUnit(file);
      if (other is! ResolvedUnitResult) continue;
      final decl = other.unit.declarations
          .whereType<ClassDeclaration>()
          .where((d) => d.namePart.typeName.lexeme == name)
          .firstOrNull;
      if (decl == null) continue;
      // (a revisão de 9bf9cd0: com dúvida fica como hoje) genérica, com mixin ou implements (HIGH 1);
      // construtores com nome ou com inicializadores (MEDIUM 4), campos com valor inicial, estáticos
      // ou outros membros além do build (MEDIUM 5 e 8); um ficheiro com imports com prefixo ou
      // show/hide, que a unidade não repete (HIGH 3)
      if (decl.namePart.typeParameters != null || decl.withClause != null || decl.implementsClause != null) continue;
      final odd = decl.body.members.any(
        (m) => switch (m) {
          ConstructorDeclaration() => m.name != null || m.initializers.isNotEmpty || m.redirectedConstructor != null,
          FieldDeclaration() => m.isStatic || m.fields.variables.any((v) => v.initializer != null),
          MethodDeclaration() => m.name.lexeme != 'build',
          _ => true,
        },
      );
      if (odd) continue;
      // (uma medida que vem de um campo, `SizedBox(width: largura)` do CelNum de um projeto real: o cartão
      // não a leva e uma linha deles transbordava; com dúvida fica como hoje, o curto do degrau 3)
      if (_sizeFromField(decl)) continue;
      if (other.libraryFragment.libraryImports.any((i) => i.prefix != null || i.combinators.isNotEmpty)) continue;
      final code = other.content.substring(decl.offset, decl.end);
      // (uma lista que rola dentro de uma caixa que lhe limita a altura, a forma D, fica no host com a
      // classe de fora ou sem ela: trazê-la só fazia contar os nós lá dentro, o ExpandedColorSeedAction
      // do material_3_demo; fica como hoje. Uma lista solta, o BookList, converte-se: o degrau 8)
      if (_boundedScroller(decl)) continue;
      // (uma pílula, um Container com um texto e sem largura, o StatePill do padroes: no Flutter encolhe
      // ao texto; o cartão ficava com 360, ou o texto com 300, e a pílula perdia a largura e o encosto;
      // fica como hoje, o completo do degrau 3)
      if (_pill(decl)) continue;
      // (um nome privado do ficheiro dele, o formulário não o vê: fica como estava)
      if (RegExp(r'(?<![\w.$])_[A-Za-z]').hasMatch(code)) continue;
      // (com campos que são widgets, ramos que o ecrã lhe dá, é o host estruturado de vários ramos da
      // peça 2 do parecer que o abre, com os ramos editáveis: não passa a cartão em código)
      if (el.fields.any((f) => _isWidgetType(f.type))) continue;
      // (um import dele, ou o próprio ficheiro, que não pode ir para uma linha import: fica como estava)
      if (!safeImportUri('$uri') ||
          other.libraryFragment.libraryImports.any((i) => !safeImportUri('${i.importedLibrary?.uri ?? 'dart:core'}'))) {
        continue;
      }
      // (um nome que o código dele escreve, ou que os imports dele trazem, ficava na unidade a chegar a
      // dois elementos, o modelo e o widget `LeaderboardPlayer` do io_flip: fica como estava. Pela ordem
      // da visita, que é a do código: o primeiro a entrar fica, m4-importador-1-1-35)
      final code0 = _UsedNames();
      decl.accept(code0);
      final spaces = [
        for (final s in _spacesOf(other))
          if (!s.prefixed) s,
      ];
      final ownExt = _ownExtensions(other);
      if (!names.fits(code0.names, spaces, code: code0, ownExt: ownExt)) continue;
      // (o _base só no fim, com os que ficam: um que sai pelo `out.remove` não leva os imports para a
      // unidade; LOW da 3.ª revisão da B1, e o TextAlign da wonderous no completo de 73491a31)
      names.add(code0.names, spaces, code: code0, ownExt: ownExt);
      // (e só os imports que se escrevem: os que a unidade não vê por inteiro. Um que está no `full`
      // pelo analisador e que o ecrã não copia, o common_libs da biblioteca de um `part of`, não chega à
      // unidade; o TextAlign do _bottom_text_content da wonderous, completo de 73491a31)
      widgetSpaces[name] = [
        for (final i in other.libraryFragment.libraryImports)
          if (i.importedLibrary case final l? when !full.contains(l.uri)) _libSpace(l),
        if (!full.contains(uri)) _libSpace(el.library),
      ];
      // (os imports dele, também os dart: (o pi do dart:math, HIGH 2), e o próprio ficheiro se a
      // unidade não o vê por inteiro: as constantes e as funções públicas dele, MEDIUM 7)
      out[name] = (
        code,
        [
          for (final i in other.libraryFragment.libraryImports)
            if (i.importedLibrary?.uri case final u? when !full.contains(u)) "import '$u';",
          if (!full.contains(uri)) "import '$uri';",
        ],
      );
      // (os tipos das expressões dele, a contar do início da declaração; ver ResolvedTypes.externalTypes)
      final tc = _Collector(self, visible: _visibleIn(other));
      decl.accept(tc);
      collectors[name] = (tc, decl.offset);
      await visit(decl, depth + 1);
    }
  }

  await visit(result.unit, 1);
  for (final n in out.keys) {
    names.addBase(widgetSpaces[n] ?? const []);
  }
  // (os tipos validam-se com os widgets já escolhidos: os do ecrã primeiro, depois os de cada widget
  // pela ordem em que entraram; um que choca fica dynamic e sem import, m4-importador-1-1-35)
  _validateTypes(screen, names);
  // (os imports dos tipos só dos que ficaram: um que saiu por nome ambíguo não traz os seus, LOW 7)
  for (final n in out.keys) {
    final (tc, base) = collectors[n]!;
    _validateTypes(tc, names);
    typesOut[n] = {
      for (final e in tc.types.entries)
        if (e.key.split(':') case [final a, final b]) '${int.parse(a) - base}:${int.parse(b) - base}': e.value,
    };
    for (final e in tc.imports.entries) {
      (screen.imports[e.key] ??= {}).addAll(e.value);
    }
  }
  return out;
}

/// Se [t] é um widget do Flutter, ou uma lista de widgets, ou uma função que devolve um (um ramo).
bool _isWidgetType(DartType t) {
  bool widget(DartType x) =>
      x is InterfaceType &&
      [x, ...x.allSupertypes].any((s) => s.element.name == 'Widget' && _isFlutterLib(s.element));
  if (widget(t)) return true;
  if (t is FunctionType) return widget(t.returnType);
  return t is InterfaceType && t.typeArguments.length == 1 && widget(t.typeArguments.single);
}

/// As classes da app que um pedaço de código cria (pelo elemento do construtor).
class _AppCreations extends RecursiveAstVisitor<void> {
  final found = <InterfaceElement>[];

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final el = node.constructorName.type.element;
    // (uma criação com prefixo, `a.Cartao()`, fica como está: a conversão perdia o prefixo)
    if (el is InterfaceElement && !_isFlutterLib(el) && node.constructorName.type.importPrefix == null) found.add(el);
    super.visitInstanceCreationExpression(node);
  }
}

/// Uma classe do próprio Flutter (package:flutter/…).
bool _isFlutterLib(InterfaceElement e) =>
    e.library.uri.scheme == 'package' && e.library.uri.pathSegments.first == 'flutter';

/// Os nomes que um build lê de membros das classes [between] (o `ref` do ConsumerState).
class _BaseReads extends RecursiveAstVisitor<void> {
  _BaseReads(this.between);

  final Set<InterfaceElement> between;
  final names = <String>{};

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final owner = node.element?.enclosingElement;
    if (owner is InterfaceElement && between.contains(owner)) names.add(node.name);
    super.visitSimpleIdentifier(node);
  }
}

/// As gavetas dadas noutros ficheiros do pacote (ver [ResolvedTypes.externalDrawers]). Lê só os
/// ficheiros de lib/ que escrevem `<Classe>(` de uma classe do ecrã, e segue a criação pelo
/// elemento da classe.
Future<Map<String, (String, List<String>)>> _externalDrawers(
  AnalysisSession session,
  String root,
  ResolvedUnitResult result,
  Set<Uri> self,
  Map<String, (ResolvedUnitResult, AstNode)> parts,
) async {
  final classes = <String, InterfaceElement>{
    for (final d in result.unit.declarations.whereType<ClassDeclaration>())
      if (d.declaredFragment?.element case final el? when el.name != null) el.name!: el,
  };
  final lib = Directory(p.join(root, 'lib'));
  if (classes.isEmpty || !lib.existsSync()) return const {};
  final seen = <String, Set<String>>{};
  final out = <String, (String, List<String>)>{};
  // (sem seguir ligações nem junções: um .dart de fora da lib não dá código à gaveta; m4-importador-1-2-20)
  for (final f in lib.listSync(recursive: true, followLinks: false).whereType<File>()) {
    final fp = p.normalize(f.path);
    if (!fp.endsWith('.dart') || p.equals(fp, result.path)) continue;
    final txt = f.readAsStringSync();
    if (!classes.keys.any((n) => txt.contains('$n('))) continue;
    final other = await session.getResolvedUnit(fp);
    if (other is! ResolvedUnitResult) continue;
    final finder = _CreationArgs(classes.values.toSet());
    other.unit.accept(finder);
    for (final arg in finder.args) {
      final field = arg.name.lexeme;
      // (um import do ficheiro que não pode ir para uma linha import: a gaveta fica por saber)
      final unsafe = other.libraryFragment.libraryImports.any(
        (i) => i.prefix == null && !safeImportUri('${i.importedLibrary?.uri ?? 'dart:core'}'),
      );
      final drawer = unsafe ? null : _drawerCode(arg.argumentExpression, other);
      (seen[field] ??= {}).add(drawer?.$1 ?? '?');
      if (drawer != null) {
        out[field] = (drawer.$1, _importsOf(other, self));
        parts[field] = (other, drawer.$2);
      }
    }
  }
  // (mais de um valor, ou algum que não se sabe pôr: a gaveta fica por saber)
  out.removeWhere((field, _) => seen[field]!.length != 1);
  parts.removeWhere((field, _) => !out.containsKey(field));
  return out;
}

/// O código do Drawer que [e] dá (com o nó dele): um `Drawer(…)` escrito, ou o build de uma classe sem
/// parâmetros do mesmo ficheiro que devolve um. null se for outra coisa, ou se usar nomes
/// privados desse ficheiro (que o formulário não vê).
(String, AstNode)? _drawerCode(Expression e, ResolvedUnitResult u) {
  const drawers = {'Drawer', 'NavigationDrawer'};
  if (e is! InstanceCreationExpression) return null;
  final n = e.constructorName.type.name.lexeme;
  Expression? d;
  if (drawers.contains(n)) {
    d = e;
  } else if (e.argumentList.arguments.isEmpty) {
    final cls = u.unit.declarations.whereType<ClassDeclaration>().where((c) => c.namePart.typeName.lexeme == n);
    final build = cls.firstOrNull?.body.members.whereType<MethodDeclaration>().where((m) => m.name.lexeme == 'build');
    final body = build?.firstOrNull?.body;
    final r = switch (body) {
      ExpressionFunctionBody() => body.expression,
      BlockFunctionBody() => body.block.statements.whereType<ReturnStatement>().lastOrNull?.expression,
      _ => null,
    };
    if (r is InstanceCreationExpression && drawers.contains(r.constructorName.type.name.lexeme)) d = r;
  }
  if (d == null) return null;
  final code = u.content.substring(d.offset, d.end);
  return RegExp(r'(?<![\w.$])_[A-Za-z]').hasMatch(code) ? null : (code, d);
}

/// Os imports de [u] (sem prefixo), com o URI resolvido, para o código que vem dele: fora os do
/// próprio ecrã ([self]), que a unidade já importa.
List<String> _importsOf(ResolvedUnitResult u, Set<Uri> self) => [
  for (final imp in u.libraryFragment.libraryImports)
    if (imp.prefix == null)
      if (imp.importedLibrary?.uri case final uri? when !self.contains(uri) && uri.scheme != 'dart')
        "import '$uri';",
];

/// Os argumentos com nome das criações de uma das [classes] (pelo elemento).
class _CreationArgs extends RecursiveAstVisitor<void> {
  _CreationArgs(this.classes);

  final Set<InterfaceElement> classes;
  final args = <NamedArgument>[];

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (classes.contains(node.constructorName.type.element)) {
      args.addAll(node.argumentList.arguments.whereType<NamedArgument>());
    }
    super.visitInstanceCreationExpression(node);
  }
}

/// Os ecrãs por uma base da app (ver [ResolvedTypes.screens]).
Map<String, String> _screens(CompilationUnit unit) {
  bool flutter(InterfaceElement e, String name) =>
      e.name == name && e.library.uri.scheme == 'package' && e.library.uri.pathSegments.first == 'flutter';
  final out = <String, String>{};
  for (final d in unit.declarations.whereType<ClassDeclaration>()) {
    final el = d.declaredFragment?.element;
    if (el == null || el.isAbstract || !el.methods.any((m) => m.name == 'build')) continue;
    final direct = el.supertype?.element;
    if (direct != null && (flutter(direct, 'StatelessWidget') || flutter(direct, 'State'))) continue;
    // As classes entre esta e a do Flutter: o que o build lê delas, o formulário não tem.
    final between = <InterfaceElement>{};
    for (var cur = direct; cur != null && !_isFlutterLib(cur); cur = cur.supertype?.element) {
      between.add(cur);
    }
    final build = d.body.members.whereType<MethodDeclaration>().where((m) => m.name.lexeme == 'build').firstOrNull;
    if ((build?.parameters?.parameters.length ?? 1) != 1) {
      out[el.name ?? ''] = 'fora:o build recebe mais do que o context';
      continue;
    }
    final reads = _BaseReads(between);
    d.accept(reads); // (a classe toda: um método que lê o ref também vai para o formulário)
    if (reads.names.isNotEmpty) {
      out[el.name ?? ''] = 'fora:a classe lê ${reads.names.join(', ')}, que vem da base ${between.map((b) => b.name).join(', ')}';
      continue;
    }
    final state = el.allSupertypes.where((t) => flutter(t.element, 'State')).firstOrNull;
    if (state != null) {
      final w = state.typeArguments.firstOrNull;
      if (w is InterfaceType) out[el.name ?? ''] = 'State:${w.element.name}';
    } else if (el.allSupertypes.any((t) => flutter(t.element, 'Widget'))) {
      out[el.name ?? ''] = 'StatelessWidget';
    }
  }
  return out..remove('');
}

/// O SDK do Dart que vem com o Flutter de [flutterCmd] (`…\flutter\bin\flutter.bat`), ou null.
String? dartSdkOf(String flutterCmd) {
  if (!p.isAbsolute(flutterCmd)) return null;
  final sdk = p.join(p.dirname(p.dirname(flutterCmd)), 'bin', 'cache', 'dart-sdk');
  return Directory(sdk).existsSync() ? sdk : null;
}

/// O SDK do Dart quando não se diz qual: o do `dart` que está a correr (…\dart-sdk\bin\dart.exe),
/// o do Flutter de FLUTTER_ROOT (no `flutter test`), ou o de uma pasta acima do executável.
String? _defaultSdk() {
  final exe = p.normalize(Platform.resolvedExecutable);
  final i = exe.indexOf('dart-sdk');
  if (i >= 0) return exe.substring(0, i + 'dart-sdk'.length);
  final fr = Platform.environment['FLUTTER_ROOT'];
  if (fr != null) {
    final sdk = p.join(fr, 'bin', 'cache', 'dart-sdk');
    if (Directory(sdk).existsSync()) return sdk;
  }
  var dir = p.dirname(exe);
  for (var n = 0; n < 8; n++) {
    final sdk = p.join(dir, 'bin', 'cache', 'dart-sdk');
    if (Directory(sdk).existsSync()) return sdk;
    final up = p.dirname(dir);
    if (up == dir) break;
    dir = up;
  }
  return null;
}

/// A pasta do pubspec.yaml de [file], se o projeto ainda não tiver o `pub get` (sem o
/// .dart_tool/package_config.json os tipos não se resolvem); null se estiver tudo bem.
String? missingPackageConfig(String file) {
  final root = _packageRoot(p.normalize(p.absolute(file)));
  if (root == null) return null;
  return File(p.join(root, '.dart_tool', 'package_config.json')).existsSync() ? null : root;
}

String? _packageRoot(String file) {
  var dir = p.dirname(file);
  while (true) {
    if (File(p.join(dir, 'pubspec.yaml')).existsSync()) return dir;
    final up = p.dirname(dir);
    if (up == dir) return null;
    dir = up;
  }
}

class _Collector extends GeneralizingAstVisitor<void> {
  _Collector(this.self, {this.visible});

  /// Se um nome de tipo se pode escrever onde o código vai parar (null = sempre). Para o código de um
  /// widget de fora: o nome, no ficheiro dele, ou não existe ou chega só a esse elemento; o `LeaderboardPlayer`
  /// do io_flip era o modelo do game_domain e o widget com o mesmo nome (completo de c5d216bf).
  final bool Function(Element element)? visible;

  /// O último [_writable] recusou por um nome que o [visible] não deixa escrever.
  bool _hidden = false;

  /// O próprio ficheiro (file: e package:): as classes dele chegam à unidade pelo import do
  /// original (e as privadas usadas são copiadas).
  final Set<Uri> self;
  final types = <String, String>{};
  final imports = <String, Set<String>>{};

  final constants = <String, double>{};
  final widgets = <String, String>{};
  final widgetness = <String, bool>{};
  final slots = <String, String>{};

  @override
  void visitArgumentList(ArgumentList node) {
    for (final a in node.arguments) {
      final t = a.correspondingParameter?.type;
      if (t == null) continue;
      final x = a.argumentExpression;
      slots['${x.offset}:${x.end}'] = _slotKind(t);
    }
    super.visitArgumentList(node);
  }

  /// O lugar que o tipo [t] de um parâmetro dá (ver [ResolvedTypes.slots]).
  static String _slotKind(DartType t) {
    bool flutterIs(DartType x, String name) =>
        x is InterfaceType &&
        [x, ...x.allSupertypes].any(
          (s) =>
              s.element.name == name &&
              s.element.library.uri.scheme == 'package' &&
              s.element.library.uri.pathSegments.first == 'flutter',
        );
    if (t is FunctionType) return flutterIs(t.returnType, 'Widget') ? 'builder' : 'nenhum';
    if (flutterIs(t, 'PreferredSizeWidget')) return 'preferredSize';
    if (flutterIs(t, 'Widget')) return t.nullabilitySuffix == NullabilitySuffix.question ? 'widget?' : 'widget';
    if (t is InterfaceType &&
        const {'List', 'Iterable'}.contains(t.element.name) &&
        t.typeArguments.length == 1 &&
        flutterIs(t.typeArguments.single, 'Widget')) {
      return 'widgets';
    }
    return 'nenhum';
  }

  /// Se a criação [node] é um widget (pelo tipo dela), para o [ResolvedTypes.widgetness].
  void _widgetness(Expression node) {
    final t = node.staticType;
    if (t is! InterfaceType) return;
    widgetness['${node.offset}:${node.end}'] = [t, ...t.allSupertypes].any(
      (s) =>
          s.element.name == 'Widget' &&
          s.element.library.uri.scheme == 'package' &&
          s.element.library.uri.pathSegments.first == 'flutter',
    );
  }

  final streamables = <String>{};

  @override
  void visitMethodInvocation(MethodInvocation node) {
    _widgetness(node);
    _streamable(node);
    super.visitMethodInvocation(node);
  }

  /// `x.watch<T>()` com um T que é StateStreamable (do pacote bloc): o nome de T vai para
  /// [streamables].
  void _streamable(MethodInvocation node) {
    if (node.methodName.name != 'watch') return;
    final args = node.typeArguments?.arguments;
    if (args == null || args.length != 1) return;
    final t = args.single.type;
    if (t is! InterfaceType) return;
    final bloc = [t, ...t.allSupertypes].any((s) {
      final uri = s.element.library.uri;
      return s.element.name == 'StateStreamable' && uri.scheme == 'package' && uri.pathSegments.first == 'bloc';
    });
    // (pelo texto do tipo como está no código, a chave que o importador usa no `watched`: um
    // `p.MyCubit` ou `MyCubit<int>` não se confunde com outra classe do mesmo nome)
    if (bloc) streamables.add(args.single.toSource());
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final type = node.constructorName.type;
    final el = type.element;
    String? name;
    if (el is InterfaceElement) {
      // (só o widget do próprio Flutter, pela biblioteca que o declara. Uma subclasse da app de um
      // widget conhecido, `class CustomText extends Text`, não herda a regra do pai: pode ter outro
      // construtor, outras propriedades ou outro comportamento. Ponto 5.2 do parecer de 08/12, e a
      // regressão da E2: com dúvida fica como estava)
      if (type.importPrefix != null && _isFlutter(el)) name = el.name;
    }
    if (name != null) {
      final ctor = node.constructorName.name?.name;
      widgets['${node.offset}:${node.end}'] = ctor == null ? name : '$name.$ctor';
    }
    _widgetness(node);
    super.visitInstanceCreationExpression(node);
  }

  /// Uma classe do Flutter (flutter/, material_ui/, cupertino_ui/).
  static bool _isFlutter(InterfaceElement el) {
    final uri = el.library.uri;
    if (uri.scheme != 'package' || uri.pathSegments.isEmpty) return false;
    return const {'flutter', 'material_ui', 'cupertino_ui'}.contains(uri.pathSegments.first);
  }

  final rx = <String>{};

  @override
  void visitExpression(Expression node) {
    final t = node.staticType;
    if (t is InterfaceType &&
        [t, ...t.allSupertypes].any((s) {
          final uri = s.element.library.uri;
          return s.element.name == 'RxInterface' && uri.scheme == 'package' && uri.pathSegments.first == 'get';
        })) {
      rx.add('${node.offset}:${node.end}');
    }
    _record(node, node.staticType);
    _constant(node);
    super.visitExpression(node);
  }

  /// O número de uma constante lida por um identificador (`kGap`, `m.cardWidth`, `Medidas.raio`):
  /// o getter leva à variável, e uma variável `const` tem o valor calculado pelo Dart.
  void _constant(Expression node) {
    Element? el = switch (node) {
      SimpleIdentifier() => node.element,
      PrefixedIdentifier() => node.element,
      PropertyAccess() => node.propertyName.element,
      _ => null,
    };
    if (el is GetterElement) el = el.variable;
    if (el is! VariableElement || !el.isConst) return;
    final v = el.computeConstantValue();
    final n = v?.toDoubleValue() ?? v?.toIntValue()?.toDouble();
    if (n != null) constants['${node.offset}:${node.end}'] = n;
  }

  /// As variáveis que um padrão declara (`final Config(:continent, :guests) = config;`,
  /// `final (icon, key) = …`): o padrão não escreve o tipo, mas o Dart sabe-o.
  @override
  void visitDeclaredVariablePattern(DeclaredVariablePattern node) {
    _record(node, node.declaredFragment?.element.type);
    super.visitDeclaredVariablePattern(node);
  }

  void _record(AstNode node, DartType? t) {
    if (t == null) return;
    final libs = <String>{};
    _hidden = false;
    _named.clear();
    _libSpaces.clear();
    if (!_writable(t, libs)) {
      // (um nome que choca no sítio do código: fica dynamic, e a dedução por texto não lhe põe outro
      // tipo com o mesmo nome; o `List<LeaderboardPlayer>` do io_flip no lote 17, 88f5793c)
      if (_hidden) types['${node.offset}:${node.end}'] = 'dynamic';
      return;
    }
    final s = t.getDisplayString();
    final key = '${node.offset}:${node.end}';
    types[key] = s;
    if (libs.isNotEmpty) (imports[s] ??= {}).addAll(libs);
    // (só os namespaces das bibliotecas que o tipo importa: as do Flutter e do dart:core já lá estão)
    recorded.add((
      key,
      s,
      libs,
      {for (final e in _named.entries) e.key: {...e.value}},
      {
        for (final e in _libSpaces.entries)
          if (libs.contains(e.key.toString())) e.key: e.value,
      },
      t,
    ));
  }

  /// Cada tipo escrito, pela ordem: a posição, o texto, os imports, os nomes que escreve e os
  /// namespaces das bibliotecas que importa (para o [_validateTypes], m4-importador-1-1-35).
  final recorded = <(String, String, Set<String>, Map<String, Set<_Id>>, Map<Uri, _Space>, DartType)>[];

  /// Os nomes e as bibliotecas do tipo que o [_writable] está a ver.
  final _named = <String, Set<_Id>>{};
  final _libSpaces = <Uri, _Space>{};

  void _name(Element e) {
    final name = e.name;
    if (name == null || name.startsWith('_')) return;
    (_named[name] ??= {}).add(_idOf(e));
  }

  /// Se [t] se pode escrever na unidade gerada (sem dynamic, sem tipos inválidos, sem
  /// parâmetros de tipo, sem classes privadas de outros ficheiros); junta em [libs] os imports
  /// das classes que nomeia.
  bool _writable(DartType t, Set<String> libs) {
    if (t is DynamicType || t is InvalidType || t is TypeParameterType || t is NeverType) return false;
    if (t is VoidType) return true;
    final alias = t.alias;
    if (alias != null) {
      if (visible != null && !visible!(alias.element)) {
        _hidden = true;
        return false;
      }
      if (!_lib(alias.element.library.uri, alias.element.name, libs)) return false;
      _name(alias.element);
      _libSpaces[alias.element.library.uri] ??= _libSpace(alias.element.library);
      return alias.typeArguments.every((a) => _writable(a, libs));
    }
    if (t is InterfaceType) {
      if (visible != null && !visible!(t.element)) {
        _hidden = true;
        return false;
      }
      if (!_lib(t.element.library.uri, t.element.name, libs)) return false;
      _name(t.element);
      _libSpaces[t.element.library.uri] ??= _libSpace(t.element.library);
      return t.typeArguments.every((a) => _writable(a, libs));
    }
    if (t is FunctionType) {
      if (t.typeParameters.isNotEmpty) return false;
      return _writable(t.returnType, libs) && t.formalParameters.every((f) => _writable(f.type, libs));
    }
    if (t is RecordType) {
      return t.positionalFields.every((f) => _writable(f.type, libs)) &&
          t.namedFields.every((f) => _writable(f.type, libs));
    }
    return false;
  }

  bool _lib(Uri uri, String? name, Set<String> libs) {
    if (name == null) return false;
    final private = name.startsWith('_');
    if (self.contains(uri)) return true; // do próprio ficheiro (as privadas usadas são copiadas)
    if (private) return false;
    // (um URI que não pode ir para uma linha import: o tipo não se escreve)
    if ((uri.scheme == 'dart' || uri.scheme == 'package') && !safeImportUri(uri.toString())) return false;
    // (uma biblioteca privada do SDK, `dart:_http`, não se importa; LOW 3 da revisão)
    if (uri.scheme == 'dart' && uri.path.startsWith('_')) return false;
    switch (uri.scheme) {
      case 'dart':
        if (uri.path != 'core') libs.add(uri.toString());
        return true;
      case 'package':
        // As do Flutter chegam pelo import do material/widgets que o original já tem.
        if (uri.pathSegments.firstOrNull != 'flutter') libs.add(uri.toString());
        return true;
      default:
        return false; // um ficheiro fora de um pacote: não há como o importar
    }
  }
}
