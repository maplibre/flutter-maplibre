import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

/// The kind of resource that a map requests.
///
/// {@category Network}
enum MapResourceKind {
  /// A resource of no other kind.
  unknown,

  /// A style JSON.
  style,

  /// The TileJSON of a source.
  source,

  /// A tile.
  tile,

  /// A glyph range of a font.
  glyphs,

  /// The image of a sprite.
  spriteImage,

  /// The JSON index of a sprite.
  spriteJson,

  /// An image, such as the one of an image source.
  image,
}

/// Changes a request before a map sends it: the URL to load instead, and
/// headers to send with it. Return null to send the request as it is.
///
/// Runs for every request of every map and of the [OfflineManager], and the
/// request waits for it, so answer quickly. It may be asynchronous, for
/// example to refresh an access token.
///
/// {@category Network}
typedef RequestTransform = FutureOr<RequestChange?> Function(
  String url,
  MapResourceKind kind,
);

/// What a [RequestTransform] changes about a request.
///
/// {@category Network}
@immutable
class RequestChange {
  /// Loads [url] instead of the request's URL, if given, and sends
  /// [headers] with the request.
  const RequestChange({this.url, this.headers = const {}});

  /// The URL to load instead, or null to keep the request's URL.
  final String? url;

  /// The headers to send, by name.
  ///
  /// Header names ignore letter case. `User-Agent` and `Accept` replace the
  /// map's own, except on web, where the browser sets the user agent.
  /// Headers that the HTTP client manages, such as `Host` or `Range`, can't
  /// be set, and a redirect to another origin drops the headers. On web, the
  /// browser asks the server for permission (a CORS preflight) before a
  /// cross-origin request with custom headers, and a request with custom
  /// headers fails if the server redirects it.
  final Map<String, String> headers;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RequestChange &&
          url == other.url &&
          mapEquals(headers, other.headers);

  @override
  int get hashCode => Object.hash(
    url,
    Object.hashAllUnordered(
      headers.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );

  @override
  String toString() => 'RequestChange(url: $url, headers: $headers)';
}

/// How every map and the [OfflineManager] request their resources.
///
/// The settings apply to every map, the ones that exist and the ones created
/// later, and to the downloads of the [OfflineManager]:
///
/// ```dart
/// MapLibreNetwork.requestTransform = (url, kind) {
///   if (!url.startsWith('https://tiles.example.com/')) return null;
///   return RequestChange(headers: {'Authorization': 'Bearer $token'});
/// };
/// ```
///
/// {@category Network}
abstract final class MapLibreNetwork {
  static RequestTransform? _requestTransform;
  static var _offline = false;
  static String? _userAgent;
  static final _changes = _Changes();

  /// Changes the URL and headers of every request, or null to send every
  /// request as it is. Defaults to null.
  ///
  /// An error that it throws is reported to [FlutterError.onError], and the
  /// request goes out as it is.
  static RequestTransform? get requestTransform => _requestTransform;

  static set requestTransform(RequestTransform? value) {
    if (value == _requestTransform) return;
    _requestTransform = value;
    _changes.notify();
  }

  /// Whether maps and the [OfflineManager] use only the cache and the
  /// offline regions, and request nothing from the network. Defaults to
  /// false, where they use the network while the device has one.
  ///
  /// While offline, maps show the resources that are cached or in an
  /// offline region. Requests for the others, and offline region
  /// downloads, wait and start once [offline] is false again. Use it for an
  /// "offline only" setting that guarantees that maps use no mobile data,
  /// or to test offline regions without turning off the device network.
  ///
  /// The setting applies to the whole app process, also to the maps of
  /// other Flutter engines, and it outlives a hot restart. When the first
  /// map or [OfflineManager] of an engine starts while the process is
  /// offline, [offline] turns true to match.
  static bool get offline => _offline;

  static set offline(bool value) {
    if (value == _offline) return;
    _offline = value;
    _changes.notify();
  }

  /// The `User-Agent` header of every request, or null for the default of
  /// the map library. Some tile servers, such as the ones of OpenStreetMap,
  /// ask for one that names the app. A [requestTransform] that sets the
  /// header overrides it for its requests.
  ///
  /// Maps and the [OfflineManager] take the setting when they start, so set
  /// it before the first one. Browsers send their own header, so it changes
  /// nothing on web.
  static String? get userAgent => _userAgent;

  static set userAgent(String? value) {
    if (value == _userAgent) return;
    _userAgent = value;
    _changes.notify();
  }

  /// Whether the device has a network connection, as the operating system
  /// reports it, or null where it is unknown, such as before the first map
  /// or [OfflineManager] starts. Maps request nothing from the network
  /// while it is false, as while [offline] is true.
  static bool? get deviceOnline => MapLibrePlatform.instance.deviceOnline;

  /// Notifies the platform implementations when a setting changes.
  static Listenable get changes => _changes;

  /// What [requestTransform] changes about a request for [url] of [kind], or
  /// null if it is null, keeps the request or fails.
  static Future<RequestChange?> transformRequest(
    String url,
    MapResourceKind kind,
  ) async {
    final transform = _requestTransform;
    if (transform == null) return null;
    try {
      return await transform(url, kind);
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'maplibre',
          context: ErrorDescription('while transforming the request for $url'),
        ),
      );
      return null;
    }
  }

  /// Restores the defaults: no request transform, the default user agent
  /// and online.
  static void reset() {
    requestTransform = null;
    userAgent = null;
    offline = false;
  }
}

class _Changes extends ChangeNotifier {
  void notify() => notifyListeners();
}
