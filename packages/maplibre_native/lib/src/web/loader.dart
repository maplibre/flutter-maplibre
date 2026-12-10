import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:maplibre_native/src/web/mln/runtime.dart' as mln;
import 'package:web/web.dart';

/// The version of `@maplibre/native-ffi` and its runtime that maplibre_native is
/// generated from. The binding follows the C API exactly, so the runtime must
/// be this version.
const nativeFfiVersion = '0.202612.2';

/// The CDN that serves npm packages.
const _cdn = 'https://cdn.jsdelivr.net/npm';

const _setupDocs =
    'https://maplibre.org/flutter-maplibre/docs/getting-started/platforms#web';

Future<void>? _loading;

/// Whether [loadNativeFfi] completed, so that maps can be created at once.
bool get isNativeFfiLoaded => mln.isMlnModuleLoaded;

/// Loads the maplibre-native-ffi browser binding and its WebGL runtime: the
/// first map calls it, and `MapLibreMap.preload` calls it earlier.
///
/// The app can choose where they load from with a `window.flutterMapLibre`
/// object:
///
/// - `nativeFfiBaseUrl`: the URL of the folder that holds `browser.mjs` of
///   `@maplibre/native-ffi` (its `dist` folder), instead of the CDN.
/// - `nativeFfiRuntimeBaseUrl`: the URL of the folder that holds
///   `maplibre_native_ffi.js` and its `.wasm` files of
///   `@maplibre/native-ffi-runtime-webgl`, instead of the CDN.
///
/// Every map waits for the same load. A failed load is tried again by the
/// next map.
Future<void> loadNativeFfi() =>
    _loading ??= _load().catchError((Object error, StackTrace stackTrace) {
      _loading = null;
      Error.throwWithStackTrace(error, stackTrace);
    });

Future<void> _load() async {
  final binding =
      '${_folder(_option('nativeFfiBaseUrl') ?? '$_cdn/@maplibre/native-ffi@$nativeFfiVersion/dist')}'
      'browser.mjs';
  final runtime =
      '${_folder(_option('nativeFfiRuntimeBaseUrl') ?? '$_cdn/@maplibre/native-ffi-runtime-webgl@$nativeFfiVersion')}'
      'maplibre_native_ffi.js';
  try {
    await mln.loadMlnModule(binding, runtime);
  } catch (e) {
    throw StateError(
      '[MapLibre] maplibre-native-ffi could not be loaded from $binding and '
      '$runtime. $e\nSet nativeFfiBaseUrl and nativeFfiRuntimeBaseUrl of '
      'window.flutterMapLibre in web/index.html to load it from elsewhere. '
      'See $_setupDocs',
    );
  }
}

/// The absolute URL of the folder [url], which may be relative to the page.
String _folder(String url) =>
    URL(url.endsWith('/') ? url : '$url/', document.baseURI).href;

/// A string option of `window.flutterMapLibre`, or null if it isn't set.
String? _option(String name) {
  final options = globalContext['flutterMapLibre'];
  if (options == null || !options.isA<JSObject>()) return null;
  final value = (options as JSObject)[name];
  if (value == null || value.isUndefinedOrNull) return null;
  final string = value.dartify().toString().trim();
  return string.isEmpty ? null : string;
}
