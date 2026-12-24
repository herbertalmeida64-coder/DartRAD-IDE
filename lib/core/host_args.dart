// Os argumentos do código de um TWidgetHost (a prop WidgetCode), para o inspetor do código nos hosts
// (m5-ide-1-2-3). Só parse do package:analyzer, no mesmo processo: sem servidor de linguagem nem tipos
// resolvidos, por isso funciona igual com o Code Insight desligado. O tipo de cada argumento vem só da
// forma do literal escrito no código; o que não é literal (expressões, closures, referências,
// interpolações, enums que não se conhecem) fica só de leitura. Editar um argumento troca só o
// intervalo dele: o resto do código fica byte a byte igual.
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';

import 'meta.dart' show dartQuote;

/// A forma de um argumento: o que o inspetor deixa editar, ou [readOnly].
enum HostArgKind { string, number, boolean, enumValue, color, readOnly }

/// Um argumento de uma chamada no código do host.
class HostArg {
  const HostArg({
    required this.path,
    required this.call,
    required this.name,
    required this.position,
    required this.kind,
    required this.source,
    required this.offset,
    required this.end,
    this.value,
    this.enumType,
    this.choices = const [],
  });

  /// O caminho desde a raiz, por ex. `Padding.child>Column.children[0]>Text.0`: cada troço é
  /// `Chamada.argumento` (o nome, ou a posição nos posicionais), e `[i]` para os elementos de uma lista.
  final String path;

  /// A chamada a que o argumento pertence (`Text`, `EdgeInsets.all`).
  final String call;

  /// O nome do argumento, ou null num posicional ([position]).
  final String? name;
  final int? position;
  final HostArgKind kind;

  /// O texto do argumento no código, e o intervalo [offset, end) dele.
  final String source;
  final int offset;
  final int end;

  /// O valor lido: String, num, bool, o nome do valor do enum, ou a cor em ARGB (int).
  final Object? value;

  /// No enum: o tipo e os valores que pode ter.
  final String? enumType;
  final List<String> choices;
}

/// O resultado da análise do código de um host: os argumentos, ou o erro (e nenhum argumento).
class HostArgs {
  const HostArgs(this.code, this.args, [this.error, this.detail, this.root]);
  final String code;
  final List<HostArg> args;

  /// O motivo, numa frase fixa (traduz-se no IDE), e o pormenor técnico do analisador (em inglês, com a
  /// posição no código).
  final String? error;
  final String? detail;

  /// A chamada da raiz (`ChartCard(…)`), ou null se a raiz não é uma chamada: o nome como nos caminhos
  /// ([call]), a classe sem tipos genéricos nem prefixo de import ([className]), se é um construtor com
  /// nome ([namedCtor]), os nomes dos argumentos nomeados e quantos posicionais estão escritos (com
  /// qualquer valor, literal ou não), o fim do último argumento (null sem argumentos) e o parêntese que
  /// fecha. Serve para conferir um widget do projeto e para lhe acrescentar um argumento.
  final ({
    String call,
    String className,
    bool namedCtor,
    Set<String> named,
    int positional,
    int? lastArgEnd,
    int closeParen,
  })? root;
}

/// A classe da chamada [e] e se é um construtor com nome: `Cls(…)`, `const Cls<int>(…)`, `w.Cls(…)`
/// (prefixo de import) dão `Cls`; `Cls.grande(…)` dá `Cls` com nome.
(String, bool) _rootClass(Expression e) {
  if (e is InstanceCreationExpression) {
    return (e.constructorName.type.name.lexeme, e.constructorName.name != null);
  }
  if (e is MethodInvocation) {
    final t = e.target, m = e.methodName.name;
    if (t == null) return (m, false);
    // `prefixo.Classe(…)` (um import com prefixo) ou `Classe.construtor(…)`.
    if (t is SimpleIdentifier) return m.startsWith(RegExp('[A-Z]')) ? (m, false) : (t.name, true);
    if (t is PrefixedIdentifier) return (t.identifier.name, true);
  }
  return ('', false);
}

