// Caso reduzido do Cards do material_3_demo (o ComponentDecoration): a secção da app põe o filho
// num Card com `Padding(symmetric(horizontal: 5, vertical: 20), Center(child))`. A margem de
// dentro do cartão saía com o maior dos dois lados (20) nos quatro: a 400 px, os três cartões de
// 115 já não cabiam numa linha e o terceiro descia.
import 'package:flutter/material.dart';

class MarginSection extends StatefulWidget {
  const MarginSection({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  State<MarginSection> createState() => _MarginSectionState();
}

class _MarginSectionState extends State<MarginSection> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.label, style: Theme.of(context).textTheme.titleMedium),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 20),
              child: Center(child: widget.child),
            ),
          ),
        ],
      ),
    );
  }
}

class SectionMarginsScreen extends StatelessWidget {
  const SectionMarginsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        children: const [
          MarginSection(
            label: 'Cartões',
            child: Wrap(
              children: [
                SizedBox(width: 115, child: Card(child: Text('Primeiro'))),
                SizedBox(width: 115, child: Card(child: Text('Segundo'))),
                SizedBox(width: 115, child: Card(child: Text('Terceiro'))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
