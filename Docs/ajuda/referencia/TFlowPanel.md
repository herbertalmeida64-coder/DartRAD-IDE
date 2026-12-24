# TFlowPanel

Painel que dispõe os filhos em coluna, em linha ou no rodapé de um formulário Material.

Com Direction = fdRow é uma linha (ícone + texto, botões lado a lado); com fdColumn uma coluna.

- Na paleta: página **Layout**.
- É um contentor que flui: os filhos ficam uns a seguir aos outros pela ordem da árvore Estrutura (Left e Top não contam; no designer, arrastar muda a ordem).
- No código, o componente `FlowPanel1` chama-se `flowPanel1`.

Palavras-chave: TFlowPanel, FlowPanel, coluna, linha, Column, Row, Wrap, layout, responsivo, rodapé, persistentFooterButtons, OverflowBar.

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
| VisibleFromWidth | `visibleFromWidth` | número | 0 | O painel só aparece com a janela a partir desta largura, em píxeis; mais estreita, esconde-se e não ocupa lugar (como com Visible = False). Para mostrar um painel em janelas largas e outro em estreitas, dá a um VisibleFromWidth e ao outro VisibleUntilWidth com o mesmo valor. A largura é a da janela, também num diálogo ou num TFormHost, e não a do contentor; só num filho direto de um TLayoutBox é a largura da caixa (como o LayoutBuilder do Flutter). No designer o painel vê-se sempre (num TLayoutBox, só o ramo da largura atual). 0 = sem limite. |
| VisibleUntilWidth | `visibleUntilWidth` | número | 0 | O painel só aparece com a janela abaixo desta largura, em píxeis; a partir dela, esconde-se e não ocupa lugar. Com VisibleFromWidth, aparece só entre as duas. A largura é a da janela, como no VisibleFromWidth; num filho direto de um TLayoutBox, a da caixa. 0 = sem limite. |
| Direction | `direction` | TFlowDirection | fdColumn | fdColumn põe os componentes de cima para baixo; fdRow da esquerda para a direita. A ordem é a da árvore Estrutura: no designer, arrastar um componente muda-lhe a ordem. |
| Wrap | `wrap` | True/False | False | Quando não cabem, os componentes continuam na linha (ou coluna) seguinte. |
| RunGap | `runGap` | número | -1 | Com Wrap, o espaço entre as linhas (ou colunas) que se formam, em píxeis (o runSpacing do Wrap do Flutter); o Gap fica entre os componentes de cada linha. -1 = o mesmo do Gap; 0 = encostadas. |
| Justify | `justify` | TFlowJustify | fjStart | Onde ficam os filhos no sentido em que fluem, quando sobra espaço: fjStart no início, fjCenter ao centro, fjEnd no fim (numa linha, encostados à direita, como os botões de um diálogo), fjSpaceBetween com o espaço repartido entre eles. Depois de reservar o Gap, fjSpaceAround deixa em cada ponta metade do espaço extra entre dois filhos. Com fjSpaceEvenly, a parcela é igual nas pontas e entre os filhos. Com Wrap, cada linha ou coluna reparte o seu espaço. Só conta quando o painel é maior do que o conteúdo: numa linha com AutoSize que encolhe ao conteúdo, ou com um filho alClient, não faz nada. |
| Footer | `footer` | TFlowFooter | ffNone | Só para filhos diretos de um formulário Material. ffNone mantém o painel no corpo. No primeiro painel com ffEnd ou ffCenter, o Scaffold coloca os filhos visíveis, pela ordem da árvore, no rodapé fixo (persistentFooterButtons), ao fim da linha ou ao centro. O Flutter trata da margem segura, do separador e do espaço à volta. Para agrupar ações no rodapé, use outro painel dentro deste. Com AutoSize e FlutterMetrics, o Flutter mede o texto dos botões sem ícone diretamente no rodapé. Em ecrãs estreitos, a última ação pode ficar fora da área visível. Verifique a pré-visualização na largura pretendida. |
| OverflowBar | `overflowBar` | True/False | False | Dispõe os filhos numa linha com Justify e Gap. Se não couberem, o OverflowBar do Flutter passa todos para uma coluna, com RunGap entre eles (ou Gap se RunGap for negativo). Ignora Direction e Wrap. Por omissão está desligado. |
| Gap | `gap` | número | 8 | Espaço, em píxeis, entre os componentes de dentro. |
| Padding | `padding` | número | 8 | Margem interior, em píxeis, à volta de todos os componentes de dentro. |
| PaddingVertical | `paddingVertical` | número | -1 | A margem interior de cima e de baixo, quando é diferente da dos lados (o EdgeInsets.symmetric do Flutter): o Padding fica para os lados. -1 (por omissão) = a do Padding. |
| PaddingTop | `paddingTop` | número | -1 | A margem interior de cima, quando é diferente da de baixo (o EdgeInsets.only do Flutter, por ex. top: 20, bottom: 4). -1 (por omissão) = a do PaddingVertical ou, sem ele, a do Padding. |
| PaddingBottom | `paddingBottom` | número | -1 | A margem interior de baixo, quando é diferente da de cima (o EdgeInsets.only do Flutter). -1 (por omissão) = a do PaddingVertical ou, sem ele, a do Padding. |
| AlignItems | `alignItems` | TFlowAlign | faStretch | Alinhamento no outro sentido: faStretch estica (numa coluna, à largura toda), faStart, faCenter e faEnd encostam ao início, ao meio ou ao fim. Numa coluna que não estica, um filho com Align = alTop (ou alBottom) enche a largura na mesma, e os outros ficam onde este alinhamento os põe. |
| MaxContentWidth | `maxContentWidth` | número | 0 | Largura máxima do conteúdo. Em ecrãs largos fica centrado com esta largura. 0 = sem limite. |
| MaterialCard | `materialCard` | True/False | False | Desenha o painel como cartão Material 3. Sem valores explícitos, a margem é 4 px, a elevação 1, o raio 12 px e o espaço interior 0. |
| MinHeight | `minHeight` | número | 0 | A altura mínima do painel, em píxeis, com as margens (por ex. 72, a de uma linha de lista de duas linhas do Material 3, ou o constraints: BoxConstraints(minHeight: …) do Flutter). Numa linha os filhos ficam ao centro dessa altura; numa coluna, em cima. 0 = a do conteúdo. |
| AutoSize | `autoSize` | True/False | True | Em coluna: a altura é a do conteúdo. Em linha: a largura também encolhe ao conteúdo (pílulas, etiquetas); dentro de uma coluna, usa AlignItems faStart no pai para não esticar. |
| ContentWidth | `contentWidth` | True/False | False | Para um painel em coluna posto numa linha ou numa Wrap (dentro de outro TFlowPanel fdRow) ou numa coluna que não estica os filhos: fica com a largura do filho mais largo em vez do Width (um botão feito de ícone e texto, um cartão pequeno). Os filhos ficam com a largura deles: AlignItems faStretch conta como faStart. Um painel em linha já encolhe com AutoSize. |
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
| BackgroundPicture | `backgroundPicture` | imagem | '' | Uma imagem de fundo, por baixo dos filhos (como um Stack de uma imagem que enche e o conteúdo por cima): a mesma origem da Picture do TImage, uma imagem do projeto (assets/images) ou um endereço http(s). Fica dentro dos cantos (BorderRadius). Vazio (a omissão) = nenhuma. Diferente do TImage: uma imagem da internet vem sem os cabeçalhos nem o URL assinado do Application (para imagens protegidas, usa um TImage); se não carregar, o painel fica com a cor (e a consola diz qual foi); com AnimationDuration, a troca da imagem não tem transição. |
| BackgroundFit | `backgroundFit` | TImageFit | ifCover | Como a imagem de fundo enche o painel, com os valores do Fit do TImage: ifCover (a omissão) enche cortando as sobras, ifContain mostra-a toda, ifFill estica, ifFitWidth ocupa a largura e ifNone deixa-a no tamanho dela. O ifAuto conta como ifCover. |
| ScaleContent | `scaleContent` | TContentScale | csNone | Escala o conteúdo para o tamanho que o painel tem na janela, como o FittedBox do Flutter: os filhos ficam como no desenho (Width × Height) e o conjunto aumenta ou encolhe. csScaleDown só encolhe (o que não cabe, como um título numa janela estreita); csContain escala até caber sem deformar; csFill estica cada eixo; csFitWidth e csFitHeight seguem um eixo; csCover enche e corta. O fundo, a moldura, a margem e o texto do Caption do TPanel não escalam, e no designer o conteúdo vê-se sem escala. Num TFlowPanel a largura é sempre o Width (o ContentWidth e o encolher de uma linha deixam de contar) e, com AutoSize, a altura é a do conteúdo (um filho alClient não enche). csNone = não escala. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu (tamanho ao criar: 240 × 120).

