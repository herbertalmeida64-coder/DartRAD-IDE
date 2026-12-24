// Caso reduzido do ElevationCard do material_3_demo: um `Material(type: MaterialType.card,
// elevation: …)` é um cartão, entre um Padding por fora e outro por dentro. O Material
// atravessava-se como um embrulho sem desenho: perdia-se o cartão e um dos dois Padding, e o texto
// subia 8.
import 'package:flutter/material.dart';

class MaterialCardScreen extends StatelessWidget {
  const MaterialCardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(8),
        child: Material(
          type: MaterialType.card,
          elevation: 1,
          borderRadius: const BorderRadius.all(Radius.circular(4)),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nível 1', style: Theme.of(context).textTheme.labelMedium),
                Text('1 dp', style: Theme.of(context).textTheme.labelMedium),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
