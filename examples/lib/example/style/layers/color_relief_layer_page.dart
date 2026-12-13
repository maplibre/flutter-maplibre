import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// Elevation colored by height, from elevation tiles.
@immutable
class ColorReliefLayerPage extends StatefulWidget {
  const ColorReliefLayerPage({super.key});

  @override
  State<ColorReliefLayerPage> createState() => _ColorReliefLayerPageState();
}

class _ColorReliefLayerPageState extends State<ColorReliefLayerPage> {
  ColorReliefStyleLayer? _layer;
  var _opacity = 0.7;

  @override
  Widget build(BuildContext context) {
    return ExampleScaffold(
      info: const Text(
        'A color relief layer colors each pixel by the elevation of a '
        'raster-dem source, with an interpolate expression of elevation().',
      ),
      options: [
        OptionSlider(
          label: 'Opacity',
          value: _opacity,
          min: 0,
          max: 1,
          onChanged: (value) {
            setState(() => _opacity = value);
            _layer?.opacity = .literal(value);
          },
        ),
      ],
      body: MapLibreMap(
        options: const MapOptions(
          style: ExampleData.positron,
          initCamera: CameraUpdate.position(
            center: Geographic(lon: 8.2, lat: 46.6),
            zoom: 7.5,
          ),
        ),
        onStyleLoaded: _onStyleLoaded,
        children: const [SourceAttribution(), MapScalebar()],
      ),
    );
  }

  Future<void> _onStyleLoaded(StyleController style) async {
    await style.sources.add(ExampleData.terrain('dem'));
    final layer = ColorReliefStyleLayer(
      id: 'relief',
      sourceId: 'dem',
      opacity: .literal(_opacity),
      color: .interpolate(const .linear(), .elevation(), {
        0: const .literal(Color(0xFF2E7D32)),
        500: const .literal(Color(0xFF9CCC65)),
        1000: const .literal(Color(0xFFFFF176)),
        1800: const .literal(Color(0xFFE0A050)),
        2600: const .literal(Color(0xFF8D6E63)),
        3500: const .literal(Color(0xFFECEFF1)),
        4500: const .literal(Color(0xFFFFFFFF)),
      }),
    );
    await style.layers.add(layer, belowLayerId: 'waterway');
    _layer = layer;
  }
}
