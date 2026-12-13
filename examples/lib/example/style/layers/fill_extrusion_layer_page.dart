import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// A floor plan extruded from GeoJSON, with a night mode in the global state.
@immutable
class FillExtrusionLayerPage extends StatefulWidget {
  const FillExtrusionLayerPage({super.key});

  @override
  State<FillExtrusionLayerPage> createState() => _FillExtrusionLayerPageState();
}

class _FillExtrusionLayerPageState extends State<FillExtrusionLayerPage> {
  StyleController? _style;
  FillExtrusionStyleLayer? _layer;
  var _night = false;
  var _opacity = 0.5;

  @override
  Widget build(BuildContext context) {
    return ExampleScaffold(
      info: const Text(
        'Each room is a polygon with a color, a height and a base height. '
        'The night mode is a global state that the color expression reads, '
        'and the light of the style changes with it.',
      ),
      options: [
        OptionSwitch(label: 'Night', value: _night, onChanged: _setNight),
        OptionSlider(
          label: 'Opacity',
          value: _opacity,
          min: 0.1,
          max: 1,
          onChanged: (value) {
            setState(() => _opacity = value);
            _layer?.opacity = .literal(value);
          },
        ),
      ],
      body: MapLibreMap(
        options: MapOptions(
          style: ExampleData.positron,
          // The layer reads it with Expression.globalState.
          globalState: {'night': _night},
          initCamera: const CameraUpdate.position(
            center: Geographic(lon: -87.61694, lat: 41.86625),
            zoom: 16.5,
            pitch: 50,
            bearing: 20,
          ),
        ),
        onStyleLoaded: _onStyleLoaded,
        children: const [SourceAttribution()],
      ),
    );
  }

  void _setNight(bool night) {
    setState(() => _night = night);
    // The light is part of the style, so it changes on the style.
    _style?.light
      ?..colorTransition = const StyleTransition(duration: Duration(seconds: 1))
      ..color = .literal(night ? const Color(0xFF8090FF) : Colors.white)
      ..intensity = .literal(night ? 0.2 : 0.5);
  }

  Future<void> _onStyleLoaded(StyleController style) async {
    _style = style;
    await style.sources.add(
      const GeoJsonSource.url(
        id: 'floorplan',
        url: 'https://maplibre.org/maplibre-gl-js/docs/assets/indoor-3d-map.geojson',
      ),
    );
    final layer = FillExtrusionStyleLayer(
      id: 'room-extrusion',
      sourceId: 'floorplan',
      // The color of the room, or a dark gray at night.
      color: .select([
        (
          Expression.equal(.globalState('night'), const .literal(true)),
          const .literal(Color(0xFF404050)),
        ),
      ], fallback: .get('color').convertToColor()),
      height: .get('height').asNumber(),
      base: .get('base_height').asNumber(),
      // See through the walls.
      opacity: .literal(_opacity),
    );
    await style.layers.add(layer);
    _layer = layer;
  }
}
