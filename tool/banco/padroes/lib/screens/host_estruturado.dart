// O caso reduzido do host estruturado (o caso 3.4 do parecer de 08/12, escrito por nós): uma moldura
// da app à volta de um LayoutBuilder que escolhe entre uma coluna e uma linha pela largura.
//
// Esperado: o LayoutBuilder não se atravessa em silêncio (fica a escolha pela largura, com os dois
// ramos editáveis); a moldura nunca é um host opaco que esconda os textos.
import 'package:flutter/material.dart';

class MolduraDesconhecida extends StatelessWidget {
  final Widget child;
  const MolduraDesconhecida({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.all(12), child: child);
}

class HostEstruturadoDemo extends StatelessWidget {
  const HostEstruturadoDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return MolduraDesconhecida(
      child: LayoutBuilder(
        builder: (context, c) => c.maxWidth < 600
            ? const Column(children: [Text('A'), Text('B')])
            : const Row(children: [Text('A'), Text('B')]),
      ),
    );
  }
}
