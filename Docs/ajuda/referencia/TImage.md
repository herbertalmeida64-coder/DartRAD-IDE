# TImage

Imagem.

- Na paleta: página **Additional**.
- No código, o componente `Image1` chama-se `image1`.

Palavras-chave: TImage, Image, imagem, foto, Image.network, Image.asset, logótipo, avatar, CircleAvatar, zoom, InteractiveViewer.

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
| Picture | `picture` | imagem | '' | A imagem: um ficheiro do projeto (… escolhe e copia para assets/images) ou um endereço http(s). Para imagens protegidas, usa Application.resolveImageUrl / imageHeaders no arranque. No designer, uma imagem da internet não se carrega: fica um espaço reservado com o endereço, e ela aparece ao executar. |
| Stretch | `stretch` | True/False | True | Se a imagem se ajusta ao tamanho do componente. |
| Proportional | `proportional` | True/False | True | Com Stretch, mantém as proporções da imagem. |
| Fit | `fit` | TImageFit | ifAuto | Como a imagem enche o espaço: ifCover enche e corta as sobras (fotos, capas), ifContain mostra tudo, ifFill estica, ifFitWidth acerta a largura. ifAuto = como dizem Stretch e Proportional. |
| BorderRadius | `borderRadius` | número | 0 | Raio dos cantos da imagem, em píxeis. |
| Circular | `circular` | True/False | False | Recorta um avatar centrado no lado menor da caixa. Tem prioridade sobre BorderRadius. Com Fit = ifAuto, enche o círculo sem deformar a imagem. |
| ZoomEnabled | `zoomEnabled` | True/False | False | Permite ampliar a imagem com dois dedos ou a roda do rato e arrastá-la dentro do recorte. O gesto fica desligado no designer. |
| ErrorText | `errorText` | texto | '' | Texto mostrado quando a imagem da internet não carrega. Vazio = um ícone de imagem partida. |
| AutoSize | `autoSize` | True/False | False | Num contentor que flui, a imagem enche a largura e a altura é a que as proporções dela pedem, em vez do Height. Enquanto a imagem não chega, não ocupa altura. Desligado, usa o Height. |
| HideWhenEmpty | `hideWhenEmpty` | True/False | False | Sem imagem para mostrar (Picture vazio, ou a imagem não carregou), a TImage não ocupa espaço: num contentor que flui os vizinhos fecham o lugar dela. Volta a aparecer com outra imagem. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu (tamanho ao criar: 105 × 105).

Valores de `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (em código: `TAlignSelf.asAuto`).
Valores de `TFlexFit`: `ffTight`, `ffLoose` (em código: `TFlexFit.ffTight`).
Valores de `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (em código: `TAnimationCurve.acLinear`).
Valores de `TImageFit`: `ifAuto`, `ifCover`, `ifContain`, `ifFill`, `ifFitWidth`, `ifNone` (em código: `TImageFit.ifAuto`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void image1Click(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnClick | `onClick` | Acontece quando se clica no componente. |
| OnError | `onError` | Acontece quando a imagem da internet não carrega (por ex. para a esconder ou mostrar outra). |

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
  image1.picture = 'https://picsum.photos/400/200';   // assets/… ou http…; espera e erro já desenhados
  image1.fit = TImageFit.ifCover;
}
```

