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
/// Pin the version of `maplibre` in a package that uses it, and read the
/// changelog before you raise it.
library;

import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

export 'package:maplibre_platform_interface/maplibre_platform_interface.dart'
    show NativeRegistrationPlugin;
