import 'dart:ui_web' as ui_web;

import 'package:maplibre_native/src/asset_key.dart';

/// [url] as the map loads it: an `asset://` URL becomes the absolute URL
/// that the app serves the asset at, so `asset://images/a.png` loads the
/// asset with the key `images/a.png`, as on the other platforms.
String resolveAssetUrl(String url) {
  final key = assetKeyOf(url);
  if (key == null) return url;
  return Uri.base.resolve(ui_web.assetManager.getAssetUrl(key)).toString();
}

/// [json] with every `asset://` URL in it resolved, see [resolveAssetUrl].
Object? resolveAssetUrls(Object? json) => switch (json) {
  final String url => resolveAssetUrl(url),
  final Map<String, Object?> map => {
    for (final MapEntry(:key, :value) in map.entries)
      key: resolveAssetUrls(value),
  },
  final List<Object?> list => [for (final item in list) resolveAssetUrls(item)],
  _ => json,
};
