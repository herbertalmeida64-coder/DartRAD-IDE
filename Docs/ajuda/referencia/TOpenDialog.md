# TOpenDialog

Caixa Abrir ficheiro (unidade opcional: file_picker).

- Na paleta: página **System**.
- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- Vive na unidade opcional **files** (`lib/rad/dartrad_files.dart`): ao gravar, o DartRAD acrescenta `file_picker` ao pubspec.yaml só nos projetos que o usam.
- No código, o componente `OpenDialog1` chama-se `openDialog1`.

Palavras-chave: TOpenDialog, OpenDialog, abrir ficheiro, escolher ficheiro, file_picker, upload, anexar.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Filter | `filter` | texto | '' | Extensões aceites, separadas por ; (por ex. jpg;jpeg;png;pdf). Vazio = todos os ficheiros. |
| Title | `title` | texto | '' | Título da caixa Abrir. Vazio = o do sistema. |
| Multiple | `multiple` | True/False | False | Deixa escolher vários ficheiros de uma vez. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

## Exemplo

```dart
Future<void> btnAnexarClick(TComponent sender) async {
  if (await openDialog1.execute()) {
    final bytes = await openDialog1.files.first.readBytes();
    showSnackBar('${openDialog1.files.first.name}: ${bytes.length} bytes');
  }
}
```

