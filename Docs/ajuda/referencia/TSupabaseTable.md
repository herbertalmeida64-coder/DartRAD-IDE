# TSupabaseTable

Tabela do Supabase como conjunto de dados (ler, gravar, apagar).

- Na paleta: página **Data**.
- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- Vive na unidade opcional **rest** (`lib/rad/dartrad_rest.dart`): ao gravar, o DartRAD acrescenta `http` ao pubspec.yaml só nos projetos que o usam.
- No código, o componente `SupabaseTable1` chama-se `supabaseTable1`.

Palavras-chave: TSupabaseTable, SupabaseTable.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Connection | `connection` | TSupabaseConnection | null | A TSupabaseConnection com o endereço e a chave do projeto. |
| TableName | `tableName` | texto | '' | O nome da tabela (ou vista) no Supabase. |
| Select | `select` | texto | '*' | As colunas a ler: * para todas, ou por ex. id,titulo,autor(nome). |
| Filter | `filter` | texto | '' | Filtros do PostgREST separados por &, por ex. estado=eq.publicado&ano=gte.2020. |
| OrderBy | `orderBy` | texto | '' | A ordem, por ex. criado_em.desc ou nome.asc,id.asc. |
| Limit | `limit` | número inteiro | 0 | Quantos registos ler no máximo (0 = sem limite). |
| Offset | `offset` | número inteiro | 0 | Quantos registos saltar antes de ler (0 = desde o princípio). Com o Limit é o princípio da página: em código, nextPage, prevPage e firstPage andam por páginas. |
| PrimaryKey | `primaryKey` | texto | 'id' | A coluna que identifica cada registo, para gravar e apagar (normalmente id). |
| FilterText | `filterText` | texto | '' | Só mostra os registos que têm este texto (sem diferença de maiúsculas nem de acentos). Vazio = todos. Em código, setFilter muda o texto e os campos onde se procura. |
| Active | `active` | True/False | True | Abre os dados quando o formulário aparece. Desligado, abre-se em código com open(). |

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void supabaseTable1AfterOpen(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnAfterOpen | `onAfterOpen` | Acontece depois de abrir os dados (recordCount já diz quantos registos há). |
| OnAfterScroll | `onAfterScroll` | Acontece quando o registo atual muda (first, next, um toque na lista…). |
| OnAfterPost | `onAfterPost` | Acontece depois de gravar um registo (novo ou alterado). |
| OnAfterDelete | `onAfterDelete` | Acontece depois de apagar um registo. |
| OnError | `onError` | Acontece quando um pedido ao Supabase falha (sem rede, regras RLS…): lastError diz porquê. |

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
- `filterFields`: propriedade, `List<String>`.
- `first()`: método, `void`.
- `firstPage()`: método, `Future<void>`.
- `hasNextPage`: propriedade, `bool`.
- `index`: propriedade, `int`.
- `insert([valores])`: método, `void`. Insere numa posição.
- `last()`: método, `void`.
- `lastError`: propriedade, `Object?`.
- `moveTo(indice)`: método, `void`.
- `name`: propriedade, `String`. O nome dado no inspetor.
- `next()`: método, `void`.
- `nextPage()`: método, `Future<void>`.
- `open()`: método, `Future<void>`.
- `page`: propriedade, `int`.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `post()`: método, `Future<void>`.
- `postAndMove(indice)`: método, `Future<bool>`. Grava a edição em curso e só depois vai ao registo (a contar de 0); devolve false, e fica onde está, se a gravação falhou. O moveTo, com uma edição em curso, cancela-a.
- `prevPage()`: método, `Future<void>`.
- `prior()`: método, `void`.
- `recNo`: propriedade, `int`.
- `recordCount`: propriedade, `int`.
- `refresh()`: método, `Future<void>`. Volta a desenhar a aplicação inteira.
- `rows`: propriedade, `List<TRecord>`.
- `setRows(registos)`: método, `void`.
- `state`: propriedade, `TDataSetState`.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

