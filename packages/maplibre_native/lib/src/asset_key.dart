/// The scheme of the URLs of the app's Flutter assets.
const assetScheme = 'asset://';

/// The key of the Flutter asset that the `asset://` URL [url] names, or
/// null for any other URL: `asset://images/a%20b.png` names `images/a b.png`.
String? assetKeyOf(String url) {
  if (!url.startsWith(assetScheme)) return null;
  var path = url.substring(assetScheme.length);
  final end = path.indexOf(RegExp('[?#]'));
  if (end >= 0) path = path.substring(0, end);
  return Uri.decodeComponent(path.replaceFirst(RegExp('^/+'), ''));
}

/// The `asset://` URL of the Flutter asset with the key [key].
String assetUrlOf(String key) =>
    '$assetScheme${key.split('/').map(Uri.encodeComponent).join('/')}';

/// [style], a style JSON, with [resolve] applied to the URLs in it: the
/// sprite, the glyphs, the font faces and the URLs of its sources, see
/// [mapSourceUrls]. Anything but a JSON object is returned as is.
Object? mapStyleUrls(Object? style, String Function(String url) resolve) {
  if (style is! Map<String, Object?>) return style;
  return {
    ...style,
    if (style['sprite'] case final sprite?)
      'sprite': switch (sprite) {
        final String url => resolve(url),
        final List<Object?> sprites => [
          for (final sprite in sprites)
            if (sprite case {'url': final String url})
              {...sprite as Map<String, Object?>, 'url': resolve(url)}
            else
              sprite,
        ],
        _ => sprite,
      },
    if (style['glyphs'] case final String glyphs) 'glyphs': resolve(glyphs),
    if (style['font-faces'] case final fontFaces?)
      'font-faces': _mapStrings(fontFaces, resolve),
    if (style['sources'] case final Map<String, Object?> sources)
      'sources': {
        for (final MapEntry(:key, :value) in sources.entries)
          key: value is Map<String, Object?>
              ? mapSourceUrls(value, resolve)
              : value,
      },
  };
}

/// [source], the JSON of a style source, with [resolve] applied to its
/// URLs: `url`, `tiles`, `urls` and `data` when it is a URL.
Map<String, Object?> mapSourceUrls(
  Map<String, Object?> source,
  String Function(String url) resolve,
) {
  List<Object?> mapList(List<Object?> urls) => [
    for (final url in urls)
      if (url is String) resolve(url) else url,
  ];
  return {
    ...source,
    if (source['url'] case final String url) 'url': resolve(url),
    if (source['tiles'] case final List<Object?> tiles) 'tiles': mapList(tiles),
    if (source['urls'] case final List<Object?> urls) 'urls': mapList(urls),
    if (source['data'] case final String data) 'data': resolve(data),
  };
}

/// [json] with [resolve] applied to every string in it.
Object? _mapStrings(Object? json, String Function(String) resolve) =>
    switch (json) {
      final String value => resolve(value),
      final Map<String, Object?> map => {
        for (final MapEntry(:key, :value) in map.entries)
          key: _mapStrings(value, resolve),
      },
      final List<Object?> list => [
        for (final item in list) _mapStrings(item, resolve),
      ],
      _ => json,
    };
