// Casos reduzidos de um SizedBox sem filho que não tem a medida no sentido da coluna (ou da
// linha): no Flutter ocupa 0 nesse sentido. O `SizedBox.shrink()`, o `SizedBox()` vazio e um
// `SizedBox(width: 40)` numa coluna não têm altura; saíam como um espaçador de 8 × 8, e o que vem
// a seguir descia 8.
//
// Achado de uma app real (Estudos, cabeçalho da série): enquanto a imagem tema não chega, o
// FutureBuilder devolve `SizedBox.shrink()`, e o título da série ficava 8 px abaixo.
//
// 1: um ramo à espera que é um SizedBox.shrink().
// 2: um SizedBox só com largura numa coluna.
import 'package:flutter/material.dart';

/// 1. O ramo à espera não ocupa lugar.
class ShrinkBranchScreen extends StatefulWidget {
  const ShrinkBranchScreen({super.key});

  @override
  State<ShrinkBranchScreen> createState() => _ShrinkBranchScreenState();
}

class _ShrinkBranchScreenState extends State<ShrinkBranchScreen> {
  bool _loading = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Série')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Antes da imagem'),
          _loading ? const SizedBox.shrink() : const Text('A imagem'),
          TextButton(onPressed: () => setState(() => _loading = false), child: const Text('Depois da imagem')),
        ],
      ),
    );
  }
}

/// 2. Um SizedBox só com largura numa coluna: sem altura.
class WidthOnlyBoxScreen extends StatelessWidget {
  const WidthOnlyBoxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text('Em cima'), SizedBox(width: 40), Text('Em baixo')],
      ),
    );
  }
}
