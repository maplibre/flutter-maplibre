import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// Turns movements and gestures on and off, and limits the camera.
@immutable
class InteractionPage extends StatefulWidget {
  const InteractionPage({super.key});

  @override
  State<InteractionPage> createState() => _InteractionPageState();
}

enum _Bearing { standard, free, locked }

/// Europe, for the max bounds.
const _europe = GeoBox(west: -12, south: 35, east: 32, north: 62);

class _InteractionPageState extends State<InteractionPage> {
  MapController? _controller;
  var _movements = const MapMovements();
  var _gestures = const MapGestures();
  var _zoom = const RangeValues(0, 22);
  var _maxPitch = 60.0;
  var _curvedPitch = true;
  _Bearing _bearing = _Bearing.standard;
  var _bounded = false;
  var _roll = 0.0;

  @override
  Widget build(BuildContext context) {
    final gestures = _gestures;
    return ExampleScaffold(
      info: const Text(
        'MapMovements says which camera movements users may make, '
        'MapGestures which gestures make them. The limits keep the camera '
        'within ranges of zoom, pitch, bearing and bounds.',
      ),
      options: [
        OptionButtons(
          children: [
            OutlinedButton(
              onPressed: () => setState(() {
                _movements = const MapMovements.none();
                _gestures = const MapGestures.none();
              }),
              child: const Text('Non-interactive'),
            ),
            OutlinedButton(
              onPressed: () => setState(() {
                _movements = const MapMovements();
                _gestures = const MapGestures();
              }),
              child: const Text('All on'),
            ),
          ],
        ),
        const OptionHeading('Movements'),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _chip('Pan', _movements.pan, (v) => _setMovements(pan: v)),
            _chip('Zoom', _movements.zoom, (v) => _setMovements(zoom: v)),
            _chip('Rotate', _movements.rotate, (v) => _setMovements(rotate: v)),
            _chip('Pitch', _movements.pitch, (v) => _setMovements(pitch: v)),
          ],
        ),
        const OptionHeading('Gestures'),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _chip('Drag', gestures.drag, (v) => _setGestures(drag: v)),
            _chip('Fling', gestures.fling, (v) => _setGestures(fling: v)),
            _chip('Pinch', gestures.pinch, (v) => _setGestures(pinch: v)),
            _chip(
              'Scroll wheel',
              gestures.scrollWheel,
              (v) => _setGestures(scrollWheel: v),
            ),
            _chip(
              'Double tap',
              gestures.doubleTap,
              (v) => _setGestures(doubleTap: v),
            ),
            _chip(
              'Double tap drag',
              gestures.doubleTapDrag,
              (v) => _setGestures(doubleTapDrag: v),
            ),
            _chip(
              'Two finger tap',
              gestures.twoFingerTap,
              (v) => _setGestures(twoFingerTap: v),
            ),
            _chip(
              'Two finger drag',
              gestures.twoFingerDrag,
              (v) => _setGestures(twoFingerDrag: v),
            ),
            _chip(
              'Secondary drag',
              gestures.secondaryDrag,
              (v) => _setGestures(secondaryDrag: v),
            ),
            _chip(
              'Box zoom',
              gestures.boxZoom,
              (v) => _setGestures(boxZoom: v),
            ),
            _chip(
              'Keyboard',
              gestures.keyboard,
              (v) => _setGestures(keyboard: v),
            ),
          ],
        ),
        OptionSlider(
          label: 'Rotate threshold',
          value: gestures.rotateThreshold,
          min: 0,
          max: 100,
          divisions: 20,
          format: (value) => '${value.round()} px',
          onChanged: (value) => _setGestures(rotateThreshold: value),
        ),
        const OptionHeading('Limits'),
        OptionRangeSlider(
          label: 'Zoom',
          values: _zoom,
          min: 0,
          max: 22,
          divisions: 22,
          onChanged: (values) => setState(() => _zoom = values),
        ),
        OptionSwitch(
          label: 'Pitch follows the zoom',
          subtitle: 'From 0° at zoom 3 to 60° at zoom 16',
          value: _curvedPitch,
          onChanged: (value) => setState(() => _curvedPitch = value),
        ),
        if (!_curvedPitch)
          OptionSlider(
            label: 'Max pitch',
            value: _maxPitch,
            min: 0,
            max: 85,
            divisions: 17,
            format: (value) => '${value.round()}°',
            onChanged: (value) => setState(() => _maxPitch = value),
          ),
        OptionChoice<_Bearing>(
          label: 'Bearing',
          values: const {
            _Bearing.standard: 'Locked below zoom 5.5',
            _Bearing.free: 'Free',
            _Bearing.locked: 'North up',
          },
          selected: _bearing,
          onChanged: (value) => setState(() => _bearing = value),
        ),
        OptionSwitch(
          label: 'Keep the camera in Europe',
          value: _bounded,
          onChanged: (value) => setState(() => _bounded = value),
        ),
        OptionSlider(
          label: 'Roll',
          value: _roll,
          min: -180,
          max: 180,
          divisions: 72,
          format: (value) => '${value.round()}°',
          onChanged: (value) {
            setState(() => _roll = value);
            _controller?.moveCamera(CameraUpdate.position(roll: value));
          },
        ),
      ],
      body: MapLibreMap(
        options: MapOptions(
          style: const MapStyle.url(
            'https://tiles.openfreemap.org/styles/liberty',
          ),
          movements: _movements,
          gestures: _gestures,
          minZoom: _zoom.start,
          maxZoom: _zoom.end,
          maxPitch: _curvedPitch ? PitchLimit.standard : .fixed(_maxPitch),
          bearingLimit: switch (_bearing) {
            _Bearing.standard => BearingLimit.standard,
            _Bearing.free => const .free(),
            _Bearing.locked => const .locked(),
          },
          maxBounds: _bounded ? _europe : null,
          initCamera: const CameraUpdate.position(
            center: Geographic(lon: 9.17, lat: 47.68),
            zoom: 4,
          ),
        ),
        onMapCreated: (controller) => _controller = controller,
        children: const [
          MapScalebar(),
          SourceAttribution(),
          MapControlButtons(),
          MapCompass(),
        ],
      ),
    );
  }

  Widget _chip(String label, bool value, ValueChanged<bool> onChanged) =>
      FilterChip(label: Text(label), selected: value, onSelected: onChanged);

  void _setMovements({bool? pan, bool? zoom, bool? rotate, bool? pitch}) =>
      setState(
        () => _movements = MapMovements(
          pan: pan ?? _movements.pan,
          zoom: zoom ?? _movements.zoom,
          rotate: rotate ?? _movements.rotate,
          pitch: pitch ?? _movements.pitch,
        ),
      );

  void _setGestures({
    bool? drag,
    bool? fling,
    bool? pinch,
    bool? scrollWheel,
    bool? doubleTap,
    bool? doubleTapDrag,
    bool? twoFingerTap,
    bool? secondaryDrag,
    bool? twoFingerDrag,
    bool? boxZoom,
    bool? keyboard,
    double? rotateThreshold,
  }) => setState(
    () => _gestures = _gestures.copyWith(
      drag: drag,
      fling: fling,
      pinch: pinch,
      scrollWheel: scrollWheel,
      doubleTap: doubleTap,
      doubleTapDrag: doubleTapDrag,
      twoFingerTap: twoFingerTap,
      secondaryDrag: secondaryDrag,
      twoFingerDrag: twoFingerDrag,
      boxZoom: boxZoom,
      keyboard: keyboard,
      rotateThreshold: rotateThreshold,
    ),
  );
}
