# TBottomSheet

Folha que sobe do fundo: os filhos são o conteúdo; abre com showModal (unidade opcional, sem pacotes).

- Na paleta: página **Layout**.
- É um contentor que flui: os filhos ficam uns a seguir aos outros pela ordem da árvore Estrutura (Left e Top não contam; no designer, arrastar muda a ordem).
- Vive na unidade opcional **dialogs** (`lib/rad/dartrad_dialogs.dart`): ao gravar, o DartRAD copia-a para o projeto só nos projetos que a usam; não precisa de nenhum pacote.
- No código, o componente `BottomSheet1` chama-se `bottomSheet1`.

Palavras-chave: TBottomSheet, BottomSheet.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Color | `color` | cor | clDefault | Cor de fundo. clDefault usa a cor do tema. As cores do tema (clPrimary, clSurface, clSurfaceContainer…) seguem a cor principal do projeto e o modo claro/escuro. |
| Caption | `caption` | texto | '' | Texto mostrado no componente. |
| CaptionKey | `captionKey` | texto | '' | Chave de tradução do Caption (ex.: homeTitle). Com Application.translate definido (no arranque), mostra o texto da língua atual; o Caption fica como reserva e é o que o designer mostra. |
| Modal | `modal` | True/False | True | Com fundo escurecido (a folha modal). Desligado, a folha deixa o resto do ecrã livre. |
| Dismissible | `dismissible` | True/False | True | Tocar fora, carregar em Esc ou o botão Voltar fecha (com null, sem escolher). Desligado, só se fecha por um botão ou pelo close. |
| DragHandle | `dragHandle` | True/False | True | Mostra a barra de pega no alto da folha. |
| SheetHeightFactor | `sheetHeightFactor` | número | 0 | A fração do ecrã que a folha ocupa (0 a 1). 0 = a altura do conteúdo. |
| Draggable | `draggable` | True/False | True | Arrasta-se para crescer (com SheetHeightFactor acima de 0). |
| UseSafeArea | `useSafeArea` | True/False | True | Respeita as zonas do ecrã onde nada se vê (o entalhe, a barra do sistema). |
| Gap | `gap` | número | 8 | Espaço, em píxeis, entre os componentes de dentro. |
| Padding | `padding` | número | 8 | Margem interior, em píxeis, à volta de todos os componentes de dentro. |
| PaddingVertical | `paddingVertical` | número | -1 | A margem interior de cima e de baixo, quando é diferente da dos lados (o EdgeInsets.symmetric do Flutter): o Padding fica para os lados. -1 (por omissão) = a do Padding. |
| PaddingTop | `paddingTop` | número | -1 | A margem interior de cima, quando é diferente da de baixo (o EdgeInsets.only do Flutter, por ex. top: 20, bottom: 4). -1 (por omissão) = a do PaddingVertical ou, sem ele, a do Padding. |
| PaddingBottom | `paddingBottom` | número | -1 | A margem interior de baixo, quando é diferente da de cima (o EdgeInsets.only do Flutter). -1 (por omissão) = a do PaddingVertical ou, sem ele, a do Padding. |
| AlignItems | `alignItems` | TFlowAlign | faStretch | Alinhamento no outro sentido: faStretch estica (numa coluna, à largura toda), faStart, faCenter e faEnd encostam ao início, ao meio ou ao fim. Numa coluna que não estica, um filho com Align = alTop (ou alBottom) enche a largura na mesma, e os outros ficam onde este alinhamento os põe. |
| MaxContentWidth | `maxContentWidth` | número | 0 | Largura máxima do conteúdo. Em ecrãs largos fica centrado com esta largura. 0 = sem limite. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Visible (tamanho ao criar: 360 × 220).

Valores de `TFlowAlign`: `faStretch`, `faStart`, `faCenter`, `faEnd` (em código: `TFlowAlign.faStretch`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void bottomSheet1Show(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnShow | `onShow` | Acontece quando a folha abre. |
| OnClose | `onClose` | Acontece quando a folha fecha: result tem o que se passou ao close (null se se dispensou). |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `close([resultado])`: método, `void`. Fecha a folha com este resultado (qualquer valor). Só fecha esta folha, e uma vez.
- `hide()`: método, `void`. Fecha a folha aberta (o par do show).
- `isOpen`: propriedade, `bool`. Se a folha está aberta.
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `result`: propriedade, `Object?`. O que se passou ao close (dentro do OnClose).
- `show()`: método, `void`. Abre a folha sem esperar pelo resultado.
- `showModal()`: método, `Future<Object?>`. Abre a folha e espera que feche; devolve o que se passou ao close (null se se dispensou).
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

