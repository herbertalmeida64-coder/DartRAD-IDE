# TSegmentedButton

Botões segmentados: uma opção de poucas (por ex. o tema).

Enquanto cabem na largura do componente, os segmentos têm todos a largura do maior. Quando não cabem, cada um fica com a largura do seu texto e só os mais compridos encolhem: o texto deles passa para duas linhas e, no limite, corta com reticências. Para dar mais espaço, aumenta o Width (ou o Height, para as duas linhas).

- Na paleta: página **Additional**.
- No código, o componente `SegmentedButton1` chama-se `segmentedButton1`.

Palavras-chave: TSegmentedButton, SegmentedButton, botões segmentados, SegmentedButton, escolha, tema.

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
| Font.Weight | `fontWeight` | número inteiro | 0 | Peso da letra, de 100 a 900: 400 normal, 500 médio (os titleMedium, titleSmall e label* do Material 3, e o texto dos botões), 600 semi-negrito, 700 negrito. 0 = manda o Font.Bold. Ganha ao Font.Bold. |
| Font.LineHeight | `fontLineHeight` | número | 0 | Altura de cada linha de texto, em píxeis, com o espaço a mais repartido por cima e por baixo (o height dos estilos do Flutter: o titleMedium tem 24 px numa letra de 16). 0 = a altura natural da letra. |
| Font.LetterSpacing | `fontLetterSpacing` | número | 0 | Espaço a mais entre as letras, em píxeis (o letterSpacing dos estilos do Flutter: o bodyLarge do Material 3 tem 0,5, o labelLarge 0,1). Pode ser negativo. 0 = o da letra. |
| Items | `items` | TStrings | (vazio) | As opções, uma por linha (poucas: 2 a 5). Em código, segmentedButton.icons = [...] põe ícones pela mesma ordem. |
| ItemIndex | `itemIndex` | número inteiro | 0 | A opção escolhida (0 = a primeira). |
| ShowSelectedIcon | `showSelectedIcon` | True/False | True | Mostra o ✓ na opção escolhida. |
| Icons | `icons` | ícones | (vazio) | Um ícone Material por opção, pela ordem dos Items (por ex. light_mode). Linha vazia = sem ícone. |
| MultiSelect | `multiSelect` | True/False | False | Deixa escolher várias opções (como filtros); em código, selectedIndexes e selectedItems. |
| FlutterMetrics | `flutterMetrics` | True/False | False | Desenha com o SegmentedButton do Flutter (Material 3), com a densidade e a área de toque da plataforma como numa app Flutter sem tema próprio: no telemóvel, 40 px à vista e 48 com a área de toque. Num contentor que flui fica com esse tamanho (o Width e o Height não contam). Se as opções não couberem, transbordam como no Flutter. Desligado, a barra é a do DartRAD: o tamanho do componente, e os textos compridos passam a duas linhas. |
| Style | `style` | TSegmentedStyle | ssMaterial | ssMaterial, a barra segmentada do Material 3; ssCupertino, o controlo segmentado do iOS (o CupertinoSegmentedControl do Flutter); ssCupertinoSliding, o controlo do iOS com o seletor deslizante (o CupertinoSlidingSegmentedControl). Os dois do iOS escolhem uma só opção: MultiSelect e Icons não se aplicam. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu, Font.Size, Font.Color, Font.Bold, Font.Italic, Font.Name (tamanho ao criar: 300 × 40).

Valores de `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (em código: `TAlignSelf.asAuto`).
Valores de `TFlexFit`: `ffTight`, `ffLoose` (em código: `TFlexFit.ffTight`).
Valores de `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (em código: `TAnimationCurve.acLinear`).
Valores de `TSegmentedStyle`: `ssMaterial`, `ssCupertino`, `ssCupertinoSliding` (em código: `TSegmentedStyle.ssMaterial`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void segmentedButton1Change(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnChange | `onChange` | Acontece quando se escolhe outra opção (itemIndex, ou selectedIndexes com MultiSelect). |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `click()`: método, `void`. Faz o mesmo que tocar no componente (corre o OnClick).
- `hide()`: método, `void`. Esconde o componente (visible = false).
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `selectedIndexes`: propriedade, `Set<int>`.
- `selectedItems`: propriedade, `List<String>`.
- `setBounds(left, top, width, height)`: método, `void`. Muda posição e tamanho de uma vez.
- `show()`: método, `void`. Mostra o componente (visible = true). Num TForm: abre o formulário por cima do atual.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).
- `text`: propriedade, `String`. O texto (ler e mudar).

