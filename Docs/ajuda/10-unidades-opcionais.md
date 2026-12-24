# Unidades opcionais (som, ficheiros, gravação)

Palavras-chave: ficheiros da app, assets, TAssets, adicionar ficheiro, json, unidade opcional, pacote, pub.dev, pubspec, dependência, just_audio, file_picker, record, TAudioPlayer, TOpenDialog, TAudioRecorder, TRESTRequest, TSupabaseTable, REST, Supabase, TMapView, mapa, flutter_map, TWindowTitle, ffi, visuals, TActivityIndicator, TRichLabel, TDivider, indicador de atividade, texto formatado, divisória, inputs, TRadioButton, TNumberBox, TSearchBox, botão de opção, número, pesquisa, dialogs, TDialog, TBottomSheet, caixa de diálogo, folha, TSaveDialog, guardar ficheiro, TSelectDirectoryDialog, escolher pasta, tree, TTreeView, árvore, dbcontrols, TDBCheckBox, TDBMemo, TDBComboBox, TDBLookupComboBox, som, música, abrir ficheiro, microfone.

Alguns componentes precisam de um pacote do pub.dev. Para não pesarem em todos os projetos, vivem numa
**unidade opcional**: ao gravar, o DartRAD copia-a para `lib/rad/` e acrescenta o pacote às `dependencies` do
`pubspec.yaml` **só** nos projetos que usam o componente; o código gerado importa-a só nos formulários que o
usam. Não tens de fazer nada além de pôr o componente no formulário.

| Unidade | Componentes | Pacote |
|---|---|---|
| audio | TAudioPlayer | just_audio, just_audio_windows (no Windows: o leitor do próprio sistema) |
| files | TOpenDialog, TSaveDialog, TSelectDirectoryDialog | file_picker |
| recorder | TAudioRecorder | record |
| rest | TRESTClient, TRESTRequest, TSupabaseConnection, TSupabaseTable, TSupabaseStorage | http |
| map | TMapView | flutter_map, latlong2 |
| links | TLinks | url_launcher, share_plus |
| window | TWindowTitle | ffi |
| visuals | TActivityIndicator, TRichLabel, TDivider | nenhum (só o Flutter) |
| inputs | TRadioButton, TNumberBox, TSearchBox, TRichEdit, TBlocksEditor, TSecretEdit | nenhum (só o Flutter) |
| dialogs | TDialog, TBottomSheet | nenhum (só o Flutter) |
| tree | TTreeView | nenhum (só o Flutter) |
| dbcontrols | TDBCheckBox, TDBMemo, TDBComboBox, TDBLookupComboBox, TEditableRows, TDBImage, TDBRadioGroup, TDBDateEdit | nenhum (só o Flutter) |

## TAudioPlayer (som)

Leitor com tocar/pausa, ↺/↻ (`SkipSeconds`), barra de posição e velocidade. `Url`, `Title`, `AutoPlay`. Em
código: `play()`, `pause()`, `seek(Duration(...))`, `resolveUrl` (para URLs assinados), `headers`. Evento
**OnStateChange** (`state`, `position`, `duration`).

No Windows toca pelo leitor do próprio sistema (just_audio_windows): MP3, M4A/AAC e Ogg/Vorbis provados.
No Windows N (sem os codecs de multimédia) não foi verificado. O `Url` só aceita `https`, `http` com
anfitrião e `asset:///` (os ficheiros locais e os caminhos de rede não tocam). Na consola de depuração o
plugin escreve "Error accessing BufferingProgress" a cada som: é dele e não muda nada.

## Ficheiros da app (áudio, dados, documentos)

**Projeto ▸ Adicionar ficheiro à app…** copia um ficheiro para a pasta do projeto e junta-o à lista da app.
Escolhes a pasta (Áudio, Dados ou Documentos) e o diálogo mostra o **nome final**, `assets/<pasta>/<nome>`, antes
de copiar. O nome fica só com letras, dígitos, `.`, `_` e `-` (o resto passa a `_`), até 64 caracteres. Nada é
apagado nem substituído: se já existe um ficheiro com esse nome (mesmo com outras maiúsculas), não copia.

| Pasta | Extensões | Teto por ficheiro |
|---|---|---|
| Áudio | mp3, wav, ogg, m4a | 25 MB |
| Dados | json, txt, csv, md | 5 MB |
| Documentos | md, txt, csv, json | 5 MB |

No máximo 200 ficheiros e 100 MB no total. Ao gravar, o DartRAD escreve a lista no `pubspec.yaml`, numa secção
marcada (não a edites à mão). Se apagas um ficheiro fora do IDE, ao abrir o projeto ele sai da lista e o IDE avisa.

- **Som:** põe no `Url` do `TAudioPlayer` o endereço `asset:///assets/audio/hino.mp3`.
- **Texto e dados em código:** `await TAssets.text('assets/data/horarios.json')` devolve o texto (utf-8) e
  `await TAssets.bytes('assets/audio/hino.mp3')` os bytes. Só servem ficheiros da lista da app; qualquer outro
  caminho dá «Ficheiro não declarado na app.». O arranque gerado chama `TAssets.declare` com a lista do projeto;
  quem chama `TAssets.declare` no próprio código alarga a lista por sua conta e risco.

As fontes ainda não entram por aqui.

## TOpenDialog (abrir ficheiros)

Não visual. `Filter` (`jpg;png;pdf`), `Title`, `Multiple`.

```dart
Future<void> btnAnexarClick(TComponent sender) async {
  if (await openDialog1.execute()) {
    final f = openDialog1.files.first;    // name, extension, size
    imgPreview.bytes = await f.readBytes();
  }
}
```

