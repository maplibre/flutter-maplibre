import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native_ffi/maplibre_native_ffi.dart';

/// Loads the MapLibre Native C library through the `maplibre_native_ffi` code
/// asset and creates and releases a runtime and a map, without rendering.
void main() {
  test('loads the native library', () {
    expect(cVersion(), isNotNull);
    expect(getLibraryCapabilities(), isNotNull);
  });

  test('creates and releases a runtime and a map', () async {
    final runtime = RuntimeHandle.create();
    final map = runtime.createMap(
      const MapCreateOptions(
        initialExtent: LogicalExtent(width: 256, height: 256, scaleFactor: 1),
      ),
    );
    await map.ready;
    await map.setStyle(
      const JsonDocument.text({
        'version': 8,
        'sources': <String, Object?>{},
        'layers': <Object?>[],
      }),
    );
    await map.release();
    await runtime.release();
  });
}
