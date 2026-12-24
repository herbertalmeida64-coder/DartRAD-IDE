# TListView

Lista ligada a dados (itens TListItem em código, ou Lines no inspetor).

Para listas que vêm de dados (de uma API, de uma base de dados): preenche `items` em código com objetos `TListItem`. No inspetor, `Lines` dá itens fixos (`Título;Subtítulo`).

- Na paleta: página **Additional**.
- No código, o componente `ListView1` chama-se `listView1`.

Palavras-chave: TListView, ListView, lista de dados, ListView, ListTile, itens, reordenar, deslizar, Dismissible.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| AlignSelf | `alignSelf` | TAlignSelf | asAuto | Dentro de uma linha ou coluna (TFlowPanel, TScrollBox), o alinhamento deste componente no outro sentido, à parte do AlignItems do contentor: numa coluna, asStart à esquerda, asCenter ao meio, asEnd à direita e asStretch à largura toda; numa linha, em cima, ao meio, em baixo ou à altura da linha (com AutoSize, a do filho mais alto). asAuto (a omissão) segue o AlignItems. Não conta numa Wrap, num painel com ContentWidth nem fora de um contentor que flui. |
| Flex | `flex` | número inteiro | 0 | Dentro de uma linha, ou de uma coluna com altura (TFlowPanel sem AutoSize), a parte do espaço que sobra que este componente leva, como o flex do Flexible e do Expanded do Flutter: dois filhos com 1 e 2 dividem o resto em terços. Ganha ao alClient. 0 (a omissão) = nenhuma parte. Numa coluna que cresce com o conteúdo (dentro de algo que rola) e com Wrap não conta. |
| FlexFit | `flexFit` | TFlexFit | ffTight | Com Flex: ffTight (a omissão) enche a parte toda, como o Expanded; ffLoose fica com o tamanho dele (Width ou Height), no máximo a parte, como o Flexible com fit solto. |
| WidthFactor | `widthFactor` | número | 0 | Dentro de uma linha ou coluna (TFlowPanel, TScrollBox), a largura como parte da que o contentor lhe dá, como o widthFactor do FractionallySizedBox do Flutter: 0.5 = metade, encostado ao início. 0 (a omissão) = a Width. Numa linha só conta com Flex (a parte que leva tem limite). |
| HeightFactor | `heightFactor` | número | 0 | Como o WidthFactor, para a altura (o heightFactor do FractionallySizedBox): numa coluna só conta com Flex; numa linha, é parte da altura da linha. 0 (a omissão) = a Height. |
| Slot | `slot` | texto | '' | Dentro de um TWidgetHost estruturado: o ramo que este componente preenche, um dos Slots do host (o argumento do widget de fora: 'title', 'leading'…; acabado em [] é uma lista, 'actions[]'). Vários filhos no mesmo ramo ficam em coluna, pela ordem. Vazio (a omissão): vai no child/children do host. |
| Color | `color` | cor | clDefault | Cor de fundo. clDefault usa a cor do tema. As cores do tema (clPrimary, clSurface, clSurfaceContainer…) seguem a cor principal do projeto e o modo claro/escuro. |
| AnimationDuration | `animationDuration` | número inteiro | 0 | Duração, em milissegundos, das mudanças que se animam, como o duration dos widgets Animated… do Flutter: a Opacity (o AnimatedOpacity) e, nos painéis, a cor, os cantos, o contorno, a sombra e a Margin (o AnimatedContainer). 0 = mudam de uma vez. No designer não se anima. O Visible e o Enabled não se animam. Dá-se no desenho: ligada ou desligada com a aplicação a correr, o controlo é refeito (um campo lá dentro perde o foco). Cada controlo com ela ganha uma camada de desenho: usa-a nos que mudam, não em todos. |
| AnimationCurve | `animationCurve` | TAnimationCurve | acLinear | A curva das animações do AnimationDuration (o curve dos widgets Animated…): acLinear (a omissão), acEase, acEaseIn, acEaseOut, acEaseInOut, acFastOutSlowIn, acDecelerate, acBounceOut, acElasticOut. |
| Lines | `lines` | TStrings | (vazio) | Itens fixos, um por linha: Título;Subtítulo. Em código, listView.items = [TListItem(...)] substitui-os (com ícone, imagem, data, etiqueta e secções). |
| EmptyText | `emptyText` | texto | '' | Texto mostrado quando a lista não tem itens. |
| Separators | `separators` | True/False | True | Linha fina entre os itens. |
| Dense | `dense` | True/False | False | Itens mais baixos (listas compridas). |
| ShowChevron | `showChevron` | True/False | True | Mostra › à direita dos itens quando há OnItemClick. |
| Reorderable | `reorderable` | True/False | False | Deixa mudar a ordem dos itens arrastando-os (pela pega à direita). Sem secções nem separadores. |
| AutoSize | `autoSize` | True/False | True | Dentro de um contentor que flui, a altura é a do conteúdo. Desligado, usa o Height. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu (tamanho ao criar: 320 × 240).

Valores de `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (em código: `TAlignSelf.asAuto`).
Valores de `TFlexFit`: `ffTight`, `ffLoose` (em código: `TFlexFit.ffTight`).
Valores de `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (em código: `TAnimationCurve.acLinear`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void listView1ItemClick(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnItemClick | `onItemClick` | Acontece quando se toca num item: itemIndex e selectedItem (com o teu data) dizem qual. |
| OnReorder | `onReorder` | Acontece depois de o utilizador mudar a ordem: os itens já estão na ordem nova; reorderFrom e reorderTo dizem o que mudou. Guarda aqui a ordem nos teus dados. |
| OnSwipeLeft | `onSwipeLeft` | Ao deslizar a linha para a esquerda, itemIndex e selectedItem identificam o item. Para o remover, atualize items ou Lines no evento. Sem alteração, a linha volta ao sítio. |
| OnSwipeRight | `onSwipeRight` | Ao deslizar a linha para a direita, consulte itemIndex e selectedItem. Cada sentido tem uma ação independente. Só os sentidos com evento aceitam o gesto. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `click()`: método, `void`. Faz o mesmo que tocar no componente (corre o OnClick).
- `hide()`: método, `void`. Esconde o componente (visible = false).
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `setBounds(left, top, width, height)`: método, `void`. Muda posição e tamanho de uma vez.
- `show()`: método, `void`. Mostra o componente (visible = true). Num TForm: abre o formulário por cima do atual.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

## Exemplo

```dart
void formCreate(TComponent sender) {
  listView1.items = [
    TListItem(title: 'Culto de domingo', subtitle: '10:30', icon: Icons.church, data: 1),
    TListItem(title: 'Estudo bíblico', subtitle: 'Quarta, 20:00', icon: Icons.menu_book, data: 2),
  ];
}

void listView1ItemClick(TComponent sender) {
  showMessage('Escolheste o item ${listView1.selectedItem?.data}');
}

void listView1SwipeLeft(TComponent sender) {
  // Retirar da lista da aplicação a linha que foi deslizada.
  listView1.items = [...listView1.items]..removeAt(listView1.itemIndex);
}
```

Ver também: [TBlocksView](TBlocksView.md), [TStringGrid](TStringGrid.md).

