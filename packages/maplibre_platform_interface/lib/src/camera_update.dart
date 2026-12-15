import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

/// Where the map camera goes: to a position, to a camera that looks at a
/// point from another one, or to a camera that fits bounds, points or a
/// geometry into the map.
///
/// [MapController.moveCamera], [MapController.animateCamera],
/// [MapController.cameraFor] and [MapOptions.initCamera] take it.
///
/// ```dart
/// controller.moveCamera(const CameraUpdate.position(zoom: 12));
/// controller.animateCamera(CameraUpdate.bounds(bounds));
/// ```
///
/// {@category Basic}
@immutable
sealed class CameraUpdate {
  const CameraUpdate();

  /// Sets the given fields of the camera. A null field keeps its current
  /// value, or MapLibre's default when the map starts.
  const factory CameraUpdate.position({
    Geographic? center,
    double? zoom,
    double? bearing,
    double? pitch,
    double? roll,
    Alignment? focus,
    Offset? anchor,
    double? fieldOfView,
    double? centerAltitude,
  }) = CameraUpdatePosition;

  /// Places the camera at [from], looking at [target], for example for the
  /// view of a plane or a drone.
  ///
  /// The `elev` of each position is its altitude in meters above sea level,
  /// see [CameraUpdateLookAt]. Over 3D terrain, set
  /// [MapOptions.centerClampedToGround] to false.
  ///
  /// ```dart
  /// // 10 km above and 16 km southeast of the peak, a pitch of 58 degrees.
  /// controller.animateCamera(
  ///   CameraUpdate.lookAt(
  ///     Geographic(lon: 10.98, lat: 47.42, elev: 2962), // Zugspitze
  ///     from: Geographic(lon: 11.1, lat: 47.3, elev: 13000),
  ///   ),
  /// );
  /// ```
  const factory CameraUpdate.lookAt(
    Geographic target, {
    required Geographic from,
  }) = CameraUpdateLookAt;

  /// Fits [bounds] into the map's visible area, inset by [margin].
  const factory CameraUpdate.bounds(
    GeoBox bounds, {
    EdgeInsets margin,
    Alignment? focus,
    Geographic? center,
    double? bearing,
    double? pitch,
    double? maxZoom,
  }) = CameraUpdateBounds;

  /// Fits all [points] into the map's visible area, inset by [margin].
  const factory CameraUpdate.points(
    List<Geographic> points, {
    EdgeInsets margin,
    Alignment? focus,
    Geographic? center,
    double? bearing,
    double? pitch,
    double? maxZoom,
  }) = CameraUpdatePoints;

  /// Fits [geometry] into the map's visible area, inset by [margin].
  const factory CameraUpdate.geometry(
    Geometry geometry, {
    EdgeInsets margin,
    Alignment? focus,
    Geographic? center,
    double? bearing,
    double? pitch,
    double? maxZoom,
  }) = CameraUpdateGeometry;
}

/// A [CameraUpdate] that sets fields of the camera, see
/// [CameraUpdate.position].
///
/// {@category Basic}
final class CameraUpdatePosition extends CameraUpdate {
  /// Creates a [CameraUpdate] that sets fields of the camera.
  const CameraUpdatePosition({
    this.center,
    this.zoom,
    this.bearing,
    this.pitch,
    this.roll,
    this.focus,
    this.anchor,
    this.fieldOfView,
    this.centerAltitude,
  });

  /// The center of the map.
  final Geographic? center;

  /// The zoom level.
  final double? zoom;

  /// The bearing in degrees, 0 is north on top.
  final double? bearing;

  /// The pitch in degrees.
  final double? pitch;

  /// The roll in degrees.
  final double? roll;

  /// Where [center] draws in the visible area, see [CameraPosition.focus].
  /// It animates like the bearing.
  final Alignment? focus;

  /// The screen location in logical pixels that stays in place while the
  /// camera zooms or rotates. Without it, the camera zooms and rotates
  /// around [center].
  final Offset? anchor;

