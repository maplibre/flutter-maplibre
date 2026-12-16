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
  double? zoom,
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
              expectedType: mln.StyleExpressionType(kind: type.toMln()),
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
      ),
    );
  } on mln.MaplibreException catch (error) {
    throw ArgumentError.value(json, 'expression', error.diagnostic);
  } finally {
    expression.dispose();
  }
}
