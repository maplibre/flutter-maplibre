/// Conversions between the types of this plugin and those of
/// `maplibre_native_ffi`: `toMln()` converts to the C API, `to<Type>()`
/// converts back. Not exported publicly.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/widgets.dart' show EdgeInsets;
import 'package:geobase/geobase.dart' show GeometryBuilder, WGS84;
import 'package:maplibre_native/src/mln.dart' as mln;
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

/// The map events that the state always handles. Others, such as the render
/// events of every frame, are only queued while [MapLibreMap] has a callback
/// for them, see [MapLibreMapExt.eventMask].
final mln.RuntimeEventFlag _baseEventMask =
    mln.RuntimeEventFlag.mapCameraWillChange |
    mln.RuntimeEventFlag.mapCameraIsChanging |
    mln.RuntimeEventFlag.mapCameraDidChange |
    mln.RuntimeEventFlag.mapStyleLoaded |
    mln.RuntimeEventFlag.mapIdle |
    mln.RuntimeEventFlag.mapSourceChanged |
    mln.RuntimeEventFlag.mapLoadingFailed |
    mln.RuntimeEventFlag.mapRenderError |
    mln.RuntimeEventFlag.mapGlyphsError |
    mln.RuntimeEventFlag.mapSpriteError;

/// Extension methods for [mln.LogSeverity].
extension MlnLogSeverityExt on mln.LogSeverity {
  /// The [MapLogSeverity] of this severity.
  MapLogSeverity toMapLogSeverity() => switch (this) {
    mln.LogSeverity.warning => .warning,
    mln.LogSeverity.error => .error,
    _ => .info,
  };
}

/// Extension methods for [mln.LogEvent].
extension MlnLogEventExt on mln.LogEvent {
  /// The [MapLogCategory] of this event, [MapLogCategory.general] for an
  /// event that this plugin doesn't know.
  MapLogCategory toMapLogCategory() => switch (this) {
    mln.LogEvent.setup => .setup,
    mln.LogEvent.shader => .shader,
    mln.LogEvent.parseStyle => .parseStyle,
    mln.LogEvent.parseTile => .parseTile,
    mln.LogEvent.render => .render,
    mln.LogEvent.style => .style,
    mln.LogEvent.database => .database,
    mln.LogEvent.httpRequest => .httpRequest,
    mln.LogEvent.sprite => .sprite,
    mln.LogEvent.image => .image,
    mln.LogEvent.graphicsBackend => .graphicsBackend,
    mln.LogEvent.jni => .jni,
    mln.LogEvent.android => .android,
    mln.LogEvent.crash => .crash,
    mln.LogEvent.glyph => .glyph,
    mln.LogEvent.timing => .timing,
    _ => .general,
  };
}

/// Extension methods for the [MapLibreMap] widget.
extension MapLibreMapExt on MapLibreMap {
  /// The events that the callbacks of this map need.
  mln.RuntimeEventFlag get eventMask =>
      _baseEventMask |
      (onLoadingStarted != null
          ? mln.RuntimeEventFlag.mapLoadingStarted
          : mln.RuntimeEventFlag.none) |
      (onLoadingFinished != null
          ? mln.RuntimeEventFlag.mapLoadingFinished
          : mln.RuntimeEventFlag.none) |
      (onStyleImageMissing != null || resolveStyleImage != null
          ? mln.RuntimeEventFlag.mapStyleImageMissing
          : mln.RuntimeEventFlag.none) |
      (onTile != null
          ? mln.RuntimeEventFlag.mapTileAction
          : mln.RuntimeEventFlag.none) |
      (onRenderFrame != null
          ? mln.RuntimeEventFlag.mapRenderFrameFinished
          : mln.RuntimeEventFlag.none) |
      (onRenderMap != null
          ? mln.RuntimeEventFlag.mapRenderMapFinished
          : mln.RuntimeEventFlag.none) |
      (onGlyphs != null
          ? mln.RuntimeEventFlag.mapGlyphsRequested |
                mln.RuntimeEventFlag.mapGlyphsLoaded
          : mln.RuntimeEventFlag.none) |
      (onSprite != null
          ? mln.RuntimeEventFlag.mapSpriteRequested |
                mln.RuntimeEventFlag.mapSpriteLoaded
          : mln.RuntimeEventFlag.none);
}

