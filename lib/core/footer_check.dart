// Estimativa das ações do rodapé persistente (TFlowPanel com Footer) que ficam fora da janela. Dart puro.
//
// O Scaffold do Flutter põe as ações num OverflowBar (intervalo 8) dentro de um Padding de 8, por baixo de
// uma linha de 1. Se somam menos do que a largura da janela menos 16, ficam numa linha; senão passam a uma
// coluna, mas o Scaffold reserva só a altura de UMA linha (a maior das ações): as seguintes ficam por baixo do
// ecrã. Rodapé B (cbe85d9c): a 400×1000 o corpo acaba em 935 e a última ação começa em y=1056. É uma estimativa
// com a Width e a Height das ações no designer: com AutoSize o runtime mede o texto, e pode dar outro resultado.
import 'dart:math' as math;

const _padding = 8.0;
const _spacing = 8.0;
const _border = 1.0;

/// Quantas das [actions] (largura e altura de cada uma, pela ordem) começam abaixo do fundo da janela.
/// 0 se cabem numa linha, se não há ações ou se a janela não tem medidas finitas.
int footerActionsOffscreen({
  required List<({double width, double height})> actions,
  required double windowWidth,
  required double windowHeight,
}) {
  if (actions.isEmpty || !windowWidth.isFinite || !windowHeight.isFinite || windowWidth <= 0 || windowHeight <= 0) {
    return 0;
  }
  final needed = actions.fold<double>(0, (sum, a) => sum + a.width) + _spacing * (actions.length - 1);
  if (needed <= windowWidth - 2 * _padding) return 0;
  final row = actions.map((a) => a.height).reduce(math.max);
  var top = windowHeight - (row + 2 * _padding + _border) + _padding;
  var offscreen = 0;
  for (final a in actions) {
    if (top >= windowHeight) offscreen++;
    top += a.height;
  }
  return offscreen;
}
