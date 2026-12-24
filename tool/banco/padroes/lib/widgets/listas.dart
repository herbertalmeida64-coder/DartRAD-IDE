// O widget "da app" do caso lista_solta (o degrau 8): uma lista solta, com o feitio do BookList do
// navigation_and_routing (não é código da app).
import 'package:flutter/material.dart';

class ListaLivros extends StatelessWidget {
  const ListaLivros({super.key});

  @override
  Widget build(BuildContext context) => ListView(
        children: const [
          ListTile(title: Text('Livro 1')),
          ListTile(title: Text('Livro 2')),
          ListTile(title: Text('Livro 3')),
        ],
      );
}
