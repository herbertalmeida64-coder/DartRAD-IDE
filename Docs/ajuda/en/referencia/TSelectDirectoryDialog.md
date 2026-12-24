# TSelectDirectoryDialog

Choose folder dialog (optional unit: file_picker; not on the web).

- On the palette: **System** page.
- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- It lives in the optional unit **files** (`lib/rad/dartrad_files.dart`): on save, DartRAD adds `file_picker` to pubspec.yaml only in the projects that use it.
- In code, the component `SelectDirectoryDialog1` is called `selectDirectoryDialog1`.

Keywords: TSelectDirectoryDialog, SelectDirectoryDialog.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Title | `title` | text | '' | Title of the Choose folder dialog. Empty = the system's. |
| InitialDir | `initialDir` | text | '' | The folder the dialog opens in. Empty = the system one. |

## In code

Besides the properties above (with the name used in code), the component has:

- `className`: property, `String`. The name of the class (TButton…).
- `execute()`: method, `Future<bool>`.
- `lastError`: property, `String?`.
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `path`: property, `String`.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

