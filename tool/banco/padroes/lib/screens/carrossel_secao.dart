// Caso reduzido do Carousels do material_3_demo: uma secção da app põe o filho num Card, ao centro
// (`Center(child: widget.child)`), e o filho é uma `Column(crossAxisAlignment: start)` com um
// `CarouselView` de altura dada. No Flutter o carrossel pede a largura toda e a coluna fica com a
// do cartão; convertida, a coluna ficava com 360 ao centro e, a 1280 px, o terceiro item ("Item
// 2") ficava cortado.
import 'package:flutter/material.dart';

class CarouselSection extends StatefulWidget {
  const CarouselSection({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  State<CarouselSection> createState() => _CarouselSectionState();
}

class _CarouselSectionState extends State<CarouselSection> {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(widget.label),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 20),
            child: Center(child: widget.child),
          ),
        ),
      ],
    );
  }
}

class CarouselPageScreen extends StatelessWidget {
  const CarouselPageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        children: [
          CarouselSection(
            label: 'Carrossel',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Sem limites'),
                ConstrainedBox(
                  constraints: const BoxConstraints.tightFor(height: 150),
                  child: CarouselView(
                    itemExtent: 180,
                    shrinkExtent: 100,
                    children: List<Widget>.generate(10, (index) => Center(child: Text('Item $index'))),
                  ),
                ),
              ],
            ),
          ),
          // (e uma que não enche: um texto com maxLines tem a largura do conteúdo, ao centro)
          const CarouselSection(
            label: 'Texto',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text('Curto', maxLines: 1, overflow: TextOverflow.ellipsis)],
            ),
          ),
        ],
      ),
    );
  }
}
