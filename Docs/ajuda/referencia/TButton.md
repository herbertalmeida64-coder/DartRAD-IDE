# TButton

Botão.

Duplo clique no botão, no designer, cria o `OnClick` e abre o código.

- Na paleta: página **Standard**.
- No código, o componente `Button1` chama-se `button1`.

Palavras-chave: TButton, Button, botão, ElevatedButton, FilledButton, clicar, tocar.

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
| Caption | `caption` | texto | '' | Texto mostrado no componente. |
| CaptionKey | `captionKey` | texto | '' | Chave de tradução do Caption (ex.: homeTitle). Com Application.translate definido (no arranque), mostra o texto da língua atual; o Caption fica como reserva e é o que o designer mostra. |
| Style | `style` | TButtonStyle | bsElevated | Aspeto do botão com relevo, cheio, contorno ou texto. Com Medidas fiéis ao Flutter e sem dimensões explícitas, os botões flutuantes bsFab, bsFabSmall e bsFabLarge medem 56, 40 e 96 px. Com texto em fluxo, bsFab alarga-se ao conteúdo e tem 56 px de altura. Numa caixa maior fica no canto inferior direito. bsCupertino e bsCupertinoFilled usam o botão do iOS. O estilo clássico usa relevo. |
| Elevation | `elevation` | número | -1 | Elevação em repouso nos estilos bsFab, bsFabSmall e bsFabLarge, incluindo o botão expandido. Use -1 para seguir o tema, 0 para retirar a sombra ou um valor positivo em píxeis lógicos. |
| Icon | `icon` | ícone | (nenhum) | Ícone Material pelo nome (church, menu_book, play_arrow…; também _outlined/_rounded). … abre a lista com pesquisa. |
| IconPosition | `iconPosition` | TIconPosition | ipLeft | Onde fica o ícone: ipLeft à esquerda do texto, ipRight à direita, ipTop por cima. |
| AutoSize | `autoSize` | True/False | False | Num contentor que flui, a largura é a do texto e do ícone (o Width não conta); numa linha cheia, encurta com … em vez de cortar. |
| DropDownMenu | `dropDownMenu` | TPopupMenu | null | O menu (um TPopupMenu do formulário) que abre por baixo do botão quando se toca nele. O OnClick do botão corre antes de o menu abrir. Vazio = nenhum. |
| FlutterMetrics | `flutterMetrics` | True/False | False | As medidas dos botões do Flutter (Material 3), com a densidade da plataforma como numa app Flutter sem tema próprio: no telemóvel, altura de 40 com área de toque de 48; no computador, a densidade compacta. Margens de 12 px (texto) ou 24 (cheio, com contorno), largura mínima de 64 e cantos redondos. Com AutoSize fica do tamanho do TextButton ou FilledButton do Flutter; sem AutoSize enche a largura e a altura é a do Flutter, ao centro. Com Medidas fiéis ao Flutter, o bsElevated sem Height mantém a altura do Flutter mesmo com largura fixa, e com Height e sem AutoSize fica centrado nessa caixa. Desligado, o botão é mais compacto e enche a caixa. |
| MinHeight | `minHeight` | número | 0 | Com FlutterMetrics, a altura mínima do botão à vista, em píxeis (o minimumSize do Flutter, por ex. Size.fromHeight(48) num botão a toda a largura, com Align = alTop). No computador a densidade compacta tira-lhe 8, como no Flutter. 0 = a do Material 3 (40 no telemóvel). |
| InTitleBar | `inTitleBar` | True/False | False | O botão vai para a barra de título do formulário, à direita (as actions da AppBar), com o texto e o ícone (o TextButton.icon do Flutter, com Style = bsText), pela ordem da árvore e junto dos TIconButton que também lá estão; não ocupa lugar no corpo e fica do tamanho do conteúdo. O designer desenha-o lá. Com TitleBar = False fica no corpo. |
| TitleBarSide | `titleBarSide` | TTitleBarSide | tsActions | Com InTitleBar, o lado da barra: tsActions (por omissão) à direita, nas ações; tsLeading à esquerda, no lugar do botão de voltar (o leading da AppBar, ou o lado esquerdo da barra do iOS, por ex. o "Cancelar"). Só um vai para a esquerda, o primeiro da árvore (TButton ou TIconButton): os outros ficam nas ações. Com TitleBar = False fica no corpo. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu, Font.Size, Font.Color, Font.Bold, Font.Italic, Font.Name (tamanho ao criar: 90 × 32).

Valores de `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (em código: `TAlignSelf.asAuto`).
Valores de `TFlexFit`: `ffTight`, `ffLoose` (em código: `TFlexFit.ffTight`).
Valores de `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (em código: `TAnimationCurve.acLinear`).
Valores de `TButtonStyle`: `bsElevated`, `bsFilled`, `bsOutlined`, `bsText`, `bsFab`, `bsFabSmall`, `bsFabLarge`, `bsCupertino`, `bsCupertinoFilled` (em código: `TButtonStyle.bsElevated`).
Valores de `TIconPosition`: `ipLeft`, `ipRight`, `ipTop` (em código: `TIconPosition.ipLeft`).
Valores de `TTitleBarSide`: `tsActions`, `tsLeading` (em código: `TTitleBarSide.tsActions`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void button1Click(TComponent sender)`).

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

## Exemplo

```dart
void button1Click(TComponent sender) {
  button1.enabled = false;           // evita dois toques
  label1.caption = 'Obrigado, ${edit1.text}!';
  button1.enabled = true;
}
```

