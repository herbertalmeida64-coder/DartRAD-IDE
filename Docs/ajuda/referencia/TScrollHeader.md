# TScrollHeader

Cabeçalho que recolhe, dentro de um TScrollBox (o SliverAppBar); os filhos são as ações.

Dentro de um TScrollBox, o cabeçalho que recolhe ao rolar (o SliverAppBar do Flutter): o Caption é o título e os filhos são as ações, à direita. Com ele (ou com um TScrollSection) o TScrollBox passa a uma CustomScrollView, com os filhos pela ordem; sem eles fica como sempre.

- Na paleta: página **Layout**.
- É um contentor que flui: os filhos ficam uns a seguir aos outros pela ordem da árvore Estrutura (Left e Top não contam; no designer, arrastar muda a ordem).
- No código, o componente `ScrollHeader1` chama-se `scrollHeader1`.

Palavras-chave: TScrollHeader, ScrollHeader, cabeçalho, recolher, SliverAppBar, CustomScrollView, sliver, pinned, floating, snap.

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
| Caption | `caption` | texto | '' | Texto mostrado no componente. |
| Kind | `kind` | TScrollHeaderKind | shSmall | O tamanho do cabeçalho, como o SliverAppBar do Flutter: shSmall (56, o do AppBar, com o título na barra), shMedium (abre com 112 e recolhe para 64, o SliverAppBar.medium) ou shLarge (abre com 152 e recolhe para 64, o SliverAppBar.large); no médio e no grande o título grande fica em baixo. |
| FlexibleTitle | `flexibleTitle` | True/False | False | Coloca o Caption na parte inferior do cabeçalho, alinhado ao início (FlexibleSpaceBar). O título diminui ao recolher. Com shSmall, defina ExpandedHeight acima de 56 para haver espaço para recolher. Desligado por omissão, mantém o título do Kind escolhido. |
| FlexibleColor | `flexibleColor` | cor | clDefault | Cor do fundo do FlexibleSpaceBar. Desvanece ao recolher e deixa ver a Color da barra. |
| FlexibleColor2 | `flexibleColor2` | cor | clDefault | Com FlexibleColor, forma um gradiente vertical até esta cor. Sozinha, dá um fundo liso. |
| BackgroundPicture | `backgroundPicture` | imagem | '' | Imagem de fundo que cobre o espaço flexível. Escolha um recurso do projeto ou um endereço http(s). O designer não descarrega imagens da internet. |
| CollapseMode | `collapseMode` | TCollapseMode | cmParallax | Ao recolher, o fundo sobe um quarto da distância em cmParallax, a distância toda em cmPin e fica imóvel em cmNone. Pinned controla a barra. |
| Pinned | `pinned` | True/False | False | Ao rolar, o cabeçalho fica no topo (recolhido, no médio e no grande). Desligado (a omissão), sai com o conteúdo. |
| Floating | `floating` | True/False | False | O cabeçalho volta a aparecer logo que se rola para cima, sem ir ao início. |
| Snap | `snap` | True/False | False | Com Floating: o cabeçalho aparece e desaparece de uma vez, sem ficar a meio (liga também o Floating). |
| ExpandedHeight | `expandedHeight` | número | 0 | A altura do cabeçalho aberto, em píxeis. 0 (a omissão) = a do Kind: 56, 112 ou 152. |
| BackButton | `backButton` | True/False | False | A seta de voltar à esquerda do título, como o Voltar do sistema (pergunta antes se o formulário tem OnCloseQuery). Só aparece quando há um ecrã por baixo a que voltar. Desligado (a omissão): sem seta. |
| Gap | `gap` | número | 8 | Espaço, em píxeis, entre os componentes de dentro. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu (tamanho ao criar: 320 × 112).

Valores de `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (em código: `TAlignSelf.asAuto`).
Valores de `TFlexFit`: `ffTight`, `ffLoose` (em código: `TFlexFit.ffTight`).
Valores de `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (em código: `TAnimationCurve.acLinear`).
Valores de `TScrollHeaderKind`: `shSmall`, `shMedium`, `shLarge` (em código: `TScrollHeaderKind.shSmall`).
Valores de `TCollapseMode`: `cmParallax`, `cmPin`, `cmNone` (em código: `TCollapseMode.cmParallax`).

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

