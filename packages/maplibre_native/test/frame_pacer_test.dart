import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native/src/frame_pacer.dart';

void main() {
  /// The frames per second of an animation whose every frame takes [render]
  /// to render, at the [frameRate] of a pacer on a fake clock.
  double animationRate(double frameRate, Duration render) {
    var now = Duration.zero;
    void Function()? fire;
    Duration? firesAt;
    late final FramePacer pacer;
    var frames = 0;
    void demand() {
      if (!pacer.ready()) return;
      pacer.sent();
      now += render;
      pacer.rendered();
      frames++;
    }

    pacer = FramePacer(
      demand,
      clock: () => now,
      timer: (duration, callback) {
        firesAt = now + duration;
        fire = callback;
        return _FakeTimer();
      },
    )..frameRate = frameRate;
    // As the renderer does, demand again right after each frame.
    while (now < const Duration(seconds: 10)) {
      final before = frames;
      demand();
      if (frames == before) {
        now = firesAt!;
        final callback = fire!;
        fire = null;
        callback();
      }
    }
    return frames / 10;
  }

  test('paces an animation to the frame rate whatever the render takes', () {
    for (final ms in [0, 2, 4, 8]) {
      final render = Duration(milliseconds: ms);
      // The 0.9 margin and the whole-millisecond timers allow a little more.
      expect(
        animationRate(60, render),
        inInclusiveRange(60, 72),
        reason: '$ms ms',
      );
      // A GPU that takes 8 ms renders at most 125 frames per second.
      expect(
        animationRate(120, render),
        inInclusiveRange(ms < 8 ? 120 : 110, 143),
        reason: '$ms ms',
      );
    }
  });

  test('a demand that waited for an update counts from its frame', () {
    var now = Duration.zero;
    Duration? wait;
    final pacer = FramePacer(
      () {},
      clock: () => now,
      timer: (duration, callback) {
        wait = duration;
        return _FakeTimer();
      },
    );
    expect(pacer.ready(), isTrue);
    pacer.sent();
    now += const Duration(seconds: 1);
    pacer.rendered();
    expect(pacer.ready(), isFalse);
    expect(wait, const Duration(milliseconds: 15));
  });

  test('a new frame rate sends a held demand at once', () {
    const now = Duration.zero;
    var demands = 0;
    var cancelled = false;
    final pacer = FramePacer(
      () => demands++,
      clock: () => now,
      timer: (duration, callback) => _FakeTimer(() => cancelled = true),
    );
    pacer
      ..sent()
      ..rendered();
    expect(pacer.ready(), isFalse);
    pacer.frameRate = 30;
    expect(cancelled, isTrue);
    expect(demands, 1);
  });

  group('frameRateFor', () {
    test("prefers the platform's rate to Flutter's", () {
      expect(frameRateFor(platformRate: 120, flutterRate: 60), 120);
      expect(frameRateFor(platformRate: 60, flutterRate: 120), 60);
    });

    test("falls back to Flutter's rate, then 60", () {
      for (final unknown in [null, 0.0, -1.0, double.nan, double.infinity]) {
        expect(frameRateFor(platformRate: unknown, flutterRate: 90), 90);
        expect(frameRateFor(platformRate: unknown, flutterRate: unknown), 60);
      }
    });

    test('maxFrameRate only lowers the rate', () {
      expect(frameRateFor(platformRate: 120, maxFrameRate: 30), 30);
      expect(frameRateFor(platformRate: 60, maxFrameRate: 120), 60);
    });
  });
}

class _FakeTimer implements Timer {
  _FakeTimer([this._onCancel]);

  final void Function()? _onCancel;

  @override
  void cancel() => _onCancel?.call();

  @override
  bool get isActive => true;

  @override
  int get tick => 0;
}
