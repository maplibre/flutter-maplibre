import 'package:maplibre/maplibre.dart';
import 'package:material_ui/material_ui.dart';

const _demSourceId = 'terrain-dem';

@immutable
class PopupPage extends StatefulWidget {
  const PopupPage({super.key});

  static const location = '/popup';

  @override
  State<PopupPage> createState() => _PopupPageState();
}

class _PopupPageState extends State<PopupPage> {
  static const List<({String name, Geographic point})> _places = [
    (name: 'Konstanz', point: Geographic(lon: 9.17, lat: 47.68)),
    (name: 'Friedrichshafen', point: Geographic(lon: 9.48, lat: 47.65)),
    (name: 'Bregenz', point: Geographic(lon: 9.75, lat: 47.5)),
  ];

  int? _selected;
  bool _globe = false;
  bool _terrain = false;
  bool _fullscreen = false;
  StyleController? _style;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _fullscreen
          ? null
          : AppBar(title: const Text('Popups and Controls')),
      body: MapLibreMap(
        options: const MapOptions(
          initCamera: CameraUpdate.position(
            zoom: 8,
            center: Geographic(lon: 9.45, lat: 47.6),
          ),
        ),
        onStyleLoaded: (style) async {
          _style = style;
          if (_globe) style.setProjection(const .literal(.globe));
          // Mapterhorn's heights, in the Terrarium encoding, which its
          // TileJSON doesn't state.
          await style.sources.add(
            const RasterDemSource.url(
              id: _demSourceId,
              url: 'https://tiles.mapterhorn.com/tilejson.json',
              encoding: RasterDemTerrariumEncoding(),
            ),
          );
          _applyTerrain();
        },
        layers: [
          MarkerLayer(
            points: [
              for (final place in _places)
                Feature(geometry: Point(place.point)),
            ],
            iconAllowOverlap: const .literal(true),
            icon: const .iconData(Icons.location_on, color: Colors.red),
            iconAnchor: const .literal(IconAnchor.bottom),
            onClick: (event) => setState(() => _selected = event.index),
          ),
        ],
        children: [
          if (_selected case final selected?)
            MapPopup(
              point: _places[selected].point,
              // Above the 48 pixels of the marker icon.
              offset: const Offset(0, -48),
              onDismiss: () => setState(() => _selected = null),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_places[selected].name),
                      IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: 'Close',
                        onPressed: () => setState(() => _selected = null),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SourceAttribution(),
          MapControlButtons(
            globe: _globe,
            onGlobePressed: () {
              setState(() => _globe = !_globe);
              _style?.setProjection(.literal(_globe ? .globe : .mercator));
            },
            terrain: _terrain,
            onTerrainPressed: () {
              setState(() => _terrain = !_terrain);
              _applyTerrain();
            },
            fullscreen: _fullscreen,
            onFullscreenPressed: () =>
                setState(() => _fullscreen = !_fullscreen),
          ),
        ],
      ),
    );
  }

  void _applyTerrain() => _style?.setTerrain(
    _terrain ? const StyleTerrain(sourceId: _demSourceId) : null,
  );
}
