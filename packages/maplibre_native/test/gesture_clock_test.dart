import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native/src/gestures/gesture_clock.dart';

/// A stopwatch whose time the test sets.
class _Stopwatch implements Stopwatch {
  int micros = 0;

  @override
  int get elapsedMicroseconds => micros;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Duration _ms(int ms) => Duration(milliseconds: ms);

void main() {
  late _Stopwatch stopwatch;
  late GestureClock clock;

  void at(double ms) => stopwatch.micros = (ms * 1000).round();

  setUp(() {
    stopwatch = _Stopwatch();
    clock = GestureClock(stopwatch: stopwatch);
  });

  test('inputs without an event are at the current time', () {
    at(5);
    expect(clock.now, 5);
    at(9);
    expect(clock.of(null), 9);
    // Test pointers without a time stamp.
    expect(clock.of(Duration.zero), 9);
  });

  test('a burst of held-back events keeps the times between them', () {
    at(1000);
    expect(clock.of(_ms(50_000), startsGesture: true), 1000);
    at(1016);
    expect(clock.of(_ms(50_016)), 1016);
    // A janky frame holds back three moves, which arrive at once.
    at(1200);
    expect(clock.of(_ms(50_032)), 1032);
    expect(clock.of(_ms(50_048)), 1048);
    expect(clock.of(_ms(50_064)), 1064);
    expect(clock.now, 1200);
  });

  test('a late first event is corrected by a prompter one', () {
    at(1000);
    // Arrives 100 ms late.
    expect(clock.of(_ms(50_000), startsGesture: true), 1000);
    at(1020);
    // Arrives at once: the clocks are 100 ms closer than the first event
    // said, which the time keeps going forward over.
    expect(clock.of(_ms(50_020)), 1020);
    at(1036);
    expect(clock.of(_ms(50_036)), 1036);
  });

  test('times never go back nor past the current time', () {
    at(100);
    expect(clock.of(_ms(10), startsGesture: true), 100);
    at(200);
    expect(clock.now, 200);
    // An event from before the last tick.
    expect(clock.of(_ms(50)), 200);
    // An event stamped after its arrival, as only a test sends.
    at(210);
    expect(clock.of(_ms(500)), 210);
  });

  test('a new gesture measures the offset anew', () {
    at(100);
    clock.of(_ms(10), startsGesture: true);
    // The event clock fell behind by 30 ms since.
    at(10_000);
    expect(clock.of(_ms(9_880), startsGesture: true), 10_000);
    at(10_016);
    expect(clock.of(_ms(9_896)), 10_016);
  });
}
