// AMOSTRA SINTÉTICA (não é código duma app real; vinha com as rodadas de importação dela):
// os padrões que os ecrãs reais da app não exercitam diretamente — ListView.builder,
// `for … ...[if/else]`, laço com record e um cartão privado com FutureBuilder<Uint8List?> +
// Image.memory. Está aqui, na fixture, para o portão a medir em qualquer máquina.
import 'dart:typed_data';

import 'package:flutter/material.dart';

class Item {
  const Item(this.titulo, this.temCapa);
  final String titulo;
  final bool temCapa;
}

const itens = [Item('Primeiro', true), Item('Segundo', false)];
const pares = [('A', 1), ('B', 2)];

Future<Uint8List?> carregarCapa(Item it) async => it.temCapa ? Uint8List.fromList(const [1, 2, 3]) : null;

class AmostraV5Screen extends StatelessWidget {
  const AmostraV5Screen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Amostra v5')),
      body: Column(
        children: [
          // 1) for com um grupo (if/else) no corpo
          for (final it in itens) ...[
            if (it.temCapa) _Capa(item: it) else const Text('Sem capa'),
            Text(it.titulo),
          ],
          // 2) laço com record
          for (final (nome, n) in pares) Text('$nome = $n'),
          // 3) ListView.builder
          SizedBox(
            height: 120,
            child: ListView.builder(
              itemCount: itens.length,
              itemBuilder: (context, i) => _Linha(item: itens[i]),
            ),
          ),
        ],
      ),
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha({required this.item});
  final Item item;

  @override
  Widget build(BuildContext context) => ListTile(title: Text(item.titulo));
}

class _Capa extends StatelessWidget {
  const _Capa({required this.item});
  final Item item;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: carregarCapa(item),
      builder: (context, snap) {
        if (snap.data == null) return const SizedBox.shrink();
        return Image.memory(snap.data!, height: 80, fit: BoxFit.cover);
      },
    );
  }
}