/// Os enums do Flutter que o inspetor conhece; um `Tipo.valor` de outro tipo fica só de leitura.
const hostEnumValues = <String, List<String>>{
  'MainAxisAlignment': ['start', 'end', 'center', 'spaceBetween', 'spaceAround', 'spaceEvenly'],
  'CrossAxisAlignment': ['start', 'end', 'center', 'stretch', 'baseline'],
  'MainAxisSize': ['min', 'max'],
  'TextAlign': ['left', 'right', 'center', 'justify', 'start', 'end'],
  'TextOverflow': ['clip', 'fade', 'ellipsis', 'visible'],
  'FontStyle': ['normal', 'italic'],
  'TextDirection': ['rtl', 'ltr'],
  'TextBaseline': ['alphabetic', 'ideographic'],
  'BoxFit': ['fill', 'contain', 'cover', 'fitWidth', 'fitHeight', 'none', 'scaleDown'],
  'BoxShape': ['rectangle', 'circle'],
  'Axis': ['horizontal', 'vertical'],
  'VerticalDirection': ['up', 'down'],
  'FlexFit': ['tight', 'loose'],
  'StackFit': ['loose', 'expand', 'passthrough'],
  'Clip': ['none', 'hardEdge', 'antiAlias', 'antiAliasWithSaveLayer'],
  'WrapAlignment': ['start', 'end', 'center', 'spaceBetween', 'spaceAround', 'spaceEvenly'],
  'WrapCrossAlignment': ['start', 'end', 'center'],
  'BorderStyle': ['none', 'solid'],
  'TextDecorationStyle': ['solid', 'double', 'dotted', 'dashed', 'wavy'],
  'FilterQuality': ['none', 'low', 'medium', 'high'],
  'ImageRepeat': ['repeat', 'repeatX', 'repeatY', 'noRepeat'],
  'TextCapitalization': ['words', 'sentences', 'characters', 'none'],
  'TextInputAction': ['none', 'done', 'go', 'search', 'send', 'next', 'previous', 'newline'],
  'ListTileControlAffinity': ['leading', 'trailing', 'platform'],
  'MaterialTapTargetSize': ['padded', 'shrinkWrap'],
};

/// As cores com nome do Flutter (`Colors.x`), em ARGB, com os valores dele.
const hostNamedColors = <String, int>{
  'transparent': 0x00000000,
  'black': 0xFF000000,
  'white': 0xFFFFFFFF,
  'red': 0xFFF44336,
  'pink': 0xFFE91E63,
  'purple': 0xFF9C27B0,
  'deepPurple': 0xFF673AB7,
  'indigo': 0xFF3F51B5,
  'blue': 0xFF2196F3,
  'lightBlue': 0xFF03A9F4,
  'cyan': 0xFF00BCD4,
  'teal': 0xFF009688,
  'green': 0xFF4CAF50,
  'lightGreen': 0xFF8BC34A,
  'lime': 0xFFCDDC39,
  'yellow': 0xFFFFEB3B,
  'amber': 0xFFFFC107,
  'orange': 0xFFFF9800,
  'deepOrange': 0xFFFF5722,
  'brown': 0xFF795548,
  'grey': 0xFF9E9E9E,
  'blueGrey': 0xFF607D8B,
  'black87': 0xDD000000,
  'black54': 0x8A000000,
  'black45': 0x73000000,
  'black38': 0x61000000,
  'black26': 0x42000000,
  'black12': 0x1F000000,
  'white70': 0xB3FFFFFF,
  'white60': 0x99FFFFFF,
  'white54': 0x8AFFFFFF,
  'white38': 0x62FFFFFF,
  'white30': 0x4DFFFFFF,
  'white24': 0x3DFFFFFF,
  'white12': 0x1FFFFFFF,
  'white10': 0x1AFFFFFF,
};

/// O código vai embrulhado numa declaração para o analisador o ler como expressão. O `;` vai numa
/// linha à parte: um comentário `// …` no fim do código não o come.
const _pre = 'final _e = ';
const _post = '\n;';

/// Lê os argumentos de [code], que tem de ser uma só expressão Dart (espaços, quebras de linha e
/// comentários no fim não contam).
HostArgs hostArgs(String code) {
  if (code.trim().isEmpty) return HostArgs(code, const [], 'O código está vazio.');
  final r = parseString(content: '$_pre$code$_post', throwIfDiagnostics: false);
  if (r.errors.isNotEmpty) {
    final e = r.errors.first;
    return HostArgs(code, const [], 'O código não se analisa.', '${e.message} (${e.offset - _pre.length})');
  }
  final decls = r.unit.declarations;
  final single = decls.length == 1 ? decls.single : null;
  final vars = single is TopLevelVariableDeclaration ? single.variables.variables : const <VariableDeclaration>[];
  final init = vars.length == 1 ? vars.single.initializer : null;
  // Uma só declaração com um só valor: `a; void x() {}` e `a, b` não são uma expressão.
  if (init == null || r.unit.directives.isNotEmpty) {
    return HostArgs(code, const [], 'O código tem de ser uma só expressão.');
  }
  final out = <HostArg>[];
  _Reader(code, out).call(init, '');
  final c = _callOf(init);
  final args = c?.$2.arguments ?? const <Argument>[];
  final (className, namedCtor) = _rootClass(init);
  final root = c == null
      ? null
      : (
          call: c.$1,
          className: className,
          namedCtor: namedCtor,
          named: {for (final a in args) if (a is NamedArgument) a.name.lexeme},
          positional: args.where((a) => a is! NamedArgument).length,
          lastArgEnd: args.isEmpty ? null : args.last.end - _pre.length,
          closeParen: c.$2.rightParenthesis.offset - _pre.length,
        );
  return HostArgs(code, List.unmodifiable(out), null, null, root);
}

