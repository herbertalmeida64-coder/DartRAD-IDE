// Casos reduzidos de uma imagem que não ocupa lugar quando falha: o `errorBuilder` devolve um
// SizedBox vazio. No formulário é uma TImage com HideWhenEmpty; com `width: double.infinity` e
// sem altura, também AutoSize (a altura é a das proporções da imagem).
//
// Achado de uma app real (ecrã dos Estudos): a capa que falha ocupa 0 px no original e saía uma TImage
// com 160 de altura.
//
// 1: bytes que não são uma imagem.
// 2: um endereço da internet que não responde.
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// 1. Bytes estragados: a imagem some e o que vem a seguir sobe.
class BrokenBytesScreen extends StatefulWidget {
  const BrokenBytesScreen({super.key});

  @override
  State<BrokenBytesScreen> createState() => _BrokenBytesScreenState();
}

class _BrokenBytesScreenState extends State<BrokenBytesScreen> {
  final _cover = Uint8List.fromList(const [1, 2, 3, 4]);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Capa estragada')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Antes da capa'),
          Image.memory(
            _cover,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
          const Text('Depois da capa'),
        ],
      ),
    );
  }
}

/// 2. Uma imagem da internet que não chega.
class MissingPhotoScreen extends StatelessWidget {
  const MissingPhotoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fotografia em falta')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Antes da fotografia'),
          Image.network(
            'https://example.invalid/fotografia.png',
            width: double.infinity,
            errorBuilder: (_, _, _) => const SizedBox(),
          ),
          const Text('Depois da fotografia'),
        ],
      ),
    );
  }
}
