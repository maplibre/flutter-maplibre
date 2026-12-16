import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:maplibre_native/src/expression_evaluator.dart' as expressions;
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

  @override
  Future<Object?> evaluateExpression(
    Object? json, {
    ExpressionType? type,
    ExpressionType? itemType,
    int itemCount = 0,
    double? zoom,
    CameraPosition? camera,
    Object? feature,
    Map<String, Object?> featureState = const {},
    Map<String, Object?> globalState = const {},
    double? progress,
    List<String> availableImages = const [],
  }) async {
    await loadNativeFfi();
    return expressions.evaluateExpression(
      json,
      type: type,
      itemType: itemType,
      itemCount: itemCount,
      zoom: zoom,
      camera: camera,
      feature: feature,
      featureState: featureState,
      globalState: globalState,
      progress: progress,
      availableImages: availableImages,
    );
  }
}
