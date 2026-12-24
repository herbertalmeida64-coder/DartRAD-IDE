# Lists, data and images

Keywords: list, data, TListView, TListItem, items, API, JSON, internet, http, database, TBlocksView, TStringGrid, grid, table, image, picture, TImage, network, reorder, drag, search, filter, TDataSet, dataset, TMemTable, TDataSource, TDBEdit, TDBText, TDBCheckBox, TDBMemo, TDBComboBox, TDBLookupComboBox, TDBListView, TDBNavigator, REST, TRESTClient, TRESTRequest, Supabase, TSupabaseTable, data-aware, TCarousel, carousel, banner, TChart, chart, graph, bar, line, pie, TMapView, map, markers.

## TListView: lists that come from data

Fill `items` in code with `TListItem`:

```dart
void formCreate(TComponent sender) {
  listView1.items = [
    for (final a in avisos)
      TListItem(
        title: a.titulo,
        subtitle: a.resumo,
        icon: Icons.campaign_outlined,   // or imageUrl: a.capa
        trailing: a.data,                // small text on the right
        badge: a.novo ? 'New' : '',
        section: a.mes,                  // section header when it changes
        data: a,                         // your object, for OnItemClick
      ),
  ];
}

void listView1ItemClick(TComponent sender) {
  final a = listView1.selectedItem!.data as Aviso;
  TFormAviso(a).show();
}
```

- In a flowing container, the list is a column (the TScrollBox scrolls); with a fixed height, it scrolls by itself.
- **Reordering**: `Reorderable = True` allows dragging; in **OnReorder** the items are already in the new order
  (`reorderFrom`, `reorderTo`): save the order in your data.
- In the inspector, `Lines` gives fixed items (`Title;Subtitle`), useful for settings menus.

## Searching a list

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

With the data in a **TMemTable** (or another TDataSet), you do not need this code: a **TSearchBox** with
`FilterDataSet = memTable1` filters the table as you type, and `FilterFields` (one field per line) says where
to look (empty = all). In code: `memTable1.setFilter('lisboa', fields: ['cidade'])` and, to remove the filter,
`memTable1.setFilter('')`; the current text is in `filterText`.

## Data components (Data page)

As in Delphi: a **dataset** (TDataSet) holds the records and a current record; a **TDataSource**
connects it to the controls; the **DB** controls show and edit the current record without code.

| Component | What it is for |
|---|---|
| TMemTable | in-memory records: JsonData in the inspector or `setRows([...])` in code |
| TSupabaseTable | a Supabase table (reads, saves, deletes), with a TSupabaseConnection |
| TSupabaseStorage | uploads files to a Supabase bucket (uploadFile, uploadBytes), with the path, type and size checked |
| TDataSource | the link between the dataset and the controls (DataSet property) |
| TDBText, TDBEdit | the DataField field of the current record (TDBEdit also saves it) |
| TDBImage | displays a PNG or JPEG from a binary field (BLOB) |
| TDBRadioGroup | displays the `Items` labels and stores the `Values` codes or the option text |
| TDBDateEdit | picks an ISO date or DateTime from the calendar and stores `null` when cleared |
| TDBCheckBox, TDBMemo, TDBComboBox | the DataField field as a check box (`ValueChecked`), multi-line text or a list of options (`Items`); they save it |
| TDBLookupComboBox | picks from another table: shows the `ListField` of the `ListSource` and saves the `KeyField` in DataField (e.g. the city id) |
| TDBListView | a list with one item per record (TitleField, SubtitleField, ImageField, TrailingField); tapping an item changes the current record |
| TDBNavigator | first, previous, next, last, new, delete, edit, save, cancel, refresh buttons |
| TRESTClient, TRESTRequest | requests to a REST API; the response can fill a TMemTable |

Building a list-and-details screen without code:

1. Add a TMemTable and a TDataSource; on the DataSource, choose the MemTable in the DataSet property.
2. Add a TDBListView and a TDBEdit; on both, choose the DataSource in the DataSource property.
3. On the TDBListView, TitleField = `nome`; on the TDBEdit, DataField = `nome`.
4. In the MemTable's JsonData: `[{"nome": "Ana"}, {"nome": "Rui"}]`. Run: tapping the list changes what the
   DBEdit shows, and typing in the DBEdit changes the record.

In code, datasets work as in Delphi:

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

Tying a field to changing another component: OnAfterScroll fires every time the current record changes.
Errors (no network, server rules) go to OnError, with `lastError`; without OnError they throw an exception.

### Supabase

