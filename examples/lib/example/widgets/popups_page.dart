import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/app/theme.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// Popups as widgets of a [WidgetLayer]: on a tap on a style layer, on hover,
/// and attached to a widget marker.
@immutable
class PopupsPage extends StatefulWidget {
  const PopupsPage({super.key});

  @override
  State<PopupsPage> createState() => _PopupsPageState();
}

typedef _Place = ({String name, String text, Geographic point});

const _places = <_Place>[
  (
    name: 'Mainau',
    text: 'The flower island, with a palm house and a butterfly house.',
    point: Geographic(lon: 9.1925, lat: 47.705),
  ),
  (
    name: 'Reichenau',
    text: 'A monastic island and UNESCO World Heritage Site.',
    point: Geographic(lon: 9.06, lat: 47.693),
  ),
  (
    name: 'Meersburg',
    text: 'A medieval town with the oldest inhabited castle of Germany.',
    point: Geographic(lon: 9.271, lat: 47.693),
  ),
  (
    name: 'Lindau',
    text: 'An island town with a lion and a lighthouse at the harbour.',
    point: Geographic(lon: 9.684, lat: 47.546),
  ),
  (
    name: 'Bregenz',
    text: 'Home of the opera festival on the floating lake stage.',
    point: Geographic(lon: 9.747, lat: 47.505),
  ),
];

class _PopupsPageState extends State<PopupsPage> {
  /// The place whose popup a tap opened.
  _Place? _tapped;

  /// The place under the mouse.
  _Place? _hovered;

  /// Whether the popup of the widget marker is open.
  var _markerOpen = true;

  @override
  Widget build(BuildContext context) {
    final hovered = _hovered;
    final tapped = _tapped;
    return ExampleScaffold(
      info: const Text(
        'The blue circles are a circle style layer: a tap opens a popup, and '
        'with a mouse, hovering shows the name. The pin is a widget marker '
        'with a popup of its own. Popups are widgets of a WidgetLayer, so '
        'they can hold any widget, such as buttons.',
      ),
      options: [
        OptionSwitch(
          label: 'Popup of the pin',
          value: _markerOpen,
          onChanged: (value) => setState(() => _markerOpen = value),
        ),
        OptionStatus(tapped == null ? 'Tap a circle' : 'Opened ${tapped.name}'),
      ],
      body: MapLibreMap(
        options: const MapOptions(
          style: ExampleData.liberty,
          initCamera: CameraUpdate.position(
            center: Geographic(lon: 9.35, lat: 47.62),
            zoom: 9.5,
          ),
        ),
        onStyleLoaded: _onStyleLoaded,
        onClick: (_) => setState(() => _tapped = null),
        children: [
          WidgetLayer(
            allowInteraction: true,
            markers: [
              // The widget marker and its popup.
              Marker(
                point: const Geographic(lon: 9.175, lat: 47.66),
                size: const Size(40, 40),
                alignment: Alignment.bottomCenter,
                child: GestureDetector(
                  onTap: () => setState(() => _markerOpen = !_markerOpen),
                  child: const Icon(
                    Icons.location_on,
                    color: Brand.blue,
                    size: 40,
                  ),
                ),
              ),
              if (_markerOpen)
                Marker(
                  // The popup stands above the pin.
                  point: const Geographic(lon: 9.175, lat: 47.66),
                  size: const Size(220, 120),
                  alignment: const Alignment(0, 1.65),
                  child: _Popup(
                    title: 'Konstanz',
                    text: 'Tap the pin to close and open this popup.',
                    onClose: () => setState(() => _markerOpen = false),
                  ),
                ),
              if (hovered != null && hovered != tapped)
                Marker(
                  point: hovered.point,
                  size: const Size(160, 40),
                  alignment: const Alignment(0, 1.6),
                  child: IgnorePointer(child: _Tooltip(hovered.name)),
                ),
              if (tapped != null)
                Marker(
                  point: tapped.point,
                  size: const Size(220, 120),
                  alignment: const Alignment(0, 1.25),
                  child: _Popup(
                    title: tapped.name,
                    text: tapped.text,
                    onClose: () => setState(() => _tapped = null),
                  ),
                ),
            ],
          ),
          const SourceAttribution(),
        ],
      ),
    );
  }

  Future<void> _onStyleLoaded(StyleController style) async {
    await style.sources.add(
      GeoJsonSource.data(
        id: 'places',
        data: .json({
          'type': 'FeatureCollection',
          'features': [
            for (final (index, place) in _places.indexed)
              {
                'type': 'Feature',
                'properties': {'index': index},
                'geometry': {
                  'type': 'Point',
                  'coordinates': [place.point.lon, place.point.lat],
                },
              },
          ],
        }),
      ),
    );
    await style.layers.add(
      CircleStyleLayer(
        id: 'places',
        sourceId: 'places',
        radius: const .literal(9),
        color: const .literal(Brand.blue),
        strokeColor: const .literal(Color(0xFFFFFFFF)),
        strokeWidth: const .literal(3),
        onClick: (event) => setState(() => _tapped = _placeOf(event.feature)),
        onEnter: (event) => setState(() => _hovered = _placeOf(event.feature)),
        onLeave: (_) => setState(() => _hovered = null),
      ),
    );
  }

  static _Place? _placeOf(RenderedFeature feature) =>
      switch (feature.properties['index']) {
        final num index => _places[index.toInt()],
        _ => null,
      };
}

/// A card with a tail that points at the bottom center.
class _Popup extends StatelessWidget {
  const _Popup({required this.title, required this.text, this.onClose});

  final String title;
  final String text;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Expanded(
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(12),
            color: theme.colorScheme.surface,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 4, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(title, style: theme.textTheme.titleSmall),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        iconSize: 18,
                        tooltip: 'Close',
                        onPressed: onClose,
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Text(
                      text,
                      style: theme.textTheme.bodySmall,
                      overflow: TextOverflow.fade,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        CustomPaint(
          size: const Size(16, 8),
          painter: _TailPainter(theme.colorScheme.surface),
        ),
      ],
    );
  }
}

class _TailPainter extends CustomPainter {
  const _TailPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close(),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_TailPainter oldDelegate) => oldDelegate.color != color;
}

/// A small label for the place under the mouse.
class _Tooltip extends StatelessWidget {
  const _Tooltip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Brand.darkBackground,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(text, style: const TextStyle(color: Colors.white)),
      ),
    ),
  );
}
