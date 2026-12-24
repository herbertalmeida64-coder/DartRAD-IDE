// Copyright (c) 2026 VBC SoftSuite. Licensed under the MIT License (see LICENSE). DartRAD Runtime.
// SPDX-License-Identifier: MIT
// Licença MIT, também nas aplicações feitas com o DartRAD IDE (antes DartRAD Studio); ver LICENSE-RUNTIME.txt.
// =============================================================================
// Unidade opcional do DartRAD: MAPA (TMapView).
// Só entra nos projetos que usam o componente: ao gravar, o DartRAD copia este
// ficheiro para lib/rad/ e acrescenta os pacotes flutter_map e latlong2 ao
// pubspec.yaml.
// =============================================================================
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'dartrad.dart';

/// Um marcador do [TMapView].
class TMapMarker {
  const TMapMarker({required this.latitude, required this.longitude, this.title = '', this.data});
  final double latitude;
  final double longitude;
  final String title;

  /// O registo de onde veio (com DataSource), ou null.
  final Object? data;
}

/// Mapa (OpenStreetMap por omissão) com marcadores: a morada da igreja, os pontos de
/// recolha, as lojas. Os marcadores vêm dos Markers (`latitude, longitude, título`, um
/// por linha) ou de um TDataSource (LatitudeField, LongitudeField, TitleField).
///
///   mapView1.moveTo(38.7223, -9.1393, zoom: 15);
///   final m = mapView1.selectedMarker; // no OnMarkerClick
class TMapView extends TControl {
  TMapView() {
    _link = TDataLink(changed);
  }

  late final TDataLink _link;
  final MapController _map = MapController();
  bool _ready = false;

  @override
  String get className => 'TMapView';

  /// O centro do mapa ao abrir.
  double get latitude => getNum('latitude', 38.7223);
  set latitude(double v) => putProp('latitude', v);
  double get longitude => getNum('longitude', -9.1393);
  set longitude(double v) => putProp('longitude', v);

  /// Aproximação: 3 (país) … 13 (cidade) … 18 (rua).
  double get zoom => getNum('zoom', 13);
  set zoom(double v) => putProp('zoom', v);

  /// Um marcador por linha: `38.7223, -9.1393, Lisboa`.
  TStrings get markers => getStrings('markers');

  TDataSource? get dataSource => _link.dataSource;
  set dataSource(TDataSource? v) => _link.dataSource = v;

  String get latitudeField => getProp('latitudeField', '');
  set latitudeField(String v) => putProp('latitudeField', v);
  String get longitudeField => getProp('longitudeField', '');
  set longitudeField(String v) => putProp('longitudeField', v);
  String get titleField => getProp('titleField', '');
  set titleField(String v) => putProp('titleField', v);

  /// O endereço das imagens do mapa, com {z}, {x} e {y}. Por omissão o OpenStreetMap,
  /// que só aceita uso leve: para muitos utilizadores, usa um fornecedor com chave.
  String get tileUrl => getProp('tileUrl', 'https://tile.openstreetmap.org/{z}/{x}/{y}.png');
  set tileUrl(String v) => putProp('tileUrl', v);

  /// A atribuição exigida pelo fornecedor das imagens.
  String get attribution => getProp('attribution', '© OpenStreetMap');
  set attribution(String v) => putProp('attribution', v);

  /// O id da aplicação (por ex. com.exemplo.app), enviado ao servidor das imagens
  /// como o OpenStreetMap pede.
  String get userAgentPackageName => getProp('userAgentPackageName', '');
  set userAgentPackageName(String v) => putProp('userAgentPackageName', v);

  /// Deixa arrastar e aproximar com os dedos.
  bool get interactive => getProp('interactive', true);
  set interactive(bool v) => putProp('interactive', v);

  /// O marcador tocado (no OnMarkerClick).
  int markerIndex = -1;

  TMapMarker? get selectedMarker {
    final l = effectiveMarkers;
    return markerIndex >= 0 && markerIndex < l.length ? l[markerIndex] : null;
  }

  /// Acontece quando se toca num marcador: [markerIndex] e [selectedMarker] dizem qual.
  TNotifyEvent? onMarkerClick;

  /// Acontece quando se toca no mapa (fora dos marcadores): [tapLatitude], [tapLongitude].
  TNotifyEvent? onMapClick;
  double tapLatitude = 0, tapLongitude = 0;

