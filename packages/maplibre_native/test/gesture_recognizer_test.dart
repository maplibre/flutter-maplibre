import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native/src/gestures/map_gesture_detector.dart';
import 'package:maplibre_native_ffi/maplibre_native_ffi.dart' as mln;
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

/// The map's gesture recognizer of the pinned `maplibre_native_ffi`, on a
/// clock that the test moves, so that these tests catch changes of its
/// behavior in an ffi release.
class _Recognizer implements MapGestureTarget {
  _Recognizer(this._map);

  final mln.MapHandle _map;
  mln.GestureRecognizerHandle? _recognizer;
  mln.GestureOptions? _options;

  /// The recognizer's clock in milliseconds.
  double now = 0;

  final inputs = <mln.GestureInput>[];
  final results = <mln.GestureResult>[];

  @override
  bool get ready => true;

  @override
  ValueSetter<mln.GestureResult>? onResult;

  @override
  void handle(
    mln.GestureInput input, {
    Duration? timeStamp,
    bool startsGesture = false,
  }) {
    inputs.add(input);
    final recognizer = _recognizer ??= _map.gestureRecognizerCreate(
      options: _options,
    );
    _report(recognizer.handle(input, now));
  }

  @override
  void setOptions(mln.GestureOptions options) {
    _options = options;
    _recognizer?.setOptions(options);
  }

  /// Moves the clock by [ms] and ticks the recognizer.
  void wait(double ms) {
    now += ms;
    final recognizer = _recognizer;
    if (recognizer != null) {
      _report(recognizer.handle(const mln.GestureInput.tick(), now));
    }
  }

  void _report(mln.GestureResult result) {
    results.add(result);
    onResult?.call(result);
  }

  Iterable<mln.GestureDelta> get deltas =>
      inputs.whereType<mln.GestureInputDelta>().map((input) => input.value);

  void release() => _recognizer?.dispose();
}

const _center = Offset(400, 300);

/// A widget that takes the pointers on it and shares them with the widgets
/// behind it, like a cluster of `WidgetLayer`.
class _SharedPointer extends SingleChildRenderObjectWidget {
  const _SharedPointer({required super.child});

  @override
  RenderProxyBox createRenderObject(BuildContext context) =>
      _SharedPointerRender();
}

class _SharedPointerRender extends RenderProxyBox {
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    super.hitTest(result, position: position);
    return false;
  }
}

