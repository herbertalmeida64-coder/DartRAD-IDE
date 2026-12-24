# TSelectDirectoryDialog

Caixa Escolher pasta (unidade opcional: file_picker; na web não existe).

- Na paleta: página **System**.
- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- Vive na unidade opcional **files** (`lib/rad/dartrad_files.dart`): ao gravar, o DartRAD acrescenta `file_picker` ao pubspec.yaml só nos projetos que o usam.
- No código, o componente `SelectDirectoryDialog1` chama-se `selectDirectoryDialog1`.

Palavras-chave: TSelectDirectoryDialog, SelectDirectoryDialog.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Title | `title` | texto | '' | Título da caixa Escolher pasta. Vazio = o do sistema. |
| InitialDir | `initialDir` | texto | '' | A pasta onde a caixa abre. Vazio = a do sistema. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `execute()`: método, `Future<bool>`.
- `lastError`: propriedade, `String?`.
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `path`: propriedade, `String`.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

