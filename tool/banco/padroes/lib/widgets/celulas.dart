// O widget "da app" do caso linha_celulas (o degrau 8): uma célula numérica com a largura num campo,
// com o mesmo feitio do CelNum de um projeto real (não é código da app).
import 'package:flutter/material.dart';

class CelulaNum extends StatelessWidget {
  const CelulaNum(this.texto, {super.key, this.largura = 110});
  final String texto;
  final double largura;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: largura,
        child: Text(texto, textAlign: TextAlign.right, overflow: TextOverflow.ellipsis),
      );
}