/// Extension methods for the [StyleImageOptions] class.
extension StyleImageOptionsExt on StyleImageOptions {
  /// These options for an image of [pixelRatio].
  mln.StyleImageOptions toMln(double pixelRatio) => mln.StyleImageOptions(
    pixelRatio: pixelRatio,
    sdf: sdf,
    stretchX: [
      for (final (from, to) in stretchX) mln.ImageStretch(from: from, to: to),
    ],
    stretchY: [
      for (final (from, to) in stretchY) mln.ImageStretch(from: from, to: to),
    ],
    content: switch (content) {
      null => null,
      final content => mln.ImageContent(
        left: content.left,
        top: content.top,
        right: content.right,
        bottom: content.bottom,
      ),
    },
    textFitWidth: textFitWidth?.toMln(),
    textFitHeight: textFitHeight?.toMln(),
    keepUnused: keepUnused,
  );
}

/// Extension methods for the [mln.StyleImageInfo] class.
extension MlnStyleImageInfoExt on mln.StyleImageInfo {
  /// This image, with its premultiplied pixels converted to straight alpha.
  StyleImage toStyleImage() {
    final straight = Uint8List(width * height * 4);
    for (var i = 0; i < straight.length; i += 4) {
      final alpha = pixels[i + 3];
      straight[i + 3] = alpha;
      if (alpha == 0) continue;
      for (var c = i; c < i + 3; c++) {
        straight[c] = math.min(255, (pixels[c] * 255 + alpha ~/ 2) ~/ alpha);
      }
    }
    return StyleImage(
      width: width,
      height: height,
      pixels: straight,
      pixelRatio: pixelRatio,
      options: StyleImageOptions(
        sdf: sdf,
        stretchX: [for (final stretch in stretchX) (stretch.from, stretch.to)],
        stretchY: [for (final stretch in stretchY) (stretch.from, stretch.to)],
        content: switch (content) {
          null => null,
          final content => Rect.fromLTRB(
            content.left,
            content.top,
            content.right,
            content.bottom,
          ),
        },
        textFitWidth: textFitWidth?.toImageTextFit(),
        textFitHeight: textFitHeight?.toImageTextFit(),
        keepUnused: keepUnused,
      ),
    );
  }
}

/// Extension methods for the [mln.StyleImageTextFit] enum.
extension MlnStyleImageTextFitExt on mln.StyleImageTextFit {
  /// This fit, or null if this plugin doesn't know it.
  ImageTextFit? toImageTextFit() => switch (this) {
    mln.StyleImageTextFit.stretchOrShrink => .stretchOrShrink,
    mln.StyleImageTextFit.stretchOnly => .stretchOnly,
    mln.StyleImageTextFit.proportional => .proportional,
    _ => null,
  };
}

/// Extension methods for the [ImageTextFit] enum.
extension ImageTextFitExt on ImageTextFit {
  /// This fit in MapLibre Native.
  mln.StyleImageTextFit toMln() => switch (this) {
    .stretchOrShrink => mln.StyleImageTextFit.stretchOrShrink,
    .stretchOnly => mln.StyleImageTextFit.stretchOnly,
    .proportional => mln.StyleImageTextFit.proportional,
  };
}

/// Converts a [FeatureRef] for the C API.
extension FeatureRefExt on FeatureRef {
  /// The selector of the feature state of this feature.
  mln.FeatureStateSelector toMln() => mln.FeatureStateSelector(
    sourceId: sourceId,
    sourceLayerId: sourceLayer ?? '',
    featureId: switch (id) {
      final int id when id >= 0 => mln.FeatureIdUintValue(id),
      final int id => mln.FeatureIdIntValue(id),
      final double id => mln.FeatureIdDoubleValue(id),
      final id => mln.FeatureIdStringValue(id.toString()),
    },
  );
}

/// Extension methods for the [Geographic] class.
extension GeographicExt on Geographic {
  /// This position in the C API.
  mln.LatLng toMln() => mln.LatLng(latitude: lat, longitude: lon);
}

