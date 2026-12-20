import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// Moves the camera in every way the [MapController] offers, and shows
/// where it is.
@immutable
class CameraPage extends StatefulWidget {
  const CameraPage({super.key});

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  MapController? _controller;
  CameraPosition? _camera;
  var _fieldOfView = 36.87;
  String? _result;

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    return ExampleScaffold(
      info: const Text(
        'moveCamera jumps, animateCamera eases or flies. Bounds, points and '
        'geometries fit into the map with a margin. lookAt places the camera '
        'at a point in the air.',
      ),
      options: [
        const OptionHeading('Move'),
        OptionButtons(
          children: [
            OutlinedButton(
              onPressed: () => _controller?.moveCamera(
                const CameraUpdate.position(
                  center: Geographic(lon: 172.4714, lat: -42.4862),
                  zoom: 4,
                  pitch: 0,
                  bearing: 0,
                ),
              ),
              child: const Text('Jump to New Zealand'),
            ),
            OutlinedButton(
              onPressed: () => _animate(
                const CameraUpdate.position(
                  center: Geographic(lon: -18.6874, lat: 64.9445),
                  zoom: 5,
                  bearing: -50,
                  pitch: 60,
                ),
                const CameraAnimation.ease(duration: Duration(seconds: 3)),
              ),
              child: const Text('Ease to Iceland'),
            ),
            OutlinedButton(
              onPressed: () => _animate(
                const CameraUpdate.position(
                  center: Geographic(lon: 2.2945, lat: 48.8584),
                  zoom: 15,
                  bearing: 30,
                  pitch: 55,
                ),
                const CameraAnimation.fly(),
              ),
              child: const Text('Fly to Paris'),
            ),
            OutlinedButton(
              onPressed: () => _animate(
                const CameraUpdate.bounds(
                  GeoBox(
                    west: 5.894357,
                    east: 10.560848,
                    south: 45.806154,
                    north: 47.902069,
                  ),
                  margin: EdgeInsets.all(40),
                ),
                const CameraAnimation.fly(),
              ),
              child: const Text('Fit Switzerland'),
            ),
            OutlinedButton(
              onPressed: _orbit,
              child: const Text('Orbit around the center'),
            ),
            OutlinedButton(
              onPressed: () => _animate(
                // From a plane 13 km up, south east of the Zugspitze.
                const CameraUpdate.lookAt(
                  Geographic(lon: 10.9863, lat: 47.4211, elev: 2962),
                  from: Geographic(lon: 11.1, lat: 47.3, elev: 13000),
                ),
                const CameraAnimation.fly(),
              ),
              child: const Text('Look at the Zugspitze'),
            ),
            OutlinedButton(
              onPressed: () => _controller?.stopCamera(),
              child: const Text('Stop'),
            ),
          ],
        ),
        OptionSlider(
          label: 'Field of view',
          value: _fieldOfView,
          min: 10,
          max: 90,
          format: (value) => '${value.round()}°',
          onChanged: (value) {
            setState(() => _fieldOfView = value);
            _controller?.moveCamera(CameraUpdate.position(fieldOfView: value));
          },
        ),
        const OptionHeading('Read'),
        OptionButtons(
          children: [
            OutlinedButton(
              onPressed: () {
                final bounds = _controller?.getVisibleBounds();
                if (bounds == null) return;
                setState(
                  () => _result =
                      'Visible bounds: west ${bounds.west.toStringAsFixed(2)}, '
                      'south ${bounds.south.toStringAsFixed(2)}, '
                      'east ${bounds.east.toStringAsFixed(2)}, '
                      'north ${bounds.north.toStringAsFixed(2)}',
                );
              },
              child: const Text('Visible bounds'),
            ),
            OutlinedButton(
              onPressed: () {
                final controller = _controller;
                if (controller == null) return;
                final lat = controller.getCamera().center.lat;
                final meters = controller.getMetersPerPixelAtLatitude(lat);
                setState(
                  () => _result =
                      '${meters.toStringAsFixed(2)} m per pixel at the center',
                );
              },
              child: const Text('Meters per pixel'),
            ),
          ],
        ),
        if (camera != null)
          OptionStatus(
            'Center ${camera.center.lat.toStringAsFixed(4)}, '
            '${camera.center.lon.toStringAsFixed(4)}\n'
            'Zoom ${camera.zoom.toStringAsFixed(2)}, '
            'bearing ${camera.bearing.toStringAsFixed(1)}°, '
            'pitch ${camera.pitch.toStringAsFixed(1)}°'
            '${_result == null ? '' : '\n\n$_result'}',
          ),
      ],
      body: MapLibreMap(
        options: const MapOptions(
          style: ExampleData.liberty,
          maxPitch: .fixed(85),
          bearingLimit: .free(),
          // lookAt places the camera above the ground.
          centerClampedToGround: false,
          initCamera: CameraUpdate.position(
            center: Geographic(lon: 9.17, lat: 47.68),
            zoom: 3,
          ),
        ),
        onMapCreated: (controller) => _controller = controller,
        onCameraMove: (event) => setState(() => _camera = event.camera),
        onCameraMoveEnd: (event) => setState(() => _camera = event.camera),
        children: const [
          MapScalebar(),
          SourceAttribution(),
          MapControlButtons(),
          MapCompass(),
        ],
      ),
    );
  }

  Future<void> _animate(CameraUpdate update, CameraAnimation animation) async {
    final result = await _controller?.animateCamera(
      update,
      animation: animation,
    );
    if (result != null && mounted) {
      setState(() => _result = 'Animation ${result.name}');
    }
  }

  /// Turns the camera once around the center of the map.
  Future<void> _orbit() async {
    final controller = _controller;
    if (controller == null) return;
    final camera = controller.getCamera();
    for (final step in [120, 240, 360]) {
      final result = await controller.animateCamera(
        CameraUpdate.position(
          bearing: camera.bearing + step,
          pitch: camera.pitch < 45 ? 55 : camera.pitch,
        ),
        animation: const CameraAnimation.ease(
          duration: Duration(seconds: 4),
          curve: Cubic(0, 0, 1, 1),
        ),
      );
      if (result != CameraAnimationResult.completed || !mounted) return;
    }
  }
}
