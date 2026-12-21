import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:maplibre_native/src/asset_key.dart';
import 'package:maplibre_native/src/asset_url.dart';
import 'package:maplibre_native/src/mln.dart' as mln;
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

/// The document of [style] as the map loads it, or null for a style that
/// has to be loaded from the app's assets first, see [styleDocument].
///
/// The `asset://` URLs in a JSON style are resolved. Throws a
/// [FormatException] for JSON that doesn't parse.
mln.JsonDocument? styleDocumentNow(MapStyle style) => switch (style) {
  MapStyleJson(:final json) => mln.JsonDocument.text(
    resolveStyleAssetUrls(jsonDecode(json)),
  ),
  // A browser map loads no asset URLs, so the style is loaded as an asset
  // style, whose own asset URLs are resolved.
  MapStyleUrl(:final url) when kIsWeb && assetKeyOf(url) != null => null,
  MapStyleUrl(:final url) => mln.JsonDocument.url(url),
  MapStyleFile(:final path) => mln.JsonDocument.url(Uri.file(path).toString()),
  MapStyleAsset() => null,
};

/// The document of [style] as the map loads it, with an asset style read
/// from [bundle] and the `asset://` URLs in it resolved.
Future<mln.JsonDocument> styleDocument(
  MapStyle style,
  AssetBundle bundle,
) async {
  if (styleDocumentNow(style) case final document?) return document;
  final key = switch (style) {
    MapStyleAsset(:final asset) => asset,
    MapStyleUrl(:final url) => assetKeyOf(url)!,
    _ => throw StateError('$style needs no asset'),
  };
  final json = await bundle.loadString(key);
  return mln.JsonDocument.text(resolveStyleAssetUrls(jsonDecode(json)));
}
