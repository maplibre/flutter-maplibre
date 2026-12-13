import 'package:maplibre/maplibre.dart';

/// Styles and data without an API key, shared by the examples.
abstract final class ExampleData {
  static const liberty = MapStyle.url(
    'https://tiles.openfreemap.org/styles/liberty',
  );
  static const positron = MapStyle.url(
    'https://tiles.openfreemap.org/styles/positron',
  );
  static const dark = MapStyle.url('https://tiles.openfreemap.org/styles/dark');
  static const satellite = MapStyle.url(
    'https://tiles.versatiles.org/assets/styles/satellite/style.json',
  );

  /// The font of the glyphs of the OpenFreeMap styles.
  static const font = ['Noto Sans Regular'];

  /// A month of earthquakes, with their magnitude in `mag`.
  static const earthquakes =
      'https://maplibre.org/maplibre-gl-js/docs/assets/earthquakes.geojson';

  /// Elevation of Mapterhorn, in the Terrarium encoding, which its TileJSON
  /// doesn't state.
  static RasterDemSource terrain(String id) => RasterDemSource.url(
    id: id,
    url: 'https://tiles.mapterhorn.com/tilejson.json',
    encoding: const RasterDemTerrariumEncoding(),
  );
}
