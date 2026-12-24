# TSupabaseStorage

Upload files to Supabase storage (path, type and size checked).

- On the palette: **Data** page.
- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- It lives in the optional unit **rest** (`lib/rad/dartrad_rest.dart`): on save, DartRAD adds `http` to pubspec.yaml only in the projects that use it.
- In code, the component `SupabaseStorage1` is called `supabaseStorage1`.

Keywords: TSupabaseStorage, SupabaseStorage.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Connection | `connection` | TSupabaseConnection | null | The TSupabaseConnection with the project's URL and key. |
| Bucket | `bucket` | text | '' | The Storage bucket where the files go (letters, digits, _ - and .). |
| AllowedMimeTypes | `allowedMimeTypes` | TStrings | (empty) | The accepted file types, one per line: image/png, or image/* for all images. Empty = any type. |
| MaxBytes | `maxBytes` | integer | 10485760 | The largest file size in bytes (10485760 = 10 MB; 0 = whatever the server accepts). Checked before the file is read. |

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void supabaseStorage1Complete(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnComplete | `onComplete` | Fires when an upload succeeds: objectPath tells where the file went. |
| OnError | `onError` | Fires when an upload fails (path, type or size refused, no network, bucket rules…): lastError tells why. |

## In code

Besides the properties above (with the name used in code), the component has:

- `busy`: property, `bool`.
- `className`: property, `String`. The name of the class (TButton…).
- `lastError`: property, `Object?`.
- `name`: property, `String`. The name given in the Object Inspector.
- `objectPath`: property, `String`.
- `parent`: property, `TComponent?`. The container it is in.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).
- `uploadBytes(bytes, path, {contentType})`: method, `Future<String?>`.
- `uploadFile(filePath, path)`: method, `Future<String?>`.

