part of 'map_options.dart';

/// How far gestures may stretch the camera past its limits, per axis
/// ([MapOptions.elasticity]).
///
/// A gesture that pushes past `minZoom`, `maxZoom`, the pitch limits, a
/// locked bearing or `maxBounds` moves on with growing resistance, and the
/// camera springs back once the gesture is released. Camera calls of the app
/// always keep to the limits. A `null` axis stops hard at its limit. The
/// defaults are the ones of mln-rs.
///
/// {@category Basic}
@immutable
class CameraElasticity {
  /// The default stretch on every axis, unless given.
  const CameraElasticity({
    this.zoom = AxisElasticity.standardZoom,
    this.pitch = AxisElasticity.standardPitch,
    this.bearing = AxisElasticity.standardBearing,
    this.pan = AxisElasticity.standardPan,
  });

  /// No stretch on any axis, unless given.
  const CameraElasticity.none({this.zoom, this.pitch, this.bearing, this.pan});

  /// The stretch past the zoom limits, in zoom levels.
  final AxisElasticity? zoom;

  /// The stretch past the pitch limits, in degrees.
  final AxisElasticity? pitch;

  /// The stretch past a locked bearing, in degrees.
  final AxisElasticity? bearing;

  /// The stretch past `maxBounds` or the edge of the world, in logical
  /// pixels.
  final AxisElasticity? pan;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CameraElasticity &&
          zoom == other.zoom &&
          pitch == other.pitch &&
          bearing == other.bearing &&
          pan == other.pan;

  @override
  int get hashCode => Object.hash(zoom, pitch, bearing, pan);

  @override
  String toString() =>
      'CameraElasticity(zoom: $zoom, pitch: $pitch, bearing: $bearing, '
      'pan: $pan)';
}

/// How far one camera axis stretches past its limit, and how it springs
/// back, see [CameraElasticity].
///
/// {@category Basic}
@immutable
class AxisElasticity {
  /// Creates an [AxisElasticity].
  const AxisElasticity({
    required this.maxOverscroll,
    this.resistance = 0.55,
    this.response = const Duration(milliseconds: 320),
    this.dampingRatio = 1,
  }) : assert(maxOverscroll > 0, 'maxOverscroll must be positive'),
       assert(
         resistance > 0 && resistance <= 1,
         'resistance must be in (0, 1]',
       );

  /// The stretch of mln-rs past the zoom limits.
  static const standardZoom = AxisElasticity(maxOverscroll: 0.75);

  /// The stretch of mln-rs past the pitch limits.
  static const standardPitch = AxisElasticity(
    maxOverscroll: 12,
    resistance: 0.5,
  );

  /// The stretch of mln-rs past a locked bearing.
  static const standardBearing = AxisElasticity(
    maxOverscroll: 15,
    resistance: 0.45,
  );

  /// The stretch of mln-rs past `maxBounds` or the edge of the world.
  static const standardPan = AxisElasticity(maxOverscroll: 120);

  /// How far the camera may get past the limit at most, in the unit of the
  /// axis. The stretch nears it but never reaches it.
  final double maxOverscroll;

  /// The share of the gesture that moves the camera right at the limit,
  /// from 0 (exclusive) to 1. Lower values feel stiffer.
  final double resistance;

  /// The period of the spring that pulls the camera back.
  final Duration response;

  /// The damping of the spring: 1 returns without bouncing, less than 1
  /// bounces past the limit, more than 1 returns more slowly.
  final double dampingRatio;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AxisElasticity &&
          maxOverscroll == other.maxOverscroll &&
          resistance == other.resistance &&
          response == other.response &&
          dampingRatio == other.dampingRatio;

  @override
  int get hashCode =>
      Object.hash(maxOverscroll, resistance, response, dampingRatio);

  @override
  String toString() =>
      'AxisElasticity(maxOverscroll: $maxOverscroll, resistance: $resistance, '
      'response: $response, dampingRatio: $dampingRatio)';
}

/// Values that gestures stick to, per axis ([MapOptions.detents]).
///
/// A gesture slows down near a stop, and a gesture or glide that ends close
/// to one snaps to it. Camera calls of the app ignore detents. A `null` axis
/// has no stops. By default only the bearing has one, at north.
///
/// {@category Basic}
@immutable
class CameraDetents {
  /// The default stops, unless given: north on the bearing.
  const CameraDetents({
    this.zoom,
    this.bearing = AxisDetent.standardBearing,
    this.pitch,
  });

  /// No stops on any axis, unless given.
  const CameraDetents.none({this.zoom, this.bearing, this.pitch});

  /// The stops of the zoom, in zoom levels.
  final AxisDetent? zoom;

  /// The stops of the bearing, in degrees.
  final AxisDetent? bearing;

  /// The stops of the pitch, in degrees.
  final AxisDetent? pitch;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CameraDetents &&
          zoom == other.zoom &&
          bearing == other.bearing &&
          pitch == other.pitch;

  @override
  int get hashCode => Object.hash(zoom, bearing, pitch);

