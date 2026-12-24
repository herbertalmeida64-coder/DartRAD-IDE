# TSaveDialog

Caixa Guardar ficheiro: grava os bytes que a app lhe dá (unidade opcional: file_picker).

- Na paleta: página **System**.
- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- Vive na unidade opcional **files** (`lib/rad/dartrad_files.dart`): ao gravar, o DartRAD acrescenta `file_picker` ao pubspec.yaml só nos projetos que o usam.
- No código, o componente `SaveDialog1` chama-se `saveDialog1`.

Palavras-chave: TSaveDialog, SaveDialog.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Title | `title` | texto | '' | Título da caixa Guardar. Vazio = o do sistema. |
| FileName | `fileName` | texto | '' | O nome sugerido (só o nome: as pastas, os caracteres proibidos e os invisíveis saem). Depois de gravar, fica com o nome escolhido. Se o nome vem de dados de fora (um anexo, um endereço), confere a extensão: .exe, .lnk e .url abrem programas. |
| DefaultExt | `defaultExt` | texto | '' | A extensão que se acrescenta se o nome não tiver (por ex. pdf). Sem ela, usa-se a primeira do Filter. |
| Filter | `filter` | texto | '' | Extensões separadas por ; (por ex. csv;txt). A caixa de gravar não filtra: a primeira serve de extensão de omissão. |
| InitialDir | `initialDir` | texto | '' | A pasta onde a caixa abre. Vazio = a do sistema. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `execute(bytes)`: método, `Future<bool>`.
- `lastError`: propriedade, `String?`.
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `path`: propriedade, `String`.
- `saveText(texto)`: método, `Future<bool>`.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

