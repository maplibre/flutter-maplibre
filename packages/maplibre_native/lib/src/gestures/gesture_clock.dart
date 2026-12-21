import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show PointerEvent;

/// The clock of the map's gesture recognizer, which puts the inputs of
/// pointer events at the time the events happened.
///
/// The recognizer measures how fast fingers move from the times of its
/// inputs, and reads a long gap between moves as the fingers stopping.
/// After a janky frame, Flutter delivers the pointer events that queued up
/// meanwhile in a burst, so stamping each input when it arrives would read
/// the burst as a stop and lose the fling. [PointerEvent.timeStamp] keeps
/// when each event happened, but on a clock of the platform that frame
/// ticks and timers don't share. So the clock maps event times onto its own
/// [Stopwatch]: an event can't arrive before it happened, so the smallest
/// difference between the arrival time and the event time of a gesture's
/// events is the offset between the two clocks, plus the shortest delay of
/// delivery.
///
/// Every time it returns is at least the one before, as the recognizer
/// needs, and at most the current time, so ticks keep following inputs.
class GestureClock {
  /// Creates a clock that runs from now on, or on [stopwatch].
  GestureClock({@visibleForTesting Stopwatch? stopwatch})
    : _stopwatch = stopwatch ?? (Stopwatch()..start());

  final Stopwatch _stopwatch;

  /// The time last returned, in milliseconds.
  var _last = 0.0;

  /// The current time minus the event time of the most promptly delivered
  /// event of the gesture, in milliseconds, or null before its first event.
  double? _offset;

  double get _elapsed => _stopwatch.elapsedMicroseconds / 1000;

  /// The current time, in milliseconds, for an input without an event, such
  /// as a tick. Later inputs can't be placed before it.
  double get now => _last = max(_last, _elapsed);

  /// The current time, in milliseconds, without placing an input at it, for
  /// example to wait for a time the recognizer asked to be ticked at. Unlike
  /// [now], it leaves events that queued up meanwhile at their own times.
  double get current => max(_last, _elapsed);

  /// The time in milliseconds of the input of an event at [timeStamp], or
  /// the current time without one. Test pointers without a time stamp have
  /// [Duration.zero].
  ///
  /// [startsGesture] begins a new gesture, whose first event measures the
  /// offset anew, so that the two clocks can't drift apart over many
  /// gestures.
  double of(Duration? timeStamp, {bool startsGesture = false}) {
    if (timeStamp == null || timeStamp == Duration.zero) return now;
    final elapsed = _elapsed;
    final eventTime = timeStamp.inMicroseconds / 1000;
    final offset = elapsed - eventTime;
    final previous = _offset;
    if (startsGesture || previous == null || offset < previous) {
      _offset = offset;
    }
    return _last = max(_last, min(eventTime + _offset!, elapsed));
  }
}
