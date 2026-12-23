/// The MapLibre platform of maplibre_native: `MapLibrePluginNative` on
/// Android, iOS, macOS, Windows and Linux, and `MapLibrePluginWeb` on web.
///
/// Flutter registers the plugin of the platform by itself. Apps use the
/// [maplibre](https://pub.dev/packages/maplibre) package and never need to
/// import this library.
library;

export 'src/maplibre_plugin.dart'
    if (dart.library.js_interop) 'src/web/maplibre_plugin.dart';
