# TActionList

Lista de ações e atalhos do formulário.

Em Items escreva uma ação por linha, por exemplo Gravar=Ctrl+S. Para uma ação sem atalho basta o nome. Consulte actionName e itemIndex em OnExecute. Os atalhos dos menus têm prioridade.

- Na paleta: página **System**.
- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- No código, o componente `ActionList1` chama-se `actionList1`.

Palavras-chave: TActionList, ActionList, acoes atalhos teclado comandos.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Items | `items` | TStrings | (vazio) | Uma ação por linha no formato Nome=Atalho, por exemplo Gravar=Ctrl+S. Só o nome cria uma ação sem atalho. |

Também tem as [propriedades comuns](comuns.md): Enabled.

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void actionList1Execute(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnExecute | `onExecute` | Ocorre quando o atalho ou execute chama a ação. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `actionName`: propriedade, `String`.
- `className`: propriedade, `String`. O nome da classe (TButton…).
- `execute(index)`: método, `bool`.
- `itemIndex`: propriedade, `int`.
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

## Exemplo

```dart
actionList1.items.assign(['Gravar=Ctrl+S', 'Fechar']);
actionList1.onExecute = (_) => label1.caption = actionList1.actionName;
actionList1.execute(0);
```

