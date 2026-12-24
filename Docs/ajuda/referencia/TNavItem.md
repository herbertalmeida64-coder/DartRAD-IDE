# TNavItem


- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- No código, o componente `NavItem1` chama-se `navItem1`.

Palavras-chave: TNavItem, NavItem.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Caption | `caption` | texto | '' | Texto do destino. |
| CaptionKey | `captionKey` | texto | '' | Chave de tradução do Caption (ex.: homeTitle). Com Application.translate definido (no arranque), mostra o texto da língua atual; o Caption fica como reserva e é o que o designer mostra. |
| Icon | `icon` | ícone | circle_outlined | Ícone Material pelo nome (church, menu_book, play_arrow…; também _outlined/_rounded). … abre a lista com pesquisa. |
| SelectedIcon | `selectedIcon` | ícone | (nenhum) | Ícone quando o destino está escolhido (por ex. a versão cheia do ícone). Vazio = o mesmo Icon. |
| SectionHeader | `sectionHeader` | texto | '' | No nbDrawer, apresenta este título antes do destino. O título não ocupa um índice. |
| DividerBefore | `dividerBefore` | True/False | False | No nbDrawer, desenha uma divisória antes do título e do destino. Não altera o ItemIndex. |
| Badge | `badge` | texto | '' | Texto sobre o ícone do destino, também quando selecionado. Uma contagem acima de 999 aparece como 999+ sem alterar o valor guardado. Deixe vazio para ocultar o texto. |
| BadgeDot | `badgeDot` | True/False | False | Mostra um ponto em vez do texto de Badge. Desligue para recuperar o texto guardado. |

Também tem as [propriedades comuns](comuns.md): Visible.

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void navItem1Click(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnClick | `onClick` | Acontece quando se escolhe este destino na barra. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

