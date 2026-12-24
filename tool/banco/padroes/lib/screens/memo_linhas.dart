// Caso reduzido do FormWidgetsDemo do form_app: um `TextField(maxLines: 5)` sem minLines tem logo
// a altura das 5 linhas no Flutter; o TMemo começava com 3, e o que vinha por baixo subia 77.
import 'package:flutter/material.dart';

class MemoLinesScreen extends StatelessWidget {
  const MemoLinesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(maxLines: 5, decoration: InputDecoration(labelText: 'Descrição')),
            Text('Depois do campo'),
          ],
        ),
      ),
    );
  }
}
