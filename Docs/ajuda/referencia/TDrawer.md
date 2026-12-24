# TDrawer

Gaveta lateral: abre pelo botão de menu da barra (como o Drawer do Flutter).

- Na paleta: página **Layout**.
- É um contentor que flui: os filhos ficam uns a seguir aos outros pela ordem da árvore Estrutura (Left e Top não contam; no designer, arrastar muda a ordem).
- No código, o componente `Drawer1` chama-se `drawer1`.

Palavras-chave: TDrawer, Drawer.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Side | `side` | TDrawerSide | dsStart | dsStart abre no início (por omissão, à esquerda em português). dsEnd usa endDrawer e abre no fim, à direita. Conta a primeira gaveta visível de cada lado. Sem ações na barra Material, o botão do fim aparece automaticamente. Com ações próprias ou na barra do iOS, ligue um botão a open(). Use close() para fechar e isOpen para consultar o estado. |
| Inline | `inline` | True/False | False | Mostra a gaveta sempre no corpo da página. Use Align = alClient para ocupar o espaço disponível. Coloque um TNavigationBar com Style = nbDrawer como único filho para mostrar os destinos sem uma segunda moldura. Neste modo Side, open e close não atuam. |
| Color | `color` | cor | clDefault | Cor de fundo. clDefault usa a cor do tema. As cores do tema (clPrimary, clSurface, clSurfaceContainer…) seguem a cor principal do projeto e o modo claro/escuro. |
| Gap | `gap` | número | 8 | Espaço, em píxeis, entre os componentes de dentro. |
| Padding | `padding` | número | 8 | Margem interior, em píxeis, à volta de todos os componentes de dentro. |
| PaddingVertical | `paddingVertical` | número | -1 | A margem interior de cima e de baixo, quando é diferente da dos lados (o EdgeInsets.symmetric do Flutter): o Padding fica para os lados. -1 (por omissão) = a do Padding. |
| PaddingTop | `paddingTop` | número | -1 | A margem interior de cima, quando é diferente da de baixo (o EdgeInsets.only do Flutter, por ex. top: 20, bottom: 4). -1 (por omissão) = a do PaddingVertical ou, sem ele, a do Padding. |
| PaddingBottom | `paddingBottom` | número | -1 | A margem interior de baixo, quando é diferente da de cima (o EdgeInsets.only do Flutter). -1 (por omissão) = a do PaddingVertical ou, sem ele, a do Padding. |
| AlignItems | `alignItems` | TFlowAlign | faStretch | Alinhamento no outro sentido: faStretch estica (numa coluna, à largura toda), faStart, faCenter e faEnd encostam ao início, ao meio ou ao fim. Numa coluna que não estica, um filho com Align = alTop (ou alBottom) enche a largura na mesma, e os outros ficam onde este alinhamento os põe. |
| MaxContentWidth | `maxContentWidth` | número | 0 | Largura máxima do conteúdo. Em ecrãs largos fica centrado com esta largura. 0 = sem limite. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Align, Visible (tamanho ao criar: 304 × 480).

Valores de `TDrawerSide`: `dsStart`, `dsEnd` (em código: `TDrawerSide.dsStart`).
Valores de `TFlowAlign`: `faStretch`, `faStart`, `faCenter`, `faEnd` (em código: `TFlowAlign.faStretch`).

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `click()`: método, `void`. Faz o mesmo que tocar no componente (corre o OnClick).
- `enabled`: propriedade, `bool`.
- `hide()`: método, `void`. Esconde o componente (visible = false).
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `setBounds(left, top, width, height)`: método, `void`. Muda posição e tamanho de uma vez.
- `show()`: método, `void`. Mostra o componente (visible = true). Num TForm: abre o formulário por cima do atual.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

