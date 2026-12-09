/// The maplibre-native-ffi binding of the platform: `maplibre_native_ffi`
/// through `dart:ffi`, or on web the `dart:js_interop` binding of its
/// WebAssembly build, which keeps the same names.
library;

export 'package:maplibre_native_ffi/maplibre_native_ffi.dart'
    if (dart.library.js_interop) 'package:maplibre_native/src/web/mln/runtime.dart';
