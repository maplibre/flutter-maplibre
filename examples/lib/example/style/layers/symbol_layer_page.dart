import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// Icons and labels of a symbol layer, from a GeoJSON source.
@immutable
class SymbolLayerPage extends StatefulWidget {
  const SymbolLayerPage({super.key});

  @override
  State<SymbolLayerPage> createState() => _SymbolLayerPageState();
}

class _SymbolLayerPageState extends State<SymbolLayerPage> {
  StyleController? _style;
  SymbolStyleLayer? _layer;

  /// Whether labels fade in and out as their collisions change.
  var _placementTransitions = true;
  var _allowOverlap = false;
  var _iconSize = 1.0;

  @override
  Widget build(BuildContext context) {
    return ExampleScaffold(
      info: const Text(
        'The icon is an image drawn from a Flutter icon and added to the '
        'style. Without overlap, symbols that collide are hidden. Zoom out to '
        'see it.',
      ),
      options: [
        OptionSwitch(
          label: 'Allow overlap',
          value: _allowOverlap,
          onChanged: (value) {
            setState(() => _allowOverlap = value);
            _layer
              ?..iconAllowOverlap = .literal(value)
              ..textAllowOverlap = .literal(value);
          },
        ),
        OptionSwitch(
          label: 'Fade labels',
          subtitle: 'Placement transitions of the style',
          value: _placementTransitions,
          onChanged: (enabled) {
            setState(() => _placementTransitions = enabled);
            _style?.setPlacementTransitions(enabled: enabled);
          },
        ),
        OptionSlider(
          label: 'Icon size',
          value: _iconSize,
          min: 0.5,
          max: 2,
          onChanged: (value) {
            setState(() => _iconSize = value);
            _layer?.iconSize = .literal(value);
          },
        ),
      ],
      body: MapLibreMap(
        options: const MapOptions(
          style: ExampleData.positron,
          initCamera: CameraUpdate.position(
            zoom: 5,
            center: Geographic(lon: 9.17, lat: 47.68),
          ),
        ),
        onStyleLoaded: _onStyleLoaded,
        children: const [SourceAttribution()],
      ),
    );
  }

  Future<void> _onStyleLoaded(StyleController style) async {
    _style = style;
    // A newly loaded style fades its labels again.
    if (!_placementTransitions) {
      await style.setPlacementTransitions(enabled: false);
    }
    await style.addImageFromIconData(
      id: 'pin',
      iconData: Icons.location_on,
      color: const Color(0xFF285DAA),
    );
    await style.sources.add(
      GeoJsonSource.data(
        id: 'cities',
        data: .json({
          'type': 'FeatureCollection',
          'features': [
            for (final (name, lon, lat) in _cities)
              {
                'type': 'Feature',
                'properties': {'name': name},
                'geometry': {
                  'type': 'Point',
                  'coordinates': [lon, lat],
                },
              },
          ],
        }),
      ),
    );
    // See https://maplibre.org/maplibre-style-spec/layers/#symbol
    final layer = SymbolStyleLayer(
      id: 'cities',
      sourceId: 'cities',
      iconImage: const .literal('pin'),
      iconSize: .literal(_iconSize),
      iconAnchor: const .literal(IconAnchor.bottom),
      iconAllowOverlap: .literal(_allowOverlap),
      textField: .get('name').asString(),
      textFont: const .literal(ExampleData.font),
      textSize: const .literal(14),
      textAnchor: const .literal(TextAnchor.top),
      textAllowOverlap: .literal(_allowOverlap),
      textColor: const .literal(Color(0xFF111725)),
      textHaloColor: const .literal(Color(0xFFFFFFFF)),
      textHaloWidth: const .literal(1.5),
    );
    await style.layers.add(layer);
    _layer = layer;
  }
}

const _cities = [
  ('Zurich', 8.54, 47.38),
  ('Konstanz', 9.17, 47.66),
  ('Friedrichshafen', 9.48, 47.65),
  ('Bregenz', 9.75, 47.5),
  ('St. Gallen', 9.38, 47.42),
  ('Basel', 7.59, 47.56),
  ('Bern', 7.45, 46.95),
  ('Munich', 11.58, 48.14),
  ('Stuttgart', 9.18, 48.78),
  ('Innsbruck', 11.4, 47.27),
  ('Milan', 9.19, 45.46),
  ('Lyon', 4.84, 45.76),
  ('Strasbourg', 7.75, 48.58),
  ('Vienna', 16.37, 48.21),
  ('Berlin', 13.4, 52.52),
  ('Paris', 2.35, 48.86),
  ('London', -0.12, 51.51),
  ('Rome', 12.48, 41.9),
];
