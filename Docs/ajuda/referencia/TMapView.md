# TMapView

Mapa com marcadores (unidade opcional: flutter_map, OpenStreetMap).

- Na paleta: página **Additional**.
- Vive na unidade opcional **map** (`lib/rad/dartrad_map.dart`): ao gravar, o DartRAD acrescenta `flutter_map`, `latlong2` ao pubspec.yaml só nos projetos que o usam.
- No código, o componente `MapView1` chama-se `mapView1`.

Palavras-chave: TMapView, MapView.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| AlignSelf | `alignSelf` | TAlignSelf | asAuto | Dentro de uma linha ou coluna (TFlowPanel, TScrollBox), o alinhamento deste componente no outro sentido, à parte do AlignItems do contentor: numa coluna, asStart à esquerda, asCenter ao meio, asEnd à direita e asStretch à largura toda; numa linha, em cima, ao meio, em baixo ou à altura da linha (com AutoSize, a do filho mais alto). asAuto (a omissão) segue o AlignItems. Não conta numa Wrap, num painel com ContentWidth nem fora de um contentor que flui. |
| Flex | `flex` | número inteiro | 0 | Dentro de uma linha, ou de uma coluna com altura (TFlowPanel sem AutoSize), a parte do espaço que sobra que este componente leva, como o flex do Flexible e do Expanded do Flutter: dois filhos com 1 e 2 dividem o resto em terços. Ganha ao alClient. 0 (a omissão) = nenhuma parte. Numa coluna que cresce com o conteúdo (dentro de algo que rola) e com Wrap não conta. |
| FlexFit | `flexFit` | TFlexFit | ffTight | Com Flex: ffTight (a omissão) enche a parte toda, como o Expanded; ffLoose fica com o tamanho dele (Width ou Height), no máximo a parte, como o Flexible com fit solto. |
| WidthFactor | `widthFactor` | número | 0 | Dentro de uma linha ou coluna (TFlowPanel, TScrollBox), a largura como parte da que o contentor lhe dá, como o widthFactor do FractionallySizedBox do Flutter: 0.5 = metade, encostado ao início. 0 (a omissão) = a Width. Numa linha só conta com Flex (a parte que leva tem limite). |
| HeightFactor | `heightFactor` | número | 0 | Como o WidthFactor, para a altura (o heightFactor do FractionallySizedBox): numa coluna só conta com Flex; numa linha, é parte da altura da linha. 0 (a omissão) = a Height. |
| Slot | `slot` | texto | '' | Dentro de um TWidgetHost estruturado: o ramo que este componente preenche, um dos Slots do host (o argumento do widget de fora: 'title', 'leading'…; acabado em [] é uma lista, 'actions[]'). Vários filhos no mesmo ramo ficam em coluna, pela ordem. Vazio (a omissão): vai no child/children do host. |
| Color | `color` | cor | clDefault | Cor de fundo. clDefault usa a cor do tema. As cores do tema (clPrimary, clSurface, clSurfaceContainer…) seguem a cor principal do projeto e o modo claro/escuro. |
| AnimationDuration | `animationDuration` | número inteiro | 0 | Duração, em milissegundos, das mudanças que se animam, como o duration dos widgets Animated… do Flutter: a Opacity (o AnimatedOpacity) e, nos painéis, a cor, os cantos, o contorno, a sombra e a Margin (o AnimatedContainer). 0 = mudam de uma vez. No designer não se anima. O Visible e o Enabled não se animam. Dá-se no desenho: ligada ou desligada com a aplicação a correr, o controlo é refeito (um campo lá dentro perde o foco). Cada controlo com ela ganha uma camada de desenho: usa-a nos que mudam, não em todos. |
| AnimationCurve | `animationCurve` | TAnimationCurve | acLinear | A curva das animações do AnimationDuration (o curve dos widgets Animated…): acLinear (a omissão), acEase, acEaseIn, acEaseOut, acEaseInOut, acFastOutSlowIn, acDecelerate, acBounceOut, acElasticOut. |
| Latitude | `latitude` | número | 38.7223 | Latitude do centro do mapa ao abrir (por ex. 38.7223 em Lisboa). |
| Longitude | `longitude` | número | -9.1393 | Longitude do centro do mapa ao abrir (por ex. -9.1393 em Lisboa). |
| Zoom | `zoom` | número | 13 | Aproximação: 3 mostra um país, 13 uma cidade, 18 uma rua. |
| Markers | `markers` | TStrings | (vazio) | Um marcador por linha: latitude, longitude, título (por ex. 38.7223, -9.1393, Igreja). |
| DataSource | `dataSource` | TDataSource | null | O TDataSource que liga este controlo aos dados. |
| LatitudeField | `latitudeField` | texto | '' | Com DataSource: o campo com a latitude de cada marcador. |
| LongitudeField | `longitudeField` | texto | '' | Com DataSource: o campo com a longitude de cada marcador. |
| TitleField | `titleField` | texto | '' | Com DataSource: o campo com o título de cada marcador. |
| TileUrl | `tileUrl` | texto | 'https://tile.openstreetmap.org/{z}/{x}/{y}.png' | O endereço das imagens do mapa, com {z}, {x} e {y}. O OpenStreetMap só aceita uso leve: para uma aplicação com muitos utilizadores, usa um fornecedor de mapas com chave. |
| Attribution | `attribution` | texto | '© OpenStreetMap' | A atribuição que o fornecedor das imagens exige (no OpenStreetMap, © OpenStreetMap). |
| UserAgentPackageName | `userAgentPackageName` | texto | '' | O id da aplicação (por ex. pt.exemplo.app), enviado ao servidor das imagens, como o OpenStreetMap pede. |
| Interactive | `interactive` | True/False | True | Deixa arrastar e aproximar com os dedos. Desligado, o mapa fica fixo. |

Também tem as [propriedades comuns](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu (tamanho ao criar: 320 × 240).

Valores de `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (em código: `TAlignSelf.asAuto`).
Valores de `TFlexFit`: `ffTight`, `ffLoose` (em código: `TFlexFit.ffTight`).
Valores de `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (em código: `TAnimationCurve.acLinear`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void mapView1MarkerClick(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnMarkerClick | `onMarkerClick` | Acontece quando se toca num marcador: markerIndex e selectedMarker dizem qual. |
| OnMapClick | `onMapClick` | Acontece quando se toca no mapa fora dos marcadores: tapLatitude e tapLongitude dizem onde. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `click()`: método, `void`. Faz o mesmo que tocar no componente (corre o OnClick).
- `effectiveMarkers`: propriedade, `List<TMapMarker>`.
- `fitMarkers()`: método, `void`.
- `hide()`: método, `void`. Esconde o componente (visible = false).
- `markerIndex`: propriedade, `int`.
- `moveTo(latitude, longitude, {zoom})`: método, `void`.
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `selectedMarker`: propriedade, `TMapMarker?`.
- `setBounds(left, top, width, height)`: método, `void`. Muda posição e tamanho de uma vez.
- `show()`: método, `void`. Mostra o componente (visible = true). Num TForm: abre o formulário por cima do atual.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).
- `tapLatitude`: propriedade, `double`.
- `tapLongitude`: propriedade, `double`.

