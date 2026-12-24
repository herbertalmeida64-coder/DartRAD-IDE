# TDataSource

Liga um conjunto de dados aos controlos.

- Na paleta: página **Data**.
- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- No código, o componente `DataSource1` chama-se `dataSource1`.

Palavras-chave: TDataSource, DataSource.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| DataSet | `dataSet` | TDataSet | null | O conjunto de dados (TMemTable, TSupabaseTable…) de onde vêm os registos. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