Valores de `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (em código: `TAlignSelf.asAuto`).
Valores de `TFlexFit`: `ffTight`, `ffLoose` (em código: `TFlexFit.ffTight`).
Valores de `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (em código: `TAnimationCurve.acLinear`).
Valores de `TFlowDirection`: `fdColumn`, `fdRow` (em código: `TFlowDirection.fdColumn`).
Valores de `TFlowJustify`: `fjStart`, `fjCenter`, `fjEnd`, `fjSpaceBetween`, `fjSpaceAround`, `fjSpaceEvenly` (em código: `TFlowJustify.fjStart`).
Valores de `TFlowFooter`: `ffNone`, `ffEnd`, `ffCenter` (em código: `TFlowFooter.ffNone`).
Valores de `TFlowAlign`: `faStretch`, `faStart`, `faCenter`, `faEnd` (em código: `TFlowAlign.faStretch`).
Valores de `TGradientKind`: `gkLinear`, `gkRadial` (em código: `TGradientKind.gkLinear`).
Valores de `TArcCorner`: `acTopRight`, `acTopLeft`, `acBottomLeft`, `acBottomRight` (em código: `TArcCorner.acTopRight`).
Valores de `TImageFit`: `ifAuto`, `ifCover`, `ifContain`, `ifFill`, `ifFitWidth`, `ifNone` (em código: `TImageFit.ifAuto`).
Valores de `TContentScale`: `csNone`, `csScaleDown`, `csContain`, `csFill`, `csFitWidth`, `csFitHeight`, `csCover` (em código: `TContentScale.csNone`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void flowPanel1Click(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnClick | `onClick` | Acontece quando se clica no componente. |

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

Ver também: [TScrollBox](TScrollBox.md), [TGridPanel](TGridPanel.md).

