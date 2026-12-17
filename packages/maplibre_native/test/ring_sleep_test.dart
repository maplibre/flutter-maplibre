import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native/src/frame_target.dart';
import 'package:maplibre_native/src/map_renderer.dart';
import 'package:maplibre_native_ffi/maplibre_native_ffi.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart'
    show MapLibreLog, MapLogMessage;

/// A ring that the map allocates on [device] and exports as opaque file
/// descriptors, as the Linux target does, whose frames no Flutter texture
/// shows.
final class _HeadlessRingTarget extends RingTarget {
  _HeadlessRingTarget(GpuDeviceHandle device) : super(0, device);

  int presented = 0;
  int attaches = 0;

  @override
  Future<void> attach(MapHandle map, LogicalExtent extent, Wake frameWake) {
    attaches++;
    return super.attach(map, extent, frameWake);
  }

  @override
  bool get holdsFrames => false;

  @override
  GpuExportKindFlag get exportKind => GpuExportKindFlag.opaqueFd;

  @override
  AcquiredFrameTextureKind get textureKind => AcquiredFrameTextureKind.opaqueFd;

  @override
  void presentFrame(
    ScopedAcquiredFrameTexture texture,
    AcquiredFrameInfo info,
  ) => presented++;

  @override
  void disposeTexture() {}
}

/// A device that exports rings as opaque file descriptors, or null where
/// the platform's has none, such as on Windows and macOS.
GpuDeviceHandle? _ringDevice() {
  if (!Platform.isLinux) return null;
  try {
    final device = GpuDeviceHandle.create(
      options: GpuDeviceOptions(backend: RenderBackend.vulkan),
    );
    if (device.getCapabilities().exportKinds.contains(
      GpuExportKindFlag.opaqueFd,
    )) {
      return device;
    }
  } on MaplibreException {
    // No Vulkan device.
  }
  return null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory cache;
  setUpAll(() {
    cache = Directory.systemTemp.createTempSync('maplibre_native_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => cache.path,
        );
  });
  tearDownAll(() => cache.deleteSync(recursive: true));

  final device = _ringDevice();
  tearDownAll(() => device?.dispose());

  test(
    'a ring map keeps its data while asleep and draws it when it wakes',
    () async {
      final target = _HeadlessRingTarget(device!);
      final frames = <RenderFrameResult>[];
      final renderer = await MapRenderer.create(
        extent: const LogicalExtent(width: 64, height: 64, scaleFactor: 1),
        localIdeographs: false,
        setUp: (map) => map.setStyle(
          const JsonDocument.text({
            'version': 8,
            'sources': {
              'point': {
                'type': 'geojson',
                'data': {
                  'type': 'Point',
                  'coordinates': [0, 0],
                },
              },
            },
            'layers': [
              {'id': 'background', 'type': 'background'},
              {
                'id': 'circle',
                'type': 'circle',
                'source': 'point',
                'paint': {'circle-radius': 20},
              },
            ],
          }),
        ),
        onFrameShown: frames.add,
        createTarget: (_) => target,
      );
      addTearDown(renderer.dispose);
      renderer.start();

      Future<int> featuresAtCenter() async =>
          (await renderer.queryRenderedFeatures(
            const RenderedQueryGeometry.point(ScreenPoint(x: 32, y: 32)),
          )).length;

      final deadline = DateTime.now().add(const Duration(seconds: 10));
      while (await featuresAtCenter() == 0) {
        if (DateTime.now().isAfter(deadline)) fail('The circle never drew');
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      final ring = target.ring;

      renderer.setAsleep(asleep: true);
      await renderer.onGpuQueue(() async {});
      expect(renderer.attached, isTrue);
      // The map frees the ring and keeps the features it placed.
      expect(target.ring, ring + 1);
      expect(await featuresAtCenter(), 1);

      // Demands while asleep render nothing, and the results are drained.
      final presented = target.presented;
      renderer.demandFrame();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(target.presented, presented);

      frames.clear();
      renderer.setAsleep(asleep: false);
      await renderer.onGpuQueue(() async {});
      final woken = DateTime.now().add(const Duration(seconds: 10));
      while (frames.isEmpty) {
        if (DateTime.now().isAfter(woken)) fail('The woken map drew nothing');
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      // The woken map has its tiles and labels, so its first frame is whole.
      expect(frames.first.mode, RenderMode.full);
      expect(target.presented, greaterThan(presented));
      expect(await featuresAtCenter(), 1);
    },
    skip: device == null ? 'No device exports opaque fd rings' : false,
  );

  test('a map whose target failed just before the app hid wakes', () async {
    final messages = <MapLogMessage>[];
    MapLibreLog.onMessage = messages.add;
    addTearDown(() => MapLibreLog.onMessage = null);
    final target = _HeadlessRingTarget(device!);
    final renderer = await MapRenderer.create(
      extent: const LogicalExtent(width: 64, height: 64, scaleFactor: 1),
      localIdeographs: false,
      setUp: (map) => map.setStyle(
        const JsonDocument.text({
          'version': 8,
          'sources': <String, Object?>{},
          'layers': [
            {'id': 'background', 'type': 'background'},
          ],
        }),
      ),
      createTarget: (_) => target,
    );
    addTearDown(renderer.dispose);
    renderer.start();

    // The map loses its target, as Metal work that the system rejects in
    // the background fails it; the next demand starts a recovery, whose
    // attach waits on a timer. The app hides before it fires.
    await renderer.map.detachTarget();
    renderer
      ..demandFrame()
      ..setAsleep(asleep: true);
    await renderer.onGpuQueue(() async {});
    await Future<void>.delayed(const Duration(milliseconds: 200));

    renderer.setAsleep(asleep: false);
    await renderer.onGpuQueue(() async {});
    expect(renderer.attached, isTrue);
    expect(target.attaches, 2);
    expect(
      messages.map((m) => m.message),
      isNot(contains(contains('waking the map failed'))),
    );
  }, skip: device == null ? 'No device exports opaque fd rings' : false);
}
