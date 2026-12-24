# TDialog

Caixa de diálogo: os filhos são o conteúdo; abre com showModal (unidade opcional, sem pacotes).

- Na paleta: página **Layout**.
- É um contentor que flui: os filhos ficam uns a seguir aos outros pela ordem da árvore Estrutura (Left e Top não contam; no designer, arrastar muda a ordem).
- Vive na unidade opcional **dialogs** (`lib/rad/dartrad_dialogs.dart`): ao gravar, o DartRAD copia-a para o projeto só nos projetos que a usam; não precisa de nenhum pacote.
- No código, o componente `Dialog1` chama-se `dialog1`.

Palavras-chave: TDialog, Dialog.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Color | `color` | cor | clDefault | Cor de fundo. clDefault usa a cor do tema. As cores do tema (clPrimary, clSurface, clSurfaceContainer…) seguem a cor principal do projeto e o modo claro/escuro. |
| Caption | `caption` | texto | '' | Texto mostrado no componente. |
| CaptionKey | `captionKey` | texto | '' | Chave de tradução do Caption (ex.: homeTitle). Com Application.translate definido (no arranque), mostra o texto da língua atual; o Caption fica como reserva e é o que o designer mostra. |
| Kind | `kind` | TDialogKind | dkAlert | dkAlert é a caixa de alerta (título, conteúdo e botões); dkSimple, a de opções; dkFullScreen ocupa o ecrã todo. |
| Buttons | `buttons` | TStrings | (vazio) | Um botão por linha: a primeira é a recusa e a última o botão principal. Vazio = Cancelar e OK. O showModal devolve o índice do que se tocou. |
| Dismissible | `dismissible` | True/False | True | Tocar fora, carregar em Esc ou o botão Voltar fecha (com null, sem escolher). Desligado, só se fecha por um botão ou pelo close. |
| MaxWidth | `maxWidth` | número | 560 | A largura máxima da caixa, em píxeis (de 200 a 2000). |
| ScrollContent | `scrollContent` | True/False | True | O conteúdo desliza quando não cabe na caixa. |
| Gap | `gap` | número | 8 | Espaço, em píxeis, entre os componentes de dentro. |
| Padding | `padding` | número | 8 | Margem interior, em píxeis, à volta de todos os componentes de dentro. |
| PaddingVertical | `paddingVertical` | número | -1 | A margem interior de cima e de baixo, quando é diferente da dos lados (o EdgeInsets.symmetric do Flutter): o Padding fica para os lados. -1 (por omissão) = a do Padding. |
| PaddingTop | `paddingTop` | número | -1 | A margem interior de cima, quando é diferente da de baixo (o EdgeInsets.only do Flutter, por ex. top: 20, bottom: 4). -1 (por omissão) = a do PaddingVertical ou, sem ele, a do Padding. |
| PaddingBottom | `paddingBottom` | número | -1 | A margem interior de baixo, quando é diferente da de cima (o EdgeInsets.only do Flutter). -1 (por omissão) = a do PaddingVertical ou, sem ele, a do Padding. |
| AlignItems | `alignItems` | TFlowAlign | faStretch | Alinhamento no outro sentido: faStretch estica (numa coluna, à largura toda), faStart, faCenter e faEnd encostam ao início, ao meio ou ao fim. Numa coluna que não estica, um filho com Align = alTop (ou alBottom) enche a largura na mesma, e os outros ficam onde este alinhamento os põe. |
| MaxContentWidth | `maxContentWidth` | número | 0 | Largura máxima do conteúdo. Em ecrãs largos fica centrado com esta largura. 0 = sem limite. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Visible (tamanho ao criar: 320 × 200).

Valores de `TDialogKind`: `dkAlert`, `dkSimple`, `dkFullScreen` (em código: `TDialogKind.dkAlert`).
Valores de `TFlowAlign`: `faStretch`, `faStart`, `faCenter`, `faEnd` (em código: `TFlowAlign.faStretch`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void dialog1Show(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnShow | `onShow` | Acontece quando a caixa abre (showModal ou show). |
| OnClose | `onClose` | Acontece quando a caixa fecha: result tem o índice do botão (null se se fechou sem escolher). |
| OnButtonClick | `onButtonClick` | Acontece quando se toca num botão, antes de fechar: buttonIndex tem o índice. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `buttonIndex`: propriedade, `int`. O botão em que se tocou (dentro do OnButtonClick).
- `className`: propriedade, `String`. O nome da classe (TButton…).
- `close([resultado])`: método, `void`. Fecha a caixa com este resultado (o índice do botão; null = sem escolher). Só fecha esta caixa, e uma vez.
- `hide()`: método, `void`. Fecha a caixa aberta (o par do show).
- `isOpen`: propriedade, `bool`. Se a caixa está aberta.
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `result`: propriedade, `int?`. Como a caixa fechou (dentro do OnClose): o índice do botão, ou null.
- `show()`: método, `void`. Abre a caixa sem esperar pelo resultado.
- `showModal()`: método, `Future<int?>`. Abre a caixa e espera que feche; devolve o índice do botão em que se tocou (null se se fechou sem escolher).
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

