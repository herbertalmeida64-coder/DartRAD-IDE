// Caso reduzido do Example do dynamic_theme: um texto comprido em `Center(Padding(32, Text(…)))`.
// No Flutter o Center dá ao filho a largura toda, solta, e o texto fica numa linha a 1280 px;
// convertido, o painel do Padding ficava com 360 e o texto partia em 3 linhas.
import 'package:flutter/material.dart';

class CenterTextScreen extends StatelessWidget {
  const CenterTextScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Centro')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: Text(
            'Start changing the theme! Try typing in requests like "Make the colors darker" '
            'and see what happens.',
          ),
        ),
      ),
    );
  }
}
