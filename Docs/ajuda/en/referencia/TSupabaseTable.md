# TSupabaseTable

Supabase table as a dataset (read, save, delete).

- On the palette: **Data** page.
- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- It lives in the optional unit **rest** (`lib/rad/dartrad_rest.dart`): on save, DartRAD adds `http` to pubspec.yaml only in the projects that use it.
- In code, the component `SupabaseTable1` is called `supabaseTable1`.

Keywords: TSupabaseTable, SupabaseTable.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Connection | `connection` | TSupabaseConnection | null | The TSupabaseConnection with the project's URL and key. |
| TableName | `tableName` | text | '' | The name of the table (or view) in Supabase. |
| Select | `select` | text | '*' | The columns to read: * for all, or e.g. id,titulo,autor(nome). |
| Filter | `filter` | text | '' | PostgREST filters separated by &, e.g. estado=eq.publicado&ano=gte.2020. |
| OrderBy | `orderBy` | text | '' | The sort order, e.g. criado_em.desc or nome.asc,id.asc. |
| Limit | `limit` | integer | 0 | Maximum number of records to read (0 = no limit). |
| Offset | `offset` | integer | 0 | How many records to skip before reading (0 = from the start). With Limit it is where the page starts: in code, nextPage, prevPage and firstPage move through pages. |
| PrimaryKey | `primaryKey` | text | 'id' | The column that identifies each record, for saving and deleting (usually id). |
| FilterText | `filterText` | text | '' | Only shows the records that contain this text (ignoring case and accents). Empty = all. In code, setFilter changes the text and the fields searched. |
| Active | `active` | True/False | True | Opens the data when the form is shown. When off, open it in code with open(). |

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void supabaseTable1AfterOpen(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnAfterOpen | `onAfterOpen` | Fires after the data is opened (recordCount already tells how many records there are). |
| OnAfterScroll | `onAfterScroll` | Fires when the current record changes (first, next, a tap on the list…). |
| OnAfterPost | `onAfterPost` | Fires after a record is saved (new or modified). |
| OnAfterDelete | `onAfterDelete` | Fires after a record is deleted. |
| OnError | `onError` | Fires when a Supabase request fails (no network, RLS rules…): lastError tells why. |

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
- `filterFields`: property, `List<String>`.
- `first()`: method, `void`.
- `firstPage()`: method, `Future<void>`.
- `hasNextPage`: property, `bool`.
- `index`: property, `int`.
- `insert([valores])`: method, `void`. Inserts at a position.
- `last()`: method, `void`.
- `lastError`: property, `Object?`.
- `moveTo(indice)`: method, `void`.
- `name`: property, `String`. The name given in the Object Inspector.
- `next()`: method, `void`.
- `nextPage()`: method, `Future<void>`.
- `open()`: method, `Future<void>`.
- `page`: property, `int`.
- `parent`: property, `TComponent?`. The container it is in.
- `post()`: method, `Future<void>`.
- `postAndMove(indice)`: method, `Future<bool>`. Saves the edit in progress and only then goes to the record (from 0); returns false, and stays where it is, if saving failed. moveTo, with an edit in progress, cancels it.
- `prevPage()`: method, `Future<void>`.
- `prior()`: method, `void`.
- `recNo`: property, `int`.
- `recordCount`: property, `int`.
- `refresh()`: method, `Future<void>`. Redraws the whole application.
- `rows`: property, `List<TRecord>`.
- `setRows(registos)`: method, `void`.
- `state`: property, `TDataSetState`.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

