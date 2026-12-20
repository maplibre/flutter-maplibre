# maplibre_debug_overlays

Draws the collision boxes of labels and the tile boundaries of sources on a
[maplibre](https://pub.dev/packages/maplibre) map, with the debug overlay
plugins of [mln-rs](https://github.com/maplibre/mln-rs).

```dart
void main() {
  MapLibreRegistry.addPlugin(const DebugOverlaysPlugin());
  runApp(const MyApp());
}

// In onStyleLoaded:
if (const DebugOverlaysPlugin().isAvailable) {
  style.layers.add(CollisionBoxesStyleLayer(id: 'collision-boxes'));
  style.layers.add(
    TileBoundariesStyleLayer(id: 'tile-boundaries', sourceId: 'openmaptiles'),
  );
}
```

The build hook builds the plugin from the Rust crate in `rust/` when the app
builds, which needs [rustup](https://rustup.rs) on the computer that builds
the app. Without rustup, the app builds without the plugin and
`DebugOverlaysPlugin.isAvailable` is false. The plugin is not available on
web. See [Plugins](https://maplibre.org/flutter-maplibre/docs/plugins/) and
[Debugging](https://maplibre.org/flutter-maplibre/docs/debugging/#debug-overlays).
