# TOpenDialog

Open file dialog (optional unit: file_picker).

- On the palette: **System** page.
- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- It lives in the optional unit **files** (`lib/rad/dartrad_files.dart`): on save, DartRAD adds `file_picker` to pubspec.yaml only in the projects that use it.
- In code, the component `OpenDialog1` is called `openDialog1`.

Keywords: TOpenDialog, OpenDialog, open file, choose file, pick file, file_picker, upload, attach.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Filter | `filter` | text | '' | Accepted extensions, separated by ; (e.g. jpg;jpeg;png;pdf). Empty = all files. |
| Title | `title` | text | '' | Title of the Open dialog. Empty = the system's. |
| Multiple | `multiple` | True/False | False | Allows selecting several files at once. |

## In code

Besides the properties above (with the name used in code), the component has:

- `className`: property, `String`. The name of the class (TButton…).
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

## Example

```dart
Future<void> btnAnexarClick(TComponent sender) async {
  if (await openDialog1.execute()) {
    final bytes = await openDialog1.files.first.readBytes();
    showSnackBar('${openDialog1.files.first.name}: ${bytes.length} bytes');
  }
}
```

