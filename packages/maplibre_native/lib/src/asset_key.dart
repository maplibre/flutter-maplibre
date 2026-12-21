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
