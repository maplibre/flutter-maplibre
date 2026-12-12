import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native/src/frame_target.dart';
import 'package:maplibre_native/src/map_renderer.dart';
import 'package:maplibre_native/src/style_controller.dart';
import 'package:maplibre_native_ffi/maplibre_native_ffi.dart' as mln;
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

/// A target that renders offscreen, without a Flutter texture.
final class _OffscreenTarget extends FrameTarget {
  @override
  int get textureId => 0;

  @override
  mln.RenderSessionHandle attach(
    mln.MapHandle map,
    mln.LogicalExtent extent,
    mln.Wake frameWake,
  ) => map.attach(
    mln.RenderTarget.offscreen(
      mln.OffscreenTarget(logicalSize: logicalSize(extent)),
    ),
    mln.RenderSessionAttachOptions(
      driver: mln.RenderDriverKind.coreWorker,
      frameWake: frameWake,
    ),
  );

  @override
  Future<void> resize(
    mln.RenderSessionHandle session,
    mln.LogicalExtent extent,
  ) => session.resize(extent);

  @override
  Future<bool> present(mln.RenderSessionHandle session) async => true;

  @override
  void releaseTexture() {}

  @override
  void restoreTexture() {}

  @override
  void dispose() {}
}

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
      setUp: (map) => map.setStyleJson({
        'version': 8,
        'sources': <String, Object?>{},
        'layers': [
          {'id': 'a', 'type': 'background'},
          {'id': 'b', 'type': 'background'},
        ],
      }),
      createTarget: (_) => _OffscreenTarget(),
    );
    addTearDown(renderer.dispose);
    final map = renderer.map;
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while ((await map.listStyleLayers()).isEmpty) {
      if (DateTime.now().isAfter(deadline)) fail('The style never loaded');
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    final style = StyleControllerNative(map);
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

  test('the elevation is null without terrain', () async {
    final renderer = await MapRenderer.create(
      extent: const mln.LogicalExtent(width: 64, height: 64, scaleFactor: 1),
      localIdeographs: false,
      setUp: (map) => map.setStyleJson({
        'version': 8,
        'sources': <String, Object?>{},
        'layers': <Object?>[],
      }),
      createTarget: (_) => _OffscreenTarget(),
    );
    addTearDown(renderer.dispose);
    final projection = renderer.map.projectionCreate();
    addTearDown(projection.release);
    expect(
      projection.getTerrainElevation(
        const mln.LatLng(latitude: 0, longitude: 0),
      ),
      const mln.MapProjectionTerrainElevationResult(),
    );
  });
}