**TSaveDialog** grava os bytes que a app lhe dá: `await saveDialog1.execute(bytes)` (ou `saveText('…')`
para texto), com `FileName` como nome sugerido e `DefaultExt` para a extensão; depois de gravar, `path` tem o
ficheiro escolhido. **TSelectDirectoryDialog** escolhe uma pasta: `await selectDirectoryDialog1.execute()` e
o caminho fica em `path` (na web não existe). Se a caixa falhar, `lastError` diz porquê.

## TLinks (abrir links e partilhar)

Não visual. Põe um no formulário para o projeto levar a unidade; ao gravar entram os pacotes e, no
`AndroidManifest.xml`, um bloco `<queries>` marcado (o `openUrl` abre sem ele; serve a quem chamar o
`canLaunchUrl` do url_launcher, que no Android 11+ só vê as apps declaradas lá).

```dart
Future<void> btnComoChegarClick(TComponent sender) async {
  if (!await links1.openUrl('https://maps.google.com/?q=Santo+Tirso')) {
    showSnackBar('Não foi possível abrir o mapa.');
  }
}

Future<void> btnPartilharClick(TComponent sender) async {
  final r = await links1.share('Culto de domingo às 10:30', subject: 'Igreja');
  if (!r.opened) showSnackBar('Não foi possível partilhar.');   // srDismissed não é falha
}
```

`openUrl` só abre os esquemas de `Application.urlSchemes`: por omissão `https`, `mailto`, `tel` e `geo`. Outros,
como `whatsapp`, pedem-se no arranque: `Application.urlSchemes = {...Application.defaultUrlSchemes, 'whatsapp'};`.
O `http` vai sem cifra: só para a rede local. Os esquemas que correm código ou abrem ficheiros (`javascript`,
`file`, `data`, `intent`…) nunca abrem, mesmo que estejam na lista. O `openUrl` só valida o esquema: se o
endereço vem de um servidor ou do utilizador, confere também o anfitrião. Nenhum dos dois lança exceções.

## TAudioRecorder (gravar som)

Não visual. Grava AAC (.m4a). `start()` (devolve false se não houver microfone ou autorização), `pause()`,
`resume()`, `stop()` (devolve o caminho do ficheiro), `cancel()`; `elapsed` e `level` (nível do som);
`MaxSeconds`, `BitRate`, `Mono`. Eventos **OnTick** (4 vezes por segundo) e **OnStateChange**.

No Android, a gravação precisa da autorização do microfone no `AndroidManifest.xml`
(`<uses-permission android:name="android.permission.RECORD_AUDIO"/>`).

## Unidades sem pacotes (visuals, inputs, dialogs)

A unidade **visuals** não acrescenta nada ao `pubspec.yaml`: só se copia para `lib/rad/` quando o
formulário tem um dos seus componentes. **TActivityIndicator** é o círculo que roda (ou mostra a
percentagem com `Position` de 0 a 100); **TRichLabel** mostra texto com trechos a negrito, itálico, cor e
ligações (`Spans`, um trecho por linha, e o evento **OnLinkClick**); **TDivider** é uma linha horizontal ou
vertical, com legenda opcional. Os pormenores estão na referência de cada um.

O endereço que o **OnLinkClick** recebe (`linkUrl`) vem do `Spans` do projeto. Para o abrir, usa o
`openUrl` do **TLinks** (`await links1.openUrl(richLabel1.linkUrl)`), que já recusa os esquemas perigosos
(`javascript:`, `file:`, `data:`…), em vez de chamar o sistema diretamente.

A unidade **inputs** junta três campos. **TRadioButton** é um botão de opção solto: os do formulário com o
mesmo `GroupName` são exclusivos (vazio = os do mesmo pai), e marcar um dispara o **OnChange** dos dois que
mudam. **TNumberBox** é a caixa de número com − e +, presa entre `MinValue` e `MaxValue`, com `Mode`
(inteiro, decimal ou moeda), `Prefix` e `Suffix`. **TSearchBox** é a caixa de pesquisa: o **OnSearch** corre
depois de `SearchDelay` milissegundos sem teclas, e com `FilterDataSet` filtra sozinha um TMemTable (veja
[Listas e dados](08-listas-e-dados.md)).

A unidade **dialogs** traz o **TDialog** e o **TBottomSheet**. Desenham-se no formulário como um painel (os
filhos são o conteúdo), não aparecem no ecrã por si e abrem em código:

```dart
final i = await dialog1.showModal();        // o índice do botão em Buttons, ou null se se fechou fora
final r = await bottomSheet1.showModal();   // o que se passou ao bottomSheet1.close(...), ou null
```

No TBottomSheet, `SheetHeightFactor` é a fração do ecrã que a folha ocupa (0 a 1); com 0 (a omissão) fica
com a altura do conteúdo e o `Draggable` não conta. Para uma folha que se arrasta para crescer, dá-lhe um
valor como 0.5.

A unidade **tree** traz o **TTreeView**: os nós escrevem-se em `Items`, uma linha por nó e dois espaços de
recuo por nível, ou em código com `nodes` e `addNode`. O **OnChange** corre quando muda o nó selecionado
(`selectedNode`), o **OnNodeClick** ao tocar num nó e o **OnCheck** ao marcá-lo.

A unidade **dbcontrols** inclui controlos para imagens, opções e datas. Tal como o TDBEdit,
ligam-se ao registo por `DataSource` e `DataField`. Consulte
[Listas e dados](08-listas-e-dados.md).

## Outros pacotes

Qualquer pacote do pub.dev funciona num projeto DartRAD: acrescenta-o ao `pubspec.yaml`, Projeto ▸ Obter
pacotes, e importa-o na unidade. Se o pacote tiver um widget (mapa, leitor de PDF, vídeo), mostra-o com um
**TWidgetHost**.
