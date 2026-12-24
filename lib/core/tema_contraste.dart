/// Contraste WCAG 2.2 para o editor de tema (m5-ide-1-2-13): a razão entre as luminâncias relativas de duas
/// cores ARGB de 32 bits, com o alfa composto sobre o fundo (e o fundo sobre uma [base] opaca, se for translúcido).
library;

import 'dart:math' as math;

/// O mínimo para texto normal (critério 1.4.3, AA).
const double kContrastText = 4.5;

/// O mínimo para texto grande (18 pt, ou 14 pt a negrito) e para partes gráficas (1.4.11).
const double kContrastLarge = 3.0;

const int _maxArgb = 0xFFFFFFFF;

void _checkRange(int c, String name) {
  if (c < 0 || c > _maxArgb) throw RangeError.range(c, 0, _maxArgb, name);
}

int _alpha(int c) => (c >> 24) & 0xFF;

/// Compõe [top] sobre [bottom] (opaca); devolve os canais RGB em 0..1.
List<double> _over(int top, List<double> bottom) {
  final a = _alpha(top) / 255;
  final rgb = [(top >> 16) & 0xFF, (top >> 8) & 0xFF, top & 0xFF];
  return [for (var i = 0; i < 3; i++) rgb[i] / 255 * a + bottom[i] * (1 - a)];
}

List<double> _opaque(int c) => _over(c | 0xFF000000, const [0, 0, 0]);

double _channel(double v) => v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();

double _luminance(List<double> rgb) =>
    0.2126 * _channel(rgb[0]) + 0.7152 * _channel(rgb[1]) + 0.0722 * _channel(rgb[2]);

/// A razão de contraste (1 a 21) de [foreground] sobre [background]. Um fundo translúcido precisa de uma
/// [base] opaca por baixo; sem ela lança [ArgumentError]. Cores fora de 0..0xFFFFFFFF lançam [RangeError].
double contrastRatio(int foreground, int background, {int? base}) {
  _checkRange(foreground, 'foreground');
  _checkRange(background, 'background');
  if (base != null) _checkRange(base, 'base');
  final List<double> back;
  if (_alpha(background) == 0xFF) {
    back = _opaque(background);
  } else {
    if (base == null || _alpha(base) != 0xFF) {
      throw ArgumentError('um fundo translúcido precisa de uma base opaca por baixo');
    }
    back = _over(background, _opaque(base));
  }
  final front = _over(foreground, back);
  final a = _luminance(front), b = _luminance(back);
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
}

/// Uma leitura de contraste de um par de papéis num modo, para os avisos do editor de tema.
class ContrastReading {
  const ContrastReading({required this.mode, required this.pair, required this.ratio, this.large = false});

  /// «Claro» ou «Escuro» (o texto que o utilizador vê).
  final String mode;

  /// O par, por exemplo «onPrimary sobre primary».
  final String pair;
  final double ratio;

  /// Texto grande (ou parte gráfica): o mínimo é 3:1.
  final bool large;

  double get minimum => large ? kContrastLarge : kContrastText;

  /// Compara o valor completo, sem arredondar (4,49999 falha).
  bool get passes => ratio >= minimum;

  /// O aviso, sem depender de ver cores; null quando passa. A razão mostra-se truncada a 2 casas (nunca
  /// arredondada para cima: 4,499 tem de parecer abaixo de 4,5). [english]: ponto decimal e «minimum».
  String? warning({bool english = false}) {
    if (passes) return null;
    final shown = (ratio * 100).floorToDouble() / 100;
    String n(double v) {
      final s = v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
      return english ? s : s.replaceAll('.', ',');
    }

    return '$mode · $pair · ${n(shown)}:1 · ${english ? 'minimum' : 'mínimo'} ${n(minimum)}:1';
  }
}
