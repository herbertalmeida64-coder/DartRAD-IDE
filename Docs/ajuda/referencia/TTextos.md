# TTextos

Os textos do código numa língua (texto=tradução), para TTextos.tr() e TTextos.trf().

- Na paleta: página **System**.
- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- No código, o componente `Textos1` chama-se `textos1`.

Palavras-chave: TTextos, Textos.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Lang | `lang` | texto | 'en' | A língua das traduções, pelo código: en, es, fr… Os textos valem quando o Application.locale for desta língua. Pode haver um TTextos por língua. |
| Items | `items` | TStrings | (vazio) | Os textos do código, um por linha: texto=tradução (o texto tal como está no código; depois do primeiro "=", a tradução). No código, TTextos.tr("Cliente gravado.") e TTextos.trf("{0} clientes", [n]). Os textos do desenho (Caption, Hint…) traduzem-se no inspetor. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

