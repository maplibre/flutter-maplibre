import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';
import 'package:maplibre_web/src/loader.dart';
import 'package:maplibre_web/src/map_state.dart';

/// Web implementation of the federated MapLibre plugin, on the WebAssembly
/// build of maplibre-native-ffi.
final class MapLibrePlugin extends MapLibrePlatform {
  /// This static method registers [MapLibrePlugin] when running on web.
  static void registerWith(Registrar registrar) =>
      MapLibrePlatform.instance = MapLibrePlugin();

  @override
  MapLibreMapState createWidgetState() => MapLibreMapStateWeb();

  @override
  Future<void> preload() => loadNativeFfi();

  @override
  Future<OfflineManager> createOfflineManager() =>
      throw UnsupportedError('The OfflineManager can not be used on web.');
}
