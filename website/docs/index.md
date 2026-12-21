---
title: 'Docs'
description: 'What the maplibre package does and where to find each part of its documentation.'
---

# Overview

This is the documentation of [maplibre](https://pub.dev/packages/maplibre),
MapLibre Flutter. It renders maps with
[mln-rs](https://github.com/maplibre/mln-rs), an official MapLibre map engine
written in Rust, on every platform: Android,
iOS, macOS, Windows, Linux and, built for WebAssembly, web.

!!! info "Version 0.5"

    These docs describe the 0.5 series. If you upgrade from 0.4.x, read the
    [migration guide](migrate/upgrade-from-v0.4.x.md).

## Getting started

- [Installation](getting-started/setup.md): add the package and check the
  supported platforms.
- [Platform setup](getting-started/platforms.md): the setup each platform
  needs.
- [First map](getting-started/usage.md): show a map and control it.
- [AI tools](getting-started/ai-tools.md): give AI coding assistants the
  current docs.

## Guides

- [Map & Camera](map.md): map options, camera, gestures, feature queries and
  paused rendering.
- [Styles](styles.md): load a map style.
- [Events](events.md): react to taps, camera changes and more.
- [User Interface](ui.md): compass, scale bar, attribution and zoom buttons.
- [User Location](user-location.md): show and follow the location of the
  user.
- [Offline & Cache](offline.md): download regions for offline use.

## Data on the map

- [Annotations](annotations/index.md): circles, markers, polygons, polylines
  and widgets, updated with `setState()`.
- [Sources](sources/index.md): GeoJSON, vector and raster tiles, images and
  video.
- [Style Layers](style-layers/index.md): every layer type of the MapLibre
  style spec, with typed [expressions](style-layers/expressions.md).

## More

- [Migration guides](migrate/upgrade-from-v0.3.x.md) from earlier versions
  and from maplibre_gl, flutter_map, google_maps_flutter and
  mapbox_maps_flutter.
- [Compare](../compare/index.md) `maplibre` with other map packages.
- [Architecture](contributing/architecture.md),
  [Local development](contributing/development.md) and
  [API guidelines](contributing/api-guidelines.md) for contributors.
