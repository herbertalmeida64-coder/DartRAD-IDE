# TIconButton

Botão só com ícone (Hint = dica e nome para leitores de ecrã).

- Na paleta: página **Standard**.
- No código, o componente `IconButton1` chama-se `iconButton1`.

Palavras-chave: TIconButton, IconButton, botão de ícone, IconButton.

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
| Icon | `icon` | ícone | settings | Ícone Material pelo nome (church, menu_book, play_arrow…; também _outlined/_rounded). … abre a lista com pesquisa. |
| Badge | `badge` | texto | '' | Texto do distintivo no canto do ícone, como no TIcon. Uma contagem acima de 999 aparece como 999+ sem alterar o valor guardado. Deixe vazio para ocultar o distintivo. |
| InTitleBar | `inTitleBar` | True/False | False | O botão vai para a barra de título do formulário, à direita (as actions da AppBar), pela ordem da árvore Estrutura, e não ocupa lugar no corpo; o designer desenha-o lá. Só as ações: a seta ou o botão à esquerda (leading) não se escolhem. Na Estrutura continua onde está. Se não couberem, o título encolhe primeiro; se nem assim couberem, transbordam como na AppBar do Flutter. Com TitleBar = False fica no corpo. |
| TitleBarSide | `titleBarSide` | TTitleBarSide | tsActions | Com InTitleBar, o lado da barra: tsActions (por omissão) à direita, nas ações; tsLeading à esquerda, no lugar do botão de voltar (o leading da AppBar, por ex. o menu que abre a gaveta). Só um vai para a esquerda: se houver mais, os outros ficam nas ações. Com TitleBar = False fica no corpo. |
| IconSize | `iconSize` | número | 24 | Tamanho do ícone, em píxeis. |
| Padding | `padding` | número | -1 | Margem interior em píxeis nos quatro lados do ícone nos botões Material, exceto os flutuantes. O valor -1 mantém a margem automática. Use 0 (EdgeInsets.zero) para mostrar um ícone de 14 px num botão de 24 px. |
| IconColor | `iconColor` | cor | clDefault | Cor do ícone. Com clDefault e bsText no corpo do formulário, o tema Material usa clOnSurfaceVariant. Na barra de título prevalece a cor da barra. |
| Style | `style` | TButtonStyle | bsText | bsText mostra só o ícone, bsFilled usa a cor principal, bsElevated um fundo suave e bsOutlined um contorno. Sem Width nem Height no corpo do formulário Material, os quatro estilos usam uma área de toque de 48 por 48 px e um ícone de 24 px por omissão. |
| DropDownMenu | `dropDownMenu` | TPopupMenu | null | O menu (um TPopupMenu do formulário) que abre por baixo do botão quando se toca nele. O OnClick do botão corre antes de o menu abrir. Vazio = nenhum. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu (tamanho ao criar: 48 × 48).

Valores de `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (em código: `TAlignSelf.asAuto`).
Valores de `TFlexFit`: `ffTight`, `ffLoose` (em código: `TFlexFit.ffTight`).
Valores de `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (em código: `TAnimationCurve.acLinear`).
Valores de `TTitleBarSide`: `tsActions`, `tsLeading` (em código: `TTitleBarSide.tsActions`).
Valores de `TButtonStyle`: `bsElevated`, `bsFilled`, `bsOutlined`, `bsText`, `bsFab`, `bsFabSmall`, `bsFabLarge`, `bsCupertino`, `bsCupertinoFilled` (em código: `TButtonStyle.bsElevated`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void iconButton1Click(TComponent sender)`).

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

