import 'dart:async';

/// Holds the frame demands of a map back to at most [frameRate] frames per
/// second.
///
/// A demand renders as soon as the map changes, so during an animation a
/// renderer that demands the next frame right after the last one renders as
/// fast as the GPU can, far more frames than the display shows, and Flutter
/// shows only the newest. The renderer asks [ready] before each demand
/// and tells [rendered] about each frame; for a demand that comes too early,
/// the pacer demands again once the frame interval has passed.
final class FramePacer {
  /// Creates a pacer that calls `demand` once a held back demand may go out.
  FramePacer(void Function() demand) : _demand = demand;

  final void Function() _demand;
  final _clock = Stopwatch()..start();
  Duration? _lastFrame;
  Timer? _timer;

  /// The most frames per second, such as the refresh rate of the display or
  /// a lower cap of the app. Defaults to 60.
  double get frameRate => _frameRate;
  double _frameRate = 60;
  set frameRate(double rate) {
    assert(rate > 0 && rate.isFinite, 'frameRate must be finite and > 0');
    if (rate == _frameRate) return;
    _frameRate = rate;
    // A held back demand goes out at the new rate.
    if (_timer != null) {
      _timer!.cancel();
      _timer = null;
      _demand();
    }
  }

  /// The shortest time between two frames: a little less than one frame at
  /// [frameRate], so that timer jitter doesn't push every frame past a
  /// display refresh and halve the frame rate.
  Duration get interval => Duration(
    microseconds: (0.9 * Duration.microsecondsPerSecond / _frameRate).round(),
  );

  /// Whether a demand may go out now. If not, the pacer demands again once
  /// it may.
  bool ready() {
    if (_timer != null) return false;
    final last = _lastFrame;
    if (last == null) return true;
    final wait = interval - (_clock.elapsed - last);
    if (wait <= Duration.zero) return true;
    _timer = Timer(wait, () {
      _timer = null;
      _demand();
    });
    return false;
  }

  /// Records that the map rendered a frame now.
  void rendered() => _lastFrame = _clock.elapsed;

  /// Drops a held back demand.
  void dispose() {
    _timer?.cancel();
    _timer = null;
  }
}
