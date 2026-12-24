# TColorDialog

Caixa de escolha de cor (não visual).

Abre-se em código com `execute()`, que devolve true se o utilizador escolheu uma cor (fica em **Color**) e false se cancelou. A caixa tem amostras, três deslizantes (R, G, B) e o valor em hexadecimal; abre na cor que estiver em Color. Vai no runtime principal: não acrescenta pacotes ao projeto.

- Na paleta: página **System**.
- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- No código, o componente `ColorDialog1` chama-se `colorDialog1`.

Palavras-chave: TColorDialog, ColorDialog, escolher cor, paleta, seletor de cor, color picker, hexadecimal, RGB.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Color | `color` | cor | clBlack | A cor com que a caixa abre e, depois de um execute() que devolve true, a cor escolhida. |
| Title | `title` | texto | '' | Título da caixa de cor. Vazio = "Cor". |
| OkCaption | `okCaption` | texto | 'OK' | Texto do botão que confirma a escolha. |
| CancelCaption | `cancelCaption` | texto | 'Cancelar' | Texto do botão que desiste. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `execute()`: método, `Future<bool>`.
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

## Exemplo

```dart
Future<void> btnCorClick(TComponent sender) async {
  colorDialog1.color = panel1.color ?? clWhite;   // abre na cor atual
  if (await colorDialog1.execute()) {
    panel1.color = colorDialog1.color;
  }
}
```

