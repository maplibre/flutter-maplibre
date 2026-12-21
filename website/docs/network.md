---
icon: lucide/globe
description: 'Request headers, URLs and an offline switch for the styles, tiles and other resources that maps load.'
---

# Network

`MapLibreNetwork` holds static settings for how maps request their styles,
tiles, glyphs, sprites and images. They apply to every map, the ones that
exist and the ones created later, and to the downloads of the
[`OfflineManager`](offline.md). A change reaches the requests that follow it;
resources that are already loaded or cached stay as they are.

## Request transform

`requestTransform` changes the requests before they are sent: it can load
another URL, for example with a key as a query parameter, and add HTTP
headers, for example an API key for your own tile server:

```dart
MapLibreNetwork.requestTransform = (url, kind) {
  if (!url.startsWith('https://tiles.example.com/')) return null;
  return RequestChange(
    url: kind == MapResourceKind.tile ? '$url?key=$apiKey' : null,
    headers: {'Authorization': 'Bearer $token'},
  );
};
```

Return null to send a request as it is, and leave `url` null to keep its
URL. The transform may be asynchronous, for example to refresh an access
token, but every request waits for it, so answer quickly. If it throws, the
error goes to `FlutterError.onError` and the request goes out as it is.

A `User-Agent` header replaces the map's own, except on web, where the
browser sets it. Headers that the HTTP client manages, such as `Host` or
`Range`, can't be set. On web, a cross-origin request with custom headers
needs the server to allow them (a CORS preflight).

## User agent

`userAgent` sets the `User-Agent` header of every request, which some tile
servers, such as the ones of OpenStreetMap, ask to name the app:

```dart
MapLibreNetwork.userAgent = 'MyApp/1.0 (contact@example.com)';
```

Maps and the `OfflineManager` take it when they start, so set it before the
first map, for example in `main`. A `User-Agent` of the request transform
replaces it. On web, the browser sends its own.

## Offline

`offline` keeps maps and the `OfflineManager` from using the network, for
example for an "offline only" setting that guarantees that maps use no
mobile data, or to test [offline regions](offline.md) without turning off
the device network:

```dart
MapLibreNetwork.offline = true;
```

While offline, maps show what is in the cache and in the offline regions.
Requests for other resources, and offline region downloads, wait and start
once `offline` is false again. The setting applies to the whole app process,
also to the maps of other Flutter engines, and outlives a hot restart: when
the first map or `OfflineManager` of an engine starts while the process is
offline, `offline` turns true to match.

`deviceOnline` tells whether the operating system reports a network
connection, or null where that is unknown, such as before the first map
starts. Maps request nothing while it is false.

`MapLibreNetwork.reset()` removes the transform and the user agent, and goes
online again.
