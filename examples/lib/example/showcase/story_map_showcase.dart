import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:maplibre_example/shared/expressions.dart';
import 'package:maplibre_example/shared/showcase.dart';
import 'package:material_ui/material_ui.dart';

/// A story told in chapters, each of which flies the camera to its place.
final storyMapShowcase = Showcase(
  id: 'story-map',
  title: 'Story map',
  description:
      'A trip down the Rhine in chapters. Each chapter flies the camera to '
      'its place, with pitch and bearing.',
  scenes: _scenes,
  map: (scene, revision) => _StoryMap(scene: scene, revision: revision),
);

const _fly = CameraAnimation.fly(duration: Duration(seconds: 6));

const _scenes = [
  Scene(
    title: 'Lake Constance',
    caption:
        'The Rhine leaves Lake Constance at Konstanz, on the border of '
        'Germany and Switzerland.',
    camera: CameraUpdate.position(
      center: Geographic(lon: 9.1750, lat: 47.6650),
      zoom: 12.5,
      bearing: -20,
      pitch: 50,
    ),
  ),
  Scene(
    title: 'Rhine Falls',
    caption: "Europe's largest plain waterfall, near Schaffhausen.",
    camera: CameraUpdate.position(
      center: Geographic(lon: 8.6153, lat: 47.6779),
      zoom: 16,
      bearing: 40,
      pitch: 60,
    ),
    animation: _fly,
  ),
  Scene(
    title: 'Basel',
    caption: 'Here the river turns north, where three countries meet.',
    camera: CameraUpdate.position(
      center: Geographic(lon: 7.5886, lat: 47.5596),
      zoom: 15,
      bearing: -60,
      pitch: 55,
    ),
    animation: _fly,
  ),
  Scene(
    title: 'Strasbourg',
    caption: 'The cathedral towers over the old town on its river island.',
    camera: CameraUpdate.position(
      center: Geographic(lon: 7.7508, lat: 48.5818),
      zoom: 16.2,
      bearing: 30,
      pitch: 62,
    ),
    animation: _fly,
  ),
  Scene(
    title: 'Loreley',
    caption: 'The river winds through the narrow Middle Rhine valley.',
    camera: CameraUpdate.position(
      center: Geographic(lon: 7.7300, lat: 50.1390),
      zoom: 13.6,
      bearing: 20,
      pitch: 60,
    ),
    animation: _fly,
  ),
  Scene(
    title: 'Cologne',
    caption: 'The twin spires of the cathedral stand next to the river.',
    camera: CameraUpdate.position(
      center: Geographic(lon: 6.9581, lat: 50.9413),
      zoom: 16.2,
      bearing: -30,
      pitch: 62,
    ),
    animation: _fly,
  ),
  Scene(
    title: 'Rotterdam',
    caption: "The Rhine reaches the North Sea through Europe's largest port.",
    camera: CameraUpdate.position(
      center: Geographic(lon: 4.4777, lat: 51.9080),
      zoom: 14.2,
      bearing: 10,
      pitch: 55,
    ),
    animation: _fly,
  ),
];

class _StoryMap extends ShowcaseMap {
  const _StoryMap({required super.scene, required super.revision});

  @override
  List<Scene> get scenes => _scenes;

  @override
  State<_StoryMap> createState() => _StoryMapState();
}

class _StoryMapState extends State<_StoryMap> with SceneCamera {
  @override
  Widget build(BuildContext context) {
    return MapLibreMap(
      options: MapOptions(
        gestures: ShowcaseGestures.of(context),
        style: ExampleData.liberty,
        maxPitch: const .fixed(80),
        bearingLimit: const .free(),
        initCamera: widget.initCamera,
      ),
      onMapCreated: onMapCreated,
      onStyleLoaded: (style) =>
          style.layers.get<FillExtrusionStyleLayer>('building-3d')?.color =
              ExampleExpressions.buildingColorByHeight,
      children: const [SourceAttribution(), MapCompass()],
    );
  }
}
