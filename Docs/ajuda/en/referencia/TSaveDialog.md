# TSaveDialog

Save file dialog: saves the bytes the app gives it (optional unit: file_picker).

- On the palette: **System** page.
- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- It lives in the optional unit **files** (`lib/rad/dartrad_files.dart`): on save, DartRAD adds `file_picker` to pubspec.yaml only in the projects that use it.
- In code, the component `SaveDialog1` is called `saveDialog1`.

Keywords: TSaveDialog, SaveDialog.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Title | `title` | text | '' | Title of the Save dialog. Empty = the system's. |
| FileName | `fileName` | text | '' | The suggested name (the name only: folders, forbidden characters and invisible ones are dropped). After saving, it holds the chosen name. If the name comes from outside data (an attachment, an address), check the extension: .exe, .lnk and .url run programs. |
| DefaultExt | `defaultExt` | text | '' | The extension added when the name has none (e.g. pdf). Without it, the first one of Filter is used. |
| Filter | `filter` | text | '' | Extensions separated by ; (e.g. csv;txt). The save dialog does not filter: the first one is the default extension. |
| InitialDir | `initialDir` | text | '' | The folder the dialog opens in. Empty = the system one. |

## In code

Besides the properties above (with the name used in code), the component has:

- `className`: property, `String`. The name of the class (TButton…).
- `execute(bytes)`: method, `Future<bool>`.
- `lastError`: property, `String?`.
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `path`: property, `String`.
- `saveText(texto)`: method, `Future<bool>`.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

