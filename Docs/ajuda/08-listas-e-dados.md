# Listas, dados e imagens

Palavras-chave: lista, dados, TListView, TListItem, itens, API, JSON, internet, http, base de dados, TBlocksView, TStringGrid, grelha, tabela, imagem, TImage, rede, reordenar, arrastar, pesquisa, filtro, TDataSet, TMemTable, TDataSource, TDBEdit, TDBText, TDBCheckBox, TDBMemo, TDBComboBox, TDBLookupComboBox, TDBListView, TDBNavigator, REST, TRESTClient, TRESTRequest, Supabase, TSupabaseTable, data-aware, TCarousel, carrossel, banner, TChart, gráfico, barras, linhas, circular, TMapView, mapa, marcadores.

## TListView: listas que vêm de dados

Preenche `items` em código com `TListItem`:

```dart
void formCreate(TComponent sender) {
  listView1.items = [
    for (final a in avisos)
      TListItem(
        title: a.titulo,
        subtitle: a.resumo,
        icon: Icons.campaign_outlined,   // ou imageUrl: a.capa
        trailing: a.data,                // texto pequeno à direita
        badge: a.novo ? 'Novo' : '',
        section: a.mes,                  // cabeçalho de secção quando muda
        data: a,                         // o teu objeto, para o OnItemClick
      ),
  ];
}

void listView1ItemClick(TComponent sender) {
  final a = listView1.selectedItem!.data as Aviso;
  TFormAviso(a).show();
}
```

- Num contentor que flui, a lista é uma coluna (o TScrollBox desliza); com altura fixa, desliza sozinha.
- **Reordenar**: `Reorderable = True` deixa arrastar; no **OnReorder** os itens já estão na ordem nova
  (`reorderFrom`, `reorderTo`): grava a ordem nos teus dados.
- No inspetor, `Lines` dá itens fixos (`Título;Subtítulo`), úteis para menus de definições.

## Pesquisa numa lista

```dart
List<Aviso> _todos = [];

void editPesquisaChange(TComponent sender) {
  final q = editPesquisa.text.toLowerCase();
  listView1.items = [
    for (final a in _todos)
      if (a.titulo.toLowerCase().contains(q)) TListItem(title: a.titulo, data: a),
  ];
}
```

Com os dados num **TMemTable** (ou outro TDataSet), não precisas deste código: um **TSearchBox** com
`FilterDataSet = memTable1` filtra a tabela enquanto se escreve, e `FilterFields` (um campo por linha) diz
onde procurar (vazio = todos). Em código: `memTable1.setFilter('lisboa', fields: ['cidade'])` e, para tirar
o filtro, `memTable1.setFilter('')`; o texto atual fica em `filterText`.

## Componentes de dados (página Data)

Como no Delphi: um **conjunto de dados** (TDataSet) tem os registos e um registo atual; um **TDataSource**
liga-o aos controlos; os controlos **DB** mostram e editam o registo atual sem código.

| Componente | Para quê |
|---|---|
| TMemTable | registos em memória: JsonData no inspetor ou `setRows([...])` em código |
| TSupabaseTable | uma tabela do Supabase (lê, grava, apaga), com uma TSupabaseConnection |
| TSupabaseStorage | envia ficheiros para um bucket do Supabase (uploadFile, uploadBytes), com o caminho, o tipo e o tamanho conferidos |
| TDataSource | a ligação entre o conjunto de dados e os controlos (propriedade DataSet) |
| TDBText, TDBEdit | o campo DataField do registo atual (o TDBEdit também o grava) |
| TDBImage | mostra uma imagem PNG ou JPEG de um campo binário (BLOB) |
| TDBRadioGroup | mostra os rótulos de `Items` e grava os códigos de `Values` ou o texto da opção |
| TDBDateEdit | escolhe uma data ISO ou DateTime no calendário e grava `null` ao limpar |
| TDBCheckBox, TDBMemo, TDBComboBox | o campo DataField como caixa de verificação (`ValueChecked`), texto de várias linhas ou lista de opções (`Items`); gravam-no |
| TDBLookupComboBox | escolhe de outra tabela: mostra o `ListField` do `ListSource` e grava o `KeyField` em DataField (por ex. o id da cidade) |
| TDBListView | uma lista com um item por registo (TitleField, SubtitleField, ImageField, TrailingField); tocar num item muda o registo atual |
| TDBNavigator | botões primeiro, anterior, seguinte, último, novo, apagar, editar, gravar, cancelar, ler de novo |
| TRESTClient, TRESTRequest | pedidos a uma API REST; a resposta pode encher um TMemTable |

