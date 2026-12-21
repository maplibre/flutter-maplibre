import 'dart:ui_web' as ui_web;

import 'package:maplibre_native/src/asset_key.dart';

/// The absolute URL that the app serves its assets under, ending in `/`.
final String _assetBase = () {
  final base = Uri.base.resolve(ui_web.assetManager.getAssetUrl('')).toString();
  return base.endsWith('/') ? base : '$base/';
}();

/// [url] as the map loads it: an `asset://` URL becomes the absolute URL
/// that the app serves the asset at, so `asset://images/a.png` loads the
/// asset with the key `images/a.png`, as on the other platforms. The rest of
/// the URL stays as written, so templates such as `{z}` or `{fontstack}`
/// still reach the map.
String resolveAssetUrl(String url) {
  if (!url.startsWith(assetScheme)) return url;
  final path = url
      .substring(assetScheme.length)
      .replaceFirst(RegExp('^/+'), '');
  return '$_assetBase$path';
}

/// [style], a style JSON, with its `asset://` URLs resolved, see
/// [resolveAssetUrl] and [mapStyleUrls].
Object? resolveStyleAssetUrls(Object? style) =>
    mapStyleUrls(style, resolveAssetUrl);

/// [source], the JSON of a style source, with its `asset://` URLs resolved,
/// see [resolveAssetUrl] and [mapSourceUrls].
Map<String, Object?> resolveSourceAssetUrls(Map<String, Object?> source) =>
    mapSourceUrls(source, resolveAssetUrl);