Add a TSupabaseConnection (the project's Url and AnonKey) and a TSupabaseTable with Connection, TableName and,
if you want, Select, Filter (`estado=eq.publicado`), OrderBy (`criado_em.desc`) and Limit. With Active on,
the records arrive when the form opens; `post()` saves (insert or update) and `delete()` deletes by the
PrimaryKey. The AnonKey is public: protect the tables with RLS rules in Supabase and never put the
service_role key in the application. For requests with a signed-in session, put the user's token in
`supabaseConnection1.accessToken`.

### REST APIs

A TRESTClient has the BaseUrl and the common headers; each TRESTRequest has Method, Resource
(`livros/{id}`), Params (`id=7`, one per line) and Body. `await restRequest1.execute()` makes the request; the
response is in `statusCode`, `content` and `json`. With DataSet (a TMemTable), the objects in the response
(or those in RootElement, e.g. `data.items`) become records, ready for a TDBListView. These
components use the optional **rest** unit (`http` package).

## Fetching data from the internet in code

DartRAD is Flutter: use any package. For HTTP, add `http` to `pubspec.yaml` (Project ▸ Get
packages) and:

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

Put the calls in a service in `lib/app/` (e.g. `AvisosApi`) instead of scattering them across the forms.

## TBlocksView: rich content

Articles and devotionals in blocks (`paragraph`, `heading`, `quote`, `list`, `image`), with the theme's colors
and font. In code: `blocksView1.blocks = <the JSON list from the API>`; in the inspector, `Lines` with `#`
(heading), `>` (quote) and `-` (list).

## TStringGrid: table

`stringGrid1.cell(c, r)` and `setCell(c, r, 'x')` (like Delphi's `Cells[c, r]`). In the inspector, `Rows` has
one line per row with the cells separated by `;`. `Editing = True` allows typing (OnChange).

## Carousel and charts

**TCarousel**: image slides that you swipe with a finger. In `Items`, one per line:
`https://exemplo.pt/retiro.jpg | Retiro 2026` (the caption after `|` is optional). With a TDataSource,
the slides come from the records (`ImageField`, `TitleField`). An `ItemExtent` smaller than the width lets
the next slide show; `AutoPlay` (seconds) advances by itself; `OnItemClick` tells you which one was tapped
(`itemIndex`, `selectedItem`).

**TChart**: a chart drawn by DartRAD, with no packages. `Kind`: bars (`ckBar`, `ckHorizontalBar`),
line (`ckLine`), area (`ckArea`) or pie (`ckPie`, `ckDonut`). The values come from `Values`
(`Janeiro=12`, one per line) or from a TDataSource (`LabelField`, `ValueField`): connected to a TMemTable
or a TSupabaseTable, the chart changes when the data changes.

## Map

**TMapView** (optional **map** unit: flutter_map and latlong2) shows an OpenStreetMap map with
markers: in `Markers`, `38.7223, -9.1393, Igreja` per line, or from a TDataSource
(`LatitudeField`, `LongitudeField`, `TitleField`). In code: `mapView1.moveTo(lat, lng, zoom: 15)` and
`mapView1.fitMarkers()`; `OnMarkerClick` (`selectedMarker`) and `OnMapClick` (`tapLatitude`,
`tapLongitude`). In the designer a sketch is shown, without going to the network.

The OpenStreetMap server only accepts light use and asks for the application's id (`UserAgentPackageName`).
For an application with many users, put in `TileUrl` the address of a map provider with a key
and the attribution it requires in `Attribution`.

## Images

**TImage**: `Picture` accepts `assets/…` (in the inspector, choosing a file copies it into the project's
assets) or `http…`; `Fit` (`ifCover`, `ifContain`…), `BorderRadius`. Images from the internet have the
loading and error states already drawn; in the designer they are not loaded (a placeholder shows the address)
and they appear when you run the app. Image in memory: `image1.bytes = await ficheiro.readBytes();`.

Protected images (signed URLs, headers): at startup,
`Application.resolveImageUrl = (url) async => await assinar(url);` and
`Application.imageHeaders = (url) => {'Authorization': 'Bearer $token'};` (never put keys in the `.rform`).

## Charts: stacked bars and gaps

- **Stacked bars** (`TChart`): series stack by sign. Positive values go up, negative values go down, and the legend shows
  what each bar is made of.
- **Gaps** (`EmptyAsGap`, 1.1): with the property on, an empty field in `Values` is a gap, not a zero. `Mar=` leaves a
  hole in March; in `Mar=12;` the first series is 12 and the second has the gap. Lines and areas break at that point, a
  missing bar has no segment or tooltip, and the legend leaves out the missing slices. A written `0` is still a value.

## Texts that follow the data

When a form changes, from the inside, an object or a list that it passes to another form and calls `setState`, the other
form updates its texts without being rebuilt, and what was typed in a field stays. You do not need to reopen the screen.
