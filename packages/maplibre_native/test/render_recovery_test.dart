import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native/src/render_recovery.dart';

void main() {
  test('waits longer after each failure in a row, then gives up', () {
    final recovery = RenderRecovery();
    final delays = [
      for (var i = 0; i < RenderRecovery.maxAttempts; i++) recovery.failed(),
    ];
    expect(delays.first, Duration.zero);
    for (var i = 2; i < delays.length; i++) {
      expect(delays[i], delays[i - 1]! * 2);
    }
    expect(recovery.failed(), isNull);
    expect(recovery.exhausted, isTrue);
  });

  test('a presented frame starts over', () {
    final recovery = RenderRecovery()
      ..failed()
      ..failed()
      ..succeeded();
    expect(recovery.failed(), Duration.zero);
  });
}