Montar um ecrã de lista e detalhe sem código:

1. Põe um TMemTable e um TDataSource; no DataSource, escolhe o MemTable na propriedade DataSet.
2. Põe um TDBListView e um TDBEdit; nos dois, escolhe o DataSource na propriedade DataSource.
3. No TDBListView, TitleField = `nome`; no TDBEdit, DataField = `nome`.
4. No JsonData do MemTable: `[{"nome": "Ana"}, {"nome": "Rui"}]`. Corre: tocar na lista muda o que o
   DBEdit mostra, e escrever no DBEdit altera o registo.

Em código, os conjuntos de dados funcionam como no Delphi:

```dart
memTable1.first();
while (true) {
  total += memTable1['valor'] as num;
  if (memTable1.eof) break;
  memTable1.next();
}
memTable1.insert({'nome': 'Novo'});
await memTable1.post();
```

Ligar um campo a mudar outro componente: OnAfterScroll acontece sempre que o registo atual muda.
Erros (sem rede, regras do servidor) vão para OnError, com `lastError`; sem OnError lançam uma exceção.

### Supabase

Põe uma TSupabaseConnection (Url e AnonKey do projeto) e uma TSupabaseTable com Connection, TableName e,
se quiseres, Select, Filter (`estado=eq.publicado`), OrderBy (`criado_em.desc`) e Limit. Com Active ligado,
os registos chegam quando o formulário abre; `post()` grava (insert ou update) e `delete()` apaga pela
PrimaryKey. A AnonKey é pública: protege as tabelas com regras RLS no Supabase e nunca ponhas a chave
service_role na aplicação. Para pedidos com sessão iniciada, põe o token do utilizador em
`supabaseConnection1.accessToken`.

### APIs REST

Um TRESTClient tem o BaseUrl e os cabeçalhos comuns; cada TRESTRequest tem Method, Resource
(`livros/{id}`), Params (`id=7`, um por linha) e Body. `await restRequest1.execute()` faz o pedido; a
resposta fica em `statusCode`, `content` e `json`. Com DataSet (um TMemTable), os objetos da resposta
(ou os de RootElement, por ex. `data.items`) passam a registos, prontos para um TDBListView. Estes
componentes usam a unidade opcional **rest** (pacote `http`).

## Ir buscar dados à internet em código

O DartRAD é Flutter: usa qualquer pacote. Para HTTP, acrescenta `http` ao `pubspec.yaml` (Projeto ▸ Obter
pacotes) e:

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;

Future<void> formCreate(TComponent sender) async {
  final r = await http.get(Uri.parse('https://exemplo.org/api/avisos'));
  if (!mounted) return;
  final lista = jsonDecode(r.body) as List;
  listView1.items = [for (final j in lista) TListItem(title: j['titulo'] as String, data: j)];
}
```

Põe as chamadas num serviço em `lib/app/` (por ex. `AvisosApi`) em vez de as espalhar pelos formulários.

## TBlocksView: conteúdo rico

Artigos e devocionais em blocos (`paragraph`, `heading`, `quote`, `list`, `image`), com as cores e a letra do
tema. Em código: `blocksView1.blocks = <a lista JSON da API>`; no inspetor, `Lines` com `#` (título), `>`
(citação) e `-` (lista).

