// O código dos hosts importados (m5-ide-1-2-3, fatia 2): o importador escreve-o na unidade, numa linha
// `host1.builder = (context) => <expressão>;` do formCreate. Aqui acha-se essa expressão (só parse do
// package:analyzer, sem Flutter) e edita-se um argumento dela por offsets: o host_args lê a expressão
// tal como está e só o pedaço do argumento muda na unidade. O resto da unidade fica byte a byte igual.
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

import 'host_args.dart';
import 'model.dart' show fieldName;

/// A expressão do builder de um host na unidade: o código e o intervalo [start, end) dela, ou o motivo
/// de ficar só de leitura ([reason]; aí o intervalo é o da atribuição inteira, só para a mostrar).
class HostBuilder {
  const HostBuilder(this.code, this.start, this.end, [this.reason]);
  final String code;
  final int start;
  final int end;
  final String? reason;
}

/// Um passo de código no desfazer: na posição [at] da unidade, o literal (ou, na fatia 3, a expressão inteira do builder) [old] passou a [now]; [pre] e
/// [post] são os caracteres que estavam logo antes e logo depois dele. O desfazer e o refazer exigem
/// os três no sítio: um literal curto (`1`, `true`) que caia na mesma posição depois de a unidade mudar
/// não chega.
typedef HostCodeStep = ({int at, String old, String now, String pre, String post});

/// Quantos caracteres de cada lado o passo guarda.
const _context = 16;

/// O builder do host [hostName] na [unit], ou null se a unidade não lhe atribui nenhum.
HostBuilder? hostBuilder(String unit, String hostName) {
  final field = fieldName(hostName);
  final r = parseString(content: unit, throwIfDiagnostics: false);
  final found = _BuilderFinder(field);
  r.unit.accept(found);
  if (found.hits.isEmpty) return null;
  final a = found.hits.first;
  HostBuilder readOnly(String why) => HostBuilder(unit.substring(a.offset, a.end), a.offset, a.end, why);
  if (found.hits.length > 1) return readOnly('O builder deste host é atribuído em mais de um sítio.');
  final f = a.rightHandSide;
  final body = f is FunctionExpression ? f.body : null;
  if (body is! ExpressionFunctionBody) {
    return readOnly('O builder deste host não é da forma (context) => …: só se lê.');
  }
  if (_conditional(a)) {
    return readOnly('O builder deste host é atribuído dentro de uma condição, de um ciclo ou de uma closure.');
  }
  // Com erros de sintaxe no builder, o analisador remenda a árvore: os intervalos não são de confiança.
  if (r.errors.any((e) => e.offset >= a.offset && e.offset <= a.end)) {
    return readOnly('A unidade tem erros de sintaxe neste builder.');
  }
  final e = body.expression;
  return HostBuilder(unit.substring(e.offset, e.end), e.offset, e.end);
}

/// Se a atribuição está dentro de um if, de um ciclo, de um switch, de um try ou de uma closure.
bool _conditional(AstNode a) {
  for (AstNode? n = a.parent; n != null; n = n.parent) {
    if (n is FunctionExpression || n is IfStatement || n is ForStatement || n is WhileStatement) return true;
    if (n is DoStatement || n is SwitchStatement || n is TryStatement || n is ConditionalExpression) return true;
    if (n is MethodDeclaration || n is FunctionDeclaration || n is ConstructorDeclaration) return false;
  }
  return false;
}

class _BuilderFinder extends RecursiveAstVisitor<void> {
  _BuilderFinder(this.field);
  final String field;
  final hits = <AssignmentExpression>[];

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    final l = node.leftHandSide;
    final isBuilder = switch (l) {
      PrefixedIdentifier() => l.prefix.name == field && l.identifier.name == 'builder',
      PropertyAccess(target: final PropertyAccess t) =>
        t.target is ThisExpression && t.propertyName.name == field && l.propertyName.name == 'builder',
      _ => false,
    };
    if (isBuilder && node.operator.lexeme == '=') hits.add(node);
    super.visitAssignmentExpression(node);
  }
}