/// Extension methods for the [GeoBox] class.
extension GeoBoxExt on GeoBox {
  /// These bounds in the C API.
  mln.LatLngBounds toMln() => mln.LatLngBounds(
    southwest: mln.LatLng(latitude: south, longitude: west),
    northeast: mln.LatLng(latitude: north, longitude: east),
  );
}

/// Extension methods for the [Offset] class.
extension OffsetExt on Offset {
  /// This screen location in the C API.
  mln.ScreenPoint toMln() => mln.ScreenPoint(x: dx, y: dy);
}

/// Extension methods for the [Rect] class.
extension RectExt on Rect {
  /// This rectangle on screen in the C API.
  mln.ScreenBox toMln() =>
      mln.ScreenBox(min: topLeft.toMln(), max: bottomRight.toMln());
}

/// Extension methods for the [EdgeInsets] class.
extension EdgeInsetsExt on EdgeInsets {
  /// This padding in the C API.
  mln.EdgeInsets toMln() =>
      mln.EdgeInsets(top: top, left: left, bottom: bottom, right: right);
}

/// Extension methods for the [CameraUpdatePosition] class.
extension CameraUpdatePositionExt on CameraUpdatePosition {
  /// This update as the camera options of the C API. Values that are null
  /// stay as they are.
  mln.CameraOptions toMln() => mln.CameraOptions(
    center: center?.toMln(),
    zoom: zoom,
    bearing: bearing,
    pitch: pitch,
    roll: roll,
    padding: padding?.toMln(),
    anchor: anchor?.toMln(),
    fieldOfView: fieldOfView,
    centerAltitude: centerAltitude,
  );
}

/// Extension methods for the [CameraUpdateLookAt] class.
extension CameraUpdateLookAtExt on CameraUpdateLookAt {
  /// This update as the camera options of the C API, for a map
  /// [height] logical pixels high with a vertical [fieldOfView] in degrees.
  ///
  /// The camera centers on [CameraUpdateLookAt.target] and sits at a
  /// distance from it that the zoom level gives (half the [height] over the
  /// tangent of half the [fieldOfView], in pixels of a world 512 pixels wide
  /// at zoom 0), so the zoom, bearing and pitch come from the Web Mercator
  /// offset between both positions. The bearing stays as it is when
  /// [CameraUpdateLookAt.from] is right above or below the target.
  mln.CameraOptions toMln({
    required double height,
    required double fieldOfView,
  }) {
    final (tx, ty, tz) = target._worldPosition;
    final (fx, fy, fz) = from._worldPosition;
    var dx = tx - fx;
    // The shorter way around the world.
    if (dx > 0.5) dx -= 1;
    if (dx < -0.5) dx += 1;
    final dy = ty - fy;
    final dz = tz - fz;
    final ground = math.sqrt(dx * dx + dy * dy);
    final distance = math.sqrt(ground * ground + dz * dz);
    if (distance == 0) {
      throw ArgumentError.value(from, 'from', 'must differ from the target');
    }
    final cameraToCenter =
        0.5 * height / math.tan(fieldOfView * degree2Radian / 2);
    return mln.CameraOptions(
      center: target.toMln(),
      centerAltitude: target.elev,
      zoom: math.log(cameraToCenter / (distance * 512)) / math.ln2,
      bearing: ground == 0 ? null : math.atan2(dx, -dy) / degree2Radian,
      pitch: math.atan2(ground, -dz) / degree2Radian,
    );
  }
}

/// The circumference of the earth at the equator in meters, as Web Mercator
/// takes it.
const double _earthCircumference = 2 * math.pi * 6378137;

extension on Geographic {
  /// This position in the map's world, which is 1 wide: (0, 0) is its
  /// northwest corner, and the altitude is in the same units at this
  /// latitude.
  (double, double, double) get _worldPosition {
    final meters = project(WGS84.webMercator.forward);
    return (
      meters.x / _earthCircumference + 0.5,
      0.5 - meters.y / _earthCircumference,
      elev / (_earthCircumference * math.cos(lat * degree2Radian)),
    );
  }
}

