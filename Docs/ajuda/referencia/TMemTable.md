# TMemTable

Tabela em memória (registos em JSON ou postos em código), guardada num ficheiro com o FileName.

- Na paleta: página **Data**.
- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- No código, o componente `MemTable1` chama-se `memTable1`.

Palavras-chave: TMemTable, MemTable.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| JsonData | `jsonData` | texto | '' | Os registos iniciais, em JSON: uma lista de objetos, por ex. [{"nome": "Ana"}, {"nome": "Rui"}]. Em código: memTable1.setRows([...]). |
| FileName | `fileName` | texto | '' | O ficheiro JSON onde os registos ficam guardados, entre execuções da app. Só o nome (clientes.json) fica na pasta de dados da app (no Windows, %APPDATA%\<título da app>); também aceita um caminho completo. Ao abrir lê-se o ficheiro; enquanto não existir, começa-se pelo JsonData. Vazio = só em memória. Na web não há ficheiros. |
| FilterText | `filterText` | texto | '' | Só mostra os registos que têm este texto (sem diferença de maiúsculas nem de acentos). Vazio = todos. Em código, setFilter muda o texto e os campos onde se procura. |
| AutoSave | `autoSave` | True/False | True | Grava o FileName depois de cada Post e de cada Delete. Desligado, grava-se em código com saveToFile(). Não grava por cima de um ficheiro que não se leu (estragado, ou ainda a abrir). Um erro ao gravar vai para o OnError. |
| Active | `active` | True/False | True | Abre os dados quando o formulário aparece. Desligado, abre-se em código com open(). |

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void memTable1AfterOpen(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnAfterOpen | `onAfterOpen` | Acontece depois de abrir os dados (recordCount já diz quantos registos há). |
| OnAfterScroll | `onAfterScroll` | Acontece quando o registo atual muda (first, next, um toque na lista…). |
| OnAfterPost | `onAfterPost` | Acontece depois de gravar um registo (novo ou alterado). |
| OnAfterDelete | `onAfterDelete` | Acontece depois de apagar um registo. |
| OnError | `onError` | Acontece quando uma operação falha: lastError diz porquê. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `bof`: propriedade, `bool`.
- `cancel()`: método, `void`.
- `className`: propriedade, `String`. O nome da classe (TButton…).
- `close()`: método, `void`.
- `current`: propriedade, `TRecord?`.
- `delete()`: método, `Future<void>`. Apaga a linha dessa posição.
- `edit()`: método, `void`.
- `eof`: propriedade, `bool`.
- `fieldNames`: propriedade, `List<String>`.
- `fieldText(campo)`: método, `String`.
- `filePath`: propriedade, `String`.
- `filterFields`: propriedade, `List<String>`.
- `first()`: método, `void`.
- `index`: propriedade, `int`.
- `insert([valores])`: método, `void`. Insere numa posição.
- `last()`: método, `void`.
- `lastError`: propriedade, `Object?`.
- `moveTo(indice)`: método, `void`.
- `name`: propriedade, `String`. O nome dado no inspetor.
- `next()`: método, `void`.
- `open()`: método, `Future<void>`.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `post()`: método, `Future<void>`.
- `postAndMove(indice)`: método, `Future<bool>`. Grava a edição em curso e só depois vai ao registo (a contar de 0); devolve false, e fica onde está, se a gravação falhou. O moveTo, com uma edição em curso, cancela-a.
- `prior()`: método, `void`.
- `recNo`: propriedade, `int`.
- `recordCount`: propriedade, `int`.
- `refresh()`: método, `Future<void>`. Volta a desenhar a aplicação inteira.
- `rows`: propriedade, `List<TRecord>`.
- `saveToFile()`: método, `Future<void>`.
- `setRows(registos)`: método, `void`.
- `state`: propriedade, `TDataSetState`.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

