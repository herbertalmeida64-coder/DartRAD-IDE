// Os atalhos do ponto do Dart 3.10 com chamada (m4-importador-1-2-29; o material_ui example escreve
// `padding: const .only(top: 50)`, `borderRadius: .circular(12)`, `padding: .zero`).
part of 'flutter_import.dart';

/// O mesmo que o [_call] (tipo, construtor, argumentos), mas um atalho do ponto com chamada
/// (`.all(8)`, um DotShorthandInvocation; `const .only(top: 50)`, um DotShorthandConstructorInvocation)
/// conta como o [type] que quem lê espera (o leitor de um padding pede 'EdgeInsets', o de um raio
/// 'BorderRadius'): o atalho não diz o tipo, é o parâmetro que o dá. É uma tabela fechada, de quem
/// chama; só os argumentos (números) são lidos, como na forma longa. Liam-se como nada: o
/// FormPopupMenuApp3 ficava com 8 em vez de 50 por cima.
(String, String?, ArgumentList)? _typedCall(Expression? e, String type) {
  if (e == null) return null;
  final x = e.unParenthesized;
  if (x is DotShorthandInvocation) return (type, x.memberName.name, x.argumentList);
  if (x is DotShorthandConstructorInvocation) return (type, x.constructorName.name, x.argumentList);
  return _call(e);
}

/// Um `EdgeInsets.zero` (também no fim de outra expressão, como antes: `c ? … : EdgeInsets.zero`) ou
/// o atalho `.zero`.
bool _zeroInsets(Expression e) {
  final x = e.unParenthesized;
  if (x is DotShorthandPropertyAccess) return x.propertyName.name == 'zero';
  return e.toSource().endsWith('EdgeInsets.zero');
}
