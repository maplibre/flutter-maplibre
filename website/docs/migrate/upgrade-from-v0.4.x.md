---
title: 'Upgrade to 0.5'
icon: lucide/arrow-up-right
description: 'Every breaking change of 0.5 and how to update code written for 0.4.'
---

# Upgrade from 0.4.x to 0.5

In 0.5, Android, iOS, macOS, Windows and Linux render with
[mln-rs](https://github.com/maplibre/mln-rs), through version 0.202612.2 of
[maplibre-native-ffi](https://github.com/maplibre/maplibre-native-ffi). Web
still uses MapLibre GL JS. The
[changelog](https://pub.dev/packages/maplibre/changelog) lists every change.

## 1. Update the dependency

```yaml title="pubspec.yaml"
dependencies:
  maplibre: ^0.5.0
```

Remove `hooks.user_defines.maplibre_native_ffi.backend` from your
`pubspec.yaml` if you set it. The C library now picks its backend at run
time: Vulkan on Windows and Linux, OpenGL ES on Android, and Metal on iOS and
macOS.

## 2. Removed API

| 0.4                                  | 0.5                                                   |
|--------------------------------------|-------------------------------------------------------|
| `MapOptions.debugOverlays`, `MapDebugOverlays` | Removed.                                    |
| `VideoSource`                        | Removed.                                              |
| `onContextLost`, `onContextRestored`, `onProjectionChanged` | Removed.                       |
| `window.flutterMapLibre` gl-js and PMTiles options | Replaced by `nativeFfiBaseUrl` and `nativeFfiRuntimeBaseUrl`, see [Platform setup](../getting-started/platforms.md#web). |
| `OfflineTileCountLimitException`     | Removed. Regions have no tile count limit.            |
| `MapLibreNativeView` (`maplibre_native`) | Removed. Use `MapLibreMap`.                      |
| `MapOptions(fastPforEnabled: …)`     | Removed. MLT tiles that use FastPFOR always decode.   |
| `GestureCameraSink`, `GestureCameraUpdate`, `GestureVelocity`, `MapGestureDetector` and the momentum constants (`maplibre_platform_interface`) | Removed. A platform builds its gesture detector in `MapLibreMapState.gestureDetector` from `MapGestureHandlers`. |

## 3. Behavior changes

- Web renders with mln-rs, as every other platform does, instead of
  maplibre-gl-js. Maps behave the same on every platform. The first map
  downloads about 2.8 MB, which `MapLibreMap.preload()` can start earlier.
  `maplibre_native` implements web too, so remove `maplibre_web` if your
  app depends on it directly.

- `StyleController.setProjection` (globe, vertical perspective) and
  `StyleController.light` now work on every platform, not only on web.
- `MapOptions.localIdeographFontFamily` is now the `bool`
  `MapOptions.localIdeographs`, on by default, which draws CJK labels with
  the device's fonts on every platform. The system picks the fonts, so
  replace a font-family list with `true`, and `null` with `false`.
- After a fling, the map glides with the momentum of mln-rs on every
  platform, including web. A bearing that ends within 7° of north snaps to
  north. A scroll wheel or a double tap zooms in eased steps, and quick wheel
  notches merge into one zoom, on every platform.
- The gesture recognizer of mln-rs recognizes the gestures from the raw
  pointers on every platform. A right-button or Ctrl + left-button drag
  turns the map 0.5° per pixel to the right, the same above and below the
  center, and tilts it 0.5° per pixel. `MapGestures.rotateThreshold` is in
  logical pixels along the circle of the fingers, 25 by default, instead
  of degrees; a value of 15 degrees is about 13 px for fingers 100 px
  apart. A double tap and drag zooms even when `onDoubleClick` prevents the
  double tap zoom. A two-finger tap zooms out (`MapGestures.twoFingerTap`).
  A map in a scroll view takes every drag that starts on it while it can
  pan, and a scroll wheel over it doesn't scroll the view.
- `StyleLayers.move`, `StyleLayer.moveBelow` and `StyleController.batch`
  return a `Future` that completes once the map made the changes. Await
  them, or wrap them in `unawaited()` where the `unawaited_futures` lint
  asks for it. A style change that returns no future and that the map
  rejects, such as a layer property, now goes to `MapLibreLog`.
- `MapOptions.minPitch` and `maxPitch` accept up to 180° on every platform,
  not only up to 60° off web and 85° on web.
