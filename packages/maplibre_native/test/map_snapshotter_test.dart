import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native/src/database.dart';
import 'package:maplibre_native/src/map_snapshotter.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

/// A red background with a blue polygon over the western hemisphere.
const _style = '''
{
  "version": 8,
  "sources": {
    "west": {
      "type": "geojson",
      "data": {
        "type": "Polygon",
        "coordinates": [[[-180, -80], [0, -80], [0, 80], [-180, 80], [-180, -80]]]
      }
    }
  },
  "layers": [
    {"id": "background", "type": "background", "paint": {"background-color": "#ff0000"}},
    {"id": "west", "type": "fill", "source": "west", "paint": {"fill-color": "#0000ff"}}
  ]
}
''';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory cache;
  setUpAll(() {
    cache = Directory.systemTemp.createTempSync('maplibre_native_test');
    // The runtime caches in the app's support directory.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => cache.path,
        );
  });
  tearDownAll(() => cache.deleteSync(recursive: true));

  /// The RGBA pixels of the PNG [png], with its size.
  Future<(int, int, ByteData)> decode(Uint8List png) async {
    final codec = await ui.instantiateImageCodec(png);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final pixels = await image.toByteData();
    final size = (image.width, image.height, pixels!);
    image.dispose();
    codec.dispose();
    return size;
  }

  /// The color at [x], [y] of an image [width] pixels wide, as 0xRRGGBBAA.
  int pixel(ByteData pixels, int width, int x, int y) =>
      pixels.getUint32((y * width + x) * 4);

  test('renders the style at its size, pixel ratio and camera', () async {
    final png = await takeMapSnapshot(
      createRuntime: createRuntime,
      style: const MapStyle.json(_style),
      size: const ui.Size(64, 48),
      pixelRatio: 2,
      textLanguage: '',
      camera: const CameraUpdate.position(
        center: Geographic(lon: 0, lat: 0),
        zoom: 3,
      ),
    );
    final (width, height, pixels) = await decode(png);
    expect((width, height), (128, 96));
    // The camera centers on the prime meridian: west of it is the polygon.
    expect(pixel(pixels, width, 4, 48), 0x0000ffff);
    expect(pixel(pixels, width, 123, 48), 0xff0000ff);
  });

  test('fits a camera update into the image', () async {
    final png = await takeMapSnapshot(
      createRuntime: createRuntime,
      style: const MapStyle.json(_style),
      size: const ui.Size(40, 20),
      pixelRatio: 1.5,
      textLanguage: '',
      // The prime meridian a quarter of the way from the west edge.
      camera: const CameraUpdate.bounds(
        GeoBox(west: -1, south: -0.1, east: 3, north: 0.1),
      ),
    );
    final (width, height, pixels) = await decode(png);
    expect((width, height), (60, 30));
    expect(pixel(pixels, width, 10, 15), 0x0000ffff);
    expect(pixel(pixels, width, 20, 15), 0xff0000ff);
  });

  test('a style that fails to load fails the snapshot', () async {
    await expectLater(
      takeMapSnapshot(
        createRuntime: createRuntime,
        // Nothing listens on the discard port.
        style: const MapStyle.url('http://127.0.0.1:9/style.json'),
        size: const ui.Size(16, 16),
        pixelRatio: 1,
        textLanguage: '',
      ),
      throwsA(isA<MapSnapshotException>()),
    );
  });
}
