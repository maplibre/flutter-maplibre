import 'package:maplibre/maplibre.dart';
import 'package:material_ui/material_ui.dart';

/// Draws satellite imagery on 3D terrain with [StyleController.setTerrain].
@immutable
class TerrainPage extends StatefulWidget {
  const TerrainPage({super.key});

  static const location = '/terrain';

  @override
  State<TerrainPage> createState() => _TerrainPageState();
}

const _demSourceId = 'terrain-dem';

class _TerrainPageState extends State<TerrainPage> {
  StyleController? _style;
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
          Expanded(
            child: MapLibreMap(
              options: const MapOptions(
                style: MapStyle.url(
                  'https://tiles.versatiles.org/assets/styles/satellite/style.json',
                ),
                maxPitch: 85,
                // Innsbruck and the Alps.
                initCamera: CameraUpdate.position(
                  center: Geographic(lon: 11.39085, lat: 47.27574),
                  zoom: 11,
                  pitch: 75,
                  bearing: -20,
                ),
              ),
              onStyleLoaded: _onStyleLoaded,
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
    _style = style;
    _applyTerrain();
  }

  void _applyTerrain() => _style?.setTerrain(
    _terrain
        ? StyleTerrain(sourceId: _demSourceId, exaggeration: _exaggeration)
        : null,
  );
}
