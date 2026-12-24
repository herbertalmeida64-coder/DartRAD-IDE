# TAssets (ficheiros da app)

O TAssets lê, em código, os ficheiros que a app leva (Projeto ▸ Adicionar ficheiro à app): áudio, dados, fontes e documentos. É uma classe de métodos estáticos: não se cria nem está na paleta. Só servem os ficheiros da lista da app; qualquer outro caminho dá `Ficheiro não declarado na app.`

Palavras-chave: TAssets, ficheiros da app, assets, texto, bytes, json, áudio, fontes, adicionar ficheiro à app.

## Membros

- `bytes(chave)`: método, `Future<Uint8List>`. Os bytes de um ficheiro da lista da app: até 25 MB em áudio e fontes (ttf, otf, mp3, wav, ogg, m4a), 5 MB nos restantes.
- `declare(chaves)`: método, `void`. Troca a lista de ficheiros; o arranque gerado chama-o com a lista do projeto. Quem o chama no próprio código alarga a lista por sua conta e risco.
- `isDeclared(chave)`: método, `bool`. Diz se a chave é um ficheiro da lista da app. A chave tem a forma `assets/pasta/ficheiro`, com a pasta audio, data, fonts ou docs, até 3 níveis.
- `text(chave)`: método, `Future<String>`. O texto (utf-8) de um ficheiro da lista da app, até 5 MB. Utf-8 inválido dá FormatException.

## Exemplo

```dart
Future<void> btnCarregarClick(TComponent sender) async {
  // Ficheiros da lista da app (Projeto ▸ Adicionar ficheiro à app)
  final texto = await TAssets.text('assets/data/horarios.json');
  final hino = await TAssets.bytes('assets/audio/hino.mp3');
  memo1.text = '${texto.length} caracteres, ${hino.length} bytes';
}
```

