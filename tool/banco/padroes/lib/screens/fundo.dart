// Casos reduzidos do fundo de uma página: no Flutter é a cor de superfície do tema (ou a
// `backgroundColor` do Scaffold, quando a tem). Um TForm sem `Color` fica com o cinzento
// clássico (clBtnFace), por isso o importador dá-lhe `clSurface`.
//
// 1: Scaffold sem cor. 2: Scaffold com `backgroundColor`.
import 'package:flutter/material.dart';

/// 1. O fundo é o do tema.
class PlainBackgroundScreen extends StatelessWidget {
  const PlainBackgroundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fundo do tema')),
      body: const Padding(padding: EdgeInsets.all(16), child: Text('Sem cor própria')),
    );
  }
}

/// 2. O fundo é o que o Scaffold diz.
class TintedBackgroundScreen extends StatelessWidget {
  const TintedBackgroundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E1),
      appBar: AppBar(title: const Text('Fundo próprio')),
      body: const Padding(padding: EdgeInsets.all(16), child: Text('Com cor própria')),
    );
  }
}
