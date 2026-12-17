import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:maplibre_native/src/expression_evaluator.dart' as expressions;
import 'package:maplibre_native/src/logging.dart';
import 'package:maplibre_native/src/map_snapshotter.dart' as snapshots;
import 'package:maplibre_native/src/map_state.dart';
import 'package:maplibre_native/src/mln.dart' as mln;
import 'package:maplibre_native/src/network.dart';
import 'package:maplibre_native/src/web/loader.dart';
import 'package:maplibre_native/src/web/mln/runtime.dart' as web_mln;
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

  @override
  Future<Uint8List> takeMapSnapshot({
    required MapStyle style,
    required Size size,
    required double pixelRatio,
    required String textLanguage,
    CameraUpdate? camera,
  }) => snapshots.takeMapSnapshot(
    createRuntime: _createRuntime,
    style: style,
    size: size,
    pixelRatio: pixelRatio,
    textLanguage: textLanguage,
    camera: camera,
  );

  /// Creates a runtime that requests its resources with the settings of
  /// [MapLibreNetwork] and logs to `MapLibreLog`, as the one of a map.
  static Future<mln.RuntimeHandle> _createRuntime() async {
    await loadNativeFfi();
    listenToLog();
    // `mln` is the web binding here; the cast only satisfies the analyzer,
    // which resolves `mln` to the `dart:ffi` binding.
    final runtime = web_mln.createRuntime() as mln.RuntimeHandle;
    try {
      await useNetworkSettings(runtime);
    } on Object {
      await runtime.release();
      rethrow;
    }
    return runtime;
  }
}
