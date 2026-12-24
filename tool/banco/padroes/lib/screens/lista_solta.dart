// O caso reduzido do degrau 8: uma lista solta de outro ficheiro (lib/widgets/listas.dart) num Expanded,
// a forma do BookList do navigation_and_routing. A guarda 2 do degrau 3 devolvia-a ao host; o degrau 8
// converte-a (só a forma D, uma lista numa caixa que lhe limita a altura, fica host). O portão abre-o.
import 'package:flutter/material.dart';

import '../widgets/listas.dart';

class ListaSoltaScreen extends StatelessWidget {
  const ListaSoltaScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Column(
          children: [
            Text('Livros'),
            Expanded(child: ListaLivros()),
          ],
        ),
      );
}
