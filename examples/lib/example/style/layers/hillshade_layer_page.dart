import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// Shaded relief of the Alps from elevation tiles.
@immutable
class HillshadeLayerPage extends StatefulWidget {
  const HillshadeLayerPage({super.key});

  @override
  State<HillshadeLayerPage> createState() => _HillshadeLayerPageState();
}

class _HillshadeLayerPageState extends State<HillshadeLayerPage> {
  HillshadeStyleLayer? _layer;
  HillshadeMethod _method = HillshadeMethod.standard;
  var _direction = 335.0;
  var _exaggeration = 0.5;

  @override
  Widget build(BuildContext context) {
    return ExampleScaffold(
      info: const Text(
        'A hillshade layer shades the elevation of a raster-dem source as if '
        'the sun shone on it, below the roads and labels of the style.',
      ),
      options: [
        OptionChoice<HillshadeMethod>(
          label: 'Method',
          values: {
            for (final method in HillshadeMethod.values) method: method.name,
          },
          selected: _method,
          onChanged: (value) {
            setState(() => _method = value);
            _layer?.method = .literal(value);
          },
        ),
        OptionSlider(
          label: 'Light from',
          value: _direction,
          min: 0,
          max: 359,
          format: (value) => '${value.round()}°',
          onChanged: (value) {
            setState(() => _direction = value);
            _layer?.illuminationDirection = .literal([value]);
          },
        ),
        OptionSlider(
          label: 'Exaggeration',
          value: _exaggeration,
          min: 0,
          max: 1,
          onChanged: (value) {
            setState(() => _exaggeration = value);
            _layer?.exaggeration = .literal(value);
          },
        ),
      ],
      body: MapLibreMap(
        options: const MapOptions(
          style: ExampleData.positron,
          initCamera: CameraUpdate.position(
            center: Geographic(lon: 11.39085, lat: 47.27574),
            zoom: 10,
          ),
        ),
        onStyleLoaded: _onStyleLoaded,
        children: const [SourceAttribution()],
      ),
    );
  }

  Future<void> _onStyleLoaded(StyleController style) async {
    await style.sources.add(ExampleData.terrain('dem'));
    final layer = HillshadeStyleLayer(
      id: 'hillshade',
      sourceId: 'dem',
      method: .literal(_method),
      illuminationDirection: .literal([_direction]),
      exaggeration: .literal(_exaggeration),
      shadowColor: const .literal([Color(0xFF1A2F66)]),
      highlightColor: const .literal([Color(0xFFFFFFFF)]),
    );
    // Below the roads and labels: right above the water of the style.
    await style.layers.add(layer, belowLayerId: 'waterway');
    _layer = layer;
  }
}
