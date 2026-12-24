// O caso reduzido do curto do degrau 3 (o FormCabecalho de um projeto real): uma linha de seis células com a
// largura num campo, de outro ficheiro (lib/widgets/celulas.dart). Com o cartão a perder a largura, cada
// texto ficava com 300 e a linha transbordava ao abrir ("A RenderFlex overflowed"); o degrau 8 dá a
// largura ao texto. O portão abre este ecrã: não pode transbordar.
import 'package:flutter/material.dart';

import '../widgets/celulas.dart';

class LinhaCelulasScreen extends StatelessWidget {
  const LinhaCelulasScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(
          children: const [
            Text('Cabeçalho'),
            Row(
              children: [
                CelulaNum('Qtd'),
                CelulaNum('Preço'),
                CelulaNum('Valor'),
                CelulaNum('Acum.', largura: 90),
                CelulaNum('%', largura: 60),
                CelulaNum('Saldo'),
              ],
            ),
          ],
        ),
      );
}
