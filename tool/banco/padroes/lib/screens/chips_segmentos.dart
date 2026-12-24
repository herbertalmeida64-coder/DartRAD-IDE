// Caso reduzido do Chips e do SingleChoice do material_3_demo: uma fila de chips (ActionChip,
// FilterChip) e um SegmentedButton, cada um com um texto por baixo. No Flutter o chip tem 48 de
// altura com a área de toque; convertido, o TChip tinha os 25 do componente e o texto de baixo
// subia (6 a 33 nos ecrãs do material_3_demo).
import 'package:flutter/material.dart';

class ChipsSegmentsScreen extends StatefulWidget {
  const ChipsSegmentsScreen({super.key});

  @override
  State<ChipsSegmentsScreen> createState() => _ChipsSegmentsScreenState();
}

class _ChipsSegmentsScreenState extends State<ChipsSegmentsScreen> {
  bool filtered = true;
  int day = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 4,
            children: [
              ActionChip(label: const Text('Assist'), avatar: const Icon(Icons.event), onPressed: () {}),
              FilterChip(
                label: const Text('Filter'),
                selected: filtered,
                onSelected: (v) => setState(() => filtered = v),
              ),
            ],
          ),
          const Text('Depois dos chips'),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Day'), icon: Icon(Icons.calendar_view_day)),
              ButtonSegment(value: 1, label: Text('Week'), icon: Icon(Icons.calendar_view_week)),
            ],
            selected: {day},
            onSelectionChanged: (s) => setState(() => day = s.first),
          ),
          const Text('Depois dos segmentos'),
        ],
      ),
    );
  }
}