  /// The vertical field of view in degrees, see
  /// [CameraPosition.fieldOfView]. A wider one shows more of the map at the
  /// same zoom level, with a stronger perspective when the map is pitched.
  final double? fieldOfView;

  /// The altitude of [center] in meters above sea level, see
  /// [CameraPosition.centerAltitude].
  final double? centerAltitude;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CameraUpdatePosition &&
          center == other.center &&
          zoom == other.zoom &&
          bearing == other.bearing &&
          pitch == other.pitch &&
          roll == other.roll &&
          focus == other.focus &&
          anchor == other.anchor &&
          fieldOfView == other.fieldOfView &&
          centerAltitude == other.centerAltitude;

  @override
  int get hashCode => Object.hash(
    center,
    zoom,
    bearing,
    pitch,
    roll,
    focus,
    anchor,
    fieldOfView,
    centerAltitude,
  );

  @override
  String toString() =>
      'CameraUpdate.position(center: $center, zoom: $zoom, '
      'bearing: $bearing, pitch: $pitch, roll: $roll, focus: $focus, '
      'anchor: $anchor, fieldOfView: $fieldOfView, '
      'centerAltitude: $centerAltitude)';
}

/// A [CameraUpdate] that places the camera at [from], looking at [target],
/// see [CameraUpdate.lookAt].
///
/// The map centers on [target] at its altitude ([CameraPosition.center] and
/// [CameraPosition.centerAltitude]), and takes the zoom level, bearing and
/// pitch that put the camera at [from], for the map's size and
/// [CameraPosition.fieldOfView]. Roll and focus stay as they are. The
/// camera keeps its bearing when [from] is right above [target].
///
/// The camera obeys the limits of [MapOptions]: a pitch above
/// [MapOptions.maxPitch] (by default none at zoom 3 and below, rising to 60
/// at zoom 16), a bearing that [MapOptions.bearingLimit] locks, or a zoom
/// level outside [MapOptions.minZoom] and [MapOptions.maxZoom] is clamped,
/// which moves the camera away from [from] while it still looks at
/// [target]. Raise [MapOptions.maxPitch] for views close to the horizon.
///
/// Over 3D terrain, the map keeps the center on the ground unless
/// [MapOptions.centerClampedToGround] is false.
///
/// {@category Basic}
final class CameraUpdateLookAt extends CameraUpdate {
  /// Creates a [CameraUpdate] that looks at [target] from [from].
  const CameraUpdateLookAt(this.target, {required this.from});

  /// The point that the camera looks at. Its `elev` is its altitude in
  /// meters above sea level, 0 if it has none.
  final Geographic target;

  /// The position of the camera. Its `elev` is its altitude in meters above
  /// sea level, 0 if it has none.
  final Geographic from;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CameraUpdateLookAt &&
          target == other.target &&
          from == other.from;

  @override
  int get hashCode => Object.hash(target, from);

  @override
  String toString() => 'CameraUpdate.lookAt($target, from: $from)';
}

/// A [CameraUpdate] that fits a target into the map: [CameraUpdateBounds],
/// [CameraUpdatePoints] or [CameraUpdateGeometry].
///
/// {@category Basic}
sealed class CameraUpdateFit extends CameraUpdate {
  const CameraUpdateFit({
    this.margin = EdgeInsets.zero,
    this.focus,
    this.center,
    this.bearing,
    this.pitch,
    this.maxZoom,
  });

  /// The space in logical pixels between the target and the edges of the
  /// visible area, the map inside its [MapOptions.padding]. It doesn't move
  /// the [focus].
  final EdgeInsets margin;

  /// Where the middle of the target, or the [center], draws in the visible
  /// area, from -1 to 1 on each axis, see [CameraPosition.focus]. Null keeps
  /// the current one. Set it to the middle of a frame off the visible area's
  /// middle to fit the target into that frame.
  final Alignment? focus;

  /// The center of the camera, which the target fits around, for example
  /// the user's location that a navigation camera follows with the route
  /// ahead in view. The center draws at the [focus]. Null centers the
  /// camera on the middle of the target.
  final Geographic? center;