/// Troca o valor de [arg] por [value] no builder [b] da [unit]: [analyzed] é a leitura que o inspetor
/// mostrou (o hostArgs de b.code). Devolve a unidade nova e o passo para o desfazer, ou o motivo.
({String? unit, String? reason, HostCodeStep? step}) editHostBuilderArg(
    String unit, HostBuilder b, HostArgs analyzed, HostArg arg, Object value) {
  ({String? unit, String? reason, HostCodeStep? step}) no(String why) => (unit: null, reason: why, step: null);
  final readOnly = b.reason;
  if (readOnly != null) return no(readOnly);
  if (b.end > unit.length || unit.substring(b.start, b.end) != analyzed.code) {
    return no('O código mudou desde que foi lido: volta a abri-lo.');
  }
  final r = editHostArg(analyzed, analyzed.code, arg, value);
  final code = r.code;
  if (code == null) return no(r.reason ?? '');
  // O pedaço novo: o que ficou entre o início do argumento e o resto (igual) do código.
  final now = code.substring(arg.offset, code.length - (analyzed.code.length - arg.end));
  final at = b.start + arg.offset, end = b.start + arg.end;
  final step = (
    at: at,
    old: arg.source,
    now: now,
    pre: unit.substring(at < _context ? 0 : at - _context, at),
    post: unit.substring(end, end + _context > unit.length ? unit.length : end + _context),
  );
  return (unit: unit.replaceRange(at, end, now), reason: null, step: step);
}

/// Troca o código inteiro do builder [b] da [unit] por [code] (fatia 3: o editor do código do host).
/// Só a expressão muda; recusa, com o motivo, se o builder é só de leitura, se a unidade mudou desde a
/// leitura, se o analisador não aceita [code] como uma expressão, ou se a unidade ficava com erros de
/// sintaxe à volta dele. Devolve a unidade nova e o passo para o desfazer (o mesmo dos literais).
({String? unit, String? reason, HostCodeStep? step}) editHostBuilderCode(String unit, HostBuilder b, String code) {
  ({String? unit, String? reason, HostCodeStep? step}) no(String why) => (unit: null, reason: why, step: null);
  final readOnly = b.reason;
  if (readOnly != null) return no(readOnly);
  if (b.end > unit.length || unit.substring(b.start, b.end) != b.code) {
    return no('O código mudou desde que foi lido: volta a abri-lo.');
  }
  if (code.trim().isEmpty) return no('O código está vazio.');
  // Os fins de linha da unidade (o editor devolve só \n): numa unidade CRLF o código fica com CRLF.
  final lf = code.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  code = unit.contains('\r\n') ? lf.replaceAll('\n', '\r\n') : lf;
  // O analisador: uma só expressão (o hostArgs lê-a como o valor de uma variável)...
  final error = hostArgs(code).error;
  if (error != null) return no(error);
  // ...que não seja uma função: o "(context) =>" já está na unidade, e o builder devolvia uma função.
  final decl = parseString(content: 'final _e = $lf;', throwIfDiagnostics: false).unit.declarations;
  final init = decl.whereType<TopLevelVariableDeclaration>().firstOrNull?.variables.variables.firstOrNull?.initializer;
  if (init is FunctionExpression) {
    return no('Escreve só o widget, sem o "(context) =>": esse já está na unidade.');
  }
  final out = unit.replaceRange(b.start, b.end, code);
  final end = b.start + code.length;
  final r = parseString(content: out, throwIfDiagnostics: false);
  if (r.errors.any((e) => e.offset >= b.start && e.offset <= end)) {
    return no('A unidade ficava com erros de sintaxe à volta do código do host.');
  }
  final step = (
    at: b.start,
    old: b.code,
    now: code,
    pre: unit.substring(b.start < _context ? 0 : b.start - _context, b.start),
    post: unit.substring(b.end, b.end + _context > unit.length ? unit.length : b.end + _context),
  );
  return (unit: out, reason: null, step: step);
}

/// Desfaz [s] na [unit]: só se, na posição, ainda estiver o literal novo, com o mesmo texto à volta;
/// senão null (recusa).
String? undoHostCodeStep(String unit, HostCodeStep s) => _swap(unit, s, s.now, s.old);

/// Refaz [s] na [unit]: só se, na posição, ainda estiver o literal antigo, com o mesmo texto à volta;
/// senão null (recusa).
String? redoHostCodeStep(String unit, HostCodeStep s) => _swap(unit, s, s.old, s.now);

String? _swap(String unit, HostCodeStep s, String expected, String put) {
  final at = s.at, end = at + expected.length;
  if (at - s.pre.length < 0 || end + s.post.length > unit.length) return null;
  if (unit.substring(at - s.pre.length, at) != s.pre) return null;
  if (unit.substring(at, end) != expected || unit.substring(end, end + s.post.length) != s.post) return null;
  return unit.replaceRange(at, end, put);
}
