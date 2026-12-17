import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

/// Renders a style to an image without a map on screen, for example for
/// map thumbnails in a list or a map in a PDF.
///
/// Each call creates a map of its own that is never shown, renders one
/// image once the style and every tile, glyph and image that the image
/// needs have loaded, and releases the map again. Requests follow
/// [MapLibreNetwork], and loaded resources go to the cache that every map
/// shares.
///
/// ```dart
/// final png = await MapSnapshotter.takeSnapshot(
///   style: .url(styleUrl),
///   size: const Size(300, 200),
///   camera: .position(center: Geographic(lon: 9.17, lat: 47.68), zoom: 12),
/// );
/// ```
///
/// To capture a map that is on screen, use [MapController.takeSnapshot]
/// instead.
///
/// {@category Basic}
abstract final class MapSnapshotter {
  /// Renders [style] at [size] and [camera], encoded as a PNG image.
  ///
  /// [size] is in logical pixels, rounded to whole ones, and the image is
  /// that size multiplied by [pixelRatio], in whole pixels. [pixelRatio] must be greater than zero
  /// and defaults to the device pixel ratio, so the image has the
  /// resolution of the screen.
  ///
  /// [camera] is where the map looks. It can also fit bounds, points or a
  /// geometry into the image. Without one, the image shows the camera of
  /// the style. Labels use the forms of [textLanguage] where the fonts have
  /// them, the platform's locale by default, as
  /// [MapOptions.textLanguage] does.
  ///
  /// Throws a [MapSnapshotException] when the style or a resource that the
  /// image needs fails to load, or the image fails to render, and an
  /// [ArgumentError] for an empty or infinite [size].
  static Future<Uint8List> takeSnapshot({
    required MapStyle style,
    required Size size,
    CameraUpdate? camera,
    double? pixelRatio,
    Locale? textLanguage,
  }) {
    if (size.isEmpty || !size.isFinite) {
      throw ArgumentError.value(size, 'size', 'must be finite and not empty');
    }
    if (pixelRatio != null && !(pixelRatio > 0 && pixelRatio.isFinite)) {
      throw ArgumentError.value(
        pixelRatio,
        'pixelRatio',
        'must be finite and greater than zero',
      );
    }
    final dispatcher = PlatformDispatcher.instance;
    final locale = textLanguage ?? dispatcher.locale;
    return MapLibrePlatform.instance.takeMapSnapshot(
      style: style,
      size: size,
      camera: camera,
      pixelRatio: pixelRatio ?? dispatcher.implicitView?.devicePixelRatio ?? 1,
      textLanguage: locale.languageCode == 'und' ? '' : locale.toLanguageTag(),
    );
  }
}

/// A [MapSnapshotter] image that failed, because the style or a resource
/// that the image needs failed to load, or the image failed to render.
///
/// {@category Basic}
@immutable
final class MapSnapshotException implements Exception {
  /// Creates the failure of a [MapSnapshotter] image, described by
  /// [message].
  const MapSnapshotException(this.message);

  /// What failed.
  final String message;

  @override
  String toString() => 'MapSnapshotException: $message';
}
