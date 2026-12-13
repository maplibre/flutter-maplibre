import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// Earthquakes as a heatmap that turns into circles when zoomed in.
@immutable
class HeatmapLayerPage extends StatefulWidget {
  const HeatmapLayerPage({super.key});

  @override
  State<HeatmapLayerPage> createState() => _HeatmapLayerPageState();
}

class _HeatmapLayerPageState extends State<HeatmapLayerPage> {
  HeatmapStyleLayer? _layer;
  var _radius = 20.0;
  var _intensity = 3.0;

  @override
  Widget build(BuildContext context) {
    return ExampleScaffold(
      info: const Text(
        'The weight of each earthquake is its magnitude. The heatmap fades '
        'out between zoom 7 and 9, where a circle layer takes over.',
      ),
      options: [
        OptionSlider(
          label: 'Radius at zoom 9',
          value: _radius,
          min: 5,
          max: 50,
          format: (value) => '${value.round()} px',
          onChanged: (value) {
            setState(() => _radius = value);
            _layer?.radius = _radiusOf(value);
          },
        ),
        OptionSlider(
          label: 'Intensity at zoom 9',
          value: _intensity,
          min: 0.5,
          max: 6,
          onChanged: (value) {
            setState(() => _intensity = value);
            _layer?.intensity = _intensityOf(value);
          },
        ),
      ],
      body: MapLibreMap(
        options: const MapOptions(
          style: ExampleData.dark,
          initCamera: CameraUpdate.position(
            center: Geographic(lon: -120, lat: 50),
            zoom: 2,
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
    final layer = HeatmapStyleLayer(
      id: 'earthquakes-heat',
      sourceId: 'earthquakes',
      // Increase the weight with the magnitude.
      weight: .interpolate(const .linear(), .get('mag').asNumber(), {
        0: const .literal(0),
        6: const .literal(1),
      }),
      // A multiplier on top of the weight.
      intensity: _intensityOf(_intensity),
      // The color ramp, from 0 (low density) to 1 (high density). It starts
      // transparent for a blur-like effect.
      color: .interpolate(const .linear(), .heatmapDensity(), {
        0: const .literal(Color(0x00285DAA)),
        0.2: const .literal(Color(0xFF285DAA)),
        0.4: const .literal(Color(0xFF95BEFA)),
        0.6: const .literal(Color(0xFFFDDBC7)),
        0.8: const .literal(Color(0xFFEF8A62)),
        1: const .literal(Color(0xFFB2182B)),
      }),
      radius: _radiusOf(_radius),
      // Fade out towards the circles.
      opacity: .interpolate(const .linear(), .zoom(), {
        7: const .literal(1),
        9: const .literal(0),
      }),
    );
    await style.layers.add(layer);
    _layer = layer;
    await style.layers.add(
      CircleStyleLayer(
        id: 'earthquakes-circles',
        sourceId: 'earthquakes',
        minZoom: 7,
        radius: .product([.get('mag').asNumber(), const .literal(3)]),
        color: const .literal(Color(0xFFEF8A62)),
        strokeColor: const .literal(Color(0xFFFFFFFF)),
        strokeWidth: const .literal(1),
        opacity: .interpolate(const .linear(), .zoom(), {
          7: const .literal(0),
          8: const .literal(1),
        }),
      ),
    );
  }

  static Expression<num> _radiusOf(double radius) => .interpolate(
    const .linear(),
    .zoom(),
    {0: const .literal(2), 9: .literal(radius)},
  );

  static Expression<num> _intensityOf(double intensity) => .interpolate(
    const .linear(),
    .zoom(),
    {0: const .literal(1), 9: .literal(intensity)},
  );
}
