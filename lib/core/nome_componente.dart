// O nome livre de um componente novo (lala-1-2-2). Dart puro, sem Flutter: o parseFormSpec usa-a e o banco da
// LaLa pode importá-la em vez de a copiar.
import 'meta.dart';

/// O nome que um componente fica a ter quando pede [wanted] num formulário que já usa [usedLower] (nomes em
/// minúsculas). [wanted] serve se for um identificador, não for palavra reservada do Dart nem membro do TForm, e
/// não estiver usado (sem olhar a maiúsculas); senão fica [base] com o primeiro número livre (Switch1, Label2…).
/// [replaced] diz se um nome pedido (não vazio) foi trocado. Não mexe em [usedLower]: quem chama junta o nome.
({String name, bool replaced}) uniqueComponentName(String wanted, String base, Set<String> usedLower) {
  final n = wanted.trim();
  final ok =
      isIdentifier(n) &&
      !dartReserved.contains(lowerFirst(n)) &&
      !formMembers.contains(lowerFirst(n)) &&
      !usedLower.contains(n.toLowerCase());
  if (ok) return (name: n, replaced: false);
  var i = 1;
  while (usedLower.contains('$base$i'.toLowerCase())) {
    i++;
  }
  return (name: '$base$i', replaced: n.isNotEmpty);
}
