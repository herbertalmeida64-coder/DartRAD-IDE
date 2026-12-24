# TScrollBox

Área que desliza na vertical, com os filhos em coluna.

É o ecrã típico de telemóvel: põe um TScrollBox com Align = alClient no formulário e os componentes dentro dele, uns por baixo dos outros.

- Na paleta: página **Layout**.
- É um contentor que flui: os filhos ficam uns a seguir aos outros pela ordem da árvore Estrutura (Left e Top não contam; no designer, arrastar muda a ordem).
- No código, o componente `ScrollBox1` chama-se `scrollBox1`.

Palavras-chave: TScrollBox, ScrollBox, deslizar, scroll, SingleChildScrollView, ListView, ecrã de telemóvel, puxar para atualizar.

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
| Gap | `gap` | número | 8 | Espaço, em píxeis, entre os componentes de dentro. |
| Padding | `padding` | número | 8 | Margem interior, em píxeis, à volta de todos os componentes de dentro. |
| PaddingVertical | `paddingVertical` | número | -1 | A margem interior de cima e de baixo, quando é diferente da dos lados (o EdgeInsets.symmetric do Flutter): o Padding fica para os lados. -1 (por omissão) = a do Padding. |
| PaddingTop | `paddingTop` | número | -1 | A margem interior de cima, quando é diferente da de baixo (o EdgeInsets.only do Flutter, por ex. top: 20, bottom: 4). -1 (por omissão) = a do PaddingVertical ou, sem ele, a do Padding. |
| PaddingBottom | `paddingBottom` | número | -1 | A margem interior de baixo, quando é diferente da de cima (o EdgeInsets.only do Flutter). -1 (por omissão) = a do PaddingVertical ou, sem ele, a do Padding. |
| AlignItems | `alignItems` | TFlowAlign | faStretch | Alinhamento no outro sentido: faStretch estica (numa coluna, à largura toda), faStart, faCenter e faEnd encostam ao início, ao meio ou ao fim. Numa coluna que não estica, um filho com Align = alTop (ou alBottom) enche a largura na mesma, e os outros ficam onde este alinhamento os põe. |
| MaxContentWidth | `maxContentWidth` | número | 0 | Largura máxima do conteúdo. Em ecrãs largos fica centrado com esta largura. 0 = sem limite. |
| BorderRadius | `borderRadius` | número | 0 | Raio dos cantos, em píxeis. 0 = cantos retos; 12 a 24 dá cartões modernos. |
| BorderColor | `borderColor` | cor | clDefault | Cor do contorno. clDefault = sem contorno. |
| BorderWidth | `borderWidth` | número | 1 | Espessura do contorno, em píxeis (só com BorderColor). |
| Elevation | `elevation` | número | 0 | Sombra por baixo do painel. 0 = sem sombra; 2 a 8 é o habitual. |
| Color2 | `color2` | cor | clDefault | Segunda cor: com ela o fundo é um gradiente de Color para Color2. clDefault = cor única. |
| GradientAngle | `gradientAngle` | número | 90 | Direção do gradiente, em graus: 0 = da esquerda para a direita, 90 = de cima para baixo. |
| GradientKind | `gradientKind` | TGradientKind | gkLinear | gkLinear: o gradiente de Color para Color2 segue o GradientAngle. gkRadial: sai do GradientCenter em círculo (Color no centro, Color2 por fora), até ao GradientRadius. |
| GradientCenterX | `gradientCenterX` | número | 0 | Com gkRadial, o centro na horizontal: -1 = a borda esquerda, 0 = o meio, 1 = a borda direita (pode passar delas). |
| GradientCenterY | `gradientCenterY` | número | 0 | Com gkRadial, o centro na vertical: -1 = o topo, 0 = o meio, 1 = o fundo. |
| GradientRadius | `gradientRadius` | número | 0.5 | Com gkRadial, o raio em frações do lado mais curto da caixa (0,5 = metade; 1 = o lado todo). |
| CornerArcs | `cornerArcs` | True/False | False | Dois arcos finos no canto de cima à direita, recortados pelos cantos arredondados (o enfeite dos cartões de destaque). |
| CornerArcColor | `cornerArcColor` | cor | clDefault | A cor dos arcos do canto. clDefault = a cor terciária do tema. |
| CornerArcsCorner | `cornerArcsCorner` | TArcCorner | acTopRight | O canto onde ficam os arcos: acTopRight (o habitual), acTopLeft, acBottomLeft ou acBottomRight. |
| CornerArcsRadius | `cornerArcsRadius` | número | 0.42 | O raio do arco maior, em frações do lado mais curto da caixa (0,42 por omissão; até 2). |
| CornerArcsWidth | `cornerArcsWidth` | número | 1.5 | A espessura do traço dos arcos, em píxeis (1,5 por omissão; até 32). |
| CornerArcsCount | `cornerArcsCount` | número | 2 | Quantos arcos concêntricos (2 por omissão, até 8); cada um com 0,82 do raio do anterior. 0 = nenhum. |
| Margin | `margin` | número | 0 | Espaço à volta da caixa, em píxeis, dentro do retângulo do componente: a cor, o contorno e a sombra ficam para dentro. O Card do Flutter tem 4. Num contentor que flui com AutoSize, a altura cresce o dobro. |
| Horizontal | `horizontal` | True/False | False | Desliza para o lado em vez de para baixo (o SingleChildScrollView do Flutter com scrollDirection: Axis.horizontal): os filhos ficam numa linha, cada um com a sua largura, e num contentor que flui a altura é a do conteúdo. Para uma fila de botões ou uma tabela mais larga do que o ecrã. Com secções (TScrollHeader, TScrollSection) não conta. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu (tamanho ao criar: 320 × 240).

Valores de `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (em código: `TAlignSelf.asAuto`).
Valores de `TFlexFit`: `ffTight`, `ffLoose` (em código: `TFlexFit.ffTight`).
Valores de `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (em código: `TAnimationCurve.acLinear`).
Valores de `TFlowAlign`: `faStretch`, `faStart`, `faCenter`, `faEnd` (em código: `TFlowAlign.faStretch`).
Valores de `TGradientKind`: `gkLinear`, `gkRadial` (em código: `TGradientKind.gkLinear`).
Valores de `TArcCorner`: `acTopRight`, `acTopLeft`, `acBottomLeft`, `acBottomRight` (em código: `TArcCorner.acTopRight`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void scrollBox1Refresh(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnRefresh | `onRefresh` | Acontece quando se puxa a área para baixo, no topo ("puxar para atualizar"). Se o procedimento for async, o círculo de espera fica até ele acabar. |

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
// Puxar para atualizar: se o evento for async, o círculo fica até acabar.
Future<void> scrollBox1Refresh(TComponent sender) async {
  await carregarAvisos();
}
```

Ver também: [TFlowPanel](TFlowPanel.md), [TGridPanel](TGridPanel.md) e o capítulo "Layout que flui" do manual.

