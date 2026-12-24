# TPageControl

Separadores com páginas (botão direito: nova página).

- Na paleta: página **Additional**.
- É um contentor: podes pôr outros componentes dentro.
- No código, o componente `PageControl1` chama-se `pageControl1`.

Palavras-chave: TPageControl, PageControl, separadores, abas, tabs, TabBar, páginas.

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
| ActivePageIndex | `activePageIndex` | número inteiro | 0 | Página selecionada, a começar em 0. |
| TabBarMaxWidth | `tabBarMaxWidth` | número | 0 | Largura máxima da barra das abas, em píxeis. Num componente mais largo a barra fica ao centro com esta largura; as páginas continuam à largura toda. 0 = a barra ocupa a largura toda. |
| TabBarMargin | `tabBarMargin` | número | 0 | Margem à esquerda e à direita da barra das abas, em píxeis; as páginas continuam à largura toda. Conta antes do TabBarMaxWidth: com margem 20 e máximo 552, a barra tem 360 num ecrã de 400. |
| TabBarMarginTop | `tabBarMarginTop` | número | 0 | Espaço por cima da barra das abas, em píxeis. |
| TabBarMarginBottom | `tabBarMarginBottom` | número | 0 | Espaço por baixo da barra das abas, entre ela e a página, em píxeis. |
| TabBarHeight | `tabBarHeight` | número | 28 | Altura das abas em píxeis. Sem valor, 48 com Medidas fiéis ao Flutter e 28 sem a opção ou no estilo clássico. Com o ícone por cima do texto, o mínimo é 72. A faixa inclui também as margens de cima e de baixo. |
| TabsFill | `tabsFill` | True/False | False | As abas repartem a largura da barra por igual, como a TabBar do Flutter. Desligado, cada aba tem a largura do seu texto e ficam encostadas à esquerda. |
| TabsOnly | `tabsOnly` | True/False | False | Só a faixa das abas, sem a página por baixo (uma TabBar do Flutter sem TabBarView). Tocar numa aba muda o ActivePageIndex e corre o OnChange; o resto mostra-se em código. As páginas só dão o Caption e o Icon de cada aba (no designer não se largam componentes nelas). Dá ao componente a altura da faixa (o TabBarHeight mais as margens de cima e de baixo). |
| TabIconPosition | `tabIconPosition` | TTabIconPosition | tipLeft | tipLeft coloca o ícone à esquerda (18 px). tipTop coloca-o por cima do texto (24 px), com um intervalo de 10 px e uma faixa de pelo menos 72 px. |
| TabStyle | `tabStyle` | TTabStyle | tsUnderline | Como se desenham as abas: tsUnderline sublinha a escolhida; tsPill põe-nas numa faixa arredondada, com a escolhida numa pílula clara; tsSegmented, numa faixa com contorno, com a escolhida no contentor secundário do tema. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu, Font.Size, Font.Color, Font.Bold, Font.Italic, Font.Name (tamanho ao criar: 289 × 193).

Valores de `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (em código: `TAlignSelf.asAuto`).
Valores de `TFlexFit`: `ffTight`, `ffLoose` (em código: `TFlexFit.ffTight`).
Valores de `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (em código: `TAnimationCurve.acLinear`).
Valores de `TTabIconPosition`: `tipLeft`, `tipTop` (em código: `TTabIconPosition.tipLeft`).
Valores de `TTabStyle`: `tsUnderline`, `tsPill`, `tsSegmented` (em código: `TTabStyle.tsUnderline`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void pageControl1Change(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnChange | `onChange` | Acontece quando se muda de página. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `activePage`: propriedade, `TTabSheet?`.
- `className`: propriedade, `String`. O nome da classe (TButton…).
- `click()`: método, `void`. Faz o mesmo que tocar no componente (corre o OnClick).
- `hide()`: método, `void`. Esconde o componente (visible = false).
- `name`: propriedade, `String`. O nome dado no inspetor.
- `pages`: propriedade, `List<TTabSheet>`.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `setBounds(left, top, width, height)`: método, `void`. Muda posição e tamanho de uma vez.
- `show()`: método, `void`. Mostra o componente (visible = true). Num TForm: abre o formulário por cima do atual.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

## Exemplo

```dart
void btnSeguinteClick(TComponent sender) {
  pageControl1.activePageIndex = 1;   // ou tabSheet2.activate();
}
```

