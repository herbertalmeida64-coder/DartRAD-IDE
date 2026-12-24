// O caso reduzido da árvore resolvida (m4-importador-1-1-21; o caso 5.8 do parecer de 08/12, escrito
// por nós): o Flutter importado com prefixo (`as m`), uma subclasse do Text, e um espaçamento
// constante calculado (`base * 2`), no mesmo ficheiro e noutro.
//
// Esperado, com o pub get: o Padding, a Column e o Text reconhecidos apesar do prefixo; o
// espaçamento a 16; o CustomText como widget da app (a subclasse não herda a regra do Text: pode
// ter outro construtor, outras propriedades ou outro comportamento).
import 'package:flutter/material.dart' as m;

import '../widgets/medidas_resolvido.dart';

const double base = 8;
const double spacing = base * 2;

class CustomText extends m.Text {
  const CustomText(super.data, {super.key});
}

/// As constantes no mesmo ficheiro.
class ResolvedDemo extends m.StatelessWidget {
  const ResolvedDemo({super.key});

  @override
  m.Widget build(m.BuildContext context) {
    return const m.Padding(
      padding: m.EdgeInsets.all(spacing),
      child: m.Column(children: [
        m.Text('Nativo'),
        CustomText('Subclasse'),
      ]),
    );
  }
}

/// A segunda variante: as constantes noutro ficheiro.
class ResolvedDemoFora extends m.StatelessWidget {
  const ResolvedDemoFora({super.key});

  @override
  m.Widget build(m.BuildContext context) {
    return const m.Padding(
      padding: m.EdgeInsets.all(spacingFora),
      child: m.Column(children: [
        m.Text('Nativo fora'),
        CustomText('Subclasse fora'),
      ]),
    );
  }
}
