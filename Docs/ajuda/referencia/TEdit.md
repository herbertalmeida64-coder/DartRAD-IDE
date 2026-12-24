# TEdit

Caixa de texto de uma linha.

O texto escrito lê-se e muda-se com `edit1.text`. Para validar, põe a mensagem em `errorText` (fica a vermelho por baixo) e limpa-a quando estiver certo.

- Na paleta: página **Standard**.
- No código, o componente `Edit1` chama-se `edit1`.

Palavras-chave: TEdit, Edit, caixa de texto, campo, input, TextField, entrada, escrever, senha, password, teclado.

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
| Text | `text` | texto | '' | Texto escrito na caixa. |
| TextHint | `textHint` | texto | '' | Texto de ajuda, esbatido, enquanto a caixa está vazia. |
| LabelText | `labelText` | texto | '' | O rótulo do campo: fica dentro dele enquanto está vazio e sobe para a borda quando se escreve (o labelText do Flutter). Vazio = nenhum. |
| Password | `password` | True/False | False | Esconde o que se escreve (palavras-passe). |
| KeyboardType | `keyboardType` | TKeyboardType | ktText | Teclado que aparece no telemóvel: ktNumber (só números), ktDecimal (números com vírgula), ktEmail (com @), ktUrl, ktPhone ou ktText (normal). |
| ReadOnly | `readOnly` | True/False | False | Mostra o texto mas não deixa alterá-lo. |
| MaxLength | `maxLength` | número inteiro | 0 | Número máximo de caracteres (0 = sem limite). |
| ShowCounter | `showCounter` | True/False | False | Com MaxLength, mostra o contador por baixo do campo, à direita ("0/120"), como o TextField do Flutter por omissão. Com FlutterMetrics o campo fica com a altura do Flutter (mais 20 px com AutoSize). Desligado, o limite conta mas não se vê. |
| ErrorText | `errorText` | texto | '' | Mensagem de erro por baixo do campo, a vermelho. Vazio = sem erro. Põe-na ao validar e limpa-a quando estiver certo (num contentor que flui o campo cresce para a mostrar). |
| HelperText | `helperText` | texto | '' | Texto de ajuda por baixo do campo (por ex. o formato esperado). Vazio = nenhum. |
| AutoSize | `autoSize` | True/False | True | Num contentor que flui, a altura cresce para mostrar o ErrorText/HelperText. |
| PrefixIcon | `prefixIcon` | ícone | (nenhum) | Ícone no início do campo (o prefixIcon do Flutter), por ex. search. Vazio = nenhum. |
| SuffixIcon | `suffixIcon` | ícone | (nenhum) | Ícone no fim do campo (o suffixIcon), por ex. clear. Com OnSuffixClick passa a botão. Vazio = nenhum. |
| PasswordToggle | `passwordToggle` | True/False | False | Com Password, um olho no fim do campo mostra e esconde a palavra-passe (o caso mais comum do suffixIcon). Ganha ao SuffixIcon; o Password não muda. |
| FlutterMetrics | `flutterMetrics` | True/False | False | Usa as medidas do TextField do Flutter com a densidade da plataforma. Sem Height, a altura acompanha o tema, o rótulo e as linhas de ajuda ou erro. Desligado, mantém o campo denso com contorno. |
| Outlined | `outlined` | True/False | False | Moldura à volta do campo (o OutlineInputBorder do Flutter), em vez do sublinhado. Só com FlutterMetrics. |
| Filled | `filled` | True/False | False | Fundo cheio, com a cor do tema (ou a Color), como o filled do Flutter. Só com FlutterMetrics. |
| BorderRadius | `borderRadius` | número | -1 | O raio dos cantos da moldura, em píxeis. -1 (por omissão) = o do Flutter (4). Só com FlutterMetrics e Outlined. |
| ContentPadding | `contentPadding` | número | -1 | A margem interior, em píxeis, igual nos quatro lados (o contentPadding do Flutter). -1 (por omissão) = a do Flutter. Um lado diferente dá-se em ContentPaddingLeft, Top, Right ou Bottom. Só com FlutterMetrics. |
| ContentPaddingLeft | `contentPaddingLeft` | número | -1 | A margem interior deste lado, em píxeis (como o EdgeInsets.only e o symmetric do Flutter). -1 (por omissão) = a do ContentPadding ou, sem ele, a do Flutter. Só com FlutterMetrics. |
| ContentPaddingTop | `contentPaddingTop` | número | -1 | A margem interior deste lado, em píxeis (como o EdgeInsets.only e o symmetric do Flutter). -1 (por omissão) = a do ContentPadding ou, sem ele, a do Flutter. Só com FlutterMetrics. |
| ContentPaddingRight | `contentPaddingRight` | número | -1 | A margem interior deste lado, em píxeis (como o EdgeInsets.only e o symmetric do Flutter). -1 (por omissão) = a do ContentPadding ou, sem ele, a do Flutter. Só com FlutterMetrics. |
| ContentPaddingBottom | `contentPaddingBottom` | número | -1 | A margem interior deste lado, em píxeis (como o EdgeInsets.only e o symmetric do Flutter). -1 (por omissão) = a do ContentPadding ou, sem ele, a do Flutter. Só com FlutterMetrics. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu, Font.Size, Font.Color, Font.Bold, Font.Italic, Font.Name (tamanho ao criar: 150 × 32; com as Medidas fiéis ao Flutter, altura 56).

Valores de `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (em código: `TAlignSelf.asAuto`).
Valores de `TFlexFit`: `ffTight`, `ffLoose` (em código: `TFlexFit.ffTight`).
Valores de `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (em código: `TAnimationCurve.acLinear`).
Valores de `TKeyboardType`: `ktText`, `ktNumber`, `ktDecimal`, `ktEmail`, `ktUrl`, `ktPhone` (em código: `TKeyboardType.ktText`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void edit1Change(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnChange | `onChange` | Acontece quando o valor muda (o utilizador escreve, escolhe ou arrasta). |
| OnSubmit | `onSubmit` | Acontece ao carregar em Enter ou no botão "ir" do teclado do telemóvel (por ex. pesquisar ou entrar sem tocar no botão). |
| OnSuffixClick | `onSuffixClick` | Acontece quando se toca no ícone do fim do campo (o SuffixIcon), por ex. para o limpar. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `clear()`: método, `void`. Apaga o conteúdo.
- `click()`: método, `void`. Faz o mesmo que tocar no componente (corre o OnClick).
- `controller`: propriedade, `TextEditingController`. O TextEditingController do Flutter por baixo (para usos avançados).
- `hide()`: método, `void`. Esconde o componente (visible = false).
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `selectAll()`: método, `void`. Seleciona todo o texto.
- `setBounds(left, top, width, height)`: método, `void`. Muda posição e tamanho de uma vez.
- `show()`: método, `void`. Mostra o componente (visible = true). Num TForm: abre o formulário por cima do atual.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

## Exemplo

```dart
void btnEntrarClick(TComponent sender) {
  if (!editEmail.text.contains('@')) {
    editEmail.errorText = 'Escreve um email válido';
    return;
  }
  editEmail.errorText = '';
  showMessage('Bem-vindo, ${editEmail.text}');
}
```

Ver também: [TMemo](TMemo.md), [TDateEdit](TDateEdit.md).

