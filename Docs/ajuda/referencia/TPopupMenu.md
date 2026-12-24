# TPopupMenu

Menu de contexto: clique direito ou toque longo (duplo clique: editor de menus).

Os itens fazem-se no editor de menus (duplo clique no ícone), como no TMainMenu. Depois escolhe-se o menu na propriedade **PopupMenu** de cada controlo que o deve abrir: clique direito do rato no computador, toque longo no telemóvel. Um item com subitens abre-os no mesmo sítio. Os atalhos (ShortCut) dos itens valem no formulário todo. As caixas de texto (TEdit, TMemo) ficam com o menu do sistema (copiar, colar).

- Na paleta: página **Standard**.
- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- No código, o componente `PopupMenu1` chama-se `popupMenu1`.

Palavras-chave: TPopupMenu, PopupMenu, menu de contexto, clique direito, botão direito, toque longo, showMenu, PopupMenuButton.

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void popupMenu1Popup(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnPopup | `onPopup` | Acontece antes de o menu de contexto abrir: liga, desliga ou esconde aqui os itens conforme o componente em que se clicou (popupComponent). |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `items`: propriedade, `List<TMenuItem>`.
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `popup(x, y)`: método, `Future<void>`.
- `popupComponent`: propriedade, `TComponent?`.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

## Exemplo

```dart
// No inspetor: ListView1.PopupMenu = PopupMenu1. Antes de abrir, acerta os itens:
void popupMenu1Popup(TComponent sender) {
  mnuApagar.enabled = listView1.itemIndex >= 0;
}

void mnuApagarClick(TComponent sender) {
  showMessage('Apagar o item ${listView1.itemIndex}');
}

// Abrir em código, num ponto do ecrã:
void buttonMaisClick(TComponent sender) {
  popupMenu1.popup(200, 120);
}
```

