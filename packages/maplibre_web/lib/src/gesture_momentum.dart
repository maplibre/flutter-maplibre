import 'dart:math';

/// How one part of a fling slows down, as the momentum of the native gesture
/// recognizer does: its speed, from at least `minSpeed` and at most
/// `maxSpeed`, halves every 140 ms until it drops to `stopSpeed`, over at
/// most `maxDistance`.
typedef GestureMomentum = ({
  double minSpeed,
  double maxSpeed,
  double stopSpeed,
  double maxDistance,
});

/// The decay rate per second of every part: its speed halves every 140 ms.
const double _frictionRate = ln2 / 0.14;

/// The glide of the pan, in logical pixels per second.
const GestureMomentum panMomentum = (
  minSpeed: 200,
  maxSpeed: 10000,
  stopSpeed: 10,
  maxDistance: double.infinity,
);

/// The glide of the zoom, in zoom levels per second.
const GestureMomentum zoomMomentum = (
  minSpeed: 0,
  maxSpeed: double.infinity,
  stopSpeed: 0.01,
  maxDistance: 2.5,
);

/// The glide of the bearing, in degrees per second.
const GestureMomentum bearingMomentum = (
  minSpeed: 60,
  maxSpeed: double.infinity,
  stopSpeed: 1,
  maxDistance: double.infinity,
);

/// A bearing that a glide ends this close to north snaps to it.
const _northSnapDegrees = 7.0;

/// The glide of a [GestureMomentum].
extension GestureMomentumExt on GestureMomentum {
  /// How far a part released at [speed] moves on, and for how long.
  ({double distance, double seconds}) glide(double speed) {
    if (!speed.isFinite || speed <= 0 || speed < minSpeed) {
      return (distance: 0, seconds: 0);
    }
    final start = min(
      min(speed, maxSpeed),
      stopSpeed + _frictionRate * maxDistance,
    );
    if (start <= stopSpeed) return (distance: 0, seconds: 0);
    return (
      distance: (start - stopSpeed) / _frictionRate,
      seconds: log(start / stopSpeed) / _frictionRate,
    );
  }
}

/// The share of a glide of [seconds] covered at a share of its time, which
/// is the same for every part, as they decay at the same rate.
double Function(double) frictionCurve(double seconds) {
  final total = _expm1(-_frictionRate * seconds);
  return (t) => _expm1(-_frictionRate * t * seconds) / total;
}

/// [bearing], or north when a glide ends this close to it.
double snapToNorth(double bearing) {
  final fromNorth = (bearing + 180) % 360 - 180;
  return fromNorth.abs() <= _northSnapDegrees ? bearing - fromNorth : bearing;
}

/// `exp(x) - 1`, also for an `x` close to zero.
double _expm1(double x) => x.abs() < 1e-5 ? x + x * x / 2 : exp(x) - 1;
