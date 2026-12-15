part of 'map_options.dart';

/// How the camera glides on after a gesture is released, per axis
/// ([MapOptions.momentum]).
///
/// Each axis glides in its own unit: logical pixels for [pan], zoom levels
/// for [zoom], and degrees for [bearing] and [pitch], with speeds per
/// second. The defaults are the ones of mln-rs.
///
/// ```dart
/// MapOptions(
///   // Pans glide longer, the other axes stop at once.
///   momentum: CameraMomentum.none(
///     pan: .friction(
///       stopSpeed: 10,
///       halfLife: Duration(milliseconds: 300),
///       minSpeed: 200,
///     ),
///   ),
/// )
/// ```
///
/// {@category Basic}
@immutable
class CameraMomentum {
  /// The default glide on every axis, unless given.
  const CameraMomentum({
    this.pan = AxisMomentum.standardPan,
    this.zoom = AxisMomentum.standardZoom,
    this.bearing = AxisMomentum.standardBearing,
    this.pitch = AxisMomentum.standardPitch,
  });

  /// No glide on any axis, unless given.
  const CameraMomentum.none({
    this.pan = const AxisMomentum.none(),
    this.zoom = const AxisMomentum.none(),
    this.bearing = const AxisMomentum.none(),
    this.pitch = const AxisMomentum.none(),
  });

  /// The glide of the camera's center, in logical pixels.
  final AxisMomentum pan;

  /// The glide of the zoom, in zoom levels.
  final AxisMomentum zoom;

  /// The glide of the bearing, in degrees.
  final AxisMomentum bearing;

  /// The glide of the pitch, in degrees.
  final AxisMomentum pitch;

  /// A copy with the given axes replaced.
  CameraMomentum copyWith({
    AxisMomentum? pan,
    AxisMomentum? zoom,
    AxisMomentum? bearing,
    AxisMomentum? pitch,
  }) => CameraMomentum(
    pan: pan ?? this.pan,
    zoom: zoom ?? this.zoom,
    bearing: bearing ?? this.bearing,
    pitch: pitch ?? this.pitch,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CameraMomentum &&
          pan == other.pan &&
          zoom == other.zoom &&
          bearing == other.bearing &&
          pitch == other.pitch;

  @override
  int get hashCode => Object.hash(pan, zoom, bearing, pitch);

  @override
  String toString() =>
      'CameraMomentum(pan: $pan, zoom: $zoom, bearing: $bearing, '
      'pitch: $pitch)';
}

/// How one axis of the camera glides after a release
/// ([CameraMomentum]): slowing down by friction, along a curve, or not at
/// all.
///
/// Speeds are in the axis's unit per second, see [CameraMomentum].
///
/// {@category Basic}
@immutable
sealed class AxisMomentum {
  const AxisMomentum._();

  /// Slows down like a puck on ice: the speed halves every [halfLife]
  /// until it drops below [stopSpeed].
  ///
  /// A release slower than [minSpeed] doesn't glide, a faster one than
  /// [maxSpeed] glides as if at [maxSpeed], and the glide ends after
  /// [maxDistance].
  const factory AxisMomentum.friction({
    required double stopSpeed,
    Duration halfLife,
    double minSpeed,
    double maxSpeed,
    double maxDistance,
  }) = AxisMomentumFriction;

  /// Glides along [easing] for a time that grows with the release speed,
  /// like the fling of an Android scroll view: [duration] at
  /// [referenceSpeed], scaled by the speed ratio to the power of
  /// [durationExponent].
  ///
  /// [minSpeed], [maxSpeed] and [maxDistance] limit it as in
  /// [AxisMomentum.friction].
  const factory AxisMomentum.curve({
    required double referenceSpeed,
    required Duration duration,
    double durationExponent,
    Cubic easing,
    double minSpeed,
    double maxSpeed,
    double maxDistance,
  }) = AxisMomentumCurve;

  /// No glide: the axis stops with the release.
  const factory AxisMomentum.none() = AxisMomentumNone;

  /// The default glide of [CameraMomentum.pan]: a release of at least 200
  /// logical pixels per second glides, counted as at most 10000, and stops
  /// below 10.
  static const AxisMomentum standardPan = AxisMomentum.friction(
    stopSpeed: 10,
    minSpeed: 200,
    maxSpeed: 10000,
  );

  /// The default glide of [CameraMomentum.zoom]: it stops below 0.01 zoom
  /// levels per second and glides at most 2.5 zoom levels.
  static const AxisMomentum standardZoom = AxisMomentum.friction(
    stopSpeed: 0.01,
    maxDistance: 2.5,
  );

  /// The default glide of [CameraMomentum.bearing]: a release of at least
  /// 60 degrees per second glides, and stops below 1.
  static const AxisMomentum standardBearing = AxisMomentum.friction(
    stopSpeed: 1,
    minSpeed: 60,
  );

