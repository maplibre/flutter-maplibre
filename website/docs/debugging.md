---
icon: lucide/bug
description: 'The map log in Dart, and a dump of the map state for bug reports.'
---

# Debugging

## The map log

`MapLibreLog.onMessage` receives the messages that the maps and the
[`OfflineManager`](offline.md) log, such as failed tile requests or style
warnings, so an app can pass them to its own logging:

```dart
MapLibreLog.onMessage = (message) {
  if (message.severity != MapLogSeverity.info) {
    log(message.message, name: 'maplibre.${message.category.name}');
  }
};
```

Each `MapLogMessage` has a `severity`, a `category` such as `httpRequest` or
`parseStyle`, the text and, for some categories, a `code` such as the HTTP
status. The messages still go to the platform's log too. The setting is
static, as the log belongs to the whole app process.

Not on web; errors reach
[`onError`](events.md) on every platform.

## Dump the map state

`MapController.dumpDebugLogs()` logs the internal state of a map and its
renderer to the map log. The future completes once the map ran the dump, and
the messages arrive shortly after, so keep `onMessage` set and attach what it
collected to a bug report:

```dart
// At app start: keep the latest messages.
final mapLog = Queue<MapLogMessage>();
MapLibreLog.onMessage = (message) {
  mapLog.add(message);
  if (mapLog.length > 500) mapLog.removeFirst();
};

// When the user reports a bug.
await controller.dumpDebugLogs();
```

Not on web, where it has no effect.
