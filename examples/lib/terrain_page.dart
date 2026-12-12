import 'package:maplibre/maplibre.dart';
import 'package:material_ui/material_ui.dart';

/// Draws satellite imagery on 3D terrain with [StyleController.setTerrain]
/// under a [StyleController.sky], and shows the height of a tapped point
/// with [MapController.getTerrainElevation].
@immutable
class TerrainPage extends StatefulWidget {
  const TerrainPage({super.key});

  static const location = '/terrain';

  @override
  State<TerrainPage> createState() => _TerrainPageState();
}

const _demSourceId = 'terrain-dem';

class _TerrainPageState extends State<TerrainPage> {
  MapController? _controller;
  StyleController? _style;
  String? _elevation;
  var _terrain = true;
  var _exaggeration = 1.5;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('3D Terrain')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Text('Terrain'),
                Switch(
                  value: _terrain,
                  onChanged: (value) {
                    setState(() => _terrain = value);
                    _applyTerrain();
                  },
                ),
                const SizedBox(width: 16),
                const Text('Exaggeration'),
                Expanded(
                  child: Slider(
                    value: _exaggeration,
                    min: 0.5,
                    max: 3,
                    label: _exaggeration.toStringAsFixed(1),
                    divisions: 25,
                    onChanged: _terrain
                        ? (value) {
                            setState(() => _exaggeration = value);
                            _applyTerrain();
                          }
                        : null,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(_elevation ?? 'Tap the map to read its elevation'),
          ),
          Expanded(
            child: MapLibreMap(
              options: const MapOptions(
                style: MapStyle.url(
                  'https://tiles.versatiles.org/assets/styles/satellite/style.json',
                ),
                maxPitch: .fixed(85),
                // Innsbruck and the Alps.
                initCamera: CameraUpdate.position(
                  center: Geographic(lon: 11.39085, lat: 47.27574),
                  zoom: 11,
                  pitch: 75,
                  bearing: -20,
                ),
              ),
              onMapCreated: (controller) => _controller = controller,
              onStyleLoaded: _onStyleLoaded,
              onClick: _onClick,
              children: const [
                MapScalebar(),
                SourceAttribution(),
                MapCompass(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onStyleLoaded(StyleController style) async {
    // Mapterhorn's heights, in the Terrarium encoding, which its TileJSON
    // doesn't state.
    await style.sources.add(
      const RasterDemSource.url(
        id: _demSourceId,
        url: 'https://tiles.mapterhorn.com/tilejson.json',
        encoding: RasterDemTerrariumEncoding(),
      ),
    );
    // A hazy sky over the Alps, with fog in the distance.
    style.sky
      ..skyColor = const .literal(Color(0xFF6FA8DC))
      ..horizonColor = const .literal(Color(0xFFE6EEF5))
      ..fogColor = const .literal(Color(0xFFE6EEF5))
      ..skyHorizonBlend = const .literal(0.6)
      ..horizonFogBlend = const .literal(0.5)
      ..fogGroundBlend = const .literal(0.7);
    _style = style;
    _applyTerrain();
  }

  void _onClick(MapEventClick event) {
    final meters = _controller?.getTerrainElevation(event.point);
    setState(
      () => _elevation = meters == null
          ? 'No terrain at the tapped point'
          // The map draws the heights exaggerated.
          : 'Elevation: ${(meters / _exaggeration).round()} m',
    );
  }

  void _applyTerrain() => _style?.setTerrain(
    _terrain
        ? StyleTerrain(sourceId: _demSourceId, exaggeration: _exaggeration)
        : null,
  );
}
