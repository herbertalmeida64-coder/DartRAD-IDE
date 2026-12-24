// Caso reduzido de uma AppBar usada como widget no meio do conteúdo (não a do Scaffold): o
// TopAppBars do material_3_demo mostra várias. O leading (BackButton) e os botões das ações
// perdiam-se; vai para um host.
import 'package:flutter/material.dart';

class InlineAppBarScreen extends StatelessWidget {
  const InlineAppBarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const Text('Barras de exemplo'),
          AppBar(
            leading: const BackButton(),
            title: const Text('Centrada'),
            actions: [IconButton(icon: const Icon(Icons.attach_file), onPressed: () {})],
          ),
          const Text('Depois da barra'),
        ],
      ),
    );
  }
}
