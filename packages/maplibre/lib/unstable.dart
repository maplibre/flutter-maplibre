/// The API of maplibre that follows the engine closely, and that can change
/// in any release, also in one that is not a breaking release.
///
/// It holds what depends on the plugin and registry interfaces of mln-rs,
/// the engine of the maps, which still change often: engine plugins, source
/// types served from Dart, and access to the C registry builder of
/// `maplibre_native_ffi`. Import it next to `package:maplibre/maplibre.dart`:
///
/// ```dart
/// import 'package:maplibre/maplibre.dart';
/// import 'package:maplibre/unstable.dart';
/// ```
///
/// Pin the version of `maplibre` in an app or package that uses it, and read
/// the changelog before you raise it.
library;

export 'package:maplibre_platform_interface/maplibre_platform_interface.dart'
    show
        GeometrySourceType,
        MapLibrePlugin,
        MapLibreRegistry,
        PluginLayerFactory,
        PluginSource,
        PluginSourceTiles,
        PluginStyleLayer,
        RasterDemSourceType,
        RasterSourceType,
        SourceTileSelection,
        SourceTileSelectionAll,
        SourceTileSelectionRegion,
        SourceTileSelectionTile,
        SourceType,
        TileCoordinates,
        TileProvider,
        TileRequest,
        TileResponse,
        TileResponseEmpty,
        TileResponseGeoJson,
        TileResponseImage,
        TileResponseMissing,
        TileResponseMlt,
        TileResponseMvt;
