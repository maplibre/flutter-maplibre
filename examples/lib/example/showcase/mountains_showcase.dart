import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/shared/showcase.dart';
import 'package:material_ui/material_ui.dart';

/// Satellite imagery on 3D terrain, with 3D buildings on top of it.
final mountainsShowcase = Showcase(
  id: 'mountains',
  title: 'Mountains in 3D',
  description:
      'Satellite imagery on 3D terrain under a hazy sky, with OpenStreetMap '
      'buildings extruded on the slopes.',
  scenes: _scenes,
  map: (scene) => _MountainsMap(scene: scene),
);

const _scenes = [
  Scene(
    title: 'The Matterhorn',
    caption:
        'Heights of a raster-dem source lift the satellite imagery into 3D '
        'terrain.',
    camera: CameraUpdate.position(
      center: Geographic(lon: 7.6586, lat: 45.9763),
      zoom: 12.6,
      bearing: -125,
      pitch: 72,
    ),
  ),
  Scene(
    title: 'Zermatt',
    caption:
        'Buildings of a vector source stand on the terrain as 3D '
        'extrusions, each at its own height.',
    camera: CameraUpdate.position(
      center: Geographic(lon: 7.7475, lat: 46.0215),
      zoom: 15.6,
      bearing: -110,
      pitch: 70,
    ),
    animation: CameraAnimation.fly(duration: Duration(seconds: 6)),
  ),
  Scene(
    title: 'Innsbruck',
    caption:
        'A city in the valley, the Nordkette right behind it: terrain and '
        'buildings in one view.',
    camera: CameraUpdate.position(
      center: Geographic(lon: 11.3933, lat: 47.2700),
      zoom: 14.6,
      bearing: 15,
      pitch: 72,
    ),
    animation: CameraAnimation.fly(duration: Duration(seconds: 7)),
  ),
  Scene(
    title: 'Across the Alps',
    caption:
        'Toward the horizon, the fog of the sky blends the far mountains '
        'into the haze.',
    camera: CameraUpdate.position(
      center: Geographic(lon: 8.05, lat: 46.55),
      zoom: 10.2,
      bearing: 200,
      pitch: 78,
    ),
    animation: CameraAnimation.fly(duration: Duration(seconds: 7)),
  ),
];

class _MountainsMap extends ShowcaseMap {
  const _MountainsMap({required super.scene});

  @override
  List<Scene> get scenes => _scenes;

  @override
  State<_MountainsMap> createState() => _MountainsMapState();
}

class _MountainsMapState extends State<_MountainsMap> with SceneCamera {
  @override
  Widget build(BuildContext context) {
    return MapLibreMap(
      options: MapOptions(
        style: const MapStyle.url(
          'https://tiles.versatiles.org/assets/styles/satellite/style.json',
        ),
        maxPitch: const .fixed(80),
        bearingLimit: const .free(),
        initCamera: widget.initCamera,
      ),
      onMapCreated: onMapCreated,
      onStyleLoaded: _onStyleLoaded,
      children: const [SourceAttribution()],
    );
  }

  Future<void> _onStyleLoaded(StyleController style) async {
    await style.sources.add(terrainSource);
    style
      ..setTerrain(
        const StyleTerrain(sourceId: terrainSourceId, exaggeration: 1.2),
      )
      ..sky.skyColor = const .literal(Color(0xFF5E93D1))
      ..sky.horizonColor = const .literal(Color(0xFFE3ECF6))
      ..sky.fogColor = const .literal(Color(0xFFE3ECF6))
      ..sky.skyHorizonBlend = const .literal(0.6)
      ..sky.horizonFogBlend = const .literal(0.5)
      ..sky.fogGroundBlend = const .literal(0.6);
    await style.sources.add(
      const VectorSource.url(
        id: 'openmaptiles',
        url: 'https://tiles.openfreemap.org/planet',
      ),
    );
    await style.layers.add(
      FillExtrusionStyleLayer(
        id: 'buildings',
        sourceId: 'openmaptiles',
        sourceLayerId: 'building',
        minZoom: 13,
        color: const .literal(Color(0xFFF7F1E8)),
        height: .coalesce([
          .get('render_height').asNumber(),
          const .literal(6),
        ]),
        base: .coalesce([
          .get('render_min_height').asNumber(),
          const .literal(0),
        ]),
        opacity: const .literal(0.9),
      ),
    );
  }
}

/// The id of [terrainSource].
const terrainSourceId = 'terrain';

/// The heights of Mapterhorn, in the Terrarium encoding, which its TileJSON
/// doesn't state.
const terrainSource = RasterDemSource.url(
  id: terrainSourceId,
  url: 'https://tiles.mapterhorn.com/tilejson.json',
  encoding: RasterDemTerrariumEncoding(),
);