/// Extension methods for the [CameraAnimation] class.
extension CameraAnimationExt on CameraAnimation {
  /// This animation in the C API.
  mln.AnimationOptions toMln() {
    final easing = mln.UnitBezier(
      x1: curve.a,
      y1: curve.b,
      x2: curve.c,
      y2: curve.d,
    );
    return switch (this) {
      CameraAnimationEase(:final duration) => mln.AnimationOptions(
        durationMs: duration.inMicroseconds / 1000,
        easing: easing,
      ),
      CameraAnimationFly(:final duration, :final speed, :final peakZoom) =>
        mln.AnimationOptions(
          durationMs: duration == null ? null : duration.inMicroseconds / 1000,
          velocity: duration == null ? speed : null,
          minZoom: peakZoom,
          easing: easing,
        ),
    };
  }
}

/// Extension methods for the [OfflineRegionDefinition] class.
extension OfflineRegionDefinitionExt on OfflineRegionDefinition {
  /// This region definition in the C API.
  mln.OfflineRegionDefinition toMln() => switch (this) {
    final OfflineTilePyramidRegionDefinition definition =>
      mln.OfflineRegionDefinition.tilePyramid(
        mln.OfflineTilePyramidRegionDefinition(
          styleUrl: definition.styleUrl,
          bounds: definition.bounds.toMln(),
          minZoom: definition.minZoom,
          maxZoom: definition.maxZoom,
          pixelRatio: definition.pixelRatio,
          includeIdeographs: definition.includeIdeographs,
        ),
      ),
    final OfflineGeometryRegionDefinition definition =>
      mln.OfflineRegionDefinition.geometry(
        mln.OfflineGeometryRegionDefinition(
          styleUrl: definition.styleUrl,
          geometry: jsonDecode(definition.geometry.toText()),
          minZoom: definition.minZoom,
          maxZoom: definition.maxZoom,
          pixelRatio: definition.pixelRatio,
          includeIdeographs: definition.includeIdeographs,
        ),
      ),
  };
}

/// Extension methods for the [mln.LatLng] class.
extension MlnLatLngExt on mln.LatLng {
  /// This position as a [Geographic].
  Geographic toGeographic() => Geographic(lon: longitude, lat: latitude);
}

/// Extension methods for the [mln.ScreenPoint] class.
extension MlnScreenPointExt on mln.ScreenPoint {
  /// This screen location as an [Offset].
  Offset toOffset() => Offset(x, y);
}

/// Extension methods for the [mln.EdgeInsets] class.
extension MlnEdgeInsetsExt on mln.EdgeInsets {
  /// This padding as [EdgeInsets].
  EdgeInsets toEdgeInsets() => EdgeInsets.fromLTRB(left, top, right, bottom);
}

/// Extension methods for the [mln.Camera] class.
extension MlnCameraExt on mln.Camera {
  /// This camera as a [CameraPosition]. The native center is unwrapped to the
  /// visible world copy; the public camera wraps its longitude into
  /// [-180, 180).
  CameraPosition toCameraPosition() => CameraPosition(
    center: Geographic(
      lon: (center.longitude + 180) % 360 - 180,
      lat: center.latitude,
    ),
    zoom: zoom,
    bearing: bearing,
    pitch: pitch,
    roll: roll,
    padding: padding.toEdgeInsets(),
    fieldOfView: fieldOfView,
    centerAltitude: centerAltitude,
  );
}

/// Extension methods for the [mln.LatLngBounds] class.
extension MlnLatLngBoundsExt on mln.LatLngBounds {
  /// These bounds as a [GeoBox], which wraps longitudes: bounds across the
  /// antimeridian get an east less than their west
  /// ([GeoBox.spansAntimeridian]), and bounds around the whole world span
  /// -180 to 180.
  GeoBox toGeoBox() {
    final west = southwest.longitude;
    final east = northeast.longitude;
    final world = east - west >= 360;
    return GeoBox(
      west: world ? -180 : west,
      south: southwest.latitude,
      east: world ? 180 : east,
      north: northeast.latitude,
    );
  }
}

