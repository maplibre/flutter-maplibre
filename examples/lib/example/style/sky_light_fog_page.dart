import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// The sky, the fog and the light of a style.
@immutable
class SkyLightFogPage extends StatefulWidget {
  const SkyLightFogPage({super.key});

  @override
  State<SkyLightFogPage> createState() => _SkyLightFogPageState();
}

typedef _Sky = ({Color sky, Color horizon, Color fog, Color light});

const _presets = <String, _Sky>{
  'Day': (
    sky: Color(0xFF5E93D1),
    horizon: Color(0xFFE3ECF6),
    fog: Color(0xFFE3ECF6),
    light: Color(0xFFFFFFFF),
  ),
  'Sunset': (
    sky: Color(0xFF3B4A8C),
    horizon: Color(0xFFF2A65A),
    fog: Color(0xFFF6C99B),
    light: Color(0xFFFFB070),
  ),
  'Night': (
    sky: Color(0xFF111725),
    horizon: Color(0xFF285DAA),
    fog: Color(0xFF1B2333),
    light: Color(0xFF8090FF),
  ),
};

class _SkyLightFogPageState extends State<SkyLightFogPage> {
  StyleController? _style;
  var _preset = 'Day';
  var _skyHorizonBlend = 0.6;
  var _horizonFogBlend = 0.5;
  var _fogGroundBlend = 0.6;
  var _lightAzimuth = 210.0;
  var _lightIntensity = 0.5;

  @override
  Widget build(BuildContext context) {
    return ExampleScaffold(
      info: const Text(
        'The sky shows above the horizon once the map is tilted. The fog '
        'fades the terrain in the distance into the fog color. The light '
        'shades the 3D buildings; its position is an azimuth and a polar '
        'angle. Each property can transition.',
      ),
      options: [
        OptionChoice<String>(
          label: 'Colors',
          values: {for (final name in _presets.keys) name: name},
          selected: _preset,
          onChanged: (value) {
            setState(() => _preset = value);
            _apply();
          },
        ),
        OptionSlider(
          label: 'Sky horizon blend',
          value: _skyHorizonBlend,
          min: 0,
          max: 1,
          onChanged: (value) {
            setState(() => _skyHorizonBlend = value);
            _style?.sky.skyHorizonBlend = .literal(value);
          },
        ),
        OptionSlider(
          label: 'Horizon fog blend',
          value: _horizonFogBlend,
          min: 0,
          max: 1,
          onChanged: (value) {
            setState(() => _horizonFogBlend = value);
            _style?.sky.horizonFogBlend = .literal(value);
          },
        ),
        OptionSlider(
          label: 'Fog ground blend',
          value: _fogGroundBlend,
          min: 0,
          max: 1,
          onChanged: (value) {
            setState(() => _fogGroundBlend = value);
            _style?.sky.fogGroundBlend = .literal(value);
          },
        ),
        OptionSlider(
          label: 'Light azimuth',
          value: _lightAzimuth,
          min: 0,
          max: 360,
          format: (value) => '${value.round()}°',
          onChanged: (value) {
            setState(() => _lightAzimuth = value);
            _style?.light.position = .literal([1.15, value, 30]);
          },
        ),
        OptionSlider(
          label: 'Light intensity',
          value: _lightIntensity,
          min: 0,
          max: 1,
          onChanged: (value) {
            setState(() => _lightIntensity = value);
            _style?.light.intensity = .literal(value);
          },
        ),
      ],
      body: MapLibreMap(
        options: const MapOptions(
          style: ExampleData.liberty,
          maxPitch: .fixed(85),
          bearingLimit: .free(),
          // Innsbruck below the Nordkette.
          initCamera: CameraUpdate.position(
            center: Geographic(lon: 11.395, lat: 47.262),
            zoom: 14.2,
            pitch: 78,
            bearing: -10,
          ),
        ),
        onStyleLoaded: _onStyleLoaded,
        children: const [SourceAttribution()],
      ),
    );
  }

  Future<void> _onStyleLoaded(StyleController style) async {
    await style.sources.add(ExampleData.terrain('terrain'));
    style
      ..setTerrain(const StyleTerrain(sourceId: 'terrain'))
      ..light.anchor = const .literal(.map);
    _style = style;
    _apply(transition: false);
  }

  /// Sets every property of the sky and the light.
  void _apply({bool transition = true}) {
    final style = _style;
    if (style == null) return;
    final preset = _presets[_preset]!;
    final duration = StyleTransition(
      duration: transition ? const Duration(seconds: 1) : Duration.zero,
    );
    style
      ..sky.skyColorTransition = duration
      ..sky.horizonColorTransition = duration
      ..sky.fogColorTransition = duration
      ..light.colorTransition = duration
      ..sky.skyColor = .literal(preset.sky)
      ..sky.horizonColor = .literal(preset.horizon)
      ..sky.fogColor = .literal(preset.fog)
      ..sky.skyHorizonBlend = .literal(_skyHorizonBlend)
      ..sky.horizonFogBlend = .literal(_horizonFogBlend)
      ..sky.fogGroundBlend = .literal(_fogGroundBlend)
      ..light.color = .literal(preset.light)
      ..light.position = .literal([1.15, _lightAzimuth, 30])
      ..light.intensity = .literal(_lightIntensity);
  }
}
