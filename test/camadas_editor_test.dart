// m4-importador-1-1-23, a parte da Interface: como a Estrutura mostra e ordena as camadas do TLayerPanel.
// (O inspetor e as regras do arrastar são do Produto: lib/core/meta.dart e lib/core/layer_geometry.dart.)
import 'package:dartrad_studio/ide/camadas_editor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a Estrutura mostra as camadas de cima para baixo (a última é a de cima), com o número', () {
    expect(layerStructureOrder(['Fundo', 'Texto', 'Botao']), ['Botao', 'Texto', 'Fundo']);
    expect(layerLabel(0, 3), 'camada 3 (em cima)');
    expect(layerLabel(2, 3), 'camada 1 (em baixo)');
    expect(layerLabel(0, 1), 'camada 1');
  });

  test('mudar a ordem na Estrutura: a posição na lista vista vira o índice nos filhos', () {
    // Três camadas (filhos 0, 1, 2); na Estrutura o topo é o filho 2. Largar no topo da lista = último filho.
    expect(childIndexForStructureRow(0, 3), 2);
    expect(childIndexForStructureRow(2, 3), 0);
  });
}
