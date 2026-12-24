# TNavigationRail

Faixa lateral de navegação com ícones, rótulos e indicador de seleção.

Navegação lateral com pelo menos dois TNavItem visíveis. Clique com o botão direito na faixa e escolha Novo destino. Use Align alLeft e Width 256 para mostrar os rótulos ao lado dos ícones.

- Na paleta: página **Layout**.
- É um contentor: podes pôr outros componentes dentro.
- No código, o componente `NavigationRail1` chama-se `navigationRail1`.

Palavras-chave: TNavigationRail, NavigationRail, faixa lateral, NavigationRail, destinos, indicador de seleção.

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
| ItemIndex | `itemIndex` | número inteiro | 0 | Destino selecionado entre os visíveis, a partir de zero. |
| LabelType | `labelType` | TRailLabelType | rlNone | No modo compacto, rlNone oculta os rótulos, rlSelected mostra o do destino selecionado e rlAll mostra todos. Ao recolher a faixa, volta o modo escolhido. Nos projetos antigos, RailLabels ligado equivale a rlAll e desligado a rlNone. |
| GroupAlignment | `groupAlignment` | TRailGroupAlignment | gaTop | Alinha o grupo de destinos no topo (gaTop), ao centro (gaCenter) ou em baixo (gaBottom). |
| Extended | `extended` | True/False | False | Mostra o rótulo ao lado de cada ícone. Sem Width explícita, a faixa mede 80 quando recolhida e 256 quando expandida. |
| Leading | `leading` | TControl | null | Controlo do mesmo formulário que aparece antes dos destinos. Num botão flutuante, Extended alterna entre o ícone e o ícone com a legenda. |
| Trailing | `trailing` | TControl | null | Controlo do mesmo formulário que aparece depois dos destinos. Limpe a referência para o devolver ao lugar original. |
| UseIndicator | `useIndicator` | True/False | True | Realça o ícone do destino selecionado com um fundo colorido. |
| IndicatorColor | `indicatorColor` | cor | clDefault | Cor do indicador de seleção. Com clDefault usa a cor do tema. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu (tamanho ao criar: 80 × 400).

Valores de `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (em código: `TAlignSelf.asAuto`).
Valores de `TFlexFit`: `ffTight`, `ffLoose` (em código: `TFlexFit.ffTight`).
Valores de `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (em código: `TAnimationCurve.acLinear`).
Valores de `TRailLabelType`: `rlNone`, `rlSelected`, `rlAll` (em código: `TRailLabelType.rlNone`).
Valores de `TRailGroupAlignment`: `gaTop`, `gaCenter`, `gaBottom` (em código: `TRailGroupAlignment.gaTop`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void navigationRail1Change(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnChange | `onChange` | Acontece quando o valor muda (o utilizador escreve, escolhe ou arrasta). |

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
  navigationRail1.leading = button1;
  navigationRail1.trailing = label1;
}

void navigationRail1Change(TComponent sender) {
  hostMain.form = navigationRail1.itemIndex == 0 ? TFormInicio() : TFormAgenda();
}
```

Ver também: [TNavigationBar](TNavigationBar.md) e [TFormHost](TFormHost.md).

