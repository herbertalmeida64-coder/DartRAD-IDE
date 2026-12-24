// O ícone do DartRAD IDE ("Componentes"), desenhado em código.
//
// É o mesmo desenho de windows/runner/resources/app_icon.ico: quatro blocos numa
// grelha (dois quadrados e dois quartos de círculo) sobre um fundo azul. Pinta-se
// com um CustomPainter para ficar nítido em qualquer tamanho e não depender de um
// asset. Os SVG de origem estão na pasta de identidade do marketing.
//
// COMO ALTERAR: as medidas vêm dos SVG, numa grelha de 512; há duas variantes, a
// pequena (até 40 px, blocos maiores) e a grande (48 px ou mais).

import 'package:flutter/material.dart';

/// O ícone do produto, num quadrado de lado [size].
class DartRadLogo extends StatelessWidget {
  const DartRadLogo({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'DartRAD IDE',
    image: true,
    child: CustomPaint(
      size: Size.square(size),
      painter: _LogoPainter(small: size <= 40),
    ),
  );
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter({required this.small});

  /// Variante de blocos maiores, para tamanhos pequenos.
  final bool small;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 512, size.height / 512);

    // Medidas dos SVG (grelha de 512): margem, lado do bloco, intervalo, raios.
    final double m = small ? 72 : 104;
    final double s = small ? 168 : 140;
    final double gap = small ? 32 : 24;
    final double r = small ? 12 : 14;
    final double outer = small ? 96 : 112;
    final x2 = m + s + gap, y2 = m + s + gap;

    const all = Rect.fromLTWH(0, 0, 512, 512);
    final fill = Paint()..isAntiAlias = true;
    fill.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF0E6BC8), Color(0xFF083E7A)],
    ).createShader(all);
    canvas.drawRRect(RRect.fromRectAndRadius(all, Radius.circular(outer)), fill);
    fill.shader = null;

    final corner = Radius.circular(r);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(m, m, s, s), corner), fill..color = const Color(0xFFFFFFFF));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(m, y2, s, s), corner),
      fill..color = const Color(0xFFBFDCFF),
    );

    final big = Radius.circular(s - r);
    // Em cima, à direita: quarto de círculo com o centro em baixo, à esquerda.
    final top = Path()
      ..moveTo(x2, m + r)
      ..arcToPoint(Offset(x2 + r, m), radius: corner)
      ..arcToPoint(Offset(x2 + s, m + s - r), radius: big)
      ..arcToPoint(Offset(x2 + s - r, m + s), radius: corner)
      ..lineTo(x2 + r, m + s)
      ..arcToPoint(Offset(x2, m + s - r), radius: corner)
      ..close();
    canvas.drawPath(top, fill..color = const Color(0xFF7DB8F5));

    // Em baixo, à direita: quarto de círculo com o centro em cima, à esquerda.
    final bottom = Path()
      ..moveTo(x2, y2 + r)
      ..arcToPoint(Offset(x2 + r, y2), radius: corner)
      ..lineTo(x2 + s - r, y2)
      ..arcToPoint(Offset(x2 + s, y2 + r), radius: corner)
      ..arcToPoint(Offset(x2 + r, y2 + s), radius: big)
      ..arcToPoint(Offset(x2, y2 + s - r), radius: corner)
      ..close();
    canvas.drawPath(bottom, fill..color = const Color(0xFFF2B544));

    canvas.restore();
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.small != small;
}
