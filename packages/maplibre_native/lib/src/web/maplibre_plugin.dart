import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:maplibre_native/src/map_state.dart';
import 'package:maplibre_native/src/web/loader.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

/// Web implementation of the federated MapLibre plugin, on the WebAssembly
/// build of maplibre-native-ffi.
final class MapLibrePluginWeb extends MapLibrePlatform {
  /// Registers [MapLibrePluginWeb] as the MapLibre platform on web.
  static void registerWith(Registrar registrar) =>
      MapLibrePlatform.instance = MapLibrePluginWeb();

  @override
  MapLibreMapState createWidgetState() => MapLibreMapStateNative();

  @override
  Future<void> preload() => loadNativeFfi();

  @override
  Future<OfflineManager> createOfflineManager() =>
      throw UnsupportedError('The OfflineManager can not be used on web.');
}
