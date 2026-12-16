part of 'map_options.dart';

/// Which tiles the map loads and keeps ([MapOptions.tiles]). The defaults
/// are the ones of the map engine.
///
/// ```dart
/// // Fewer tiles on a weak device or a metered connection.
/// MapOptions(tiles: TileLoading(prefetchZoomDelta: 0, lodZoomShift: -1))
/// ```
///
/// {@category Basic}
@immutable
class TileLoading {
  /// Creates the tile settings of a map.
  const TileLoading({
    this.prefetchZoomDelta = 4,
    this.lodZoomTolerance = 2.5,
    this.lodZoomShift = 0,
    this.cache = true,
  }) : assert(
         prefetchZoomDelta >= 0 && prefetchZoomDelta <= 255,
         'prefetchZoomDelta must be from 0 to 255',
       ),
       assert(
         lodZoomTolerance == lodZoomTolerance &&
             lodZoomTolerance != double.infinity &&
             lodZoomTolerance != double.negativeInfinity,
         'lodZoomTolerance must be finite',
       ),
       assert(
         lodZoomShift == lodZoomShift &&
             lodZoomShift != double.infinity &&
             lodZoomShift != double.negativeInfinity,
         'lodZoomShift must be finite',
       );

  /// How many zoom levels lower the map also loads tiles, so it can show a
  /// coarse map while the tiles of the current zoom load. 0 loads only the
  /// tiles of the current zoom. From 0 to 255, defaults to 4.
  final int prefetchZoomDelta;

  /// How many zoom levels a tile may be from the zoom its size on the
  /// screen calls for before the map loads it at another zoom. Defaults to
  /// 2.5, which keeps a view pitched up to 60 degrees at one zoom.
  ///
  /// At 0, a pitched view loads tiles at the zoom their size calls for:
  /// finer near the camera and coarser far away, which loads fewer tiles but
  /// leaves out far features of layers whose `minzoom` is above the coarser
  /// zoom, such as buildings. A higher tolerance keeps more of the view at
  /// the map's zoom and loads more tiles. Must be finite; negative values
  /// count as 0.
  final double lodZoomTolerance;

  /// Zoom levels to add to the map's zoom for picking the zoom of every
  /// tile. Below 0 loads fewer, coarser tiles, which saves memory and data
  /// on weak devices; above 0 loads finer ones. Must be finite, defaults to
  /// 0.
  final double lodZoomShift;

  /// Whether the map keeps tiles in memory after they leave the view, so
  /// they show again without loading when the user pans back. Defaults to
  /// true. False saves memory.
  ///
  /// Read once, when the map is created.
  final bool cache;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TileLoading &&
          prefetchZoomDelta == other.prefetchZoomDelta &&
          lodZoomTolerance == other.lodZoomTolerance &&
          lodZoomShift == other.lodZoomShift &&
          cache == other.cache;

  @override
  int get hashCode =>
      Object.hash(prefetchZoomDelta, lodZoomTolerance, lodZoomShift, cache);
}
