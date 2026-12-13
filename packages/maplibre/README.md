<div align="center">

<img alt="MapLibre Logo" src="https://maplibre.org/img/maplibre-logos/maplibre-logo-for-light-bg.svg" width="240">

# MapLibre Flutter

[![Pub Version](https://img.shields.io/pub/v/maplibre?include_prereleases)](https://pub.dev/packages/maplibre)
[![stars](https://img.shields.io/github/stars/maplibre/flutter-maplibre?style=flat&logo=github)](https://github.com/maplibre/flutter-maplibre)
[![likes](https://img.shields.io/pub/likes/maplibre?logo=flutter)](https://pub.dev/packages/maplibre)
[![Pub Points](https://img.shields.io/pub/points/maplibre)](https://pub.dev/packages/maplibre/score)
[![Pub Downloads](https://img.shields.io/pub/dm/maplibre)](https://pub.dev/packages/maplibre)
[![codecov](https://codecov.io/gh/maplibre/flutter-maplibre/graph/badge.svg)](https://codecov.io/gh/maplibre/flutter-maplibre)
[![style: very good analysis](https://img.shields.io/badge/style-very_good_analysis-B22C89.svg)](https://pub.dev/packages/very_good_analysis)

Interactive vector maps for Flutter on Android, iOS, macOS, Windows, Linux and
web, built on [MapLibre](https://maplibre.org). Show any MapLibre or Mapbox
compatible style, from any tile provider or your own server. `maplibre` needs
no API key of its own; keys and fees depend only on the tile provider you
choose.

<p align="center">
  <a href="https://maplibre.org/flutter-maplibre/demo">
    <img src="https://raw.githubusercontent.com/maplibre/flutter-maplibre/f87f044093e3a176509d535971b5c42a3f8187ef/website/assets/images/showcase-map.jpg" alt="A 3D city colored by building height" width="49%" />
  </a>
  <a href="https://maplibre.org/flutter-maplibre/demo">
    <img src="https://raw.githubusercontent.com/maplibre/flutter-maplibre/f87f044093e3a176509d535971b5c42a3f8187ef/website/assets/images/showcase-tilt.jpg" alt="Widgets labeling summits on 3D terrain" width="49%" />
  </a>
</p>

<p align="center">
  <a href="https://maplibre.org/flutter-maplibre/docs/getting-started/setup/"><b>Get started</b></a> ·
  <a href="https://maplibre.org/flutter-maplibre/demo"><b>Live demo</b></a> ·
  <a href="https://maplibre.org/flutter-maplibre/docs/"><b>Documentation</b></a> ·
  <a href="https://pub.dev/documentation/maplibre/latest/maplibre/"><b>API reference</b></a>
</p>

</div>

## Features

- **Six platforms, one API**: Android, iOS, macOS, Windows, Linux and web,
  with the same gestures and behavior everywhere.
- **Flutter first**: maps render into a Flutter `Texture` (an HTML element on
  web), so widgets over and around the map compose like any other widget. Annotations are declarative
  layers that you update with `setState()`.
- **Fast interop**: calls MapLibre through FFI (and JS interop on web)
  instead of platform channels, and many values, such as the
  camera and the style layers, can be read synchronously.
- **The full style spec**: typed style layers, sources and expressions, vector
  and raster tiles, PMTiles, MBTiles, MapLibre Tiles (MLT), hillshading,
  heatmaps and 3D extrusions.
- **Offline maps**: download regions or the tiles along a route.
- **Batteries included**: user location, compass, scale bar, attribution, zoom
  buttons, clustering, feature queries and events for taps, drags and hover.

## Quick start

```dart
import 'package:maplibre/maplibre.dart';

MapLibreMap(
  options: MapOptions(
    style: MapStyle.url('https://demotiles.maplibre.org/style.json'),
    initCamera: .position(center: Geographic(lon: 9.17, lat: 47.68), zoom: 7),
  ),
  layers: [
    CircleLayer(
      points: [Feature(geometry: Point(Geographic(lon: 9.17, lat: 47.68)))],
      color: const .literal(Colors.blue),
      radius: const .literal(12),
    ),
  ],
)
```

See [Installation](https://maplibre.org/flutter-maplibre/docs/getting-started/setup/)
and [Platform setup](https://maplibre.org/flutter-maplibre/docs/getting-started/platforms/)
for the steps each platform needs.

## Platforms

| Platform | Package           | Rendering                              |
|----------|-------------------|----------------------------------------|
| Android  | `maplibre_native` | OpenGL ES 3.0                          |
| iOS      | `maplibre_native` | Metal                                  |
| macOS    | `maplibre_native` | Metal                                  |
| Windows  | `maplibre_native` | Vulkan, shared with Flutter via D3D11  |
| Linux    | `maplibre_native` | Vulkan, shared with Flutter via OpenGL |
| Web      | `maplibre_native` | WebGL 2 (mln-rs in WebAssembly)        |

`maplibre_native` renders with [mln-rs](https://github.com/maplibre/mln-rs)
through the [maplibre-native-ffi C API](https://github.com/maplibre/maplibre-native-ffi)
through the [maplibre_native_ffi](https://pub.dev/packages/maplibre_native_ffi)
binding, and on web the same engine built for WebAssembly, through the
browser build of maplibre-native-ffi. You only add `maplibre` to your
app.

## 👀 Preview Images

<table>
  <tbody>
    <tr>
      <td style="text-align: center;">
        <strong>3D City</strong>
        <a href="https://maplibre.org/flutter-maplibre/demo/#/showcase/3d-city"><img src="https://raw.githubusercontent.com/maplibre/flutter-maplibre/f87f044093e3a176509d535971b5c42a3f8187ef/website/assets/images/showcase-map.jpg" alt="3D City" /></a>
      </td>
      <td style="text-align: center;">
        <strong>Widgets on 3D Terrain</strong>
        <a href="https://maplibre.org/flutter-maplibre/demo/#/showcase/summits"><img src="https://raw.githubusercontent.com/maplibre/flutter-maplibre/f87f044093e3a176509d535971b5c42a3f8187ef/website/assets/images/showcase-tilt.jpg" alt="Widgets on 3D Terrain" /></a>
      </td>
      <td style="text-align: center;">
        <strong>Raster Tiles</strong>
        <a href="https://maplibre.org/flutter-maplibre/demo/#/style/layers/raster"><img src="https://raw.githubusercontent.com/maplibre/flutter-maplibre/f87f044093e3a176509d535971b5c42a3f8187ef/website/assets/images/layers/raster_layer.jpg" alt="Raster Tiles" /></a>
      </td>
    </tr>
    <tr>
      <td style="text-align: center;">
        <strong>3D Extrusions</strong>
        <a href="https://maplibre.org/flutter-maplibre/demo/#/style/layers/fill-extrusion"><img src="https://raw.githubusercontent.com/maplibre/flutter-maplibre/f87f044093e3a176509d535971b5c42a3f8187ef/website/assets/images/layers/fill_extrusion_layer.jpg" alt="3D Extrusions" /></a>
      </td>
      <td style="text-align: center;">
        <strong>Heatmaps</strong>
        <a href="https://maplibre.org/flutter-maplibre/demo/#/style/layers/heatmap"><img src="https://raw.githubusercontent.com/maplibre/flutter-maplibre/f87f044093e3a176509d535971b5c42a3f8187ef/website/assets/images/layers/heatmap_layer.jpg" alt="Heatmaps" /></a>
      </td>
      <td style="text-align: center;">
        <strong>Polygons</strong>
        <a href="https://maplibre.org/flutter-maplibre/demo/#/style/layers/fill"><img src="https://raw.githubusercontent.com/maplibre/flutter-maplibre/f87f044093e3a176509d535971b5c42a3f8187ef/website/assets/images/layers/fill_layer.jpg" alt="Polygons" /></a>
      </td>
    </tr>
    <tr>
      <td style="text-align: center;">
        <strong>Elevation</strong>
        <a href="https://maplibre.org/flutter-maplibre/demo/#/style/layers/hillshade"><img src="https://raw.githubusercontent.com/maplibre/flutter-maplibre/f87f044093e3a176509d535971b5c42a3f8187ef/website/assets/images/layers/hillshade_layer.jpg" alt="Elevation" /></a>
      </td>
      <td style="text-align: center;">
        <strong>Lines</strong>
        <a href="https://maplibre.org/flutter-maplibre/demo/#/style/layers/line"><img src="https://raw.githubusercontent.com/maplibre/flutter-maplibre/f87f044093e3a176509d535971b5c42a3f8187ef/website/assets/images/layers/line_layer.jpg" alt="Lines" /></a>
      </td>
      <td style="text-align: center;">
        <strong>Circles</strong>
        <a href="https://maplibre.org/flutter-maplibre/demo/#/style/layers/circle"><img src="https://raw.githubusercontent.com/maplibre/flutter-maplibre/f87f044093e3a176509d535971b5c42a3f8187ef/website/assets/images/layers/circle_layer.jpg" alt="Circles" /></a>
      </td>
    </tr>
    <tr>
      <td style="text-align: center;">
        <strong>Markers</strong>
        <a href="https://maplibre.org/flutter-maplibre/demo/#/style/layers/symbol"><img src="https://raw.githubusercontent.com/maplibre/flutter-maplibre/f87f044093e3a176509d535971b5c42a3f8187ef/website/assets/images/layers/symbol_layer.jpg" alt="Markers" /></a>
      </td>
      <td style="text-align: center;">
        <strong>Annotations</strong>
        <a href="https://maplibre.org/flutter-maplibre/demo/#/annotations/layers"><img src="https://raw.githubusercontent.com/maplibre/flutter-maplibre/f87f044093e3a176509d535971b5c42a3f8187ef/website/assets/images/annotations/annotations-polygon.jpg" alt="Annotations" /></a>
      </td>
      <td style="text-align: center;">
        <strong>Widget Markers</strong>
        <a href="https://maplibre.org/flutter-maplibre/demo/#/annotations/layers?type=marker"><img src="https://raw.githubusercontent.com/maplibre/flutter-maplibre/f87f044093e3a176509d535971b5c42a3f8187ef/website/assets/images/annotations/annotations-markers.jpg" alt="Widget Markers" /></a>
      </td>
    </tr>
  </tbody>
</table>

## maplibre or maplibre_gl?

There are two Flutter packages for MapLibre. They take different approaches:

|                 | `maplibre` (this package)                                   | `maplibre_gl`                                                   |
|-----------------|-------------------------------------------------------------|-----------------------------------------------------------------|
| Principle       | What can be done in Dart is done in Dart                    | What the MapLibre SDKs can do is done by the SDKs               |
| Platforms       | Android, iOS, macOS, Windows, Linux, web                    | Android, iOS, web                                               |
| Interop         | FFI, JS interop on web                                      | Platform channels, JS interop on web                            |
| Map in Flutter  | `Texture`, HTML element on web                              | Platform view, HTML element on web                              |
| API             | Declarative annotations and an imperative controller, synchronous where possible | Imperative controller, asynchronous                             |

The
[comparison](https://maplibre.org/flutter-maplibre/compare/) covers other map
packages as well.

## ❤️ Development & Contributing

All kinds of contributions are welcome. Thanks a lot if you consider to
contribute in any way! There are different ways how you can help the
development:

- 🌟 Give the project on [GitHub](https://github.com/maplibre/flutter-maplibre) a
  star and like it on [pub.dev](https://pub.dev/packages/maplibre). This helps
  the package to grow!
- 🪴 Use the package in your project
  and [share feedback](https://github.com/maplibre/flutter-maplibre/discussions/categories/show-and-tell).
- 🐛
  Open [bug reports](https://github.com/maplibre/flutter-maplibre/issues/new?assignees=&labels=bug&projects=&template=1-bug.yml)
  in case you find any.
- 💡 If you need a specific
  feature, [open a feature request](https://github.com/maplibre/flutter-maplibre/issues/new?assignees=&labels=feature&projects=&template=2-feature.yml&title=%5BFEATURE%5D+%3Ctitle%3E).
  or [post your idea as discussion](https://github.com/maplibre/flutter-maplibre/discussions/categories/ideas).
- 💬 Use the [invite link](https://slack.openstreetmap.us) to chat with us on Slack in the `#flutter-maplibre` channel.
- 📖 Enhance the package documentation.
- 💝 Sponsor MapLibre on [GitHub Sponsors](https://github.com/sponsors/maplibre)
  or [Open Collective](https://opencollective.com/maplibre).

## 😎 A huge thanks to all contributors!

[![List of contributors](https://contrib.rocks/image?repo=maplibre/flutter-maplibre)](https://github.com/maplibre/flutter-maplibre/graphs/contributors)