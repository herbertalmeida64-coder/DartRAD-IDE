import 'package:flutter/material.dart';

// Caso próprio da forma MaterialApp → Scaffold com barra e corpo.
class OficinaMaterialScreen extends StatelessWidget {
  const OficinaMaterialScreen({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('Oficina')),
          body: const Center(child: Icon(Icons.star, size: 32)),
        ),
      );
}

class PigmentoScreen extends StatelessWidget {
  const PigmentoScreen({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        theme: ThemeData(colorSchemeSeed: const Color(0xff137b61)),
        home: Scaffold(
          appBar: AppBar(title: const Text('Pigmentos')),
          body: Center(child: FilledButton(onPressed: () {}, child: const Text('Misturar'))),
        ),
      );
}

enum Turno { manha, tarde }

const turnos = [(Turno.manha, 'Manhã'), (Turno.tarde, 'Tarde')];
Turno? turnoConfirmado;
void confirmarTurno(Turno turno) => turnoConfirmado = turno;

class TurnoScreen extends StatefulWidget {
  const TurnoScreen({super.key});
  @override
  State<TurnoScreen> createState() => _TurnoState();
}

class _TurnoState extends State<TurnoScreen> {
  Set<Turno> escolha = {Turno.tarde};
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SegmentedButton<Turno>(
          segments: turnos.map((t) => ButtonSegment(value: t.$1, label: Text(t.$2))).toList(),
          selected: escolha,
          onSelectionChanged: (novos) {
            setState(() => escolha = novos);
            confirmarTurno(novos.single);
          },
        ),
      );
}

// O caso da lista de hosts inclui um comando que atua sobre um painel
// expansível. O botão serve para confirmar que a ligação sobrevive à importação.
class RevisaoMaterialScreen extends StatefulWidget {
  const RevisaoMaterialScreen({super.key});
  @override
  State<RevisaoMaterialScreen> createState() => _RevisaoMaterialState();
}

class _RevisaoMaterialState extends State<RevisaoMaterialScreen> {
  final comando = ExpansibleController();

  @override
  void dispose() {
    comando.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('Revisão')),
          body: Column(children: [
            ExpansionTile(
              controller: comando,
              title: const Text('Travões'),
              children: const [Text('Pastilhas verificadas')],
            ),
            TextButton(onPressed: comando.expand, child: const Text('Consultar')),
          ]),
        ),
      );
}
