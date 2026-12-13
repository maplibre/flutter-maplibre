import 'package:go_router/go_router.dart';
import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// The four declarative annotation layers: markers, circles, polylines and
/// polygons. A tap on the map adds to one of them.
///
/// The `type` URL parameter (`marker`, `circle`, `polyline`, `polygon`)
/// shows only that layer.
@immutable
class AnnotationLayersPage extends StatefulWidget {
  const AnnotationLayersPage({super.key});

  @override
  State<AnnotationLayersPage> createState() => _AnnotationLayersPageState();
}

enum _Type { marker, circle, polyline, polygon }

class _AnnotationLayersPageState extends State<AnnotationLayersPage> {
  Set<_Type> _visible = {..._Type.values};
  _Type _tapAdds = .marker;

  /// Whether the page read the type of its URL.
  var _readType = false;

  final _markers = <Feature<Point>>[
    const Feature(
      geometry: Point(Geographic(lon: 9.1732, lat: 47.6779)),
      properties: {'name': 'Konstanz'},
    ),
    const Feature(
      geometry: Point(Geographic(lon: 9.4797, lat: 47.6505)),
      properties: {'name': 'Friedrichshafen'},
    ),
    const Feature(
      geometry: Point(Geographic(lon: 9.7471, lat: 47.5031)),
      properties: {'name': 'Bregenz'},
    ),
    const Feature(
      geometry: Point(Geographic(lon: 9.6847, lat: 47.5460)),
      properties: {'name': 'Lindau'},
    ),
  ];

  final _circles = <Feature<Point>>[
    const Feature(geometry: Point(Geographic(lon: 9, lat: 47.85))),
    const Feature(geometry: Point(Geographic(lon: 9.25, lat: 47.95))),
    const Feature(geometry: Point(Geographic(lon: 9.55, lat: 47.85))),
  ];

  var _polyline = <Geographic>[
    const Geographic(lon: 8.86, lat: 47.70),
    const Geographic(lon: 9.03, lat: 47.74),
    const Geographic(lon: 9.18, lat: 47.68),
    const Geographic(lon: 9.40, lat: 47.62),
    const Geographic(lon: 9.60, lat: 47.56),
  ];

  var _polygon = <Geographic>[
    const Geographic(lon: 9.65, lat: 47.70),
    const Geographic(lon: 9.95, lat: 47.72),
    const Geographic(lon: 10, lat: 47.55),
    const Geographic(lon: 9.80, lat: 47.45),
    const Geographic(lon: 9.65, lat: 47.70),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Only once: the URL changes again when the app leaves the page.
    if (_readType) return;
    _readType = true;
    final type = switch (GoRouterState.of(context)
        .uri
        .queryParameters['type']) {
      'marker' => _Type.marker,
      'circle' => _Type.circle,
      'polyline' => _Type.polyline,
      'polygon' => _Type.polygon,
      _ => null,
    };
    _visible = type == null ? {..._Type.values} : {type};
    _tapAdds = type ?? _Type.marker;
  }

  @override
  Widget build(BuildContext context) {
    return ExampleScaffold(
      info: const Text(
        'Annotation layers are declarative: the map shows the features of '
        'the layers in MapLibreMap.layers, and a new list updates it. Tap '
        'the map to add to a layer.',
      ),
      options: [
        const OptionHeading('Layers'),
        for (final type in _Type.values)
          OptionSwitch(
            label: _labelOf(type),
            value: _visible.contains(type),
            onChanged: (value) => setState(
              () => value ? _visible.add(type) : _visible.remove(type),
            ),
          ),
        OptionChoice<_Type>(
          label: 'A tap adds',
          values: {for (final type in _Type.values) type: _labelOf(type)},
          selected: _tapAdds,
          onChanged: (value) => setState(() {
            _tapAdds = value;
            _visible.add(value);
          }),
        ),
      ],
      body: MapLibreMap(
        options: const MapOptions(
          style: ExampleData.positron,
          initCamera: CameraUpdate.position(
            zoom: 9.2,
            center: Geographic(lon: 9.4, lat: 47.66),
          ),
        ),
        onClick: (event) => setState(() => _add(event.point)),
        layers: [
          if (_visible.contains(_Type.polygon))
            PolygonLayer(
              polygons: [
                Feature(geometry: Polygon.from([_polygon])),
              ],
              color: .literal(const Color(0xFF95BEFA).withValues(alpha: 0.5)),
              outlineColor: const .literal(Color(0xFF285DAA)),
            ),
          if (_visible.contains(_Type.polyline))
            PolylineLayer(
              polylines: [Feature(geometry: LineString.from(_polyline))],
              color: const .literal(Color(0xFF285DAA)),
              width: const .literal(4),
              dashArray: const .literal([2, 1]),
            ),
          if (_visible.contains(_Type.circle))
            CircleLayer(
              points: _circles,
              color: .literal(const Color(0xFFF2B33D).withValues(alpha: 0.7)),
              radius: const .literal(16),
              strokeColor: const .literal(Color(0xFFB27A12)),
              strokeWidth: const .literal(2),
            ),
          if (_visible.contains(_Type.marker))
            MarkerLayer(
              points: _markers,
              textField: const .literal('{name}'),
              textAllowOverlap: const .literal(true),
              iconAllowOverlap: const .literal(true),
              // The map adds the image, 48 logical pixels large, to every
              // style that loads.
              icon: const .iconData(
                Icons.location_on,
                color: Color(0xFFD32F2F),
              ),
              iconAnchor: const .literal(IconAnchor.bottom),
              textFont: const .literal(ExampleData.font),
              textSize: const .literal(14),
              textHaloColor: const .literal(Colors.white),
              textHaloWidth: const .literal(1.5),
              textOffset: const .literal(Offset(0, 1)),
            ),
        ],
        children: const [
          MapScalebar(),
          SourceAttribution(),
          MapControlButtons(),
        ],
      ),
    );
  }

  void _add(Geographic point) {
    switch (_tapAdds) {
      case _Type.marker:
        _markers.add(
          Feature(
            geometry: Point(point),
            properties: {'name': 'Marker ${_markers.length + 1}'},
          ),
        );
      case _Type.circle:
        _circles.add(Feature(geometry: Point(point)));
      case _Type.polyline:
        _polyline = [..._polyline, point];
      case _Type.polygon:
        // The ring stays closed: the new point goes before the last one.
        _polygon = [
          ..._polygon.sublist(0, _polygon.length - 1),
          point,
          _polygon.last,
        ];
    }
    _visible.add(_tapAdds);
  }

  static String _labelOf(_Type type) => switch (type) {
    _Type.marker => 'Markers',
    _Type.circle => 'Circles',
    _Type.polyline => 'Polylines',
    _Type.polygon => 'Polygons',
  };
}
