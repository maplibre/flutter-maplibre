import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// Earthquakes as circles, sized and colored by their magnitude.
@immutable
class CircleLayerPage extends StatefulWidget {
  const CircleLayerPage({super.key});

  @override
  State<CircleLayerPage> createState() => _CircleLayerPageState();
}

class _CircleLayerPageState extends State<CircleLayerPage> {
  CircleStyleLayer? _layer;
  var _scale = 1.0;

  @override
  Widget build(BuildContext context) {
    return ExampleScaffold(
      info: const Text(
        'The radius and the color are expressions of the magnitude of each '
        'earthquake, the radius also of the zoom level.',
      ),
      options: [
        OptionSlider(
          label: 'Size',
          value: _scale,
          min: 0.5,
          max: 2,
          onChanged: (value) {
            setState(() => _scale = value);
            // The layer on the map is its own controller.
            _layer?.radius = _radius(value);
          },
        ),
      ],
      body: MapLibreMap(
        options: const MapOptions(
          style: ExampleData.positron,
          initCamera: CameraUpdate.position(
            center: Geographic(lon: -150, lat: 61),
            zoom: 4.5,
          ),
        ),
        onStyleLoaded: _onStyleLoaded,
        children: const [SourceAttribution()],
      ),
    );
  }

  Future<void> _onStyleLoaded(StyleController style) async {
    await style.sources.add(
      const GeoJsonSource.url(id: 'earthquakes', url: ExampleData.earthquakes),
    );
    final layer = CircleStyleLayer(
      id: 'earthquakes',
      sourceId: 'earthquakes',
      radius: _radius(_scale),
      color: .interpolate(const .linear(), .get('mag').asNumber(), {
        1: const .literal(Color(0xFF95BEFA)),
        3: const .literal(Color(0xFF285DAA)),
        4.5: const .literal(Color(0xFFEF8A62)),
        6: const .literal(Color(0xFFB2182B)),
      }),
      opacity: const .literal(0.8),
      strokeColor: const .literal(Color(0xFFFFFFFF)),
      strokeWidth: const .literal(1),
    );
    await style.layers.add(layer);
    _layer = layer;
  }

  /// The radius by magnitude, larger when zoomed in, times [scale].
  static Expression<num> _radius(double scale) =>
      .interpolate(const .linear(), .zoom(), {
        3: .product([.get('mag').asNumber(), .literal(1.2 * scale)]),
        10: .product([.get('mag').asNumber(), .literal(6 * scale)]),
      });
}
