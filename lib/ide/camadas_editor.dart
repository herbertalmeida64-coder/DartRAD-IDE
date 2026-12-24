// m4-importador-1-1-23: as camadas do TLayerPanel na Estrutura (a parte da Interface). O componente, o
// runtime, o inspetor e as regras do arrastar são do Produto (lib/core/meta.dart e
// lib/core/layer_geometry.dart); aqui só como a Estrutura mostra e ordena as camadas.
import '../l10n/ide_l10n.dart';

/// O contentor de camadas (o Stack do Flutter).
const layerPanelType = 'TLayerPanel';

/// A ordem em que a Estrutura mostra as camadas [children] (pela ordem dos filhos, o primeiro por baixo):
/// a de cima primeiro, como num editor de imagem.
List<T> layerStructureOrder<T>(List<T> children) => children.reversed.toList();

/// O rótulo da linha [row] (0 = a de cima) de [count] camadas.
String layerLabel(int row, int count) {
  final n = count - row;
  if (count == 1) return trf('camada {0}', [n]);
  if (row == 0) return trf('camada {0} (em cima)', [n]);
  if (row == count - 1) return trf('camada {0} (em baixo)', [n]);
  return trf('camada {0}', [n]);
}

/// O índice nos filhos de um TLayerPanel da linha [row] da Estrutura (0 = a de cima) de [count] camadas.
int childIndexForStructureRow(int row, int count) => count - 1 - row;
