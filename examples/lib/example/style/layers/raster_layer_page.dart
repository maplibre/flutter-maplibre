import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// Satellite imagery from raster tiles over a vector map.
@immutable
class RasterLayerPage extends StatefulWidget {
  const RasterLayerPage({super.key});

  @override
  State<RasterLayerPage> createState() => _RasterLayerPageState();
}

class _RasterLayerPageState extends State<RasterLayerPage> {
  RasterStyleLayer? _layer;
  var _opacity = 1.0;
  var _saturation = 0.0;

  @override
  Widget build(BuildContext context) {
    return ExampleScaffold(
      info: const Text(
        'A raster layer draws the image tiles of a raster source, here '
        'satellite imagery below the labels of the style.',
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
        OptionSlider(
          label: 'Saturation',
          value: _saturation,
          min: -1,
          max: 1,
          onChanged: (value) {
            setState(() => _saturation = value);
            _layer?.saturation = .literal(value);
          },
        ),
      ],
      body: MapLibreMap(
        options: const MapOptions(
          style: ExampleData.liberty,
          initCamera: CameraUpdate.position(
            center: Geographic(lon: -122.42, lat: 37.79),
            zoom: 12,
          ),
        ),
        onStyleLoaded: _onStyleLoaded,
        children: const [SourceAttribution()],
      ),
    );
  }

  Future<void> _onStyleLoaded(StyleController style) async {
    await style.sources.add(
      const RasterSource.tiles(
        id: 'satellite',
        tiles: [
          'https://tiles.versatiles.org/tiles/satellite-raster/{z}/{x}/{y}',
        ],
        maxZoom: 19,
        tileSize: 256,
        attribution:
            '<a href="https://versatiles.org/sources/">VersaTiles sources</a>',
      ),
    );
    final layer = RasterStyleLayer(
      id: 'satellite',
      sourceId: 'satellite',
      opacity: .literal(_opacity),
      saturation: .literal(_saturation),
    );
    // Below the first label layer of the style, so that labels stay on top.
    final firstLabel = style.layers.whereType<SymbolStyleLayer>().firstOrNull;
    await style.layers.add(layer, belowLayerId: firstLabel?.id);
    _layer = layer;
  }
}
