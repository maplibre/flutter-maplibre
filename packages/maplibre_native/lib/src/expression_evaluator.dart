import 'dart:math' as math;

import 'package:maplibre_native/src/extensions.dart';
import 'package:maplibre_native/src/mln.dart' as mln;
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

/// Evaluates the style expression [json] with mln-rs, see
/// `MapLibrePlatform.evaluateExpression`. The binding must be loaded: on
/// Android after `AndroidPlugin.initialize`, on web after `loadNativeFfi`.
///
/// Throws an [ArgumentError] when mln-rs rejects the expression or its
/// evaluation.
Object? evaluateExpression(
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
}) {
  final mln.StyleExpressionHandle expression;
  try {
    expression = mln.StyleExpressionHandle.create(
      json,
      options: type == null
          ? null
          : mln.StyleExpressionOptions(
              expectedType: mln.StyleExpressionType(
                kind: type.toMln(),
                itemKind:
                    itemType?.toMln() ?? mln.StyleExpressionTypeKind.value,
                itemCount: itemCount,
              ),
            ),
    );
  } on mln.MaplibreException catch (error) {
    throw ArgumentError.value(json, 'expression', error.diagnostic);
  }
  try {
    return expression.evaluate(
      inputs: mln.StyleExpressionInputs(
        zoom: zoom,
        colorRampParameter: progress,
        feature: feature,
        featureState: featureState.isEmpty ? null : featureState,
        globalState: globalState.isEmpty ? null : globalState,
        availableImages: availableImages,
        canonicalTileId: _tileOf(feature, zoom ?? 0),
        camera: camera == null
            ? null
            : mln.StyleExpressionCamera(
                zoom: camera.zoom,
                bearing: camera.bearing,
                pitch: camera.pitch,
                roll: camera.roll,
                fieldOfView: camera.fieldOfView,
                center: camera.center.toMln(),
                centerAltitude: camera.centerAltitude,
              ),
      ),
    );
  } on mln.MaplibreException catch (error) {
    throw ArgumentError.value(json, 'expression', error.diagnostic);
  } finally {
    expression.dispose();
  }
}

/// The tile at [zoom] that holds the first position of the GeoJSON
/// [feature], which the map would read it from, or null for no feature.
mln.CanonicalTileId? _tileOf(Object? feature, double zoom) {
  if (feature is! Map<String, Object?>) return null;
  var coordinates = switch (feature['geometry']) {
    {'coordinates': final Object? coordinates} => coordinates,
    {'geometries': [{'coordinates': final Object? coordinates}, ...]} =>
      coordinates,
    _ => null,
  };
  while (coordinates is List<Object?> &&
      coordinates.isNotEmpty &&
      coordinates.first is List<Object?>) {
    coordinates = coordinates.first;
  }
  if (coordinates case [final num lon, final num lat, ...]) {
    final z = zoom.floor().clamp(0, 24);
    final tiles = 1 << z;
    final x = (lon + 180) / 360 * tiles;
    final sin = math.sin(lat.clamp(-85.0511, 85.0511) * math.pi / 180);
    final y = (0.5 - math.log((1 + sin) / (1 - sin)) / (4 * math.pi)) * tiles;
    return mln.CanonicalTileId(
      z: z,
      x: x.floor().clamp(0, tiles - 1),
      y: y.floor().clamp(0, tiles - 1),
    );
  }
  return null;
}