/// Acrescenta o argumento nomeado [name] com o código [valueSource] à chamada da raiz de [current] (que
/// tem de ser o código lido em [analyzed]): só esse pedaço entra, no fim dos argumentos. Recusa se o
/// código mudou, se o nome não é um identificador, se o argumento já está escrito ou se o resultado não
/// passa no parse. Devolve o código novo, ou null e o motivo.
({String? code, String? reason}) editHostAddArg(HostArgs analyzed, String current, String name, String valueSource) {
  ({String? code, String? reason}) no(String why) => (code: null, reason: why);
  final root = analyzed.root;
  if (current != analyzed.code || root == null) return no('O código mudou desde que foi lido: volta a abri-lo.');
  if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(name)) return no('Este argumento não se edita aqui, ou o valor não é do tipo dele.');
  // Escrito com qualquer valor (também `child: Padding(…)`, que não é literal): já lá está.
  if (root.named.contains(name)) return no('O argumento já está escrito.');
  final last = root.lastArgEnd;
  final out = last == null
      ? current.replaceRange(root.closeParen, root.closeParen, '$name: $valueSource')
      : current.replaceRange(last, last, ', $name: $valueSource');
  final check = hostArgs(out);
  final why = check.error;
  if (why != null) return no(why);
  if (check.root?.named.contains(name) != true) return no('O código não se analisa.');
  return (code: out, reason: null);
}

/// A chamada que [e] é (o nome e os argumentos), ou null.
(String, ArgumentList)? _callOf(Expression e) {
  if (e is MethodInvocation) {
    final t = e.target;
    if (t == null) return (e.methodName.name, e.argumentList);
    // `EdgeInsets.all(8)`, `material.Text('a')`; uma cadeia (`Color(…).withOpacity(…)`) fica só de leitura.
    if (t is SimpleIdentifier || t is PrefixedIdentifier) return ('${t.toSource()}.${e.methodName.name}', e.argumentList);
    return null;
  }
  if (e is InstanceCreationExpression) {
    return (e.constructorName.toSource(), e.argumentList);
  }
  return null;
}

class _Reader {
  _Reader(this.code, this.out);
  final String code;
  final List<HostArg> out;

  void call(Expression e, String prefix) {
    final c = _callOf(e);
    if (c == null) return;
    final (name, args) = c;
    var pos = 0;
    for (final a in args.arguments) {
      if (a is NamedArgument) {
        final n = a.name.lexeme;
        arg(a.argumentExpression, '$prefix$name.$n', name, n, null);
      } else {
        arg(a.argumentExpression, '$prefix$name.$pos', name, null, pos);
        pos++;
      }
    }
  }

  void arg(Expression e, String path, String call, String? name, int? position) {
    // Uma chamada que não é uma cor: os argumentos dela entram com este caminho à frente. Um
    // `Color(…)` que não se lê como cor (fora do intervalo, uma expressão) fica só de leitura.
    final c = _callOf(e);
    if (c != null && _color(e) == null && !_colorCalls.contains(c.$1)) {
      this.call(e, '$path>');
      return;
    }
    if (e is ListLiteral) {
      var i = 0;
      for (final el in e.elements) {
        if (el is Expression) arg(el, '$path[$i]', call, name, position);
        i++;
      }
      return;
    }
    out.add(literal(e, path, call, name, position));
  }

