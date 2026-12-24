// Caso reduzido da m4-importador-1-2-7 (o estado do filho que sobrevive a argumentos novos): o pai
// passa ao filho com estado um int que muda de valor (`vezes++` num setState). No Flutter o State do
// filho fica (didUpdateWidget): o texto mostra o valor novo, e o que se escreveu no campo dele e a
// rolagem da lista dele ficam. No DartRAD o filho é uma moldura (TFrame) posta pelo _put do pai.
import 'package:flutter/material.dart';

class CampoNumero extends StatefulWidget {
  const CampoNumero({super.key, required this.n});
  final int n;

  @override
  State<CampoNumero> createState() => _CampoNumeroState();
}

class _CampoNumeroState extends State<CampoNumero> {
  final _nota = TextEditingController();

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('Número vai em ${widget.n}'),
      TextField(controller: _nota, decoration: const InputDecoration(labelText: 'Nota do número')),
      SizedBox(
        height: 120,
        // (as linhas escritas, não um `for`: geradas em código iam para um host, e o caso só mede o estado)
        child: ListView(
          children: const [
            Text('Linha 1'),
            Text('Linha 2'),
            Text('Linha 3'),
            Text('Linha 4'),
            Text('Linha 5'),
            Text('Linha 6'),
            Text('Linha 7'),
            Text('Linha 8'),
            Text('Linha 9'),
            Text('Linha 10'),
            Text('Linha 11'),
            Text('Linha 12'),
          ],
        ),
      ),
    ],
  );
}

class EstadoFilhoScreen extends StatefulWidget {
  const EstadoFilhoScreen({super.key});

  @override
  State<EstadoFilhoScreen> createState() => _EstadoFilhoScreenState();
}

class _EstadoFilhoScreenState extends State<EstadoFilhoScreen> {
  int vezes = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Estado do filho')),
    body: Column(
      children: [
        CampoNumero(n: vezes),
        ElevatedButton(onPressed: () => setState(() => vezes++), child: const Text('Somar')),
      ],
    ),
  );
}
