import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

void main() {
  group('StepEase', () {
    test('moves its distance over 200 ms, starting briskly', () {
      final ease = StepEase.retarget(null, 1, 0);
      expect(ease.value(0), 0);
      expect(ease.value(100), greaterThan(0.5));
      expect(ease.value(stepEaseDuration), 1);
      expect(ease.isDone(stepEaseDuration), isFalse);
      expect(ease.step(stepEaseDuration), 1);
      expect(ease.isDone(stepEaseDuration), isTrue);
    });

    test('limits the share of a frame', () {
      final ease = StepEase.retarget(null, 3, 0);
      expect(ease.step(stepEaseDuration, limit: maxStepZoom), 1);
      expect(ease.step(stepEaseDuration, limit: maxStepZoom), 1);
      expect(ease.step(stepEaseDuration, limit: maxStepZoom), 1);
      expect(ease.isDone(stepEaseDuration), isTrue);
    });

    test('carries what a running ease has not moved yet over', () {
      final first = StepEase.retarget(null, 1, 0);
      final moved = first.step(50);
      final second = StepEase.retarget(first, 1, 50);
      expect(second.distance, closeTo(2 - moved, 1e-12));
      expect(second.start, 50);
    });

    test('a retargeted ease starts at the speed of the one it replaces', () {
      final first = StepEase.retarget(null, 1, 0);
      final speed = first.speed(80);
      first.step(80);
      final second = StepEase.retarget(first, 1, 80);
      expect(second.speed(80), closeTo(speed, speed * 0.05));
    });

    test('stays within its limit', () {
      final ease = StepEase.retarget(
        null,
        3,
        0,
        limit: (distance) => distance.clamp(-0.5, 0.5),
      );
      expect(ease.distance, 0.5);
    });
  });
}
