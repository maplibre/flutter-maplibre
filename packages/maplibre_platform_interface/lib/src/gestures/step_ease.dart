import 'dart:math';

/// How long a discrete step, such as a scroll wheel notch, eases, in
/// milliseconds. Every platform eases with it, see `gestures.md`.
const stepEaseDuration = 200.0;

/// The most zoom levels a step ease moves in one frame. Every platform eases
/// with it.
const maxStepZoom = 1.0;

/// The control points of CSS's `ease`, the curve of the eases. A retargeted
/// ease has a first control point of its own.
const _easeX1 = 0.25;
const _easeY1 = 0.1;
const _easeX2 = 0.25;
const _easeY2 = 1.0;

/// How far a retargeted ease's first control point lies from the curve's
/// origin, along the slope of the speed that the ease carries on.
const _handle = 0.27;

/// An ease that has this little left to move has arrived.
const _done = 1e-9;

/// The eased change of a run of discrete steps to one part of the camera,
/// as the native gesture recognizer eases them: a quick run merges into one
/// ease that speeds up without a stutter. Times are in milliseconds.
final class StepEase {
  StepEase._(this.start, this.distance, this._x1, this._y1);

  /// An ease of [step] at [now]. With [previous], what it hasn't moved yet
  /// carries over, and one still running retargets at its current speed.
  /// [limit] bounds the distance, as the zoom range does.
  factory StepEase.retarget(
    StepEase? previous,
    double step,
    double now, {
    double Function(double distance)? limit,
  }) {
    limit ??= (distance) => distance;
    if (previous == null) return StepEase._(now, limit(step), _easeX1, _easeY1);
    final distance = limit(previous.distance - previous.applied + step);
    if (previous.progress(now) >= 1) {
      return StepEase._(now, distance, _easeX1, _easeY1);
    }
    // The new curve's starting slope, y1 / x1, times distance / duration is
    // the current speed; its first control point stays [_handle] from the
    // origin.
    final slope = distance == 0
        ? 0.0
        : previous.speed(now) * stepEaseDuration / distance;
    final x1 = _handle / sqrt(1 + slope * slope);
    return StepEase._(now, distance, x1, slope * x1);
  }

  /// When the ease started.
  final double start;

  /// How far it moves.
  final double distance;

  final double _x1;
  final double _y1;

  /// How far it has moved so far, which [step] advances.
  double applied = 0;

  /// The share of the ease's time elapsed at [now].
  double progress(double now) =>
      ((now - start) / stepEaseDuration).clamp(0.0, 1.0);

  /// How far it has moved by [now].
  double value(double now) {
    final t = progress(now);
    return distance *
        (t >= 1 ? 1 : _UnitBezier(_x1, _y1, _easeX2, _easeY2).solve(t));
  }

  /// Units per millisecond at [now].
  double speed(double now) => value(now + 1) - value(now);

  /// The amount to apply at [now], at most [limit] in either direction, which
  /// [applied] then counts.
  double step(double now, {double limit = double.infinity}) {
    final amount = (value(now) - applied).clamp(-limit, limit);
    applied += amount;
    return amount;
  }

  /// Whether the ease has moved all of its distance by [now].
  bool isDone(double now) =>
      progress(now) >= 1 && (distance - applied).abs() <= _done;
}

/// A cubic Bézier curve from (0, 0) to (1, 1), as in CSS easing functions.
final class _UnitBezier {
  _UnitBezier(double p1x, double p1y, double p2x, double p2y)
    : _cx = 3 * p1x,
      _bx = 3 * (p2x - p1x) - 3 * p1x,
      _ax = 1 - 3 * p1x - (3 * (p2x - p1x) - 3 * p1x),
      _cy = 3 * p1y,
      _by = 3 * (p2y - p1y) - 3 * p1y,
      _ay = 1 - 3 * p1y - (3 * (p2y - p1y) - 3 * p1y);

  final double _cx;
  final double _bx;
  final double _ax;
  final double _cy;
  final double _by;
  final double _ay;

  double _x(double t) => ((_ax * t + _bx) * t + _cx) * t;
  double _y(double t) => ((_ay * t + _by) * t + _cy) * t;
  double _dx(double t) => (3 * _ax * t + 2 * _bx) * t + _cx;

  /// The y of the curve at [x].
  double solve(double x, [double epsilon = 1e-6]) => _y(_tAt(x, epsilon));

  double _tAt(double x, double epsilon) {
    var t = x;
    for (var i = 0; i < 8; i++) {
      final error = _x(t) - x;
      if (error.abs() < epsilon) return t;
      final slope = _dx(t);
      if (slope.abs() < 1e-6) break;
      t -= error / slope;
    }
    var low = 0.0;
    var high = 1.0;
    t = x.clamp(low, high);
    while (low < high) {
      final error = _x(t) - x;
      if (error.abs() < epsilon) return t;
      if (error < 0) {
        low = t;
      } else {
        high = t;
      }
      if (high - low < epsilon) return t;
      t = (high - low) / 2 + low;
    }
    return t;
  }
}