  @override
  String toString() =>
      'CameraDetents(zoom: $zoom, bearing: $bearing, pitch: $pitch)';
}

/// Stops every [spacing] from [offset] on one camera axis, see
/// [CameraDetents].
///
/// ```dart
/// // Whole zoom levels: a pinch slows down near them and snaps to them.
/// AxisDetent(spacing: 1, width: 0.1, strength: 0.5, snapTolerance: 0.1)
/// ```
///
/// {@category Basic}
@immutable
class AxisDetent {
  /// Creates an [AxisDetent].
  const AxisDetent({
    required this.spacing,
    this.offset = 0,
    this.width = 0,
    this.strength = 0,
    this.snapTolerance = 0,
    this.snapDuration = const Duration(milliseconds: 300),
  }) : assert(spacing > 0, 'spacing must be positive'),
       assert(width >= 0, 'width must not be negative'),
       assert(strength >= 0 && strength <= 1, 'strength must be in [0, 1]'),
       assert(snapTolerance >= 0, 'snapTolerance must not be negative');

  /// The stop of mln-rs at north.
  static const standardBearing = AxisDetent(
    spacing: 360,
    width: 12,
    strength: 0.5,
    snapTolerance: 7,
  );

  /// The distance between stops, in the unit of the axis.
  final double spacing;

  /// Where the stops start, in the unit of the axis.
  final double offset;

  /// How far from a stop a gesture slows down, on each side. 0 doesn't
  /// slow gestures down.
  final double width;

  /// The share of the gesture that a stop absorbs, from 0 to 1. 0 doesn't
  /// slow gestures down.
  final double strength;

  /// How close to a stop a gesture or glide must end to snap to it. 0
  /// doesn't snap.
  final double snapTolerance;

  /// How long a snap takes. [Duration.zero] jumps.
  final Duration snapDuration;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AxisDetent &&
          spacing == other.spacing &&
          offset == other.offset &&
          width == other.width &&
          strength == other.strength &&
          snapTolerance == other.snapTolerance &&
          snapDuration == other.snapDuration;

  @override
  int get hashCode => Object.hash(
    spacing,
    offset,
    width,
    strength,
    snapTolerance,
    snapDuration,
  );

  @override
  String toString() =>
      'AxisDetent(spacing: $spacing, offset: $offset, width: $width, '
      'strength: $strength, snapTolerance: $snapTolerance, '
      'snapDuration: $snapDuration)';
}

/// Values that report [MapLibreMap.onCameraNotch] when the user moves the
/// camera across them, per axis ([MapOptions.notches]), for haptic or sound
/// feedback.
///
/// Gestures and their glides report notches; camera calls of the app don't.
/// By default only north reports, with kind 0.
///
/// ```dart
/// MapOptions(
///   notches: CameraNotches(
///     zoom: [AxisNotch(spacing: 1, kind: 1)],
///     bearing: [AxisNotch(spacing: 360), AxisNotch(spacing: 90, kind: 2)],
///   ),
/// )
/// ```
///
/// {@category Basic}
@immutable
class CameraNotches {
  /// The default notches, unless given: north on the bearing.
  const CameraNotches({
    this.zoom = const [],
    this.bearing = const [AxisNotch(spacing: 360)],
    this.pitch = const [],
  });

  /// No notches on any axis, unless given.
  const CameraNotches.none({
    this.zoom = const [],
    this.bearing = const [],
    this.pitch = const [],
  });

  /// The notches of the zoom, in zoom levels.
  final List<AxisNotch> zoom;

  /// The notches of the bearing, in degrees.
  final List<AxisNotch> bearing;

  /// The notches of the pitch, in degrees.
  final List<AxisNotch> pitch;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CameraNotches &&
          listEquals(zoom, other.zoom) &&
          listEquals(bearing, other.bearing) &&
          listEquals(pitch, other.pitch);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(zoom),
    Object.hashAll(bearing),
    Object.hashAll(pitch),
  );

  @override
  String toString() =>
      'CameraNotches(zoom: $zoom, bearing: $bearing, pitch: $pitch)';
}

/// Notches every [spacing] from [offset] on one camera axis, see
/// [CameraNotches]. Where notches of an axis coincide, the first one in
/// the list reports.
///
/// {@category Basic}
@immutable
class AxisNotch {
  /// Creates an [AxisNotch].
  const AxisNotch({required this.spacing, this.offset = 0, this.kind = 0})
    : assert(spacing > 0, 'spacing must be positive');

  /// The distance between notches, in the unit of the axis.
  final double spacing;

  /// Where the notches start, in the unit of the axis.
  final double offset;

  /// The app's own number for the feedback to play, reported as
  /// [MapEventCameraNotch.kind].
  final int kind;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AxisNotch &&
          spacing == other.spacing &&
          offset == other.offset &&
          kind == other.kind;

  @override
  int get hashCode => Object.hash(spacing, offset, kind);

  @override
  String toString() =>
      'AxisNotch(spacing: $spacing, offset: $offset, kind: $kind)';
}
