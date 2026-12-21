/// The API of maplibre that can change in any release, also in one that is
/// not a breaking release.
///
/// It holds what depends on the C API of `maplibre_native_ffi`, which
/// changes between versions: [NativeRegistrationPlugin], for plugins whose
/// native code registers on the registry of the engine itself. Import it
/// next to `package:maplibre/maplibre.dart`:
///
/// ```dart
/// import 'package:maplibre/maplibre.dart';
/// import 'package:maplibre/unstable.dart';
/// ```
///
/// A package that uses it pins `maplibre_native_ffi` to the exact version
/// that its native code is built against, see [NativeRegistrationPlugin].
library;

import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

export 'package:maplibre_platform_interface/maplibre_platform_interface.dart'
    show NativeRegistration, NativeRegistrationPlugin;