  static double? _d(Object? v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}'.trim());

  /// Os marcadores: dos dados, se houver DataSource; senão, dos Markers.
  List<TMapMarker> get effectiveMarkers {
    final ds = _link.dataSet;
    if (ds != null && latitudeField.isNotEmpty && longitudeField.isNotEmpty) {
      return [
        for (final r in ds.rows)
          if (_d(r[latitudeField]) case final lat?)
            if (_d(r[longitudeField]) case final lng?)
              TMapMarker(
                latitude: lat,
                longitude: lng,
                title: titleField.isEmpty ? '' : '${r[titleField] ?? ''}',
                data: r,
              ),
      ];
    }
    return [
      for (final l in markers.items)
        if (l.split(',') case [final a, final b, ...final rest])
          if (_d(a) case final lat?)
            if (_d(b) case final lng?) TMapMarker(latitude: lat, longitude: lng, title: rest.join(',').trim()),
    ];
  }

  /// Leva o mapa até um ponto (e muda a aproximação, se [zoom] vier).
  void moveTo(double latitude, double longitude, {double? zoom}) {
    this.latitude = latitude;
    this.longitude = longitude;
    if (zoom != null) this.zoom = zoom;
    if (_ready) _map.move(LatLng(latitude, longitude), this.zoom);
  }

  /// Enquadra todos os marcadores.
  void fitMarkers() {
    final l = effectiveMarkers;
    if (!_ready || l.isEmpty) return;
    if (l.length == 1) return moveTo(l.first.latitude, l.first.longitude);
    _map.fitCamera(
      CameraFit.coordinates(
        coordinates: [for (final m in l) LatLng(m.latitude, m.longitude)],
        padding: const EdgeInsets.all(40),
      ),
    );
  }

  @override
  Widget createWidget(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final ms = effectiveMarkers;
    // No designer não se vão buscar imagens à rede: um esboço com o centro e os marcadores.
    if (RadDesign.maybeOf(context) != null) {
      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFFE8EEE4),
          border: Border.all(color: s.outlineVariant),
        ),
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _MapSketch(s.outlineVariant))),
            Center(child: Icon(Icons.location_on, color: s.primary, size: 36)),
            Positioned(
              left: 6,
              bottom: 4,
              child: Text(
                '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)} · zoom ${zoom.toStringAsFixed(0)}'
                '${ms.isEmpty ? '' : ' · ${ms.length} marcador${ms.length == 1 ? '' : 'es'}'}',
                style: textStyle.copyWith(fontSize: 11, color: s.onSurfaceVariant),
              ),
            ),
          ],
        ),
      );
    }
    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter: LatLng(latitude, longitude),
        initialZoom: zoom,
        interactionOptions: InteractionOptions(flags: interactive ? InteractiveFlag.all : InteractiveFlag.none),
        onMapReady: () => _ready = true,
        onTap: (_, p) {
          tapLatitude = p.latitude;
          tapLongitude = p.longitude;
          onMapClick?.call(this);
        },
      ),
      children: [
        TileLayer(
          urlTemplate: tileUrl,
          userAgentPackageName: userAgentPackageName.isEmpty ? 'com.example.app' : userAgentPackageName,
        ),
        MarkerLayer(
          markers: [
            for (var i = 0; i < ms.length; i++)
              Marker(
                point: LatLng(ms[i].latitude, ms[i].longitude),
                width: 40,
                height: 40,
                alignment: Alignment.topCenter,
                child: GestureDetector(
                  onTap: () {
                    markerIndex = i;
                    onMarkerClick?.call(this);
                  },
                  child: Tooltip(
                    message: ms[i].title,
                    child: Icon(Icons.location_on, color: s.primary, size: 40),
                  ),
                ),
              ),
          ],
        ),
        if (attribution.isNotEmpty) SimpleAttributionLayer(builder: (_) => Text(attribution)),
      ],
    );
  }
}

class _MapSketch extends CustomPainter {
  const _MapSketch(this.line);
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = line
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (var y = 0.0; y < size.height; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
    final road = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..strokeWidth = 6;
    canvas.drawLine(Offset(0, size.height * .62), Offset(size.width, size.height * .38), road);
    canvas.drawLine(Offset(size.width * .3, 0), Offset(size.width * .45, size.height), road);
  }

  @override
  bool shouldRepaint(_MapSketch o) => o.line != line;
}
