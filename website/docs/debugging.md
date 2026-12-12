---
icon: lucide/bug
description: 'The map log in Dart, for app logs and bug reports.'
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
static, as the log belongs to the whole app process. Errors also reach
[`onError`](events.md).
