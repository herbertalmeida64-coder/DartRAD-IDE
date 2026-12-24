# TAnimatedPanel

Painel com transições de tamanho, cor, opacidade e conteúdo.

Mude Width, Height, Color, Padding, Opacity ou Visible em código para animar o painel. O alinhamento continua a determinar as dimensões que ocupam todo o espaço disponível. Para trocar o conteúdo, oculte um filho e mostre outro. O AnimatedSwitcher do Flutter esbate um enquanto revela o outro.

- Na paleta: página **Layout**.
- É um contentor: podes pôr outros componentes dentro.
- No código, o componente `AnimatedPanel1` chama-se `animatedPanel1`.

Palavras-chave: TAnimatedPanel, AnimatedPanel, painel animado, transição, AnimatedContainer, AnimatedOpacity, AnimatedSwitcher.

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
| VisibleFromWidth | `visibleFromWidth` | número | 0 | O painel só aparece com a janela a partir desta largura, em píxeis; mais estreita, esconde-se e não ocupa lugar (como com Visible = False). Para mostrar um painel em janelas largas e outro em estreitas, dá a um VisibleFromWidth e ao outro VisibleUntilWidth com o mesmo valor. A largura é a da janela, também num diálogo ou num TFormHost, e não a do contentor; só num filho direto de um TLayoutBox é a largura da caixa (como o LayoutBuilder do Flutter). No designer o painel vê-se sempre (num TLayoutBox, só o ramo da largura atual). 0 = sem limite. |
| VisibleUntilWidth | `visibleUntilWidth` | número | 0 | O painel só aparece com a janela abaixo desta largura, em píxeis; a partir dela, esconde-se e não ocupa lugar. Com VisibleFromWidth, aparece só entre as duas. A largura é a da janela, como no VisibleFromWidth; num filho direto de um TLayoutBox, a da caixa. 0 = sem limite. |
| Duration | `duration` | número inteiro | 300 | Duração da transição em milissegundos. Por omissão, 300. Use 0 para mudar de imediato. |
| Curve | `curve` | TPanelCurve | pcLinear | Ritmo da transição. Linear mantém a velocidade. EaseInOut acelera e abranda. EaseOut e Decelerate abrandam no fim. |
| Padding | `padding` | número | 0 | Margem interior, em píxeis, à volta de todos os componentes de dentro. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu (tamanho ao criar: 240 × 120).

Valores de `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (em código: `TAlignSelf.asAuto`).
Valores de `TFlexFit`: `ffTight`, `ffLoose` (em código: `TFlexFit.ffTight`).
Valores de `TPanelCurve`: `pcLinear`, `pcEaseInOut`, `pcEaseOut`, `pcDecelerate` (em código: `TPanelCurve.pcLinear`).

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
void mostrarResumo() {
  animatedPanel1.width = 320;
  animatedPanel1.padding = 16;
  titulo1.visible = false;
  resumo1.visible = true;
}
```