  /// The default glide of [CameraMomentum.pitch]: a release of at least 5
  /// degrees per second glides, and stops below 1.
  static const AxisMomentum standardPitch = AxisMomentum.friction(
    stopSpeed: 1,
    minSpeed: 5,
  );
}

/// The limits that a gliding axis shares ([AxisMomentum.friction],
/// [AxisMomentum.curve]).
///
/// {@category Basic}
sealed class AxisMomentumGlide extends AxisMomentum {
  const AxisMomentumGlide._({
    required this.minSpeed,
    required this.maxSpeed,
    required this.maxDistance,
  }) : assert(minSpeed >= 0, 'minSpeed must not be negative'),
       assert(maxSpeed > 0, 'maxSpeed must be positive'),
       assert(maxDistance > 0, 'maxDistance must be positive'),
       super._();

  /// A slower release doesn't glide. 0 by default.
  final double minSpeed;

  /// A faster release glides as if at this speed. No limit by default.
  final double maxSpeed;

  /// The farthest the axis glides. No limit by default.
  final double maxDistance;

  bool _limitsEqual(AxisMomentumGlide other) =>
      minSpeed == other.minSpeed &&
      maxSpeed == other.maxSpeed &&
      maxDistance == other.maxDistance;

  String get _limitsString =>
      'minSpeed: $minSpeed, maxSpeed: $maxSpeed, maxDistance: $maxDistance';
}

/// A glide that slows down by friction ([AxisMomentum.friction]).
///
/// {@category Basic}
final class AxisMomentumFriction extends AxisMomentumGlide {
  /// Creates a glide that slows down by friction.
  const AxisMomentumFriction({
    required this.stopSpeed,
    this.halfLife = const Duration(milliseconds: 140),
    super.minSpeed = 0,
    super.maxSpeed = double.infinity,
    super.maxDistance = double.infinity,
  }) : assert(stopSpeed > 0, 'stopSpeed must be positive'),
       super._();

  /// The time in which the speed halves. 140 ms by default.
  final Duration halfLife;

  /// The speed at which the glide ends.
  final double stopSpeed;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AxisMomentumFriction &&
          halfLife == other.halfLife &&
          stopSpeed == other.stopSpeed &&
          _limitsEqual(other);

  @override
  int get hashCode =>
      Object.hash(halfLife, stopSpeed, minSpeed, maxSpeed, maxDistance);

  @override
  String toString() =>
      'AxisMomentum.friction(halfLife: $halfLife, stopSpeed: $stopSpeed, '
      '$_limitsString)';
}

/// A glide along a curve ([AxisMomentum.curve]).
///
/// {@category Basic}
final class AxisMomentumCurve extends AxisMomentumGlide {
  /// Creates a glide along a curve.
  const AxisMomentumCurve({
    required this.referenceSpeed,
    required this.duration,
    this.durationExponent = 0,
    this.easing = Curves.easeOutCubic,
    super.minSpeed = 0,
    super.maxSpeed = double.infinity,
    super.maxDistance = double.infinity,
  }) : assert(referenceSpeed > 0, 'referenceSpeed must be positive'),
       assert(durationExponent > -1, 'durationExponent must be above -1'),
       super._();

  /// The release speed that glides for [duration].
  final double referenceSpeed;

  /// How long a release at [referenceSpeed] glides.
  final Duration duration;

  /// How the glide's time grows with the release speed: 0 glides for
  /// [duration] at every speed. Above -1, 0 by default.
  final double durationExponent;

  /// The share of the glide's distance over the share of its time. Its
  /// first control point must lie above 0 on both axes.
  /// [Curves.easeOutCubic] by default.
  final Cubic easing;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AxisMomentumCurve &&
          referenceSpeed == other.referenceSpeed &&
          duration == other.duration &&
          durationExponent == other.durationExponent &&
          easing.a == other.easing.a &&
          easing.b == other.easing.b &&
          easing.c == other.easing.c &&
          easing.d == other.easing.d &&
          _limitsEqual(other);

  @override
  int get hashCode => Object.hash(
    referenceSpeed,
    duration,
    durationExponent,
    easing.a,
    easing.b,
    easing.c,
    easing.d,
    minSpeed,
    maxSpeed,
    maxDistance,
  );

  @override
  String toString() =>
      'AxisMomentum.curve(referenceSpeed: $referenceSpeed, '
      'duration: $duration, durationExponent: $durationExponent, '
      'easing: $easing, $_limitsString)';
}

/// No glide ([AxisMomentum.none]).
///
/// {@category Basic}
final class AxisMomentumNone extends AxisMomentum {
  /// Creates an axis without glide.
  const AxisMomentumNone() : super._();

  @override
  bool operator ==(Object other) => other is AxisMomentumNone;

  @override
  int get hashCode => (AxisMomentumNone).hashCode;

  @override
  String toString() => 'AxisMomentum.none()';
}
