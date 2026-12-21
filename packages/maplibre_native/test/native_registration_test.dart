import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native/src/map_renderer.dart';
import 'package:maplibre_native/src/registry.dart';
import 'package:maplibre_native_ffi/maplibre_native_ffi.dart' as mln;
// The C API, which the native code of a plugin calls. This test calls it
// from Dart in its place.
import 'package:maplibre_native_ffi/src/internal/c/maplibre_native_c.g.dart'
    as c;
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

import 'offscreen_target.dart';

/// A plugin whose "native code" registers the raster source type
/// `native-test` on the C registry builder, with a fetch callback that
/// counts the tile requests.
final class _NativeSourcePlugin extends MapLibrePlugin
    with NativeRegistrationPlugin {
  _NativeSourcePlugin(this.fetched);

  final StreamController<void> fetched;
  late final _fetch =
      NativeCallable<c.mln_plugin_source_fetch_tile_callbackFunction>.listener((
        Pointer<Void> _,
        Pointer<c.mln_plugin_tile_fetch_info> _,
        int request,
      ) {
        // Disposing of a request without an answer fails the tile.
        c.mln_handle_dispose(request, nullptr);
        fetched.add(null);
      });
  late final _cancel =
      NativeCallable<c.mln_plugin_source_cancel_tile_callbackFunction>.listener(
        (Pointer<Void> _, Pointer<c.mln_plugin_tile_cancel_info> _) {},
      );

  /// The registrations that [registerNative] got.
  final registrations = <NativeRegistration>[];

  @override
  String get name => 'native test';

  @override
  bool get isIncluded => true;

  @override
  Set<String> get sourceTypes => const {'native-test'};

  @override
  void registerNative(NativeRegistration registration) {
    registrations.add(registration);
    // Native code gets the C API by these addresses instead of a link.
    final register =
        Pointer<
              NativeFunction<
                Int32 Function(
                  Uint64,
                  Pointer<c.mln_plugin_source_type_options>,
                  Pointer<c.mln_plugin_source_handler>,
                  Pointer<c.mln_diagnostic>,
                )
              >
            >.fromAddress(
              registration.lookup('mln_registry_builder_register_source_type')!,
            )
            .asFunction<
              int Function(
                int,
                Pointer<c.mln_plugin_source_type_options>,
                Pointer<c.mln_plugin_source_handler>,
                Pointer<c.mln_diagnostic>,
              )
            >();
    using((arena) {
      final name = utf8.encode('native-test');
      final nameData = arena<Uint8>(name.length)
        ..asTypedList(name.length).setAll(0, name);
      final options = arena<c.mln_plugin_source_type_options>();
      options.ref
        ..size = sizeOf<c.mln_plugin_source_type_options>()
        ..fields = 0
        ..name.data = nameData.cast()
        ..name.size = name.length
        ..kind = c.MLN_PLUGIN_SOURCE_KIND_RASTER;
      final handler = arena<c.mln_plugin_source_handler>();
      handler.ref
        ..size = sizeOf<c.mln_plugin_source_handler>()
        ..fetch_tile = _fetch.nativeFunction
        ..cancel_tile = _cancel.nativeFunction
        ..user_data = nullptr
        ..release_user_data = nullptr
        ..queue = 0;
      final diagnostic = arena<c.mln_diagnostic>();
      diagnostic.ref.size = sizeOf<c.mln_diagnostic>();
      final status = register(
        registration.builder,
        options,
        handler,
        diagnostic,
      );
      if (status != 0) {
        throw StateError(
          'register_source_type failed with $status: '
          '${_messageOf(diagnostic.ref)}',
        );
      }
    });
  }
}

/// The message of [diagnostic], up to its first 0.
String _messageOf(c.mln_diagnostic diagnostic) {
  final bytes = <int>[];
  for (var i = 0; i < 4096; i++) {
    final char = diagnostic.message[i];
    if (char == 0) break;
    bytes.add(char);
  }
  return utf8.decode(bytes, allowMalformed: true);
}

/// A plugin whose native registration throws.
final class _FailingPlugin extends MapLibrePlugin
    with NativeRegistrationPlugin {
  const _FailingPlugin();

  @override
  String get name => 'failing';

  @override
  bool get isIncluded => true;

  @override
  void registerNative(NativeRegistration registration) =>
      throw StateError('no native library');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final fetched = StreamController<void>.broadcast();
  final plugin = _NativeSourcePlugin(fetched);
  const failing = _FailingPlugin();

  late Directory cache;
  setUpAll(() {
    cache = Directory.systemTemp.createTempSync('maplibre_native_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => cache.path,
        );
    // One registry for the whole test file, built by the first call.
    MapLibreRegistry.addPlugin(plugin);
    MapLibreRegistry.addPlugin(failing);
  });
  tearDownAll(() => cache.deleteSync(recursive: true));

  test('registerNative gets the registry builder', () {
    expect(sharedRegistry(), isNotNull);
    expect(plugin.registrations, hasLength(1));
    final registration = plugin.registrations.single;
    expect(registration.builder, isNot(0));
    expect(registration.lookup('mln_tile_request_deliver'), isNotNull);
    expect(registration.lookup('mln_no_such_function'), isNull);
    expect(plugin.isAvailable, isTrue);
  });

  test('a plugin whose registerNative throws is unavailable', () {
    sharedRegistry();
    expect(failing.isAvailable, isFalse);
  });

  test('a map asks the source type that the plugin registered', () async {
    final first = fetched.stream.first.timeout(const Duration(seconds: 10));
    final renderer = await MapRenderer.create(
      extent: const mln.LogicalExtent(width: 64, height: 64, scaleFactor: 1),
      localIdeographs: false,
      setUp: (map) => map.setStyle(
        const mln.JsonDocument.text({
          'version': 8,
          'sources': {
            'native': {'type': 'native-test'},
          },
          'layers': [
            {'id': 'raster', 'type': 'raster', 'source': 'native'},
          ],
        }),
      ),
      createTarget: (_) => OffscreenTarget(),
    );
    addTearDown(renderer.dispose);
    renderer
      ..start()
      ..demandFrame();
    await first;
    // Invalidating the tiles asks the native source type again.
    final second = fetched.stream.first.timeout(const Duration(seconds: 10));
    await renderer.map.invalidateSourceTiles(
      'native',
      const mln.SourceTileSelection.all(),
    );
    renderer.demandFrame();
    await second;
    // The style reads the source as a plugin source.
    expect(
      Source.fromJson('native', const {'type': 'native-test'}),
      isA<PluginSource>(),
    );
  });
}