/// Extension methods for the [mln.TileOperation] class.
extension MlnTileOperationExt on mln.TileOperation {
  /// This operation as a [MapTileOperation], or null for one that the plugin
  /// doesn't report.
  MapTileOperation? toMapTileOperation() => switch (this) {
    mln.TileOperation.requestedFromCache => .requestedFromCache,
    mln.TileOperation.requestedFromNetwork => .requestedFromNetwork,
    mln.TileOperation.loadFromNetwork => .loadFromNetwork,
    mln.TileOperation.loadFromCache => .loadFromCache,
    mln.TileOperation.startParse => .startParse,
    mln.TileOperation.endParse => .endParse,
    mln.TileOperation.error => .error,
    mln.TileOperation.cancelled => .cancelled,
    _ => null,
  };
}

/// Extension methods for the [mln.OfflineRegionStatus] class.
extension MlnOfflineRegionStatusExt on mln.OfflineRegionStatus {
  /// This status as an [OfflineRegionStatus].
  OfflineRegionStatus toOfflineRegionStatus() => OfflineRegionStatus(
    downloadState: downloadState == mln.OfflineRegionDownloadState.active
        ? OfflineRegionDownloadState.active
        : OfflineRegionDownloadState.inactive,
    completedResourceCount: completedResourceCount,
    completedResourceSize: completedResourceSize,
    completedTileCount: completedTileCount,
    completedTileSize: completedTileSize,
    requiredResourceCount: requiredResourceCount,
    requiredTileCount: requiredTileCount,
    requiredResourceCountIsPrecise: requiredResourceCountIsPrecise,
    complete: complete,
  );
}

/// Extension methods for the [mln.ResourceErrorReason] class.
extension MlnResourceErrorReasonExt on mln.ResourceErrorReason {
  /// This reason as an [OfflineResourceErrorReason].
  OfflineResourceErrorReason toOfflineResourceErrorReason() => switch (this) {
    mln.ResourceErrorReason.notFound => .notFound,
    mln.ResourceErrorReason.server => .server,
    mln.ResourceErrorReason.connection => .connection,
    mln.ResourceErrorReason.rateLimit => .rateLimit,
    _ => .other,
  };
}

/// Extension methods for the [mln.OfflineRegionInfo] class.
extension MlnOfflineRegionInfoExt on mln.OfflineRegionInfo {
  /// This region as an [OfflineRegion].
  OfflineRegion toOfflineRegion() => OfflineRegion(
    id: id,
    definition: switch (definition) {
      mln.OfflineRegionDefinitionUnknown(:final tag) => throw UnsupportedError(
        'Offline region $id has a definition of unknown type $tag.',
      ),
      mln.OfflineRegionDefinitionTilePyramid(:final value) =>
        OfflineTilePyramidRegionDefinition(
          bounds: GeoBox(
            west: value.bounds.southwest.longitude,
            south: value.bounds.southwest.latitude,
            east: value.bounds.northeast.longitude,
            north: value.bounds.northeast.latitude,
          ),
          styleUrl: value.styleUrl,
          minZoom: value.minZoom,
          maxZoom: value.maxZoom,
          pixelRatio: value.pixelRatio,
          includeIdeographs: value.includeIdeographs,
        ),
      mln.OfflineRegionDefinitionGeometry(:final value) =>
        OfflineGeometryRegionDefinition(
          geometry: GeometryBuilder.parse(jsonEncode(value.geometry)),
          styleUrl: value.styleUrl,
          minZoom: value.minZoom,
          maxZoom: value.maxZoom,
          pixelRatio: value.pixelRatio,
          includeIdeographs: value.includeIdeographs,
        ),
    },
    metadata: decodeRegionMetadata(metadata),
  );
}

/// Converts a resource kind of the C API.
extension MlnResourceKindExt on mln.ResourceKind {
  /// The [MapResourceKind] of this kind.
  MapResourceKind toMapResourceKind() => switch (this) {
    mln.ResourceKind.style => MapResourceKind.style,
    mln.ResourceKind.source => MapResourceKind.source,
    mln.ResourceKind.tile => MapResourceKind.tile,
    mln.ResourceKind.glyphs => MapResourceKind.glyphs,
    mln.ResourceKind.spriteImage => MapResourceKind.spriteImage,
    mln.ResourceKind.spriteJson => MapResourceKind.spriteJson,
    mln.ResourceKind.image => MapResourceKind.image,
    _ => MapResourceKind.unknown,
  };
}

