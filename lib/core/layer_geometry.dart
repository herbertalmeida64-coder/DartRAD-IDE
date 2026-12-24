// As regras do designer para as camadas de um TLayerPanel (PASSAGEM-PRODUTO.md, regras 1 a 3), em Dart
// puro: dado onde a camada vai ficar desenhada, que Layer* mudam para que nada salte.

/// Um retângulo relativo ao painel de camadas.
typedef LayerBox = ({double left, double top, double width, double height});

/// O tamanho do painel de camadas.
typedef LayerPanelSize = ({double width, double height});

/// O valor "sem valor" das Layer* (exatamente -1; os outros negativos valem: uma camada que sai pela aresta).
const layerNone = -1;

num _get(Map<String, Object?> props, String key) => (props[key] as num?) ?? layerNone;

/// Um valor calculado que daria exatamente o "sem valor" passa a 0.
int _keep(double v) {
  final r = v.round();
  return r == layerNone ? 0 : r;
}

/// As Layer* de uma camada com as propriedades [props] que mudam para ela ficar desenhada em [to], dentro
/// de um painel de tamanho [panel].
///
/// A arrastar ([edgeX] e [edgeY] a 0): em cada eixo muda a aresta a que ela está presa (as duas, se
/// estiver presa às duas; a largura fica); num eixo sem nenhuma, passa a presa ao início, onde estava.
/// Uma camada sem posição nenhuma fica com a posição e o tamanho de [to] (assim não muda de tamanho com o
/// Fit = lfExpand).
///
/// A redimensionar ([edgeX] ou [edgeY] -1 = a aresta do início, 1 = a do fim): a aresta puxada muda a sua
/// propriedade se tiver valor, senão muda o tamanho; o tamanho, se tiver valor, acompanha.
Map<String, int> layerGeometry(
  Map<String, Object?> props,
  LayerBox to,
  LayerPanelSize panel, {
  int edgeX = 0,
  int edgeY = 0,
}) {
  final out = <String, int>{};
  final unpositioned = [
    'LayerLeft', 'LayerTop', 'LayerRight', 'LayerBottom', 'LayerWidth', 'LayerHeight', //
  ].every((k) => _get(props, k) == layerNone);
  final resize = edgeX != 0 || edgeY != 0;

  void axis(String start, String end, String size, double pos, double extent, double panelExtent, int edge) {
    final s = _get(props, start), e = _get(props, end), z = _get(props, size);
    final hasS = s != layerNone, hasE = e != layerNone, hasZ = z != layerNone;
    final endValue = panelExtent - (pos + extent);
    if (unpositioned) {
      out[start] = _keep(pos);
      out[size] = _keep(extent);
      return;
    }
    if (!resize) {
      if (!hasS && !hasE) {
        out[start] = _keep(pos);
        return;
      }
      if (hasS) out[start] = _keep(pos);
      if (hasE) out[end] = _keep(endValue);
      return;
    }
    if (edge == 0) return;
    final pulledHas = edge < 0 ? hasS : hasE;
    if (pulledHas) {
      if (edge < 0) {
        out[start] = _keep(pos);
      } else {
        out[end] = _keep(endValue);
      }
      if (hasZ) out[size] = _keep(extent);
      return;
    }
    out[size] = _keep(extent);
    // Sem nenhuma aresta no eixo: fica presa ao início, onde está desenhada.
    if (!hasS && !hasE) out[start] = _keep(pos);
  }

  axis('LayerLeft', 'LayerRight', 'LayerWidth', to.left, to.width, panel.width, edgeX);
  axis('LayerTop', 'LayerBottom', 'LayerHeight', to.top, to.height, panel.height, edgeY);
  return out;
}
