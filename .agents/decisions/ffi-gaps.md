# Gaps of maplibre_native_ffi

- **Native `queryRenderedFeatures` returns features in the order their
  layers were added, not their draw order after a `moveStyleLayer`** (seen on
  Windows with 0.202611.0, not checked elsewhere). The pixels follow
  the move. Hit testing of annotation layers therefore ranks hits by the
  index in `style.layers`, and the integration test checks the order by
  color.
- MapLibre Native moves to the style's camera on load only while no camera
  change happened, and `MapHandle.setOptions` with bounds counts as one (it
  passes bounds even for `unbounded`). The C API has no getter for the style's camera.
  So a map without `MapOptions.initCamera` sets its camera constraints after
  the first style loaded, and frames before that are unconstrained.
- `maplibre_native_ffi` has no call to change the tiles or the TileJSON URL of
  raster, raster DEM and vector sources. `StyleControllerNative` removes the
  layers that use the source, swaps the source and adds the layers back at
  their positions, in one command group. `getStyleSourceJson` and
  `listStyleSources` are lossy (no inline tiles or GeoJSON data), so sources
  are read from `getLoadedStyleJson` instead.
- `listStyleSources` reports the attribution of a TileJSON source, but the
  default zoom range and world bounds instead of the TileJSON's, so
  `refreshAttributions` takes only the attribution from it.
- `getLoadedStyleJson` returns the style document as it was parsed, so it only
  fills the cache on load.
- Feature queries on native don't return layers in their order, and layers with
  the same layout share one symbol placement. So the tests check the order of
  layers through symbol placement, with icons of slightly different sizes.
- `MapHandle.setStyle` completes once the style
  document parsed, and fail when it doesn't load. The map state only submits
  the style and doesn't wait: later commands run after it anyway, a failure
  reaches `onError` through the loading failed event, and a newer style
  cancels an older one.
- `setGeoJsonSourceData` prepares the data in the background, but the binding
  still `jsonEncode`s it, so `GeoJsonData.text` is decoded in Dart and
  encoded again. Newer data cancels data that isn't ready yet, which
  `setGeoJsonData` treats as done.
- The C API has no automatic database packing, so the `OfflineManager`
  offers none.
- The C API has no video sources (it only names `MLN_STYLE_SOURCE_TYPE_VIDEO`)
  and mln-rs no debug flags (tile borders, collision boxes, overdraw), so
  there is no `VideoSource` and no debug overlays.
- `addCustomLayer` takes native GPU callbacks on the render thread, which
  Dart can't serve, so there are no custom layers.
- iOS and macOS run the integration tests only in CI (iOS simulator,
  arm64 macOS), not on an iOS device or an Intel Mac.
- Linux passes `run_gl_texture_test.sh` on lavapipe and the integration
  tests under Xvfb, on zero-copy and on CPU readback. Not checked on a
  desktop with a GPU, where Flutter's OpenGL ES context may lack
  `GL_EXT_memory_object_fd`; Wayland compositors share frames as dma-buf
  EGLImages, which would be the alternative. The texture callbacks set a
  `GError` with every `FALSE`, as Flutter's engine dereferences it.
- x86_64 iOS simulators have no published C library (macOS has an x64
  one).
- The C library targets macOS 14.3, above Flutter's minimum of 12.0, so
  apps must raise their macOS target.
- The IOSurface ring has only run in CI. Not checked: iOS devices, and
  whether a GPU read of Flutter outlasts the two slots the ring holds for it
  (tearing; none seen).
- The DXGI shared texture ring has not run with a GPU: CI's lavapipe has no
  adapter LUID, so Windows CI reads frames back.
- Touch tilt and double-tap-drag are not tested on Windows touchscreens.
- No call lists the images of a style, so there is no `listImages`. The
  missing-image event arrives after the frame was drawn without the image,
  so `resolveStyleImage` adds it a frame late.
- No call tells whether a style has an image or reads its size and options
  alone, so `hasImage` and `updateImage` read the whole image back with
  `getStyleImage`, copying every pixel across FFI (and `StyleImageInfo`
  copies them again). That is a full read-back on every frame of an
  animated icon, and after every `resolveStyleImage`.
- The missing-image event doesn't say which style asked. The tiles of a
  source that a style change keeps (same id and data) ask again for the
  images of the replaced style, as requests of the new one, so native
  resolves and reports those for the new style.