## TStringGrid: tabela

`stringGrid1.cell(c, r)` e `setCell(c, r, 'x')` (como `Cells[c, r]` do Delphi). No inspetor, `Rows` tem uma
linha por fila com as células separadas por `;`. `Editing = True` deixa escrever (OnChange).

## Carrossel e gráficos

**TCarousel**: slides de imagens que deslizam com o dedo. Nos `Items`, uma por linha:
`https://exemplo.pt/retiro.jpg | Retiro 2026` (a legenda depois de `|` é opcional). Com um TDataSource,
os slides vêm dos registos (`ImageField`, `TitleField`). `ItemExtent` menor que a largura deixa ver o
slide seguinte; `AutoPlay` (segundos) avança sozinho; `OnItemClick` diz qual foi tocado (`itemIndex`,
`selectedItem`).

**TChart**: gráfico desenhado pelo DartRAD, sem pacotes. `Kind`: barras (`ckBar`, `ckHorizontalBar`),
linha (`ckLine`), área (`ckArea`) ou circular (`ckPie`, `ckDonut`). Os valores vêm dos `Values`
(`Janeiro=12`, um por linha) ou de um TDataSource (`LabelField`, `ValueField`): ligado a um TMemTable
ou a uma TSupabaseTable, o gráfico muda quando os dados mudam.

## Mapa

**TMapView** (unidade opcional **map**: flutter_map e latlong2) mostra um mapa do OpenStreetMap com
marcadores: nos `Markers`, `38.7223, -9.1393, Igreja` por linha, ou de um TDataSource
(`LatitudeField`, `LongitudeField`, `TitleField`). Em código: `mapView1.moveTo(lat, lng, zoom: 15)` e
`mapView1.fitMarkers()`; `OnMarkerClick` (`selectedMarker`) e `OnMapClick` (`tapLatitude`,
`tapLongitude`). No designer aparece um esboço, sem ir à rede.

O servidor do OpenStreetMap só aceita uso leve e pede o id da aplicação (`UserAgentPackageName`). Para
uma aplicação com muitos utilizadores, põe em `TileUrl` o endereço de um fornecedor de mapas com chave
e a atribuição que ele exige em `Attribution`.

## Imagens

**TImage**: `Picture` aceita `assets/…` (no inspetor, escolher um ficheiro copia-o para os assets do projeto) ou
`http…`; `Fit` (`ifCover`, `ifContain`…), `BorderRadius`. Imagens da internet têm a espera e o erro já
desenhados; no designer não se carregam (fica um espaço reservado com o endereço) e aparecem ao executar.
Imagem em memória: `image1.bytes = await ficheiro.readBytes();`.

Imagens protegidas (URLs assinados, cabeçalhos): no arranque,
`Application.resolveImageUrl = (url) async => await assinar(url);` e
`Application.imageHeaders = (url) => {'Authorization': 'Bearer $token'};` (nunca ponhas chaves no `.rform`).

## Gráficos: barras empilhadas e lacunas

- **Barras empilhadas** (`TChart`): as séries empilham-se pelo sinal. Os valores positivos sobem, os negativos descem, e a
  legenda mostra de que é feita cada barra.
- **Lacunas** (`EmptyAsGap`, 1.1): com a propriedade ligada, um campo vazio em `Values` é uma lacuna e não um zero. Com
  `Mar=` fica um buraco em março; em `Mar=12;` a primeira série vale 12 e a segunda tem a lacuna. As linhas e as áreas
  interrompem-se nesse ponto, uma barra em falta não tem segmento nem dica, e a legenda não mostra as fatias em falta.
  Um `0` escrito continua a ser um valor.

## Textos que acompanham os dados

Quando um formulário muda por dentro um objeto ou uma lista que passa a outro e chama `setState`, o outro formulário
atualiza os textos sem ser recriado, e o que se escreveu num campo fica. Não é preciso voltar a abrir o ecrã.
