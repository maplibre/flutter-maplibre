import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/shared/showcase.dart';
import 'package:material_ui/material_ui.dart';

/// Satellite imagery on a globe under a glowing atmosphere, which turns into
/// a flat map when zoomed in.
final globeShowcase = Showcase(
  id: 'globe',
  title: 'Globe with atmosphere',
  description:
      'Satellite imagery on a globe under a glowing atmosphere. Zoomed in, '
      'the globe turns into a flat map.',
  scenes: _scenes,
  map: (scene, revision) => _GlobeMap(scene: scene, revision: revision),
);

const _scenes = [
  Scene(
    title: 'Planet Earth',
    caption:
        'The projection of the style draws a globe. The sky adds the '
        'atmosphere around it.',
    camera: CameraUpdate.position(
      center: Geographic(lon: 15, lat: 25),
      zoom: 1.6,
      bearing: 0,
      pitch: 0,
    ),
  ),
  Scene(
    title: 'Above the Himalayas',
    caption:
        'Tilt the globe and the atmosphere glows along the horizon, from '
        'the sky colors of StyleSky.',
    camera: CameraUpdate.position(
      center: Geographic(lon: 86.9, lat: 27.9),
      zoom: 3.6,
      bearing: -25,
      pitch: 55,
    ),
    animation: CameraAnimation.fly(duration: Duration(seconds: 6)),
  ),
  Scene(
    title: 'Venice',
    caption:
        'From zoom level 10 on, an interpolated projection turns the globe '
        'into a flat Mercator map.',
    camera: CameraUpdate.position(
      center: Geographic(lon: 12.3359, lat: 45.4371),
      zoom: 13,
      bearing: 20,
      pitch: 50,
    ),
    animation: CameraAnimation.fly(duration: Duration(seconds: 8)),
    hold: Duration(seconds: 14),
  ),
  Scene(
    title: 'The Pacific',
    caption:
        'The world wraps around the antimeridian like the real one, without '
        'a seam.',
    camera: CameraUpdate.position(
      center: Geographic(lon: -170, lat: 5),
      zoom: 1.8,
      bearing: 0,
      pitch: 20,
    ),
    animation: CameraAnimation.fly(duration: Duration(seconds: 8)),
  ),
];

class _GlobeMap extends ShowcaseMap {
  const _GlobeMap({required super.scene, required super.revision});

  @override
  List<Scene> get scenes => _scenes;

  @override
  State<_GlobeMap> createState() => _GlobeMapState();
}

class _GlobeMapState extends State<_GlobeMap> with SceneCamera {
  @override
  Widget build(BuildContext context) {
    return MapLibreMap(
      options: MapOptions(
        gestures: ShowcaseGestures.of(context),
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

  void _onStyleLoaded(StyleController style) {
    // A globe, seen in vertical perspective, that turns into Mercator
    // between zoom levels 10 and 12.
    style
      ..setProjection(
        .interpolate(const .linear(), .zoom(), {
          10: const .literal(.verticalPerspective),
          12: const .literal(.mercator),
        }),
      )
      ..sky.skyColor = const .literal(Color(0xFF0B1A3A))
      ..sky.horizonColor = const .literal(Color(0xFF95BEFA))
      ..sky.fogColor = const .literal(Color(0xFFDCE8F8))
      ..sky.skyHorizonBlend = const .literal(0.5)
      ..sky.horizonFogBlend = const .literal(0.6)
      ..sky.fogGroundBlend = const .literal(0.8)
      // The atmosphere around the globe fades out while zooming in.
      ..sky.atmosphereBlend = .interpolate(const .linear(), .zoom(), {
        0: const .literal(1),
        6: const .literal(1),
        9: const .literal(0),
      });
  }
}
