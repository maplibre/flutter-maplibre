import 'dart:io';

/// The directory of the app's Flutter assets, which `asset://` URLs load
/// from: `asset://images/a.png` loads the asset with the key
/// `images/a.png`. On Android, the map reads it from the app's APK.
String flutterAssetPath() {
  if (Platform.isAndroid) return '/android_asset/flutter_assets';
  final executable = File(Platform.resolvedExecutable).parent.path;
  if (Platform.isIOS) {
    return '$executable/Frameworks/App.framework/flutter_assets';
  }
  if (Platform.isMacOS) {
    return '$executable/../Frameworks/App.framework/Resources/flutter_assets';
  }
  final separator = Platform.pathSeparator;
  return '$executable${separator}data${separator}flutter_assets';
}

/// [url] as the map loads it: unchanged, since the map loads `asset://`
/// URLs from [flutterAssetPath] itself.
String resolveAssetUrl(String url) => url;

/// [style] as the map loads it: unchanged, see [resolveAssetUrl].
Object? resolveStyleAssetUrls(Object? style) => style;

/// [source] as the map loads it: unchanged, see [resolveAssetUrl].
Map<String, Object?> resolveSourceAssetUrls(Map<String, Object?> source) =>
    source;
