import 'package:maplibre/maplibre.dart';

/// Styles and data without an API key, shared by the examples.
abstract final class ExampleData {
  /// The URL of [liberty], e.g. for an offline region.
  static const libertyUrl = 'https://tiles.openfreemap.org/styles/liberty';
  static const liberty = MapStyle.url(libertyUrl);
  static const positron = MapStyle.url(
    'https://tiles.openfreemap.org/styles/positron',
  );
  static const dark = MapStyle.url('https://tiles.openfreemap.org/styles/dark');
  static const satellite = MapStyle.url(
    'https://tiles.versatiles.org/assets/styles/satellite/style.json',
  );

  /// The font of the glyphs of the OpenFreeMap styles.
  static const font = ['Noto Sans Regular'];

  /// The font of the glyphs of [satellite], which has no [font].
  static const satelliteFont = ['noto_sans_regular'];

  /// The OpenMapTiles vector tiles of the OpenFreeMap styles, e.g. for the
  /// buildings on a style without them.
  static const openMapTiles = 'https://tiles.openfreemap.org/planet';

  /// The outlines of the US states, with their name in `STATE_NAME`.
  static const usStates =
      'https://maplibre.org/maplibre-gl-js/docs/assets/us_states.geojson';

  /// A month of earthquakes, with their magnitude in `mag`.
  static const earthquakes =
      'https://maplibre.org/maplibre-gl-js/docs/assets/earthquakes.geojson';

  /// Elevation of Mapterhorn, in the Terrarium encoding, which its TileJSON
  /// doesn't state.
  static RasterDemSource terrain([String id = terrainId]) =>
      RasterDemSource.url(
        id: id,
        url: 'https://tiles.mapterhorn.com/tilejson.json',
        encoding: const RasterDemTerrariumEncoding(),
      );

  /// The default id of [terrain].
  static const terrainId = 'terrain';
}
