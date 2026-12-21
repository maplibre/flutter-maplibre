---
icon: lucide/compass
description: 'How the packages fit together, and how maps render, take gestures and change styles.'
---

# Architecture

`maplibre` is a [federated
plugin](https://docs.flutter.dev/packages-and-plugins/developing-packages#federated-plugins)
with one implementation, `maplibre_native`, which runs
[mln-rs](https://github.com/maplibre/mln-rs), an official MapLibre map engine
written in Rust, on every platform: through the maplibre-native-ffi C API on Android, iOS, macOS,
Windows and Linux, and through its WebAssembly build in the browser. A
conditional import picks the binding and the renderer of the platform; the
map state, style controller and conversions are shared. Apps only use
`maplibre`.

## Packages

```mermaid
flowchart TB
    App(["Your app"])
    Geo["maplibre_geolocator (optional)<br/>geolocator positions → UserLocation"]
    Main["<b>maplibre</b><br/>annotation layers, UI widgets,<br/>WidgetLayer, UserLocationLayer"]
    PI["<b>maplibre_platform_interface</b><br/>MapLibreMap, MapController, StyleController,<br/>style.layers, style.sources, expressions,<br/>MapGestureDetector, OfflineManager"]
    Native["<b>maplibre_native</b><br/>MapLibreMapStateNative"]
    Wasm[("maplibre-native-ffi WebAssembly<br/>mln-rs, loaded from a CDN")]
    FFI[("maplibre_native_ffi<br/>C API on mln-rs")]

    App --> Main
    App -.-> Geo
    Geo -.-> Main
    Main --> PI
    PI --> Native
    Native -- "web: js_interop" --> Wasm
    Native -- "Android, iOS, macOS,<br/>Windows, Linux: dart:ffi" --> FFI
```

| Package                       | Content                                                                                                     |
|-------------------------------|-------------------------------------------------------------------------------------------------------------|
| `maplibre`                    | What apps import: the annotation layers, UI widgets, `WidgetLayer` and `UserLocationLayer`, and everything of the platform interface. |
| `maplibre_platform_interface` | `MapLibreMap`, the `MapController` and `StyleController` interfaces, `MapLibreMapState`, the style layers, sources and expressions, the `OfflineManager` interface and the gesture recognizer. |
| `maplibre_native`             | `MapLibreMapStateNative`: drives mln-rs through `maplibre_native_ffi` and shows its frames in a Flutter texture; on web it drives the WebAssembly build through a generated `js_interop` binding, loaded on the first map, and shows its canvas. |
| `maplibre_geolocator`         | Turns `geolocator` positions into the `UserLocation` stream of a `UserLocationLayer`.                      |

## Map widget

`MapLibreMap` creates the `MapLibreMapState` of the platform. The state is
the `MapController` of the map, and builds the same tree on every platform:

```mermaid
flowchart TB
    Map["MapLibreMap"] --> State["MapLibreMapState<br/>(implements MapController)"]
    State --> Stack["Stack"]
    Stack --> Gest["MapGestureDetector"]
    Gest --> Platform["Platform widget<br/>Texture (native) or HtmlElementView (web)"]
    Stack --> Children["MapLibreMap.children<br/>UI widgets, WidgetLayer, UserLocationLayer"]
    State -. "diffs MapLibreMap.layers" .-> LM["LayerManager"]
    LM -. "adds, updates, removes" .-> SL["style.sources, style.layers"]
```

- **Gestures** are recognized by the gesture recognizer of mln-rs on every
  platform. The platform's `MapGestureDetector` hands it the raw pointers,
  wheel steps and keys, and reports the map events that the shared state
  asks for in `MapGestureHandlers`. Widgets in `children` sit above it, so
  they receive their own pointers first.
- **Annotation layers** in `MapLibreMap.layers` are turned into GeoJSON
  sources and style layers by the `LayerManager`, which only updates what
  changed between builds.
- **Style changes** go through `style.layers` and `style.sources`. They keep
  the state of the style in Dart, so reads are synchronous, and pass changes
  to the platform through a small `StyleBackend` interface.

## Native rendering

On Android, iOS, macOS, Windows and Linux, mln-rs renders each map
off screen into a GPU texture, and Flutter shows it with a `Texture` widget.
Maps therefore compose with other widgets like any other part of the widget
tree.

```mermaid
flowchart TB
    State["MapLibreMapStateNative"]
    Renderer["MapRenderer<br/>asks for frames when the map changes"]
    Target["FrameTarget<br/>one per platform"]
    C[("maplibre-native-ffi C API on mln-rs<br/>native asset of maplibre_native_ffi")]
    Plugin["Platform plugin and GPU texture<br/>Windows: Vulkan → D3D11<br/>Linux: Vulkan → OpenGL<br/>Android: OpenGL ES → SurfaceProducer<br/>iOS, macOS: Metal → IOSurface"]
    Tex["Flutter Texture widget"]

    State --> Renderer
    Renderer -- "dart:ffi" --> C
    Renderer --> Target
    C -- "renders frames into" --> Plugin
    Target -- "ffigen / jnigen:<br/>hands over each frame" --> Plugin
    Plugin -- "texture registry" --> Tex
```

1. `MapRenderer` owns the map in the C library, attaches it to the render
   target of the platform and asks for a frame whenever the map changed.
2. mln-rs renders the frame on its own thread into the render target
   of the platform.
3. The `FrameTarget` of the platform hands the frame to its plugin, which
   marks the Flutter texture as updated. Where the platform allows it, the
   frame is shared with Flutter on the GPU, without a CPU copy.

The C library and its Dart binding come from
[maplibre_native_ffi](https://pub.dev/packages/maplibre_native_ffi). Its build
hook downloads the prebuilt library for each target. Dart calls the platform
plugins through bindings generated with ffigen (C) and jnigen
(Kotlin).

All maps and the `OfflineManager` share one database for the cache and the
offline regions.

## Web rendering

On web, `MapLibreMapStateNative` runs mln-rs in WebAssembly. Each map renders
into its own WebGL 2 canvas, which an `HtmlElementView` shows with
`pointer-events: none`, so Flutter hit-tests every pointer and
`MapGestureDetector` hands them to the gesture recognizer as on the other
platforms. On first
use, or earlier with `MapLibreMap.preload()`, the plugin loads the runtime
from a CDN (see [Platforms](../getting-started/platforms.md#web) to
self-host it).