- On OpenGL ES, `MapHandle.setTarget` with another window gives the map a
  new renderer (the GL backend of mln-rs can't move to a new surface), which
  drops the label placement, so labels fade in again. A sleeping Android map
  therefore keeps its Surface instead of releasing it, and a Surface that
  Flutter replaces (a resize, a memory trim) still costs the placement.
- The plugin module ABI of `RegistryBuilderHandle.loadPlugin`
  (`maplibre_plugin_abi.h`) registers layers, expressions, projections,
  style members, routers and feature transforms, but no source types, so
  a plugin module can't add them. `NativeRegistrationPlugin.registerNative` lets a
  plugin's native code register them on the C registry builder instead,
  which ties that code to the exact `maplibre_native_ffi` version. A source
  registration in the module ABI would let plugin modules (also wasm ones)
  add source types through the host table, without that tie.
- The web runtime package (`@maplibre/native-ffi-runtime-*`) installs no
  plugin bridge (`mlnWebSetPluginBridge`; mln-rs ships it as
  `ffi/c/web-package/plugin_bridge.js`), so `loadPlugin` with a web module
  fails there, and Dart build hooks build no wasm. Plugins are therefore
  native only; on web `MapLibrePlugin.isAvailable` is false and the
  registry skips every plugin.
- `PluginTileCancelInfo` has only the source id, its JSON and the tile, and
  the handler of a source type is shared by every runtime, so a cancel
  can't be matched to the map or the `TileRequestHandle` it belongs to.
  Two maps with a source of the same id (the same style twice, or a map
  and its overview) look alike. So a cancel only marks the requests as a
  hint (`TileRequest.isCancelled`) and every request is still answered;
  dropping it would leave the other map without the tile. A request id or
  the runtime in the fetch and cancel info would let a cancel stop exactly
  one request.
- **A fallback font face that fails to load (a missing file, no network)
  blanks the characters of its `unicode-range` instead of falling through to
  the next face that covers them** (0.202612.5). The map takes each
  character from the first face whose range covers it. The docs of
  `MapOptions.fallbackFonts` say so.
- **The web build loads no `asset://` URLs** (0.202612.5: "Asset URLs are
  unavailable in the browser", and the resource transform only sees
  network URLs). So on web, the URLs that Dart hands the map, in style
  JSON, sources, image sources and fallback fonts, are rewritten to the
  URLs the app serves its assets at (`resolveAssetUrl`), and an `asset://`
  style URL loads through the asset bundle (`style_document.dart`, shared
  with `MapSnapshotter`). Only the keys that hold URLs are rewritten
  (`mapStyleUrls`, `mapSourceUrls`), so inline GeoJSON isn't copied, and
  the path is appended to the asset base as written, as
  `assetManager.getAssetUrl` would encode the `{z}` and `{fontstack}`
  templates. A remote style's own `asset://` URLs stay unresolved there.
- **`MapHandle.detachTarget` can complete, or fail with "not attached",
  while `getRenderSnapshot()` still reports `RenderState.detaching`** (seen
  in about one of a hundred recoveries on Linux with 0.202612.5). An attach
  then fails as the map "already has an attached render target".
  `FrameTarget.detach` therefore waits, up to two seconds, until the state
  leaves `detaching`, and logs a detach that takes longer. Drop the wait
  once `detachTarget` completes only after the state left `detaching`.
- `ViewLocationInfo.occluded` covers only the far side of the globe, not
  3D terrain in front of a location, so `MapController.isOccluded` ignores
  terrain.
- `latLngBoundsForCamera` of a pitched flat map ends at the camera center
  (north = 47.0 at zoom 6, pitch 85, center 47°N) instead of the far edge
  of the map, so `visibleBoundsFor` is smaller than `getVisibleBounds`
  there. On a globe, without pitch and across the antimeridian it matches.
- **The C API can't tell which HTTP headers a resource transform may set.**
  mln-rs has `is_managed_http_header` (the list `MANAGED_HEADERS` of
  `crates/core/engine/src/resources.rs`), and its Rust path strips those
  headers with a warning (`sanitize_headers`), but the C path
  (`ffi/c/src/transforms.rs`) rejects the whole response for one of them,
  for a name that isn't a token or for a value with a control byte.
  `RequestChangeExt` therefore copies the list and the checks, and leaves
  such headers out in Dart.
