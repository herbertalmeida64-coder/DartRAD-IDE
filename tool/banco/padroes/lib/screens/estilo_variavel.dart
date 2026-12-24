// Caso reduzido do EventDetail do date_planner: o estilo do título está numa variável local do
// build (`const titleStyle = TextStyle(fontWeight: FontWeight.bold, fontSize: 22)`) e o Text usa-a
// (`style: titleStyle`). O importador só lia estilos escritos no Text: o título ficava com a letra
// de omissão e a linha de baixo subia 6.
import 'package:flutter/material.dart';

class StyleVarScreen extends StatelessWidget {
  const StyleVarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const titleStyle = TextStyle(fontWeight: FontWeight.bold, fontSize: 22);
    return const Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Jantar', style: titleStyle),
          Text('7 de dezembro'),
        ],
      ),
    );
  }
}
