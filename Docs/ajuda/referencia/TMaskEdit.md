# TMaskEdit

Campo de texto com máscara de entrada.

Sintaxe do DartRAD, subconjunto da do Delphi. A máscara aplica-se ao escrever e colar. Text inclui os separadores. Deixe EditMask vazio para texto livre.

| Caráter | Entrada aceite |
|---|---|
| 0 ou # | Algarismo de 0 a 9 |
| L | Letra de A a Z ou de a a z |
| A | Letra ASCII ou algarismo |
| Outro | Separador literal |

- Na paleta: página **Standard**.
- No código, o componente `MaskEdit1` chama-se `maskEdit1`.

Palavras-chave: TMaskEdit, MaskEdit, entrada mascara codigo postal telefone formato.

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
| EditMask | `editMask` | texto | '' | 0 ou # aceita um algarismo, L uma letra de A a Z e A qualquer dos dois. Os restantes caracteres são literais. |
| Text | `text` | texto | '' | Texto com os separadores. |
| TextHint | `textHint` | texto | '' | Texto de ajuda, esbatido, enquanto a caixa está vazia. |
| LabelText | `labelText` | texto | '' | Rótulo que sobe para a borda ao preencher o campo. |
| KeyboardType | `keyboardType` | TKeyboardType | ktText | Teclado que aparece no telemóvel: ktNumber (só números), ktDecimal (números com vírgula), ktEmail (com @), ktUrl, ktPhone ou ktText (normal). |
| ReadOnly | `readOnly` | True/False | False | Mostra o texto mas não deixa alterá-lo. |
| MaxLength | `maxLength` | número inteiro | 0 | Número máximo de caracteres (0 = sem limite). |
| ShowCounter | `showCounter` | True/False | False | Com MaxLength, mostra o contador de caracteres. |
| ErrorText | `errorText` | texto | '' | Mensagem de erro por baixo do campo, a vermelho. Vazio = sem erro. Põe-na ao validar e limpa-a quando estiver certo (num contentor que flui o campo cresce para a mostrar). |
| HelperText | `helperText` | texto | '' | Texto de ajuda por baixo do campo (por ex. o formato esperado). Vazio = nenhum. |
| PrefixIcon | `prefixIcon` | ícone | (nenhum) | Ícone no início do campo. |
| SuffixIcon | `suffixIcon` | ícone | (nenhum) | Ícone no fim do campo. Com OnSuffixClick passa a botão. |
| FlutterMetrics | `flutterMetrics` | True/False | False | Usa as medidas do TextField Material 3 e a densidade da plataforma. |
| Outlined | `outlined` | True/False | False | Moldura à volta do campo (o OutlineInputBorder do Flutter), em vez do sublinhado. Só com FlutterMetrics. |
| Filled | `filled` | True/False | False | Fundo cheio, com a cor do tema (ou a Color), como o filled do Flutter. Só com FlutterMetrics. |
| BorderRadius | `borderRadius` | número | -1 | O raio dos cantos da moldura, em píxeis. -1 (por omissão) = o do Flutter (4). Só com FlutterMetrics e Outlined. |
| ContentPadding | `contentPadding` | número | -1 | A margem interior, em píxeis, igual nos quatro lados (o contentPadding do Flutter). -1 (por omissão) = a do Flutter. Um lado diferente dá-se em ContentPaddingLeft, Top, Right ou Bottom. Só com FlutterMetrics. |
| ContentPaddingLeft | `contentPaddingLeft` | número | -1 | A margem interior deste lado, em píxeis (como o EdgeInsets.only e o symmetric do Flutter). -1 (por omissão) = a do ContentPadding ou, sem ele, a do Flutter. Só com FlutterMetrics. |
| ContentPaddingTop | `contentPaddingTop` | número | -1 | A margem interior deste lado, em píxeis (como o EdgeInsets.only e o symmetric do Flutter). -1 (por omissão) = a do ContentPadding ou, sem ele, a do Flutter. Só com FlutterMetrics. |
| ContentPaddingRight | `contentPaddingRight` | número | -1 | A margem interior deste lado, em píxeis (como o EdgeInsets.only e o symmetric do Flutter). -1 (por omissão) = a do ContentPadding ou, sem ele, a do Flutter. Só com FlutterMetrics. |
| ContentPaddingBottom | `contentPaddingBottom` | número | -1 | A margem interior deste lado, em píxeis (como o EdgeInsets.only e o symmetric do Flutter). -1 (por omissão) = a do ContentPadding ou, sem ele, a do Flutter. Só com FlutterMetrics. |
| AutoSize | `autoSize` | True/False | True | Dentro de um contentor que flui, a altura é a do conteúdo. Desligado, usa o Height. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu, Font.Size, Font.Color, Font.Bold, Font.Italic, Font.Name (tamanho ao criar: 180 × 36).

Valores de `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (em código: `TAlignSelf.asAuto`).
Valores de `TFlexFit`: `ffTight`, `ffLoose` (em código: `TFlexFit.ffTight`).
Valores de `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (em código: `TAnimationCurve.acLinear`).
Valores de `TKeyboardType`: `ktText`, `ktNumber`, `ktDecimal`, `ktEmail`, `ktUrl`, `ktPhone` (em código: `TKeyboardType.ktText`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void maskEdit1Change(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnChange | `onChange` | O utilizador alterou o texto. |
| OnSubmit | `onSubmit` | O utilizador confirmou o texto com Enter. |
| OnSuffixClick | `onSuffixClick` | O utilizador tocou no ícone do fim do campo. |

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
maskEdit1.labelText = 'Código postal';
maskEdit1.editMask = '0000-000';
```

