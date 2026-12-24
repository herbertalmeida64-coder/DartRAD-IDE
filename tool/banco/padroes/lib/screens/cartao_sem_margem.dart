// Caso reduzido dos grupos de cores do material_3_demo (ColorSchemeView): um Card com uma Column
// lá dentro, sem padding. No Flutter, o Card não tem margem por dentro; convertido, levava 12, e
// cada cartão ficava 24 mais alto. Numa página de cartões seguidos, os últimos textos saíam da
// janela.
import 'package:flutter/material.dart';

class CardNoInsetScreen extends StatelessWidget {
  const CardNoInsetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(child: Column(children: [Text('Primeiro'), Text('Segundo')])),
          Text('Depois do cartão'),
        ],
      ),
    );
  }
}
