# TSupabaseStorage

Envio de ficheiros ao armazenamento do Supabase (caminho, tipo e tamanho conferidos).

- Na paleta: página **Data**.
- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- Vive na unidade opcional **rest** (`lib/rad/dartrad_rest.dart`): ao gravar, o DartRAD acrescenta `http` ao pubspec.yaml só nos projetos que o usam.
- No código, o componente `SupabaseStorage1` chama-se `supabaseStorage1`.

Palavras-chave: TSupabaseStorage, SupabaseStorage.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Connection | `connection` | TSupabaseConnection | null | A TSupabaseConnection com o endereço e a chave do projeto. |
| Bucket | `bucket` | texto | '' | O bucket do Storage onde ficam os ficheiros (letras, dígitos, _ - e .). |
| AllowedMimeTypes | `allowedMimeTypes` | TStrings | (vazio) | Os tipos de ficheiro aceites, um por linha: image/png, ou image/* para todas as imagens. Vazio = qualquer tipo. |
| MaxBytes | `maxBytes` | número inteiro | 10485760 | O tamanho máximo de um ficheiro em bytes (10485760 = 10 MB; 0 = o que o servidor aceitar). Vê-se antes de o ler. |

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void supabaseStorage1Complete(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnComplete | `onComplete` | Acontece quando um envio acaba bem: objectPath diz onde o ficheiro ficou. |
| OnError | `onError` | Acontece quando um envio falha (caminho, tipo ou tamanho recusados, sem rede, regras do bucket…): lastError diz porquê. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `busy`: propriedade, `bool`.
- `className`: propriedade, `String`. O nome da classe (TButton…).
- `lastError`: propriedade, `Object?`.
- `name`: propriedade, `String`. O nome dado no inspetor.
- `objectPath`: propriedade, `String`.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).
- `uploadBytes(bytes, path, {contentType})`: método, `Future<String?>`.
- `uploadFile(filePath, path)`: método, `Future<String?>`.