/// Converts a resource kind to the C API.
extension MapResourceKindExt on MapResourceKind {
  /// The flag of this kind.
  mln.ResourceKindFlag toMln() => switch (this) {
    MapResourceKind.unknown => mln.ResourceKindFlag.unknown,
    MapResourceKind.style => mln.ResourceKindFlag.style,
    MapResourceKind.source => mln.ResourceKindFlag.source,
    MapResourceKind.tile => mln.ResourceKindFlag.tile,
    MapResourceKind.glyphs => mln.ResourceKindFlag.glyphs,
    MapResourceKind.spriteImage => mln.ResourceKindFlag.spriteImage,
    MapResourceKind.spriteJson => mln.ResourceKindFlag.spriteJson,
    MapResourceKind.image => mln.ResourceKindFlag.image,
  };
}

/// Converts request headers to the C API.
extension RequestHeadersExt on RequestHeaders {
  /// The header rule of these headers. Leave out ones with no [kinds],
  /// which match nothing.
  mln.HttpHeaderRule toMln() => mln.HttpHeaderRule(
    // No flags select every kind. An empty set of kinds matches nothing,
    // so it has no rule.
    kinds: switch (kinds) {
      null => mln.ResourceKindFlag.none,
      final kinds => kinds.fold(
        mln.ResourceKindFlag.none,
        (flags, kind) => flags | kind.toMln(),
      ),
    },
    flags: mln.UrlMatchFlag.glob,
    url: url,
    headers: [
      for (final MapEntry(:key, :value) in headers.entries)
        mln.HttpHeader(name: key, value: value),
    ],
  );
}

/// Extension methods for [PointerDeviceKind].
extension PointerDeviceKindExt on PointerDeviceKind {
  /// The kind of a pointer of the gesture recognizer, which tells touch
  /// slops from mouse slops.
  mln.PointerKind toMln() => switch (this) {
    PointerDeviceKind.mouse => mln.PointerKind.mouse,
    PointerDeviceKind.stylus ||
    PointerDeviceKind.invertedStylus => mln.PointerKind.pen,
    _ => mln.PointerKind.touch,
  };
}

/// Extension methods for [MapGestures].
extension MapGesturesExt on MapGestures {
  /// The options of the map's gesture recognizer for these gestures and
  /// [movements]. Everything else keeps the recognizer's defaults: its
  /// momentum, north snap, slops and step eases. The recognizer reports
  /// double taps without zooming: the map zooms itself, after asking
  /// `onDoubleClick`, and only for double taps of the primary button.
  mln.GestureOptions toMln(MapMovements movements) => mln.GestureOptions(
    axes: mln.GestureAxes(
      pan: mln.GesturePanOptions(enabled: movements.pan, glides: fling),
      zoom: mln.GestureAxisOptions(enabled: movements.zoom, glides: fling),
      bearing: mln.GestureAxisOptions(enabled: movements.rotate, glides: fling),
      pitch: mln.GestureAxisOptions(enabled: movements.pitch, glides: fling),
    ),
    gestures: mln.GestureBehaviorOptions(
      drag: mln.GestureDragOptions(pan: drag),
      pinch: mln.GesturePinchOptions(
        pan: pinch,
        zoom: pinch,
        rotate: pinch,
        pitch: twoFingerDrag,
      ),
      tapDrag: mln.GestureTapDragOptions(enabled: doubleTapDrag),
      doubleTap: const mln.GestureTapZoomOptions(enabled: false),
      twoFingerTap: mln.GestureTapZoomOptions(enabled: twoFingerTap),
      boxZoom: mln.GestureBoxZoomOptions(enabled: boxZoom),
    ),
    metrics: mln.GestureMetrics(pinchRotateThreshold: rotateThreshold),
  );
}

/// Decodes region metadata, which regions from other databases may store as
/// anything but a JSON object.
Map<String, Object?> decodeRegionMetadata(Uint8List bytes) {
  if (bytes.isEmpty) return const {};
  try {
    final value = jsonDecode(utf8.decode(bytes));
    if (value is Map<String, Object?>) return value;
  } on FormatException {
    // Not JSON.
  }
  return const {};
}