  /// The bearing in degrees, 0 is north on top. Null keeps the current one.
  final double? bearing;

  /// The pitch in degrees. Null keeps the current one.
  final double? pitch;

  /// The highest zoom level, so that a small target is not shown too close.
  final double? maxZoom;

  /// The smallest box that contains the target.
  GeoBox get bounds;

  bool _fitEquals(CameraUpdateFit other) =>
      margin == other.margin &&
      focus == other.focus &&
      center == other.center &&
      bearing == other.bearing &&
      pitch == other.pitch &&
      maxZoom == other.maxZoom;

  String get _fitString =>
      'margin: $margin, focus: $focus, center: $center, bearing: $bearing, '
      'pitch: $pitch, maxZoom: $maxZoom';
}

/// A [CameraUpdate] that fits bounds into the map, see
/// [CameraUpdate.bounds].
///
/// {@category Basic}
final class CameraUpdateBounds extends CameraUpdateFit {
  /// Creates a [CameraUpdate] that fits [bounds] into the map.
  const CameraUpdateBounds(
    this.bounds, {
    super.margin,
    super.focus,
    super.center,
    super.bearing,
    super.pitch,
    super.maxZoom,
  });

  @override
  final GeoBox bounds;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CameraUpdateBounds &&
          bounds == other.bounds &&
          _fitEquals(other);

  @override
  int get hashCode =>
      Object.hash(bounds, margin, focus, center, bearing, pitch, maxZoom);

  @override
  String toString() => 'CameraUpdate.bounds($bounds, $_fitString)';
}

/// A [CameraUpdate] that fits points into the map, see
/// [CameraUpdate.points].
///
/// {@category Basic}
final class CameraUpdatePoints extends CameraUpdateFit {
  /// Creates a [CameraUpdate] that fits all [points] into the map.
  const CameraUpdatePoints(
    this.points, {
    super.margin,
    super.focus,
    super.center,
    super.bearing,
    super.pitch,
    super.maxZoom,
  });

  /// The points that the map shows.
  final List<Geographic> points;

  @override
  GeoBox get bounds {
    if (points.isEmpty) {
      throw ArgumentError.value(points, 'points', 'must not be empty');
    }
    var west = points.first.lon;
    var east = west;
    var south = points.first.lat;
    var north = south;
    for (final point in points.skip(1)) {
      if (point.lon < west) west = point.lon;
      if (point.lon > east) east = point.lon;
      if (point.lat < south) south = point.lat;
      if (point.lat > north) north = point.lat;
    }
    return GeoBox(west: west, south: south, east: east, north: north);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CameraUpdatePoints &&
          listEquals(points, other.points) &&
          _fitEquals(other);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(points),
    margin,
    focus,
    center,
    bearing,
    pitch,
    maxZoom,
  );

  @override
  String toString() => 'CameraUpdate.points($points, $_fitString)';
}

/// A [CameraUpdate] that fits a geometry into the map, see
/// [CameraUpdate.geometry].
///
/// {@category Basic}
final class CameraUpdateGeometry extends CameraUpdateFit {
  /// Creates a [CameraUpdate] that fits [geometry] into the map.
  const CameraUpdateGeometry(
    this.geometry, {
    super.margin,
    super.focus,
    super.center,
    super.bearing,
    super.pitch,
    super.maxZoom,
  });

  /// The geometry that the map shows.
  final Geometry geometry;

  @override
  GeoBox get bounds {
    final box = geometry.bounds ?? geometry.calculateBounds();
    if (box == null) {
      throw ArgumentError.value(geometry, 'geometry', 'must not be empty');
    }
    return GeoBox(
      west: box.minX,
      south: box.minY,
      east: box.maxX,
      north: box.maxY,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CameraUpdateGeometry &&
          geometry == other.geometry &&
          _fitEquals(other);

  @override
  int get hashCode =>
      Object.hash(geometry, margin, focus, center, bearing, pitch, maxZoom);

  @override
  String toString() =>
      'CameraUpdate.geometry(${geometry.toText()}, $_fitString)';
}
