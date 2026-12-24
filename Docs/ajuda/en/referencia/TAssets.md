# TAssets (app files)

TAssets reads, in code, the files the app carries (Project ▸ Add file to app): audio, data, fonts and documents. It is a class of static methods: it is not created and is not on the palette. Only files in the app list are served; any other path gives `Ficheiro não declarado na app.` (the runtime message is in Portuguese).

Keywords: TAssets, app files, assets, text, bytes, json, audio, fonts, add file to app.

## Members

- `bytes(chave)`: method, `Future<Uint8List>`. The bytes of a file in the app list: up to 25 MB for audio and fonts (ttf, otf, mp3, wav, ogg, m4a), 5 MB for the rest.
- `declare(chaves)`: method, `void`. Replaces the file list; the generated startup calls it with the project list. Whoever calls it in their own code widens the list at their own risk.
- `isDeclared(chave)`: method, `bool`. Tells whether the key is a file in the app list. A key looks like `assets/folder/file`, with the folder audio, data, fonts or docs, up to 3 levels.
- `text(chave)`: method, `Future<String>`. The text (utf-8) of a file in the app list, up to 5 MB. Invalid utf-8 raises FormatException.

## Example

```dart
Future<void> btnCarregarClick(TComponent sender) async {
  // Files in the app list (Project ▸ Add file to app)
  final texto = await TAssets.text('assets/data/horarios.json');
  final hino = await TAssets.bytes('assets/audio/hino.mp3');
  memo1.text = '${texto.length} characters, ${hino.length} bytes';
}
```