  HostArg literal(Expression e, String path, String call, String? name, int? position) {
    final offset = e.offset - _pre.length;
    final end = e.end - _pre.length;
    HostArg make(HostArgKind kind, [Object? value, String? enumType, List<String> choices = const []]) =>
        HostArg(
          path: path,
          call: call,
          name: name,
          position: position,
          kind: kind,
          source: code.substring(offset, end),
          offset: offset,
          end: end,
          value: value,
          enumType: enumType,
          choices: choices,
        );
    if (e is SimpleStringLiteral) return make(HostArgKind.string, e.value);
    final n = _number(e);
    if (n != null) return make(HostArgKind.number, n);
    if (e is BooleanLiteral) return make(HostArgKind.boolean, e.value);
    final color = _color(e);
    if (color != null) return make(HostArgKind.color, color);
    if (e is PrefixedIdentifier) {
      final values = hostEnumValues[e.prefix.name];
      if (values != null && values.contains(e.identifier.name)) {
        return make(HostArgKind.enumValue, e.identifier.name, e.prefix.name, values);
      }
    }
    return make(HostArgKind.readOnly);
  }
}

num? _number(Expression e) {
  if (e is IntegerLiteral) return e.value;
  if (e is DoubleLiteral) return e.value;
  if (e is PrefixExpression && e.operator.lexeme == '-') {
    final o = e.operand;
    if (o is IntegerLiteral) return o.value == null ? null : -o.value!;
    if (o is DoubleLiteral) return -o.value;
  }
  return null;
}

/// As chamadas que fazem uma cor: nunca se abrem como chamadas (são uma cor, ou só de leitura).
const _colorCalls = {'Color', 'Color.fromARGB', 'Color.fromRGBO'};

/// O maior inteiro que um double guarda sem perder unidades (2^53).
const _maxExactInt = 9007199254740992;

/// A cor de [e] em ARGB, se for `Color(0x…)`, `Color.fromARGB(a, r, g, b)` com literais ou `Colors.x`.
int? _color(Expression e) {
  if (e is PrefixedIdentifier && e.prefix.name == 'Colors') return hostNamedColors[e.identifier.name];
  final c = _callOf(e);
  if (c == null) return null;
  final (name, args) = c;
  // Só posicionais inteiros literais: um nomeado ou uma expressão não é uma cor que se edite.
  if (args.arguments.any((x) => x is NamedArgument)) return null;
  final a = [
    for (final x in args.arguments)
      if (x.argumentExpression case final IntegerLiteral i) i.value ?? -1 else -1,
  ];
  if (name == 'Color' && a.length == 1) {
    final v = a.single;
    return v >= 0 && v <= 0xFFFFFFFF ? v : null;
  }
  if (name == 'Color.fromARGB' && a.length == 4) {
    final v = a;
    if (v.any((c) => c < 0 || c > 255)) return null;
    return v[0] << 24 | v[1] << 16 | v[2] << 8 | v[3];
  }
  return null;
}

/// Troca o valor de [arg] por [value] em [current], que tem de ser o código que se analisou em
/// [analyzed]. Devolve o código novo, ou null e o motivo da recusa.
({String? code, String? reason}) editHostArg(HostArgs analyzed, String current, HostArg arg, Object value) {
  ({String? code, String? reason}) no(String why) => (code: null, reason: why);
  if (current != analyzed.code) return no('O código mudou desde que foi lido: volta a abri-lo.');
  if (arg.offset < 0 || arg.end > current.length || current.substring(arg.offset, arg.end) != arg.source) {
    return no('O argumento já não está onde foi lido.');
  }
  final text = _literalText(arg, value);
  if (text == null) return no('Este argumento não se edita aqui, ou o valor não é do tipo dele.');
  final out = current.replaceRange(arg.offset, arg.end, text);
  final check = hostArgs(out);
  final why = check.error;
  if (why != null) return no(why);
  return (code: out, reason: null);
}

/// O texto Dart do novo valor de [arg], ou null se não servir.
String? _literalText(HostArg arg, Object value) {
  switch (arg.kind) {
    case HostArgKind.string:
      return value is String ? dartQuote(value) : null;
    case HostArgKind.number:
      if (value is! num || !value.isFinite) return null;
      // Um literal inteiro fica inteiro (pode ser um parâmetro int, como o maxLines): só aceita um
      // valor sem parte decimal, escrito sem ela.
      if (arg.value is int) {
        if (value != value.truncate() || value.abs() > _maxExactInt) return null;
        return '${value.toInt()}';
      }
      return '$value';
    case HostArgKind.boolean:
      return value is bool ? '$value' : null;
    case HostArgKind.enumValue:
      return value is String && arg.choices.contains(value) ? '${arg.enumType}.$value' : null;
    case HostArgKind.color:
      if (value is! int || value < 0 || value > 0xFFFFFFFF) return null;
      return 'Color(0x${value.toRadixString(16).toUpperCase().padLeft(8, '0')})';
    case HostArgKind.readOnly:
      return null;
  }
}
