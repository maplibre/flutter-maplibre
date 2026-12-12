/// When a renderer attaches its render target again after render failures,
/// such as a lost GPU device or WebGL context: at once the first time, then
/// after a delay that doubles with each failure in a row, and not at all
/// after [maxAttempts] of them. A presented frame starts over.
class RenderRecovery {
  /// The failures in a row that get an attempt.
  static const maxAttempts = 6;

  var _failures = 0;

  /// Whether the last attempt is used up, so the renderer gave up.
  bool get exhausted => _failures >= maxAttempts;

  /// Counts a failure, and gives the delay before the attempt that answers
  /// it, or null once the attempts are used up.
  Duration? failed() {
    if (exhausted) return null;
    final failures = _failures++;
    return failures == 0
        ? Duration.zero
        : Duration(milliseconds: 250 << failures);
  }

  /// Starts over after a presented frame.
  void succeeded() => _failures = 0;
}
