// O caso reduzido dos widgets que não são construtores literais (o caso 4.6 do parecer de 08/12,
// escrito por nós): um título escolhido por um if/else numa variável, um spread de uma lista local,
// um componente que depende de uma condição e um for com um método local.
//
// Esperado: um título condicional (os dois ramos editáveis, cada um com a condição), o spread
// resolvido, o componente da condição e um modelo repetível com as duas instâncias observadas. O
// código original fica como está (a representação é só do formulário).
import 'package:flutter/material.dart';

class FluxoDemo extends StatelessWidget {
  final bool compacto;
  const FluxoDemo({super.key, this.compacto = false});

  Widget fazItem(String valor) => Text(valor);

  @override
  Widget build(BuildContext context) {
    final Widget titulo;
    if (compacto) {
      titulo = const Text('Compacto');
    } else {
      titulo = const Text('Normal');
    }
    final extras = [fazItem('Extra')];
    return Column(children: [
      titulo,
      ...extras,
      if (!compacto) const Text('Detalhes'),
      for (final item in ['A', 'B']) fazItem(item),
    ]);
  }
}
