# TMenuItem


- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- No código, o componente `MenuItem1` chama-se `menuItem1`.

Palavras-chave: TMenuItem, MenuItem.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Caption | `caption` | texto | '' | Texto do item. & antes de uma letra marca a tecla Alt; '-' faz um separador. |
| CaptionKey | `captionKey` | texto | '' | Chave de tradução do Caption (ex.: homeTitle). Com Application.translate definido (no arranque), mostra o texto da língua atual; o Caption fica como reserva e é o que o designer mostra. |
| ShortCut | `shortCut` | texto | '' | Atalho de teclado do item, por exemplo Ctrl+S, Ctrl+Shift+N ou F5. |
| Icon | `icon` | ícone | (nenhum) | Ícone Material à esquerda do texto do item. Vazio = sem ícone. Num item marcado (Checked) aparece o visto no lugar dele. |
| Subtitle | `subtitle` | texto | '' | Segunda linha no TPopupMenu. Vazio mostra só o título. |
| ItemHeight | `itemHeight` | número | 36 | Altura mínima da linha no TPopupMenu, em píxeis. Se o texto precisar de mais espaço, a linha cresce. |
| IconSize | `iconSize` | número | 0 | Tamanho do ícone no TPopupMenu. Zero usa 18 px para o ícone e 16 px para o visto. |
| IconGap | `iconGap` | número | -1 | Distância em píxeis entre o ícone e o título no TPopupMenu. Zero encosta os dois. Com -1 reserva uma coluna de pelo menos 24 px mesmo sem ícone. |
| Font.Size | `fontSize` | número | 0 | Tamanho da letra do título no TPopupMenu. Zero usa o tamanho do tema. |
| Checked | `checked` | True/False | False | Se está ligado ou marcado. |
| Enabled | `enabled` | True/False | True | Se responde ao utilizador. Desligado fica esbatido e não aceita cliques nem texto. |
| Visible | `visible` | True/False | True | Se aparece na aplicação. No designer continua à vista, mais claro. |

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void menuItem1Click(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnClick | `onClick` | Acontece quando se escolhe o item no menu ou se carrega no atalho. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `click()`: método, `void`. Faz o mesmo que tocar no componente (corre o OnClick).
- `items`: propriedade, `List<TMenuItem>`.
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

## Exemplo

```dart
// No OnPopup do menu de contexto, antes de abrir o histórico.
mnuGuardar
  ..caption = 'Guardar'
  ..subtitle = 'Ver mais tarde'
  ..itemHeight = 48
  ..iconSize = 16
  ..iconGap = 6
  ..fontSize = 13;
```

