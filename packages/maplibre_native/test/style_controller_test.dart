import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native/src/map_renderer.dart';
import 'package:maplibre_native/src/style_controller.dart';
import 'package:maplibre_native_ffi/maplibre_native_ffi.dart' as mln;
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

import 'offscreen_target.dart';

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

  /// A style controller on a map whose style has two background layers.
  Future<(StyleControllerNative, mln.MapHandle)> create() async {
    final renderer = await MapRenderer.create(
      extent: const mln.LogicalExtent(width: 64, height: 64, scaleFactor: 1),
      localIdeographs: false,
      setUp: (map) => map.setStyle(
        const mln.JsonDocument.text({
          'version': 8,
          'sources': <String, Object?>{},
          'layers': [
            {'id': 'a', 'type': 'background'},
            {'id': 'b', 'type': 'background'},
          ],
        }),
      ),
      createTarget: (_) => OffscreenTarget(),
    );
    addTearDown(renderer.dispose);
    final map = renderer.map;
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while ((await map.listStyleLayers()).isEmpty) {
      if (DateTime.now().isAfter(deadline)) fail('The style never loaded');
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    final style = StyleControllerNative(
      map,
      placementTransitions: renderer.setPlacementTransitions,
    );
    addTearDown(style.dispose);
    await style.load();
    return (style, map);
  }

  test('a batch completes once the map made its changes', () async {
    final (style, map) = await create();
    final layer = style.layers.get<BackgroundStyleLayer>('a')!;
    await style.batch(() {
      layer.color = const .literal(Color(0xFFFF0000));
      layer.opacity = const .literal(0.5);
    });
    expect(
      await map.getStyleLayerProperty('a', 'background-color'),
      'rgba(255,0,0,1)',
    );
    expect(await map.getStyleLayerProperty('a', 'background-opacity'), 0.5);
  });

  test('a move completes once the map moved the layer', () async {
    final (style, map) = await create();
    await style.layers.move('a');
    expect(
      [for (final info in await map.listStyleLayers()) info.id],
      ['b', 'a'],
    );
  });

  test('a change that the map rejects is logged', () async {
    final messages = <MapLogMessage>[];
    MapLibreLog.onMessage = messages.add;
    addTearDown(() => MapLibreLog.onMessage = null);
    final (style, _) = await create();
    await style.batch(() {
      style.setLayerProperty('a', 'background-color', 42, layout: false);
    });
    expect(
      messages,
      contains(
        isA<MapLogMessage>()
            .having((m) => m.severity, 'severity', MapLogSeverity.error)
            .having((m) => m.category, 'category', MapLogCategory.style)
            .having(
              (m) => m.message,
              'message',
              contains('Setting "background-color" of the layer "a" failed'),
            ),
      ),
    );
  });

  test('the sky reaches the map', () async {
    final (style, map) = await create();
    await style.batch(() {
      style.sky
        ..skyColor = const .literal(Color(0xFF199EF3))
        ..atmosphereBlend = const .literal(0.3);
    });
    expect(await map.getStyleRootProperty('sky'), {
      'sky-color': 'rgba(25,158,243,1)',
      'atmosphere-blend': closeTo(0.3, 1e-6),
    });
  });

  test('a transition reaches the map', () async {
    final (style, map) = await create();
    style.setTransition(
      const StyleTransition(
        duration: Duration(milliseconds: 500),
        delay: Duration(milliseconds: 100),
      ),
    );
    expect(await map.getStyleRootProperty('transition'), {
      'duration': 500,
      'delay': 100,
    });
  });

  test('an image source of bytes gets its image and moves', () async {
    final (style, map) = await create();
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(const Color(0xFFFF0000), ui.BlendMode.src);
    final image = await recorder.endRecording().toImage(2, 2);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    const corners = LngLatQuad(
      topLeft: Geographic(lon: 0, lat: 1),
      topRight: Geographic(lon: 1, lat: 1),
      bottomRight: Geographic(lon: 1, lat: 0),
      bottomLeft: Geographic(lon: 0, lat: 0),
    );
    await style.sources.add(
      ImageSource.bytes(
        id: 'image',
        bytes: png!.buffer.asUint8List(),
        coordinates: corners,
      ),
    );
    expect(await map.getStyleSourceJson('image'), {
      'type': 'image',
      'coordinates': corners.toJson(),
    });
    const moved = LngLatQuad(
      topLeft: Geographic(lon: 2, lat: 3),
      topRight: Geographic(lon: 3, lat: 3),
      bottomRight: Geographic(lon: 3, lat: 2),
      bottomLeft: Geographic(lon: 2, lat: 2),
    );
    await style.sources.updateImageCoordinates('image', moved);
    expect(
      ((await map.getStyleSourceJson('image'))! as Map)['coordinates'],
      moved.toJson(),
    );
  });

  test('a TileJSON source takes the attribution of its TileJSON', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      request.response
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode({
            'tilejson': '3.0.0',
            'tiles': ['http://127.0.0.1:${server.port}/{z}/{x}/{y}.png'],
            'attribution': '© Test',
            'minzoom': 2,
            'maxzoom': 9,
          }),
        );
      await request.response.close();
    });
    final (style, _) = await create();
    await style.sources.add(
      RasterSource.url(
        id: 'raster',
        url: 'http://127.0.0.1:${server.port}/tiles.json',
      ),
    );
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (!(await style.refreshAttributions()).contains('© Test')) {
      if (DateTime.now().isAfter(deadline)) {
        fail('The TileJSON never loaded: ${style.attributions}');
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    final source = style.sources.get<RasterSourceUrl>('raster')!;
    expect(source.attribution, '© Test');
  });
}