void main() {
  late mln.RuntimeHandle runtime;
  late mln.MapHandle map;
  late _Recognizer recognizer;
  late List<MapEvent> events;

  setUpAll(() async {
    runtime = mln.RuntimeHandle.create();
    map = runtime.createMap(
      const mln.MapCreateOptions(
        initialExtent: mln.LogicalExtent(
          width: 800,
          height: 600,
          scaleFactor: 1,
        ),
      ),
    );
    await map.ready;
  });

  tearDownAll(() async {
    await map.release();
    await runtime.release();
  });

  setUp(() {
    recognizer = _Recognizer(map);
    events = [];
  });

  tearDown(() => recognizer.release());

  Future<void> pumpMap(
    WidgetTester tester, {
    MapGestures gestures = const MapGestures(),
    MapMovements movements = const MapMovements(),
    FutureOr<void> Function(MapEventDoubleClick event)? onDoubleClick,
    FutureOr<void> Function(MapEventDragStart event)? onDragStart,
    Widget Function(Widget map)? around,
  }) {
    tester.view
      ..physicalSize = const Size(800, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final detector = MapGestureDetector(
      target: recognizer,
      handlers: MapGestureHandlers(
        gestures: gestures,
        movements: movements,
        toLngLat: (point) => Geographic(lon: point.dx, lat: point.dy),
        onClick: events.add,
        onSecondaryClick: events.add,
        onDoubleClick: onDoubleClick,
        onDragStart: onDragStart,
        onDrag: onDragStart == null ? null : events.add,
        onDragEnd: onDragStart == null ? null : events.add,
      ),
      child: const SizedBox.expand(),
    );
    return tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: around?.call(detector) ?? detector,
      ),
    );
  }

  Future<void> click(
    WidgetTester tester, {
    int buttons = kPrimaryMouseButton,
  }) async {
    final mouse = await tester.startGesture(
      _center,
      kind: PointerDeviceKind.mouse,
      buttons: buttons,
    );
    recognizer.wait(50);
    await mouse.up();
    recognizer.wait(50);
  }

  group('double taps', () {
    testWidgets('a double click zooms in once', (tester) async {
      await pumpMap(tester);
      await click(tester);
      await click(tester);
      recognizer.wait(1000);
      expect(events, isEmpty);
      final zoom = recognizer.deltas.single;
      expect(zoom.zoom, 1);
      expect(zoom.discrete, isTrue);
    });

    testWidgets('onDoubleClick hears a double click before the zoom', (
      tester,
    ) async {
      await pumpMap(tester, onDoubleClick: events.add);
      await click(tester);
      await click(tester);
      expect(events.single, isA<MapEventDoubleClick>());
      expect(recognizer.deltas, hasLength(1));
    });

    for (final first in [kPrimaryMouseButton, kSecondaryMouseButton]) {
      testWidgets(
        'a right click after a click with button $first is no double click',
        (tester) async {
          await pumpMap(tester, onDoubleClick: events.add);
          await click(tester, buttons: first);
          await click(tester, buttons: kSecondaryMouseButton);
          recognizer.wait(1000);
          expect(events.map((event) => event.runtimeType), [
            if (first == kPrimaryMouseButton)
              MapEventClick
            else
              MapEventSecondaryClick,
            MapEventSecondaryClick,
          ]);
          expect(recognizer.deltas, isEmpty);
        },
      );
    }

    testWidgets('a click waits for the double tap interval', (tester) async {
      await pumpMap(tester);
      await click(tester);
      expect(events, isEmpty);
      recognizer.wait(1000);
      expect(events.single, isA<MapEventClick>());
    });
  });

  group('metrics', () {
    Future<void> clickMoving(WidgetTester tester, Offset by) async {
      final mouse = await tester.startGesture(
        _center,
        kind: PointerDeviceKind.mouse,
      );
      recognizer.wait(16);
      await mouse.moveBy(by);
      recognizer.wait(16);
      await mouse.up();
      recognizer.wait(1000);
    }

    testWidgets('a click may move by the mouse slop', (tester) async {
      await pumpMap(tester);
      await clickMoving(tester, const Offset(6, 0));
      expect(events, isEmpty);

      await pumpMap(
        tester,
        gestures: const MapGestures(metrics: GestureMetrics(mouseSlop: 10)),
      );
      await clickMoving(tester, const Offset(6, 0));
      expect(events.single, isA<MapEventClick>());
    });
  });

  group('deferred drags', () {
    testWidgets('a drag waits at its slop for onDragStart, without a move', (
      tester,
    ) async {
      final gate = Completer<void>();
      await pumpMap(
        tester,
        onDragStart: (event) {
          events.add(event);
          return gate.future;
        },
      );
      final touch = await tester.startGesture(_center);
      for (var i = 0; i < 10; i++) {
        recognizer.wait(16);
        await touch.moveBy(const Offset(4, 0));
      }
      expect(events.whereType<MapEventDragStart>(), hasLength(1));
      expect(
        recognizer.results.any((result) => result.pointerGestureActive),
        isFalse,
      );
      // Released before the decision: no tap, and no pan.
      await touch.up();
      recognizer.wait(1000);
      gate.complete();
      await tester.pump();
      expect(events.whereType<MapEventClick>(), isEmpty);
      expect(
        recognizer.results.any((result) => result.pointerGestureActive),
        isFalse,
      );
    });

    testWidgets('a prevented drag moves nothing', (tester) async {
      await pumpMap(tester, onDragStart: (event) => event.preventDefault());
      final touch = await tester.startGesture(_center);
      for (var i = 0; i < 10; i++) {
        recognizer.wait(16);
        await touch.moveBy(const Offset(4, 0));
      }
      await touch.up();
      expect(events.whereType<MapEventDrag>(), isNotEmpty);
      expect(
        recognizer.results.any((result) => result.pointerGestureActive),
        isFalse,
      );
    });

    testWidgets('an allowed drag pans', (tester) async {
      await pumpMap(tester, onDragStart: (_) {});
      final touch = await tester.startGesture(_center);
      for (var i = 0; i < 10; i++) {
        recognizer.wait(16);
        await touch.moveBy(const Offset(4, 0));
      }
      expect(recognizer.results.last.pointerGestureActive, isTrue);
      await touch.up();
    });
  });

  group('arena', () {
    Widget inList(Widget map) => ListView(
      children: [
        SizedBox(height: 600, child: map),
        const SizedBox(height: 600),
      ],
    );

    double scrolled(WidgetTester tester) =>
        tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels;

    Future<void> dragUp(WidgetTester tester) async {
      final touch = await tester.startGesture(_center);
      for (var i = 0; i < 20; i++) {
        recognizer.wait(16);
        await touch.moveBy(const Offset(0, -10));
      }
      await touch.up();
      await tester.pumpAndSettle();
    }

    testWidgets('the map claims a drag before a list around it', (
      tester,
    ) async {
      await pumpMap(tester, around: inList);
      await dragUp(tester);
      expect(scrolled(tester), 0);
      expect(
        recognizer.results.any((result) => result.pointerGestureActive),
        isTrue,
      );
    });

    testWidgets('a list takes the drags of a map that cannot pan', (
      tester,
    ) async {
      await pumpMap(
        tester,
        movements: const MapMovements(pan: false),
        around: inList,
      );
      await dragUp(tester);
      expect(scrolled(tester), greaterThan(0));
    });

    group('cooperative', () {
      const cooperative = MapGestures.cooperative();

      testWidgets('a list takes one-finger drags', (tester) async {
        await pumpMap(tester, gestures: cooperative, around: inList);
        await dragUp(tester);
        expect(scrolled(tester), greaterThan(0));
        expect(
          recognizer.results.any((result) => result.pointerGestureActive),
          isFalse,
        );
        await tester.pumpAndSettle(const Duration(seconds: 2));
      });

      testWidgets('two fingers move the map, not the list', (tester) async {
        await pumpMap(tester, gestures: cooperative, around: inList);
        final first = await tester.startGesture(_center, pointer: 301);
        final second = await tester.startGesture(
          _center + const Offset(100, 0),
          pointer: 302,
        );
        for (var i = 0; i < 20; i++) {
          recognizer.wait(16);
          await first.moveBy(const Offset(-5, -10));
          await second.moveBy(const Offset(5, -10));
        }
        await first.up();
        await second.up();
        await tester.pumpAndSettle();
        expect(scrolled(tester), 0);
        expect(
          recognizer.results.any((result) => result.pointerGestureActive),
          isTrue,
        );
      });

      testWidgets('a feature drag stays with the map', (tester) async {
        await pumpMap(
          tester,
          gestures: cooperative,
          around: inList,
          onDragStart: (event) {
            events.add(event);
            event.preventDefault();
          },
        );
        await dragUp(tester);
        expect(scrolled(tester), 0);
        expect(events.whereType<MapEventDrag>(), isNotEmpty);
        expect(events.whereType<MapEventDragEnd>(), hasLength(1));
      });

      testWidgets('a drag that onDragStart lets pan scrolls the list', (
        tester,
      ) async {
        await pumpMap(
          tester,
          gestures: cooperative,
          around: inList,
          onDragStart: events.add,
        );
        await dragUp(tester);
        expect(scrolled(tester), greaterThan(0));
        expect(events.whereType<MapEventDragStart>(), hasLength(1));
        expect(events.whereType<MapEventDragEnd>(), hasLength(1));
        expect(
          recognizer.results.any((result) => result.pointerGestureActive),
          isFalse,
        );
        await tester.pumpAndSettle(const Duration(seconds: 2));
      });
    });
  });

  group('shared overlays', () {
    late int overlayTaps;

    /// A tappable widget at the center of the map that shares its pointers
    /// with the map.
    Widget withOverlay(Widget map) => Stack(
      children: [
        map,
        Positioned.fromRect(
          rect: Rect.fromCenter(center: _center, width: 40, height: 40),
          child: _SharedPointer(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => overlayTaps++,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ],
    );

    setUp(() => overlayTaps = 0);

    testWidgets('a tap on the overlay is no tap of the map', (tester) async {
      await pumpMap(tester, around: withOverlay);
      await click(tester);
      recognizer.wait(1000);
      await tester.pump();
      expect(overlayTaps, 1);
      expect(events, isEmpty);
      expect(recognizer.inputs.whereType<mln.GestureInputPointerUp>(), isEmpty);
      expect(
        recognizer.inputs.whereType<mln.GestureInputPointerCancel>(),
        hasLength(1),
      );
    });

    testWidgets('a double tap on the overlay does not zoom the map', (
      tester,
    ) async {
      await pumpMap(tester, around: withOverlay);
      await click(tester);
      await click(tester);
      recognizer.wait(1000);
      await tester.pump();
      expect(overlayTaps, 2);
      expect(events, isEmpty);
      expect(recognizer.deltas, isEmpty);
    });

    testWidgets('a drag that starts on the overlay pans the map', (
      tester,
    ) async {
      await pumpMap(tester, around: withOverlay);
      final touch = await tester.startGesture(_center);
      for (var i = 0; i < 10; i++) {
        recognizer.wait(16);
        await touch.moveBy(const Offset(10, 0));
      }
      expect(recognizer.results.last.pointerGestureActive, isTrue);
      await touch.up();
      recognizer.wait(1000);
      await tester.pump();
      expect(overlayTaps, 0);
      expect(
        recognizer.inputs.whereType<mln.GestureInputPointerUp>(),
        hasLength(1),
      );
      expect(events, isEmpty);
    });

    testWidgets('a tap beside the overlay is a click', (tester) async {
      await pumpMap(tester, around: withOverlay);
      await tester.tapAt(_center + const Offset(100, 0));
      recognizer.wait(1000);
      expect(overlayTaps, 0);
      expect(events.single, isA<MapEventClick>());
    });
  });

  group('two fingers', () {
    /// Moves the shared map to a camera where it may tilt, turn and pan.
    /// Outside the test's fake clock, which the map doesn't follow.
    Future<mln.Camera> reset() async {
      await map.updateCamera(
        const mln.CameraUpdate(
          camera: mln.CameraOptions(
            center: mln.LatLng(latitude: 0, longitude: 0),
            zoom: 12,
            bearing: 0,
            pitch: 0,
          ),
        ),
      );
      return map.getSnapshot().view.camera;
    }

    testWidgets('fingers side by side tilt, also right to left', (
      tester,
    ) async {
      await pumpMap(tester);
      final before = (await tester.runAsync(reset))!;
      // The line from the first finger to the second points left, at about
      // 180 degrees, so a slight unevenness of the two swings its angle
      // between -180 and 180.
      final first = await tester.startGesture(
        _center + const Offset(100, 0),
        pointer: 111,
      );
      final second = await tester.startGesture(
        _center - const Offset(100, 0),
        pointer: 112,
      );
      for (var i = 0; i < 20; i++) {
        recognizer.wait(16);
        await first.moveBy(const Offset(0, -6));
        await second.moveBy(Offset(0, i.isEven ? -5 : -7));
      }
      recognizer.wait(16);
      final after = map.getSnapshot().view.camera;
      await first.up();
      await second.up();
      recognizer.wait(1000);
      expect(after.pitch, greaterThan(before.pitch + 5));
      expect(after.bearing, closeTo(before.bearing, 1));
    });

    testWidgets('a second finger leaves a feature drag that is starting', (
      tester,
    ) async {
      final gate = Completer<void>();
      await pumpMap(
        tester,
        onDragStart: (event) async {
          events.add(event);
          event.preventDefault();
          await gate.future;
        },
      );
      final before = (await tester.runAsync(reset))!;
      final first = await tester.startGesture(_center, pointer: 101);
      for (var i = 0; i < 10; i++) {
        recognizer.wait(16);
        await first.moveBy(const Offset(4, 0));
      }
      expect(events.whereType<MapEventDragStart>(), hasLength(1));
      final second = await tester.startGesture(
        _center + const Offset(100, 0),
        pointer: 102,
      );
      for (var i = 0; i < 10; i++) {
        recognizer.wait(16);
        await first.moveBy(const Offset(4, 0));
        await second.moveBy(const Offset(4, 0));
      }
      gate.complete();
      await tester.pump();
      for (var i = 0; i < 5; i++) {
        recognizer.wait(16);
        await first.moveBy(const Offset(4, 0));
        await second.moveBy(const Offset(4, 0));
      }
      final after = map.getSnapshot().view.camera;
      await first.up();
      await second.up();
      recognizer.wait(1000);
      final decisions = recognizer.inputs
          .whereType<mln.GestureInputDragDecision>()
          .map((input) => (input.value.id, input.value.dragAction))
          .toList();
      expect(decisions, [(101, mln.GestureDragAction.none)]);
      expect(after.center.longitude, before.center.longitude);
    });

    testWidgets('the finger left after a pinch pans, and drags no feature', (
      tester,
    ) async {
      await pumpMap(
        tester,
        onDragStart: (event) {
          events.add(event);
        },
      );
      await tester.runAsync(reset);
      final first = await tester.startGesture(_center, pointer: 121);
      final second = await tester.startGesture(
        _center + const Offset(100, 0),
        pointer: 122,
      );
      for (var i = 0; i < 10; i++) {
        recognizer.wait(16);
        await first.moveBy(const Offset(-5, 0));
        await second.moveBy(const Offset(5, 0));
      }
      await second.up();
      final pinched = map.getSnapshot().view.camera;
      for (var i = 0; i < 10; i++) {
        recognizer.wait(16);
        await first.moveBy(const Offset(0, 8));
      }
      recognizer.wait(16);
      final panned = map.getSnapshot().view.camera;
      await first.up();
      recognizer.wait(1000);
      expect(events.whereType<MapEventDragStart>(), isEmpty);
      // Dragging down moves the map south of the center into view.
      expect(panned.center.latitude, greaterThan(pinched.center.latitude));
    });
  });
}
