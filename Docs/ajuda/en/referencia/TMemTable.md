# TMemTable

In-memory table (records in JSON or set in code), kept in a file with FileName.

- On the palette: **Data** page.
- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- In code, the component `MemTable1` is called `memTable1`.

Keywords: TMemTable, MemTable.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| JsonData | `jsonData` | text | '' | The initial records, in JSON: a list of objects, e.g. [{"nome": "Ana"}, {"nome": "Rui"}]. In code: memTable1.setRows([...]). |
| FileName | `fileName` | text | '' | The JSON file where the records are kept between runs of the app. A bare name (customers.json) goes in the app's data folder (on Windows, %APPDATA%\<app title>); a full path also works. Opening reads the file; until it exists, the JsonData is the starting point. Empty = memory only. There are no files on the web. |
| FilterText | `filterText` | text | '' | Only shows the records that contain this text (ignoring case and accents). Empty = all. In code, setFilter changes the text and the fields searched. |
| AutoSave | `autoSave` | True/False | True | Saves the FileName after every Post and every Delete. When off, save in code with saveToFile(). It does not overwrite a file that could not be read (damaged, or still opening). A save error goes to OnError. |
| Active | `active` | True/False | True | Opens the data when the form is shown. When off, open it in code with open(). |

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void memTable1AfterOpen(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnAfterOpen | `onAfterOpen` | Fires after the data is opened (recordCount already tells how many records there are). |
| OnAfterScroll | `onAfterScroll` | Fires when the current record changes (first, next, a tap on the list…). |
| OnAfterPost | `onAfterPost` | Fires after a record is saved (new or modified). |
| OnAfterDelete | `onAfterDelete` | Fires after a record is deleted. |
| OnError | `onError` | Fires when an operation fails: lastError tells why. |

## In code

Besides the properties above (with the name used in code), the component has:

- `bof`: property, `bool`.
- `cancel()`: method, `void`.
- `className`: property, `String`. The name of the class (TButton…).
- `close()`: method, `void`.
- `current`: property, `TRecord?`.
- `delete()`: method, `Future<void>`. Deletes the line at that position.
- `edit()`: method, `void`.
- `eof`: property, `bool`.
- `fieldNames`: property, `List<String>`.
- `fieldText(campo)`: method, `String`.
- `filePath`: property, `String`.
- `filterFields`: property, `List<String>`.
- `first()`: method, `void`.
- `index`: property, `int`.
- `insert([valores])`: method, `void`. Inserts at a position.
- `last()`: method, `void`.
- `lastError`: property, `Object?`.
- `moveTo(indice)`: method, `void`.
- `name`: property, `String`. The name given in the Object Inspector.
- `next()`: method, `void`.
- `open()`: method, `Future<void>`.
- `parent`: property, `TComponent?`. The container it is in.
- `post()`: method, `Future<void>`.
- `postAndMove(indice)`: method, `Future<bool>`. Saves the edit in progress and only then goes to the record (from 0); returns false, and stays where it is, if saving failed. moveTo, with an edit in progress, cancels it.
- `prior()`: method, `void`.
- `recNo`: property, `int`.
- `recordCount`: property, `int`.
- `refresh()`: method, `Future<void>`. Redraws the whole application.
- `rows`: property, `List<TRecord>`.
- `saveToFile()`: method, `Future<void>`.
- `setRows(registos)`: method, `void`.
- `state`: property, `TDataSetState`.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

