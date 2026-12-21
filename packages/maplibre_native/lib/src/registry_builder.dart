/// The value of the C handle of a registry builder, for
/// `MapLibrePlugin.registerNative`.
library;

export 'registry_builder_io.dart'
    if (dart.library.js_interop) 'web/registry_builder.dart';
