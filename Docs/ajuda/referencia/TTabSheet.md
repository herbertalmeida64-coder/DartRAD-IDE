# TTabSheet


- É um contentor: podes pôr outros componentes dentro.
- No código, o componente `TabSheet1` chama-se `tabSheet1`.

Palavras-chave: TTabSheet, TabSheet.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Caption | `caption` | texto | '' | Texto do separador. |
| CaptionKey | `captionKey` | texto | '' | Chave de tradução do Caption (ex.: homeTitle). Com Application.translate definido (no arranque), mostra o texto da língua atual; o Caption fica como reserva e é o que o designer mostra. |
| Icon | `icon` | ícone | (nenhum) | Ícone da aba. TabIconPosition define a posição em relação ao texto. |
| IconSize | `iconSize` | número | 0 | Tamanho do ícone da aba em píxeis. Zero usa a medida de TabIconPosition. |
| Color | `color` | cor | clDefault | Cor de fundo. clDefault usa a cor do tema. As cores do tema (clPrimary, clSurface, clSurfaceContainer…) seguem a cor principal do projeto e o modo claro/escuro. |
| Font.Weight | `fontWeight` | número inteiro | 0 | Peso da letra, de 100 a 900: 400 normal, 500 médio (os titleMedium, titleSmall e label* do Material 3, e o texto dos botões), 600 semi-negrito, 700 negrito. 0 = manda o Font.Bold. Ganha ao Font.Bold. |
| Font.LineHeight | `fontLineHeight` | número | 0 | Altura de cada linha de texto, em píxeis, com o espaço a mais repartido por cima e por baixo (o height dos estilos do Flutter: o titleMedium tem 24 px numa letra de 16). 0 = a altura natural da letra. |
| Font.LetterSpacing | `fontLetterSpacing` | número | 0 | Espaço a mais entre as letras, em píxeis (o letterSpacing dos estilos do Flutter: o bodyLarge do Material 3 tem 0,5, o labelLarge 0,1). Pode ser negativo. 0 = o da letra. |

Também tem as [propriedades comuns](comuns.md): Font.Size, Font.Color, Font.Bold, Font.Italic, Font.Name.

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `activate()`: método, `void`.
- `className`: propriedade, `String`. O nome da classe (TButton…).
- `click()`: método, `void`. Faz o mesmo que tocar no componente (corre o OnClick).
- `enabled`: propriedade, `bool`.
- `height`: propriedade, `double`.
- `hide()`: método, `void`. Esconde o componente (visible = false).
- `left`: propriedade, `double`.
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `setBounds(left, top, width, height)`: método, `void`. Muda posição e tamanho de uma vez.
- `show()`: método, `void`. Mostra o componente (visible = true). Num TForm: abre o formulário por cima do atual.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).
- `top`: propriedade, `double`.
- `visible`: propriedade, `bool`.
- `width`: propriedade, `double`.

