# TListTile

Linha de lista do Material 3 (título, subtítulo, ícones; com caixa, interruptor ou rádio).

Uma linha de lista do Material 3, como o `ListTile` do Flutter: título, subtítulo, ícone à esquerda e ícone ou texto à direita. Com `Control` vira uma linha com caixa, interruptor ou rádio (o `CheckboxListTile`, o `SwitchListTile` e o `RadioListTile`): tocar na linha muda o `Checked`. Tem as alturas do Flutter (56, 72 ou 88 px no telemóvel; 8 px menos no computador) e serve para ecrãs de definições e listas fixas; para listas ligadas a dados usa o TListView.

- Na paleta: página **Standard**.
- No código, o componente `ListTile1` chama-se `listTile1`.

Palavras-chave: TListTile, ListTile, linha de lista, ListTile, CheckboxListTile, SwitchListTile, RadioListTile, definições, rádio.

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
| Caption | `caption` | texto | '' | O título da linha (o title do ListTile). |
| CaptionKey | `captionKey` | texto | '' | Chave de tradução do Caption (ex.: homeTitle). Com Application.translate definido (no arranque), mostra o texto da língua atual; o Caption fica como reserva e é o que o designer mostra. |
| Subtitle | `subtitle` | texto | '' | A linha de baixo, mais pequena e mais clara (o subtitle). Vazio = nenhuma. |
| Icon | `icon` | ícone | (nenhum) | O ícone à esquerda (o leading). Nas linhas com caixa, interruptor ou rádio fica do lado contrário ao controlo (o secondary do Flutter). Vazio = nenhum. |
| AvatarColor | `avatarColor` | cor | clDefault | Um avatar redondo à esquerda (o CircleAvatar do Flutter, 40 px), no lugar do Icon, com esta cor de fundo. Também aparece com AvatarText ou AvatarImage (com a cor do tema). clDefault e os dois vazios = sem avatar. |
| AvatarText | `avatarText` | texto | '' | O texto dentro do avatar, por ex. uma inicial. Vazio = nenhum. |
| AvatarImage | `avatarImage` | texto | '' | A imagem do avatar: um endereço http ou um recurso do projeto (assets/...). Vazio = nenhuma. |
| AvatarIcon | `avatarIcon` | ícone | (nenhum) | Um ícone dentro do avatar redondo (o CircleAvatar com um Icon do Flutter). Vazio = nenhum; com AvatarText, fica o texto. |
| TrailingIcon | `trailingIcon` | ícone | (nenhum) | O ícone à direita (o trailing), por ex. chevron_right. Só nas linhas sem controlo. |
| TrailingText | `trailingText` | texto | '' | Um texto curto à direita, por ex. um preço ou uma contagem. Só sem controlo e sem TrailingIcon. |
| IconColor | `iconColor` | cor | clDefault | Cor do ícone. clDefault = a cor do texto no tema. |
| Control | `control` | TTileControl | tcNone | A variante: tcNone (só a linha, o ListTile), tcCheckBox (CheckboxListTile), tcSwitch (SwitchListTile) ou tcRadio (RadioListTile). Com controlo, tocar na linha muda o Checked. |
| Checked | `checked` | True/False | False | O estado da caixa, do interruptor ou do rádio. Marcar um rádio desmarca os outros do mesmo GroupName no mesmo contentor. |
| GroupName | `groupName` | texto | '' | Rádios com o mesmo nome, no mesmo contentor, são um grupo: só um fica marcado. Vazio = sozinho. |
| ControlSide | `controlSide` | TTileControlSide | csAuto | De que lado fica o controlo: csAuto como no Flutter (caixa e interruptor no fim, rádio no início), csLeading no início, csTrailing no fim. |
| ThreeLine | `threeLine` | True/False | False | Três linhas (88 px no telemóvel): o subtítulo pode ocupar duas. |
| Dense | `dense` | True/False | False | A versão densa do Flutter: 48, 64 ou 76 px em vez de 56, 72 ou 88. |
| ContentPadding | `contentPadding` | número | -1 | A margem dos lados, em píxeis (o contentPadding do Flutter): 0 encosta o texto e o controlo aos lados, como numa linha dentro de um cartão que já tem margem. -1 (por omissão) = a do Flutter, 16 px. A altura não muda. |
| AutoSize | `autoSize` | True/False | True | Num contentor que flui, a altura é a do ListTile do Flutter (56, 72 ou 88 px no telemóvel, com a densidade da plataforma). Desligado, usa o Height. Se faltar, a linha Material mede 56 px com título, 72 com subtítulo ou 88 com ThreeLine. Com Dense mede 48, 64 ou 76 px. |
| Style | `style` | TListTileStyle | lsMaterial | lsMaterial, o ListTile do Material 3; lsCupertino, a linha do iOS (o CupertinoListTile do Flutter, com as medidas e a letra dele). Com um Control (caixa, interruptor, rádio) fica a do Material. No lsCupertino o Dense, o ContentPadding e o ThreeLine não contam. |
| Chevron | `chevron` | True/False | False | O indicador de «abrir» do iOS à direita (a seta pequena e cinzenta), no lugar do TrailingIcon e do TrailingText. Para uma linha que leva a outro ecrã; serve nos dois estilos. |
| Notched | `notched` | True/False | False | Com lsCupertino, usa a linha recuada do iOS (CupertinoListTile.notched) para secções agrupadas. |
| LeadingColor | `leadingColor` | cor | clDefault | Com lsCupertino, mostra um quadrado desta cor à esquerda. clDefault conserva o avatar ou o ícone. |
| AdditionalInfo | `additionalInfo` | texto | '' | Com lsCupertino, mostra texto à direita antes da seta ou do ícone. Pode usar ao mesmo tempo que Chevron. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu (tamanho ao criar: 320 × 56).

Valores de `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (em código: `TAlignSelf.asAuto`).
Valores de `TFlexFit`: `ffTight`, `ffLoose` (em código: `TFlexFit.ffTight`).
Valores de `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (em código: `TAnimationCurve.acLinear`).
Valores de `TTileControl`: `tcNone`, `tcCheckBox`, `tcSwitch`, `tcRadio` (em código: `TTileControl.tcNone`).
Valores de `TTileControlSide`: `csAuto`, `csLeading`, `csTrailing` (em código: `TTileControlSide.csAuto`).
Valores de `TListTileStyle`: `lsMaterial`, `lsCupertino` (em código: `TListTileStyle.lsMaterial`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void listTile1Click(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnClick | `onClick` | Acontece quando se clica no componente. |
| OnChange | `onChange` | Acontece depois de um toque mudar o Checked (nas linhas com caixa, interruptor ou rádio). |
| OnTrailingClick | `onTrailingClick` | Com ele, o TrailingIcon passa a botão: o toque no botão corre este evento (por ex. marcar como favorito) e não o OnClick da linha. |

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
// tileEscuro: Control = tcSwitch, Caption = 'Modo escuro'
void tileEscuroChange(TComponent sender) {
  Application.themeMode = tileEscuro.checked ? TThemeMode.tmDark : TThemeMode.tmLight;
}

// tilePt e tileEn: Control = tcRadio, GroupName = 'lingua' (marcar um desmarca o outro)
void tileEnChange(TComponent sender) => Application.locale = const Locale('en');
```

Ver também: [TListView](TListView.md), [TCheckBox](TCheckBox.md), [TSwitch](TSwitch.md).

