part of 'map_options.dart';

/// The highest pitch that the camera may take, at every zoom level or
/// rising with the zoom ([MapOptions.maxPitch]).
///
/// {@category Basic}
@immutable
sealed class PitchLimit {
  const PitchLimit._();

  /// The same pitch ceiling at every zoom level, in degrees from 0 to 180.
  ///
  /// ```dart
  /// MapOptions(maxPitch: .fixed(85))
  /// ```
  const factory PitchLimit.fixed(double pitch) = PitchLimitFixed;

  /// A pitch ceiling of [lowPitch] at [lowZoom] and below and [highPitch] at
  /// [highZoom] and above, which rises along [easing] in between. Pitches
  /// are in degrees from 0 to 180.
  ///
  /// The defaults are [PitchLimit.standard]: a flat view of the whole world
  /// that can tilt more the closer the camera comes.
  const factory PitchLimit.curve({
    double lowZoom,
    double highZoom,
    double lowPitch,
    double highPitch,
    Cubic easing,
  }) = PitchLimitCurve;

  /// The default of [MapOptions.maxPitch]: no pitch at zoom 3 and below,
  /// rising with an ease in and out to 60 degrees at zoom 16 and above.
  static const PitchLimit standard = PitchLimit.curve();

  /// The highest pitch ceiling at any zoom level, in degrees.
  double get max;
}

/// The same pitch ceiling at every zoom level ([PitchLimit.fixed]).
///
/// {@category Basic}
@immutable
final class PitchLimitFixed extends PitchLimit {
  /// Creates a pitch ceiling of [pitch] degrees at every zoom level.
  const PitchLimitFixed(this.pitch) : super._();

  /// The pitch ceiling, in degrees.
  final double pitch;

  @override
  double get max => pitch;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PitchLimitFixed && pitch == other.pitch;

  @override
  int get hashCode => pitch.hashCode;
}

/// A pitch ceiling that changes with the zoom ([PitchLimit.curve]).
///
/// {@category Basic}
@immutable
final class PitchLimitCurve extends PitchLimit {
  /// Creates a pitch ceiling that rises from [lowPitch] at [lowZoom] to
  /// [highPitch] at [highZoom] along [easing].
  const PitchLimitCurve({
    this.lowZoom = 3,
    this.highZoom = 16,
    this.lowPitch = 0,
    this.highPitch = 60,
    this.easing = Curves.easeInOut,
  }) : super._();

  /// The zoom level at and below which the ceiling is [lowPitch].
  final double lowZoom;

  /// The zoom level at and above which the ceiling is [highPitch].
  final double highZoom;

  /// The pitch ceiling at [lowZoom] and below, in degrees.
  final double lowPitch;

  /// The pitch ceiling at [highZoom] and above, in degrees.
  final double highPitch;

  /// How the ceiling moves from [lowPitch] to [highPitch] between [lowZoom]
  /// and [highZoom].
  final Cubic easing;

  @override
  double get max => math.max(lowPitch, highPitch);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PitchLimitCurve &&
          lowZoom == other.lowZoom &&
          highZoom == other.highZoom &&
          lowPitch == other.lowPitch &&
          highPitch == other.highPitch &&
          easing.a == other.easing.a &&
          easing.b == other.easing.b &&
          easing.c == other.easing.c &&
          easing.d == other.easing.d;

  @override
  int get hashCode => Object.hash(
    lowZoom,
    highZoom,
    lowPitch,
    highPitch,
    easing.a,
    easing.b,
    easing.c,
    easing.d,
  );
}

/// How the bearing of the camera may change ([MapOptions.bearingLimit]).
///
/// {@category Basic}
@immutable
sealed class BearingLimit {
  const BearingLimit._();

  /// The bearing may change at every zoom level.
  const factory BearingLimit.free() = BearingLimitFree;

  /// The bearing stays at [bearing] degrees clockwise from north.
  const factory BearingLimit.locked([double bearing]) = BearingLimitLocked;

  /// The bearing may change at [zoom] and above, and stays at [bearing]
  /// degrees clockwise from north below it. The defaults are
  /// [BearingLimit.standard].
  const factory BearingLimit.lockedBelow({double zoom, double bearing}) =
      BearingLimitLockedBelow;

  /// The default of [MapOptions.bearingLimit]: north up below zoom 5.5, free
  /// from there.
  static const BearingLimit standard = BearingLimit.lockedBelow();
}

/// A bearing that may change at every zoom level ([BearingLimit.free]).
///
/// {@category Basic}
@immutable
final class BearingLimitFree extends BearingLimit {
  /// Creates a free bearing.
  const BearingLimitFree() : super._();

  @override
  bool operator ==(Object other) => other is BearingLimitFree;

  @override
  int get hashCode => (BearingLimitFree).hashCode;
}

/// A bearing that stays the same at every zoom level
/// ([BearingLimit.locked]).
///
/// {@category Basic}
@immutable
final class BearingLimitLocked extends BearingLimit {
  /// Creates a bearing locked to [bearing] degrees clockwise from north.
  const BearingLimitLocked([this.bearing = 0]) : super._();

  /// The bearing, in degrees clockwise from north.
  final double bearing;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BearingLimitLocked && bearing == other.bearing;

  @override
  int get hashCode => bearing.hashCode;
}

/// A bearing that stays the same below a zoom level
/// ([BearingLimit.lockedBelow]).
///
/// {@category Basic}
@immutable
final class BearingLimitLockedBelow extends BearingLimit {
  /// Creates a bearing locked to [bearing] degrees clockwise from north
  /// below [zoom].
  const BearingLimitLockedBelow({this.zoom = 5.5, this.bearing = 0})
    : super._();

  /// The zoom level from which the bearing may change.
  final double zoom;

  /// The bearing below [zoom], in degrees clockwise from north.
  final double bearing;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BearingLimitLockedBelow &&
          zoom == other.zoom &&
          bearing == other.bearing;

  @override
  int get hashCode => Object.hash(zoom, bearing);
}
